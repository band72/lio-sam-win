<#
.SYNOPSIS
  Builds lio-sam-offline for Windows without ROS: the libraries, the programs, the tests, and a portable zip.

.DESCRIPTION
  Needs Visual Studio 2022 or later with "Desktop development with C++", pixi, git and an internet
  connection the first time. Everything is put under -BuildDir; nothing is installed system-wide.

    .\build.ps1             build and run the tests
    .\build.ps1 -Package    also make dist\lio-sam-win-<version>-x64.zip
    .\build.ps1 -SkipTests  build only

.NOTES
  Steps: libraries (pixi, conda-forge) -> GTSAM from source -> upstream\ (plus patches\, if any) -> build -> test -> package.
#>
[CmdletBinding()]
param(
  [switch]$Package,
  [switch]$SkipTests,
  [string]$BuildDir = '',  # default: build\ beside this script (PowerShell 5.1 has no $PSScriptRoot here)
  [int]$Jobs = [Environment]::ProcessorCount
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 3.0
$Root = $PSScriptRoot
# Windows' own tar: one from Git or MSYS on PATH reads "C:" as a remote host.
$Tar = Join-Path $env:SystemRoot 'System32\tar.exe'
if (-not $BuildDir) { $BuildDir = Join-Path $Root 'build' }

# GTSAM 4.2.2 is built here rather than taken from conda-forge: conda-forge's PCL is compiled for AVX2 and
# its GTSAM is not, and Eigen objects pass between the two. See deps\gtsam\README.md.
$GtsamVersion = '4.2.2'
$GtsamSha256 = 'd4420b7ee16fc51cd9afc1f5171d6a315383fc5b58a6375466e7585d90d36d80'
$GtsamPatches = @('nobuild-examples-timing', 'unvendor-findtbb', 'fix-boost', '1553_1584', 'fix-gtsam-export-4.2.0',
                  'fix-missing-includes', 'fix-eigen5', 'msvc-14.50-unit3')
$Arch = '/arch:AVX2'  # must match conda-forge's PCL (PCLConfig.cmake: PCL_COMPILE_OPTIONS)
# Raise when the GTSAM step changes in a way its inputs do not show, to rebuild it everywhere (CI caches included).
$GtsamRecipe = 2  # 2: licences installed with it

function Write-Step([string]$text) { Write-Host "`n==> $text" -ForegroundColor Cyan }

function Invoke-Native {
  # Runs a program and stops if it fails. Plain $args, not parameters: those would take "-o" and the like
  # as PowerShell's own common parameters.
  $exe = $args[0]
  $rest = @($args | Select-Object -Skip 1)
  # Only the exit code tells failure. With 'Stop', Windows PowerShell 5.1 would stop at the first line a program
  # writes to stderr whenever the output is redirected (.\build.ps1 *> build.log).
  $ErrorActionPreference = 'Continue'
  & $exe @rest
  if ($LASTEXITCODE -ne 0) { throw "$exe $($rest -join ' ') failed with exit code $LASTEXITCODE" }
}

function Get-Sha256([string]$path) { (Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash.ToLowerInvariant() }

function Get-Stamp([string[]]$parts) {
  # A short hash of everything a build step depends on, to redo the step only when one of them changes.
  $bytes = [Text.Encoding]::UTF8.GetBytes(($parts -join "`n"))
  $sha = [Security.Cryptography.SHA256]::Create()
  ([BitConverter]::ToString($sha.ComputeHash($bytes)) -replace '-', '').Substring(0, 16)
}

function Find-Pixi {
  $cmd = Get-Command pixi -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  $local = Join-Path $env:USERPROFILE '.pixi\bin\pixi.exe'
  if (Test-Path $local) { return $local }
  throw 'pixi was not found. Install it from https://pixi.sh, then open a new terminal.'
}

function Enter-VisualStudio {
  # Puts the x64 MSVC compiler on PATH, as the "x64 Native Tools" prompt does.
  if (Get-Command cl.exe -ErrorAction SilentlyContinue) { return }
  $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
  if (-not (Test-Path $vswhere)) { throw 'Visual Studio was not found. Install Visual Studio 2022 or later with "Desktop development with C++".' }
  $vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
  if (-not $vs) { throw 'Visual Studio has no C++ compiler. Add the "Desktop development with C++" workload in the Visual Studio Installer.' }
  $vcvars = Join-Path $vs 'VC\Auxiliary\Build\vcvars64.bat'
  $env:PATH = "$(Split-Path -Parent $vswhere);$env:PATH"  # vcvars64.bat calls vswhere too
  $lines = & cmd.exe /d /c "`"$vcvars`" >nul && set"
  if ($LASTEXITCODE -ne 0) { throw "$vcvars failed" }
  foreach ($line in $lines) {
    $i = $line.IndexOf('=')
    if ($i -gt 0) { Set-Item -Path "env:$($line.Substring(0, $i))" -Value $line.Substring($i + 1) }
  }
  Write-Host "Compiler: $vs"
}

function Invoke-InEnv {
  # Runs a program inside the pixi environment (its PATH, CMAKE_PREFIX_PATH and so on).
  Invoke-Native $script:Pixi run --manifest-path (Join-Path $Root 'pixi.toml') --frozen @args
}

function Expand-Clean([string]$archive, [string]$into) {
  if (Test-Path $into) { Remove-Item -Recurse -Force $into }
  New-Item -ItemType Directory -Force $into | Out-Null
  Invoke-Native $Tar -xzf $archive -C $into --strip-components=1
}

function Apply-Patches([string]$dir, [string[]]$patches) {
  # The folder gets its own git repository: `git apply` ignores paths outside the repository it runs in.
  # core.autocrlf=false everywhere: with it on, files are written with CRLF and later patches no longer match.
  Invoke-Native git -C $dir init -q
  foreach ($p in $patches) {
    Write-Host "  patch $(Split-Path -Leaf $p)"
    Invoke-Native git -C $dir -c core.autocrlf=false apply --whitespace=nowarn $p
  }
}

# ---------------------------------------------------------------------------------------------------------
$Pixi = Find-Pixi
Enter-VisualStudio
New-Item -ItemType Directory -Force $BuildDir | Out-Null
$BuildDir = (Resolve-Path $BuildDir).Path
$Downloads = Join-Path $BuildDir 'downloads'
New-Item -ItemType Directory -Force $Downloads | Out-Null

Write-Step 'Libraries from conda-forge (pixi)'
Invoke-Native $Pixi install --manifest-path (Join-Path $Root 'pixi.toml') --frozen
$EnvDir = Join-Path $Root '.pixi\envs\default'
$EnvLib = Join-Path $EnvDir 'Library'
$cmakePath = { param($p) $p -replace '\\', '/' }
# conda-forge's CMake files name some libraries without a folder (tbb.lib); conda's own builds find them through LIB.
$env:LIB = "$(Join-Path $EnvLib 'lib');$env:LIB"

# --- GTSAM -----------------------------------------------------------------------------------------------
$GtsamDir = Join-Path $BuildDir 'gtsam'
$GtsamPrefix = Join-Path $GtsamDir 'install'
$patchFiles = $GtsamPatches | ForEach-Object { Join-Path $Root "deps\gtsam\patches\$_.patch" }
$gtsamStamp = Get-Stamp (@($GtsamVersion, $GtsamSha256, $Arch, $GtsamRecipe, (Get-Sha256 (Join-Path $Root 'pixi.lock'))) +
                         ($patchFiles | ForEach-Object { Get-Sha256 $_ }))
$gtsamStampFile = Join-Path $GtsamPrefix 'lio-sam-win.stamp'
if ((Test-Path $gtsamStampFile) -and ((Get-Content $gtsamStampFile) -eq $gtsamStamp)) {
  Write-Step "GTSAM $GtsamVersion (already built)"
} else {
  Write-Step "GTSAM $GtsamVersion from source (about 15 minutes)"
  $tarball = Join-Path $Downloads "gtsam-$GtsamVersion.tar.gz"
  if (-not (Test-Path $tarball) -or (Get-Sha256 $tarball) -ne $GtsamSha256) {
    Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/borglab/gtsam/archive/refs/tags/$GtsamVersion.tar.gz" -OutFile $tarball
  }
  if ((Get-Sha256 $tarball) -ne $GtsamSha256) { throw "$tarball does not have the expected SHA-256 $GtsamSha256" }
  $src = Join-Path $GtsamDir 'src'
  Expand-Clean $tarball $src
  Apply-Patches $src $patchFiles
  foreach ($d in 'build', 'install') { if (Test-Path (Join-Path $GtsamDir $d)) { Remove-Item -Recurse -Force (Join-Path $GtsamDir $d) } }
  Invoke-InEnv cmake -S $src -B (Join-Path $GtsamDir 'build') -G Ninja -Wno-dev `
    '-DCMAKE_POLICY_VERSION_MINIMUM=3.5' '-DCMAKE_BUILD_TYPE=Release' "-DCMAKE_INSTALL_PREFIX=$(& $cmakePath $GtsamPrefix)" `
    "-DCMAKE_CXX_FLAGS=$Arch" '-DGTSAM_BUILD_UNSTABLE=OFF' '-DGTSAM_BUILD_STATIC_LIBRARY=OFF' `
    '-DGTSAM_BUILD_WITH_MARCH_NATIVE=OFF' '-DGTSAM_USE_SYSTEM_EIGEN=ON' '-DGTSAM_USE_SYSTEM_METIS=ON' '-DGTSAM_WITH_TBB=ON' `
    '-DGTSAM_INSTALL_CPPUNITLITE=OFF' '-DGTSAM_BUILD_PYTHON=OFF' '-DGTSAM_BUILD_WITH_WERROR=OFF' `
    '-DGTSAM_BUILD_EXAMPLES_ALWAYS=OFF' '-DGTSAM_BUILD_TIMING_ALWAYS=OFF' '-DBoost_USE_STATIC_LIBS=OFF' `
    '-DGTSAM_CMAKE_CONFIGURATION_TYPES=Release'
  Invoke-InEnv cmake --build (Join-Path $GtsamDir 'build') --target install -j $Jobs
  # With the install, not the source: CI caches only the install, and the package needs the licences.
  $licences = Join-Path $GtsamPrefix 'share\licenses\gtsam'
  New-Item -ItemType Directory -Force $licences | Out-Null
  Copy-Item (Join-Path $src 'LICENSE'), (Join-Path $src 'LICENSE.BSD') $licences
  Set-Content -Path $gtsamStampFile -Value $gtsamStamp
}

# --- lio-sam-offline sources ------------------------------------------------------------------------------
# lio-sam-offline builds on Windows as it is. patches\ is for a fix needed before upstream has it; usually empty.
Write-Step 'lio-sam-offline sources (upstream\)'
if (-not (Test-Path (Join-Path $Root 'upstream\CMakeLists.txt'))) {
  Invoke-Native git -C $Root submodule update --init upstream
}
$commit = (& git -C (Join-Path $Root 'upstream') rev-parse HEAD).Trim()
$patchDir = Join-Path $Root 'patches'
$patches = @(if (Test-Path $patchDir) { Get-ChildItem $patchDir -Filter '*.patch' | Sort-Object Name | ForEach-Object FullName })
$srcStamp = Get-Stamp (@($commit) + ($patches | ForEach-Object { Get-Sha256 $_ }))
$Src = Join-Path $BuildDir 'src'
$srcStampFile = Join-Path $BuildDir 'src.stamp'
if (-not ((Test-Path $srcStampFile) -and ((Get-Content $srcStampFile) -eq $srcStamp))) {
  if (Test-Path $Src) { Remove-Item -Recurse -Force $Src }
  New-Item -ItemType Directory -Force $Src | Out-Null
  # Export the pinned commit, so local edits in upstream\ never leak into a release.
  $upstreamTar = Join-Path $Downloads 'upstream.tar'  # not $tar: PowerShell names ignore case, and $Tar is tar.exe
  Invoke-Native git -C (Join-Path $Root 'upstream') -c core.autocrlf=false archive --format=tar -o $upstreamTar $commit
  Invoke-Native $Tar -xf $upstreamTar -C $Src
  if ($patches.Count) { Apply-Patches $Src $patches }
  Set-Content -Path $srcStampFile -Value $srcStamp
}
Write-Host "upstream $($commit.Substring(0, 7))$(if ($patches.Count) { " with $($patches.Count) patches" })"

# --- Build ------------------------------------------------------------------------------------------------
Write-Step 'Build'
# GTSAM's DLL through PATH, for the tests. The package puts every DLL beside the programs instead.
$env:PATH = "$(Join-Path $GtsamPrefix 'bin');$env:PATH"
$Out = Join-Path $BuildDir 'lio-sam'
$prefixPath = "$(& $cmakePath $GtsamPrefix);$(& $cmakePath $EnvLib)"
Invoke-InEnv cmake -S $Src -B $Out -G Ninja -Wno-dev '-DCMAKE_BUILD_TYPE=Release' "-DCMAKE_PREFIX_PATH=$prefixPath" `
  "-DLIO_SAM_REVISION=$($commit.Substring(0, 7))" '-DCMAKE_GTEST_DISCOVER_TESTS_DISCOVERY_MODE=PRE_TEST' `
  "-DCMAKE_INSTALL_PREFIX=$(& $cmakePath (Join-Path $BuildDir 'stage'))" "-DBUILD_TESTING=$(if ($SkipTests) { 'OFF' } else { 'ON' })"
Invoke-InEnv cmake --build $Out -j $Jobs


if (-not $SkipTests) {
  Write-Step 'Tests'
  # CMake gives the test program 5 seconds to list its tests. Its first start can take longer on a slow or busy
  # computer, so it is started once before, without a limit, and listed after the build rather than during it.
  Invoke-InEnv (Join-Path $Out 'lio_sam_tests.exe') --gtest_list_tests | Out-Null
  Invoke-InEnv ctest --test-dir $Out --output-on-failure -j $Jobs --timeout 900
}

if ($Package) {
  Write-Step 'Package'
  & (Join-Path $Root 'installer\package.ps1') -BuildDir $BuildDir -EnvDir $EnvDir -GtsamPrefix $GtsamPrefix -Pixi $Pixi
  if (-not $?) { throw 'packaging failed' }
}
Write-Host "`nDone." -ForegroundColor Green
