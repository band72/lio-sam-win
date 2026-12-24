<#
.SYNOPSIS
  Checks that the package folder runs on its own: the programs are started with only Windows' folders on PATH,
  so a DLL or data file missing from the package makes this fail. Called by package.ps1.
#>
param([Parameter(Mandatory)][string]$Package)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 3.0

$bin = Join-Path $Package 'bin'
$cli = Join-Path $bin 'lio-sam-offline.exe'
$viewer = Join-Path $bin 'lio-sam-viewer.exe'

function Invoke-Clean {
  # Runs the command line program with nothing from the build machine on PATH.
  param([string[]]$Arguments)
  $info = New-Object System.Diagnostics.ProcessStartInfo
  $info.FileName = $cli
  $info.Arguments = ($Arguments | ForEach-Object { if ($_ -match '\s') { "`"$_`"" } else { $_ } }) -join ' '
  $info.UseShellExecute = $false
  $info.RedirectStandardOutput = $true
  $info.RedirectStandardError = $true
  $info.EnvironmentVariables['PATH'] = "$env:SystemRoot\System32;$env:SystemRoot"
  foreach ($name in 'PROJ_DATA', 'PROJ_LIB', 'QT_PLUGIN_PATH', 'CONDA_PREFIX', 'PIXI_PROJECT_ROOT') { $info.EnvironmentVariables.Remove($name) }
  $p = [Diagnostics.Process]::Start($info)
  $out = $p.StandardOutput.ReadToEndAsync()
  $err = $p.StandardError.ReadToEnd()
  $p.WaitForExit()
  [pscustomobject]@{ Code = $p.ExitCode; Out = $out.Result; Err = $err }
}

function Assert-Run([string]$what, [string[]]$arguments, [string]$expect) {
  $r = Invoke-Clean $arguments
  if ($r.Code -ne 0 -or ($expect -and ($r.Out + $r.Err) -notmatch $expect)) {
    throw "smoke test '$what' failed (exit code $($r.Code)):`n$($r.Out)`n$($r.Err)"
  }
  Write-Host "  ok: $what"
}

Assert-Run 'loads every DLL and lists the sensors' @('sensors') 'vlp16'
Assert-Run 'finds the coordinate systems (PROJ data)' @('systems', 'WGS 84 / UTM zone 33N') '32633'
$out = Join-Path ([IO.Path]::GetTempPath()) "lio-sam-smoke-$PID.yaml"
try {
  Assert-Run 'writes a settings file' @('settings', 'velodyne/vlp16', '--out', $out) ''
  if (-not (Test-Path $out)) { throw "smoke test: $out was not written" }
} finally { Remove-Item -Force $out -ErrorAction SilentlyContinue }

# The viewer: it must start and keep running (a missing DLL or Qt plugin stops it at once).
$info = New-Object System.Diagnostics.ProcessStartInfo
$info.FileName = $viewer
$info.UseShellExecute = $false
$info.EnvironmentVariables['PATH'] = "$env:SystemRoot\System32;$env:SystemRoot"
foreach ($name in 'QT_PLUGIN_PATH', 'CONDA_PREFIX', 'PIXI_PROJECT_ROOT') { $info.EnvironmentVariables.Remove($name) }
$p = [Diagnostics.Process]::Start($info)
try {
  if ($p.WaitForExit(8000)) { throw "smoke test: the viewer stopped at once (exit code $($p.ExitCode))" }
  Write-Host '  ok: the viewer starts'
} finally {
  if (-not $p.HasExited) { $p.Kill(); $p.WaitForExit() }
}
