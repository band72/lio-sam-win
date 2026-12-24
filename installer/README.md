# installer/

Makes the portable package, `dist\lio-sam-win-<version>-<commit>-x64.zip`. Run through `..\build.ps1 -Package`.

| File | |
|---|---|
| `package.ps1` | installs the programs into a folder and adds every DLL they load (found by walking their imports through the pixi environment and the GTSAM build), Qt's Windows plugins, PROJ's data and the Microsoft C++ runtime, so the folder runs on a computer with nothing installed |
| `third-party-notices.ps1` | writes `THIRD_PARTY_NOTICES.txt`: each bundled DLL, the conda-forge package it came from, its version and licence, and the licence texts |
| `README-package.txt` | the `README.txt` at the top of the package |

The package layout:

```
lio-sam-win-<version>-x64\
  LIO-SAM Viewer.cmd        starts bin\lio-sam-viewer.exe
  lio-sam-offline.cmd       runs bin\lio-sam-offline.exe
  bin\                      the programs, their DLLs, Qt plugins, qt.conf
  share\proj\               coordinate systems, found by PROJ beside its DLL
  licenses\  NOTICE.md  THIRD_PARTY_NOTICES.txt  README.txt
```

An installer (Start menu entries, uninstall) and code signing are still to do; see [../TODO.md](../TODO.md).
