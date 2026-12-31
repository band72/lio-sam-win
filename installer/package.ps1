<#
.SYNOPSIS
  Makes the portable package dist\lio-sam-win-<version>-x64.zip from a finished build. Called by build.ps1 -Package.

.DESCRIPTION
  The folder holds everything the programs need, so nothing has to be installed:
    LIO-SAM Viewer.exe is bin\lio-sam-viewer.exe, beside every DLL it loads (found by walking the imports),
    Qt's plugins, PROJ's coordinate-system data and the Microsoft C++ runtime.
#>
param(
  [Parameter(Mandatory)][string]$BuildDir,
  [Parameter(Mandatory)][string]$EnvDir,
  [Parameter(Mandatory)][string]$GtsamPrefix,
  [Parameter(Mandatory)][string]$Pixi
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 3.0
$Root = Split-Path -Parent $PSScriptRoot
$EnvLib = Join-Path $EnvDir 'Library'

function Invoke-Native {
  # Runs a program and stops if it fails. Plain $args, not parameters: those would take "-o" and the like
  # as PowerShell's own common parameters.
  $exe = $args[0]
  $rest = @($args | Select-Object -Skip 1)
  # Only the exit code tells failure: with 'Stop', Windows PowerShell 5.1 stops at a program's first stderr line
  # whenever the output is redirected.
  $ErrorActionPreference = 'Continue'
  & $exe @rest
  if ($LASTEXITCODE -ne 0) { throw "$exe $($rest -join ' ') failed with exit code $LASTEXITCODE" }
}

# Version: upstream's project version, plus the upstream commit.
$cmakeLists = Get-Content (Join-Path $BuildDir 'src\CMakeLists.txt') -Raw
if ($cmakeLists -notmatch 'project\(\S+\s+VERSION\s+([0-9.]+)') { throw 'no VERSION in CMakeLists.txt' }
$version = $Matches[1]
$commit = (& git -C (Join-Path $Root 'upstream') rev-parse --short=7 HEAD).Trim()
$name = "lio-sam-win-$version-$commit-x64"

$stage = Join-Path $BuildDir "package\$name"
if (Test-Path $stage) { Remove-Item -Recurse -Force $stage }
$bin = Join-Path $stage 'bin'
New-Item -ItemType Directory -Force $bin | Out-Null

Write-Host 'Programs'
Invoke-Native $Pixi run --manifest-path (Join-Path $Root 'pixi.toml') --frozen cmake --install (Join-Path $BuildDir 'lio-sam') --prefix $stage
foreach ($exe in 'lio-sam-offline.exe', 'lio-sam-viewer.exe') {
  if (-not (Test-Path (Join-Path $bin $exe))) { throw "$exe was not built" }
}

Write-Host 'Qt plugins'
$qtPlugins = Join-Path $EnvLib 'lib\qt6\plugins'
$plugins = @{
  'platforms'    = @('qwindows.dll')
  'styles'       = @('qmodernwindowsstyle.dll')
  'imageformats' = @('qico.dll', 'qsvg.dll', 'qjpeg.dll')
  'iconengines'  = @('qsvgicon.dll')
}
foreach ($folder in $plugins.Keys) {
  New-Item -ItemType Directory -Force (Join-Path $bin $folder) | Out-Null
  foreach ($dll in $plugins[$folder]) {
    $from = Join-Path $qtPlugins "$folder\$dll"
    if (Test-Path $from) { Copy-Item $from (Join-Path $bin $folder) } elseif ($folder -eq 'platforms') { throw "$from is missing" }
  }
}
# Qt looks for plugins beside the program; this stops it looking in the build machine's pixi folder.
Set-Content -Path (Join-Path $bin 'qt.conf') -Value "[Paths]`r`nPrefix = .`r`nPlugins = .`r`n" -Encoding ASCII

Write-Host 'DLLs'
# Every DLL a program or plugin imports, found in these folders in this order. Anything not found here
# is part of Windows (or the C++ runtime, copied below) and is left out.
$searchDirs = @((Join-Path $GtsamPrefix 'bin'), (Join-Path $EnvLib 'bin'), $EnvDir)
$crtNames = 'vcruntime140.dll', 'vcruntime140_1.dll', 'vcruntime140_threads.dll', 'msvcp140.dll', 'msvcp140_1.dll',
            'msvcp140_2.dll', 'msvcp140_atomic_wait.dll', 'msvcp140_codecvt_ids.dll', 'concrt140.dll', 'vcomp140.dll'
$copied = @{}
$queue = New-Object System.Collections.Generic.Queue[string]
Get-ChildItem $bin -Recurse -Include *.exe, *.dll | ForEach-Object { $queue.Enqueue($_.FullName) }
while ($queue.Count -gt 0) {
  $file = $queue.Dequeue()
  $imports = & dumpbin.exe /nologo /dependents $file | ForEach-Object { $_.Trim() } | Where-Object { $_ -match '^\S+\.dll$' }
  foreach ($dll in $imports) {
    $key = $dll.ToLowerInvariant()
    if ($copied.ContainsKey($key) -or $key.StartsWith('api-ms-win-') -or $key.StartsWith('ext-ms-') -or $crtNames -contains $key) { continue }
    $found = $searchDirs | ForEach-Object { Join-Path $_ $dll } | Where-Object { Test-Path $_ } | Select-Object -First 1
    $copied[$key] = $true
    if (-not $found) { continue }  # part of Windows
    Copy-Item $found $bin
    $queue.Enqueue((Join-Path $bin (Split-Path -Leaf $found)))
  }
}
Write-Host "  $(@(Get-ChildItem $bin -Filter *.dll).Count) DLLs"

Write-Host 'Microsoft C++ runtime'
# The newest runtime of the Visual Studio that built the programs, so no separate VC++ redistributable is needed.
if (-not $env:VCToolsRedistDir) { throw 'VCToolsRedistDir is not set: run from build.ps1' }
foreach ($folder in Get-ChildItem (Join-Path $env:VCToolsRedistDir 'x64') -Directory |
                    Where-Object { $_.Name -match '^Microsoft\.VC\d+\.(CRT|OpenMP)$' }) {
  Get-ChildItem $folder.FullName -Filter *.dll | Where-Object { $crtNames -contains $_.Name.ToLowerInvariant() } |
    Copy-Item -Destination $bin
}
if (-not (Test-Path (Join-Path $bin 'msvcp140.dll'))) { throw 'the C++ runtime was not found in VCToolsRedistDir' }

Write-Host 'PROJ data'
# PROJ looks in ..\share\proj beside its DLL.
$projData = Join-Path $EnvLib 'share\proj'
if (-not (Test-Path (Join-Path $projData 'proj.db'))) { throw "$projData\proj.db is missing" }
New-Item -ItemType Directory -Force (Join-Path $stage 'share') | Out-Null
Copy-Item -Recurse $projData (Join-Path $stage 'share\proj')

Write-Host 'Ouster recorder'
# A Python program of its own; its README says how to set it up.
$recorder = Join-Path $stage 'recorder'
New-Item -ItemType Directory -Force $recorder | Out-Null
foreach ($file in 'ouster_record.py', 'requirements.txt', 'README.md') {
  Copy-Item (Join-Path $BuildDir "src\plugins\recorder\$file") $recorder
}

Write-Host 'Documents and licences'
$docs = Join-Path $stage 'licenses'
New-Item -ItemType Directory -Force $docs | Out-Null
Copy-Item (Join-Path $Root 'LICENSE') (Join-Path $docs 'lio-sam-win-MIT.txt')
Copy-Item (Join-Path $Root 'NOTICE.md') $stage
Copy-Item (Join-Path $Root 'licenses\*') $docs
Copy-Item (Join-Path $Root 'deps\gtsam\patches\LICENSE-conda-forge-gtsam-feedstock.txt') $docs
Copy-Item (Join-Path $GtsamPrefix 'share\licenses\gtsam\LICENSE') (Join-Path $docs 'GTSAM-LICENSE.txt')
Copy-Item (Join-Path $GtsamPrefix 'share\licenses\gtsam\LICENSE.BSD') (Join-Path $docs 'GTSAM-LICENSE.BSD.txt')
# Compiled into the programs, so they are not among the DLLs that third-party-notices.ps1 lists.
$deps = Join-Path $BuildDir 'lio-sam\_deps'
Copy-Item (Join-Path $deps 'mcap-src\LICENSE') (Join-Path $docs 'MCAP-MIT.txt')
Copy-Item (Join-Path $deps 'lazperf-src\COPYING') (Join-Path $docs 'laz-perf-Apache-2.0.txt')
& (Join-Path $PSScriptRoot 'third-party-notices.ps1') -Bin $bin -EnvDir $EnvDir -Out (Join-Path $stage 'THIRD_PARTY_NOTICES.txt')
if (-not $?) { throw 'third-party notices failed' }
Copy-Item (Join-Path $PSScriptRoot 'README-package.txt') (Join-Path $stage 'README.txt')
# For shortcuts: the programs themselves carry no icon.
Copy-Item (Join-Path $PSScriptRoot 'icon\lio-sam-viewer.ico') $bin

# Shortcuts at the top of the folder, so people need not look inside bin\.
Set-Content -Path (Join-Path $stage 'LIO-SAM Viewer.cmd') -Encoding ASCII -Value "@start `"`" `"%~dp0bin\lio-sam-viewer.exe`" %*"
Set-Content -Path (Join-Path $stage 'lio-sam-offline.cmd') -Encoding ASCII -Value @(
  '@echo off'
  "`"%~dp0bin\lio-sam-offline.exe`" %*"
  ':: 0xC000001D, illegal instruction: the programs are compiled for AVX2.'
  'if %errorlevel% equ -1073741795 ('
  '  >&2 echo lio-sam-offline needs a processor with AVX2 ^(Intel since 2013, AMD since 2015^). This one does not have it.'
  '  exit /b -1073741795'
  ')'
  'exit /b %errorlevel%'
)

Write-Host 'Smoke test (only Windows on PATH)'
& (Join-Path $PSScriptRoot 'smoke-test.ps1') -Package $stage
if (-not $?) { throw 'smoke test failed' }

Write-Host 'Zip'
$dist = Join-Path $Root 'dist'
New-Item -ItemType Directory -Force $dist | Out-Null
$zip = Join-Path $dist "$name.zip"
if (Test-Path $zip) { Remove-Item -Force $zip }
Invoke-Native (Join-Path $env:SystemRoot 'System32\tar.exe') -a -c -f $zip -C (Split-Path -Parent $stage) $name
$size = [math]::Round((Get-Item $zip).Length / 1MB)
Write-Host "Package: $zip ($size MB)" -ForegroundColor Green
