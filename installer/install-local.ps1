<#
.SYNOPSIS
  Installs LIO-SAM for the current user, without administrator rights: the programs in
  %LOCALAPPDATA%\Programs\LIO-SAM, LIO-SAM Viewer in the Start menu and on the desktop, lio-sam-offline on PATH,
  and an entry in Settings > Apps to uninstall it. Run it again to update. Maps are never touched.

.EXAMPLE
  .\installer\install-local.ps1                     # the newest zip in dist\
  .\installer\install-local.ps1 -Zip path\to\lio-sam-win-....zip
  .\installer\install-local.ps1 -Uninstall
#>
param(
  [string]$Zip = '',
  [switch]$Uninstall,
  [switch]$SkipCpuCheck  # for a processor with AVX2 that an older Windows does not report
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 3.0

$Dest = Join-Path $env:LOCALAPPDATA 'Programs\LIO-SAM'
$CmdDir = Join-Path $Dest 'cmd'  # only lio-sam-offline.cmd, so the programs' DLLs stay off PATH
$StartMenu = Join-Path ([Environment]::GetFolderPath('Programs')) 'LIO-SAM Viewer.lnk'
$Desktop = Join-Path ([Environment]::GetFolderPath('Desktop')) 'LIO-SAM Viewer.lnk'
$UninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\LIO-SAM'

function Get-UserPath { [Environment]::GetEnvironmentVariable('Path', 'User') }
function Set-UserPath([string]$value) { [Environment]::SetEnvironmentVariable('Path', $value, 'User') }
function Remove-FromUserPath([string]$dir) {
  $parts = @((Get-UserPath) -split ';' | Where-Object { $_ -and ($_.TrimEnd('\') -ne $dir.TrimEnd('\')) })
  Set-UserPath ($parts -join ';')
}

function Uninstall-LioSam {
  Get-Process lio-sam-viewer, lio-sam-offline -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -and $_.Path.StartsWith($Dest, [StringComparison]::OrdinalIgnoreCase) } |
    ForEach-Object { throw "LIO-SAM is running (process $($_.Id)); close it first." }
  # The whole folder is deleted below, and someone may have recorded into its recorder folder.
  $recordings = @(Get-ChildItem $Dest -Recurse -File -Include *.bag, *.raw -ErrorAction SilentlyContinue)
  if ($recordings) { throw "Move your recordings out of the program folder first: $($recordings.FullName -join ', ')" }
  foreach ($f in $StartMenu, $Desktop) { if (Test-Path $f) { Remove-Item -Force $f } }
  Remove-FromUserPath $CmdDir
  if (Test-Path $UninstallKey) { Remove-Item -Recurse -Force $UninstallKey }
  if (Test-Path $Dest) { Remove-Item -Recurse -Force $Dest }
}

if ($Uninstall) {
  Uninstall-LioSam
  Write-Host 'LIO-SAM is uninstalled. Your maps are not touched.'
  return
}

# --- Check the processor -------------------------------------------------------------------------------------
# The programs are compiled for AVX2 (as conda-forge's PCL is) and crash at once without it.
Add-Type -Namespace LioSam -Name Cpu -MemberDefinition '[DllImport("kernel32.dll")] public static extern bool IsProcessorFeaturePresent(uint feature);'
if (-not $SkipCpuCheck -and -not [LioSam.Cpu]::IsProcessorFeaturePresent(40)) {  # 40: PF_AVX2_INSTRUCTIONS_AVAILABLE
  throw ('LIO-SAM needs a processor with AVX2 (Intel since 2013, AMD since 2015), and Windows reports that this one ' +
         'does not have it. If you are sure it does, run again with -SkipCpuCheck.')
}

# --- Find the package ----------------------------------------------------------------------------------------
if (-not $Zip) {
  $dist = Join-Path (Split-Path -Parent $PSScriptRoot) 'dist'
  $newest = Get-ChildItem $dist -Filter 'lio-sam-win-*-x64.zip' -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if (-not $newest) { throw "No package in $dist. Build one with .\build.ps1 -Package, or pass -Zip." }
  $Zip = $newest.FullName
}
$Zip = (Resolve-Path $Zip).Path
$name = [IO.Path]::GetFileNameWithoutExtension($Zip)
Write-Host "Installing $name"

# --- Unpack, then replace the old version ------------------------------------------------------------------
$unpack = Join-Path ([IO.Path]::GetTempPath()) "lio-sam-install-$PID"
if (Test-Path $unpack) { Remove-Item -Recurse -Force $unpack }
Expand-Archive -LiteralPath $Zip -DestinationPath $unpack
$inner = Get-ChildItem $unpack -Directory | Select-Object -First 1
if (-not $inner -or -not (Test-Path (Join-Path $inner.FullName 'bin\lio-sam-viewer.exe'))) {
  throw "$Zip is not a lio-sam-win package"
}
if (Test-Path $Dest) { Uninstall-LioSam }
New-Item -ItemType Directory -Force (Split-Path -Parent $Dest) | Out-Null
Move-Item $inner.FullName $Dest
Remove-Item -Recurse -Force $unpack
# The zip's shortcuts at the top are for running it unzipped; the Start menu replaces them here.
Remove-Item -Force (Join-Path $Dest 'LIO-SAM Viewer.cmd'), (Join-Path $Dest 'lio-sam-offline.cmd') -ErrorAction SilentlyContinue
Copy-Item $PSCommandPath (Join-Path $Dest 'install-local.ps1')  # for the uninstall entry

$viewer = Join-Path $Dest 'bin\lio-sam-viewer.exe'
$icon = Join-Path $Dest 'bin\lio-sam-viewer.ico'
if (-not (Test-Path $icon)) { $icon = $viewer }  # packages before 0.2.1 have no .ico

# --- Shortcuts -------------------------------------------------------------------------------------------------
$shell = New-Object -ComObject WScript.Shell
foreach ($path in $StartMenu, $Desktop) {
  $lnk = $shell.CreateShortcut($path)
  $lnk.TargetPath = $viewer
  $lnk.WorkingDirectory = [Environment]::GetFolderPath('MyDocuments')
  $lnk.Description = 'Turn a lidar and IMU recording into a 3D map'
  $lnk.IconLocation = "$icon,0"
  $lnk.Save()
}

# --- lio-sam-offline on PATH -----------------------------------------------------------------------------------
New-Item -ItemType Directory -Force $CmdDir | Out-Null
Set-Content -Path (Join-Path $CmdDir 'lio-sam-offline.cmd') -Encoding ASCII -Value @(
  '@echo off'
  "`"%~dp0..\bin\lio-sam-offline.exe`" %*"
  ':: 0xC000001D, illegal instruction: the programs are compiled for AVX2.'
  'if %errorlevel% equ -1073741795 ('
  '  >&2 echo lio-sam-offline needs a processor with AVX2 ^(Intel since 2013, AMD since 2015^). This one does not have it.'
  '  exit /b -1073741795'
  ')'
  'exit /b %errorlevel%'
)
$userPath = Get-UserPath
if (-not (($userPath -split ';') | Where-Object { $_.TrimEnd('\') -eq $CmdDir.TrimEnd('\') })) {
  Set-UserPath ((@($userPath -split ';' | Where-Object { $_ }) + $CmdDir) -join ';')
}

# --- Settings > Apps -------------------------------------------------------------------------------------------
$version = if ($name -match '^lio-sam-win-(.+)-x64$') { $Matches[1] } else { $name }
New-Item -Force $UninstallKey | Out-Null
$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$values = @{
  DisplayName     = 'LIO-SAM (lio-sam-win)'
  DisplayVersion  = $version
  Publisher       = 'lio-sam-win'
  InstallLocation = $Dest
  DisplayIcon     = $icon
  UninstallString = "`"$ps`" -NoProfile -ExecutionPolicy Bypass -File `"$Dest\install-local.ps1`" -Uninstall"
  URLInfoAbout    = 'https://github.com/band72/lio-sam-win'
}
foreach ($k in $values.Keys) { New-ItemProperty -Path $UninstallKey -Name $k -Value $values[$k] -PropertyType String -Force | Out-Null }
foreach ($k in 'NoModify', 'NoRepair') { New-ItemProperty -Path $UninstallKey -Name $k -Value 1 -PropertyType DWord -Force | Out-Null }
$size = [int]((Get-ChildItem $Dest -Recurse -File | Measure-Object Length -Sum).Sum / 1KB)
New-ItemProperty -Path $UninstallKey -Name EstimatedSize -Value $size -PropertyType DWord -Force | Out-Null

Write-Host "Installed in $Dest"
Write-Host '  LIO-SAM Viewer: Start menu and desktop'
Write-Host '  lio-sam-offline: in new terminals (it is on your PATH)'
Write-Host '  Uninstall: Settings > Apps > LIO-SAM, or .\installer\install-local.ps1 -Uninstall'
