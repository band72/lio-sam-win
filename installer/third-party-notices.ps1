<#
.SYNOPSIS
  Writes THIRD_PARTY_NOTICES.txt: for every DLL in the package, the conda-forge package it came from, its
  version and licence, followed by the licence texts that package ships.
#>
param(
  [Parameter(Mandatory)][string]$Bin,
  [Parameter(Mandatory)][string]$EnvDir,
  [Parameter(Mandatory)][string]$Out
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 3.0

# Which package installed which file.
$owner = @{}
$packages = @{}
foreach ($meta in Get-ChildItem (Join-Path $EnvDir 'conda-meta') -Filter *.json) {
  $p = Get-Content $meta.FullName -Raw | ConvertFrom-Json
  $packages[$p.name] = $p
  foreach ($f in $p.files) { $owner[(Split-Path -Leaf $f).ToLowerInvariant()] = $p.name }
}

# The C++ runtime is copied from Visual Studio's redistributable folder, not from conda-forge's vc14_runtime.
$crt = 'vcruntime140.dll', 'vcruntime140_1.dll', 'vcruntime140_threads.dll', 'msvcp140.dll', 'msvcp140_1.dll',
       'msvcp140_2.dll', 'msvcp140_atomic_wait.dll', 'msvcp140_codecvt_ids.dll', 'concrt140.dll', 'vcomp140.dll'
$used = [ordered]@{}
$unknown = @()
$runtime = @()
foreach ($dll in Get-ChildItem $Bin -Recurse -Filter *.dll | Sort-Object Name) {
  $key = $dll.Name.ToLowerInvariant()
  if ($crt -contains $key) {
    $runtime += $dll.Name
  } elseif ($owner.ContainsKey($key)) {
    $name = $owner[$key]
    if (-not $used.Contains($name)) { $used[$name] = New-Object System.Collections.Generic.List[string] }
    $used[$name].Add($dll.Name)
  } else {
    $unknown += $dll.Name
  }
}

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('Third-party software in this package')
[void]$sb.AppendLine('====================================')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('The libraries below come from conda-forge (https://conda-forge.org), unchanged, except GTSAM, which is')
[void]$sb.AppendLine('built from its source with the patches in deps\gtsam\patches of lio-sam-win. Files not listed here')
[void]$sb.AppendLine('(lio-sam-offline.exe, lio-sam-viewer.exe, gtsam.dll and the Microsoft C++ runtime) are described in')
[void]$sb.AppendLine('NOTICE.md and the licenses folder, and so are MCAP and laz-perf, which are compiled into the two programs.')
[void]$sb.AppendLine('')
foreach ($name in $used.Keys) {
  $p = $packages[$name]
  [void]$sb.AppendLine(('{0} {1}   licence: {2}' -f $p.name, $p.version, $p.license))
  [void]$sb.AppendLine("  files: $($used[$name] -join ', ')")
}
if ($runtime) {
  [void]$sb.AppendLine('')
  [void]$sb.AppendLine("Microsoft Visual C++ runtime, from Visual Studio's redistributable files (redistributable under the")
  [void]$sb.AppendLine("Visual Studio licence terms): $($runtime -join ', ')")
}
if ($unknown) {
  [void]$sb.AppendLine('')
  [void]$sb.AppendLine("Not from conda-forge: $($unknown -join ', ')")
}
[void]$sb.AppendLine('')
[void]$sb.AppendLine('Licence texts')
[void]$sb.AppendLine('=============')
foreach ($name in $used.Keys) {
  $p = $packages[$name]
  $dir = $null
  if ($p.PSObject.Properties.Name -contains 'extracted_package_dir') { $dir = Join-Path $p.extracted_package_dir 'info\licenses' }
  [void]$sb.AppendLine('')
  [void]$sb.AppendLine("----- $($p.name) $($p.version) ($($p.license)) -----")
  if ($dir -and (Test-Path $dir)) {
    foreach ($f in Get-ChildItem $dir -Recurse -File | Sort-Object FullName) {
      [void]$sb.AppendLine("[$($f.FullName.Substring($dir.Length + 1))]")
      [void]$sb.AppendLine((Get-Content $f.FullName -Raw -ErrorAction SilentlyContinue))
    }
  } else {
    [void]$sb.AppendLine("See $($p.url)")
  }
}
[IO.File]::WriteAllText($Out, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))
Write-Host "  notices for $($used.Count) packages"
