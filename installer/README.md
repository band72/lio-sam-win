# installer/

Makes the portable package, `dist\lio-sam-win-<version>-<commit>-x64.zip`. Run through `..\build.ps1 -Package`.

| File | |
|---|---|
| `package.ps1` | installs the programs into a folder and adds every DLL they load (found by walking their imports through the pixi environment and the GTSAM build), Qt's Windows plugins, PROJ's data and the Microsoft C++ runtime, so the folder runs on a computer with nothing installed |
| `third-party-notices.ps1` | writes `THIRD_PARTY_NOTICES.txt`: each bundled DLL, the conda-forge package it came from, its version and licence, and the licence texts |
| `README-package.txt` | the `README.txt` at the top of the package |
| `smoke-test.ps1` | runs the packaged programs with only Windows on PATH; `package.ps1` calls it before zipping |
| `install-local.ps1` | installs a zip for the current user, without administrator rights: `%LOCALAPPDATA%\Programs\LIO-SAM`, Start menu and desktop shortcuts, `lio-sam-offline` on PATH (only that command, not the DLLs), Settings > Apps entry. `-Uninstall` removes it |

The package layout:

```
lio-sam-win-<version>-x64\
  LIO-SAM Viewer.cmd        starts bin\lio-sam-viewer.exe
  lio-sam-offline.cmd       runs bin\lio-sam-offline.exe
  bin\                      the programs, their DLLs, Qt plugins, qt.conf
  recorder\                 records an Ouster lidar; needs Python (from upstream/plugins/recorder)
  share\proj\               coordinate systems, found by PROJ beside its DLL
  licenses\  NOTICE.md  THIRD_PARTY_NOTICES.txt  README.txt
```

A downloadable installer (WiX or MSIX) and code signing are still to do; see [../TODO.md](../TODO.md).
