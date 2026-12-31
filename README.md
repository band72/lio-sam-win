# lio-sam-win

![A map in LIO-SAM Viewer, seen from above and coloured by height: buildings, rows of trees, open ground, and the recorded path through them](docs/images/viewer-map.png)

**The Windows version: turns a recorded lidar and IMU survey into a 3D map, without ROS, ROS 2 or WSL.**

| Version | Runs on | Needs ROS? |
|---|---|---|
| **lio-sam-win** (this one) | **Windows** 10 and 11 | No |
| **[lio-sam-offline](https://github.com/band72/lio-sam-offline)** | **Linux** (Ubuntu 24.04) | No |
| **[lio-sam-wsl](https://github.com/band72/lio-sam-wsl)**: LIO-SAM Studio, a different program | **Windows 11 through WSL2** | ROS 2 Jazzy, which comes with it |

It has the same two programs as the Linux version: **LIO-SAM Viewer**, the desktop program that builds, corrects and
exports maps, and a command line, which is called `lio-sam-offline` on Windows too. They read ROS 1 and ROS 2 recordings
(`.bag`, `.db3`, `.mcap`) directly, so no ROS installation is needed to process them. Paths can be compared with
and corrected to a better trajectory, and exchanged as SBET, CSV, TUM and other formats. The viewer also measures
distances and areas, snaps to walls and corners, edits the path by hand, and records an Ouster lidar.
After corrections, a map can be rebuilt from its recording with all its points. Every map keeps an audit trail: who changed
what, when and why.

The viewer also opens LAS and LAZ files from other programs, to look at and measure in 3D. Submitted maps, and any maker's
LAS or LAZ, can be checked against surveyed points, a whole folder at a time (**Tools > Certifying map**). Finished files
can be listed in a signature file to print, sign and seal; it shows later whether one was changed. A check can be limited to
an outlined part of the site, and **Localize** puts the finished map into other coordinates, such as a site's own grid.
Edges and lines from a PLY file can be drawn over a map and measured to.

It maps recordings from Velodyne, Ouster and Livox lidars. **RIEGL is proprietary and will not be supported**: reading its
`.rxp` and `.rdbx` files needs RIEGL's own libraries, which are not included.

> **Status: early.** Passes the Linux version's tests on Windows 11, and maps one real recording (Velodyne VLP-16, 408 s) as
> accurately as on Linux: median GPS error 0.274 m ([details](tests/campus/README.md)). Not yet tried on a clean PC.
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

How to use the programs: in the viewer, **Help > Step-by-step guide** (F1) goes through a whole job, from the recording to
the report, and works without the internet. The same [guide](https://github.com/band72/lio-sam-offline/tree/main/docs/guide)
is on the web, kept with the Linux version; its [Install page](https://github.com/band72/lio-sam-offline/blob/main/docs/guide/install.md#windows-10-and-11)
has a part for Windows. Run `lio-sam-offline.cmd` (or `bin\lio-sam-offline.exe`) where the guide says `lio-sam-offline`.

**To record an Ouster lidar** without ROS: in the viewer, **File > Record from Ouster** finds the lidar on the network,
records it and opens the recording. The first time, Windows Firewall asks whether the viewer may use the network; without
that, no lidar data arrives. New, and tried only on made-up data so far.

The same as a script, for a computer without a screen, is in the zip's `recorder` folder. It needs Python, and its
[README](https://github.com/band72/lio-sam-offline/blob/main/plugins/recorder/README.md) says how. Copy the folder somewhere
of your own first: updating or uninstalling LIO-SAM deletes the program folder.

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
| `upstream/` | the source code, shared with the Linux version: git submodule of [lio-sam-offline](https://github.com/band72/lio-sam-offline), pinned to a commit. Not changed here |
| `patches/` | changes only Windows needs, applied to a copy of `upstream/` at build time. Now one, for a test; see [patches/](patches/README.md) |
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
