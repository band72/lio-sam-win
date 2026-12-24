@echo off
rem For working by hand: runs a command with Visual Studio's x64 C++ compiler and the pixi environment, e.g.
rem   scripts\dev-shell.cmd cmake --build build\lio-sam
rem build.ps1 does not need it.
setlocal
for /f "usebackq delims=" %%i in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VSDIR=%%i"
if not defined VSDIR (
  echo Visual Studio with the "Desktop development with C++" workload was not found. 1>&2
  exit /b 1
)
call "%VSDIR%\VC\Auxiliary\Build\vcvars64.bat" >nul || exit /b 1
rem As build.ps1 does: conda-forge libraries named without a folder, and the GTSAM it built.
set "LIB=%~dp0..\.pixi\envs\default\Library\lib;%LIB%"
set "PATH=%~dp0..\build\gtsam\install\bin;%PATH%"
pixi run --manifest-path "%~dp0..\pixi.toml" %*
