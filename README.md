# lio-sam-win

**[lio-sam-offline](https://github.com/band72/lio-sam-offline) for Windows: turns a recorded lidar and IMU survey into
a 3D map, without ROS, ROS 2 or WSL.**

The same programs as on Linux, built with Visual Studio: **LIO-SAM Viewer**, the desktop program that builds,
corrects and exports maps, and **`lio-sam-offline`**, the command line. They read ROS 1 and ROS 2 recordings
(`.bag`, `.db3`, `.mcap`) directly, so no ROS installation is needed to process them.

> **Status: early.** Passes upstream's tests on Windows 11, and maps one real recording (Velodyne VLP-16, 408 s) as
> accurately as on Linux: median GPS error 0.307 m ([details](tests/campus/README.md)). Not yet tried on a clean PC.
> See [TODO.md](TODO.md).

## Use it

Download `lio-sam-win-<version>-x64.zip` from the releases, unzip it anywhere and double-click
**LIO-SAM Viewer.cmd**. Nothing has to be installed: every library is in the folder.

Or install it for yourself, without administrator rights: LIO-SAM Viewer in the Start menu and on the desktop,
`lio-sam-offline` on your PATH, and an entry in Settings > Apps to uninstall it:

```powershell
.\installer\install-local.ps1                 # the newest zip in dist\, or -Zip path\to\the.zip
.\installer\install-local.ps1 -Uninstall      # your maps are not touched
```

Needs Windows 10 or 11 (64-bit) and a processor with AVX2 (Intel since 2013, AMD since 2015).

How to use the programs: [lio-sam-offline's guide](https://github.com/band72/lio-sam-offline/tree/main/docs/guide).
On Windows, run `lio-sam-offline.cmd` (or `bin\lio-sam-offline.exe`) where the guide says `lio-sam-offline`.

## Build it

You need:

- **Visual Studio 2022 or later** with the *Desktop development with C++* workload (the free Community or
  Build Tools edition is enough)
- **[pixi](https://pixi.sh)**, which fetches the libraries from conda-forge
- **git**

```powershell
git clone --recurse-submodules https://github.com/band72/lio-sam-win.git
cd lio-sam-win
.\build.ps1 -Package
```

The first build takes about 30 minutes and needs the internet: it installs about 3 GB of libraries into
`.pixi\` and builds GTSAM. Later builds take a few minutes. The result is in `dist\`; the programs are also in
`build\lio-sam\` and `build\lio-sam\plugins\viewer\`. Nothing is installed outside the folder.

| Option | |
|---|---|
| `-Package` | also make the zip in `dist\` |
| `-SkipTests` | do not build or run the tests |
| `-Jobs N` | compile with N processes (default: all cores) |
| `-BuildDir PATH` | build somewhere else (default: `build\`) |

## How it works

| Path | Purpose |
|---|---|
| `upstream/` | git submodule: [lio-sam-offline](https://github.com/band72/lio-sam-offline), pinned to a commit. Not changed here |
| `patches/` | changes only Windows needs, applied to a copy of `upstream/` at build time. None now: lio-sam-offline has them all; see [patches/](patches/README.md) |
| `pixi.toml`, `pixi.lock` | the libraries, from conda-forge: PCL, OpenCV, Eigen, Boost, TBB, PROJ, Qt 6, VTK and others |
| `deps/gtsam/` | GTSAM 4.2.2, built from source to match conda-forge's PCL; see [why](deps/gtsam/README.md) |
| `build.ps1` | builds everything: libraries, GTSAM, the programs, the tests |
| `installer/` | makes the portable zip: the programs with every DLL, Qt's plugins, PROJ's data and the C++ runtime |
| `.github/workflows/` | the same build on GitHub's Windows machines |

## License and attribution

Based on **LIO-SAM** by Tixiao Shan et al. (IROS 2020), which is licensed under **BSD 3-Clause**
(© 2020 Tixiao Shan, © 2021 Christoph Gruber), and on LeGO-LOAM (BSD 3-Clause, © 2018 Robust Field Autonomy
Lab). Code derived from either stays under BSD 3-Clause; see [licenses/](licenses/). New code written for this
project is MIT (see [LICENSE](LICENSE)). Full details, the paper citations and BibTeX are in
[NOTICE.md](NOTICE.md). The zip also lists every bundled library and its licence in `THIRD_PARTY_NOTICES.txt`.

If you use this project, please cite: T. Shan et al., "LIO-SAM: Tightly-coupled Lidar Inertial Odometry via
Smoothing and Mapping," IROS 2020, pp. 5135–5142,
[doi:10.1109/IROS45743.2020.9341176](https://doi.org/10.1109/IROS45743.2020.9341176).
