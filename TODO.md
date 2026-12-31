# TODO: lio-sam-win

The Windows version of [lio-sam-offline](https://github.com/band72/lio-sam-offline), which is for Linux. Neither needs ROS. Replaces the earlier plan
to port LIO-SAM-V2 with ROS 2 Jazzy for Windows (reviewed 2026-11): lio-sam-offline reads recordings itself, so
ROS, DDS, colcon, RViz2 and the ROS 2 Windows packages are no longer needed.

## Target platforms and versions (reviewed 2026-12)

| Component | Target | Notes |
|---|---|---|
| Windows | **Windows 11 24H2 and later, Windows 10 22H2** (while ESU lasts, to 2027-10-12), x64 | No longer tied to ROS 2's "Windows 10 only" |
| Processor | x64 with **AVX2** | conda-forge's PCL is built for AVX2; see [deps/gtsam](deps/gtsam/README.md) |
| Compiler | **MSVC 14.4x or later** (Visual Studio 2022 or 2026) | No ROS ABI to match. Built and tested with VS 2026 (MSVC 14.50), locally and on CI |
| Libraries | **pixi + conda-forge**, locked in `pixi.lock`; GTSAM 4.2.2 from source | |
| Qt | **6** (conda-forge's VTK uses Qt 6) | Upstream on Ubuntu uses Qt 5; the viewer builds with either |

## Done
- [x] `upstream/` points at lio-sam-offline, pinned to a commit; its Windows changes are upstream, except
      a fix for one test in `patches/`
- [x] Libraries from conda-forge through pixi; GTSAM 4.2.2 from source with AVX2 to match PCL
- [x] `build.ps1`: libraries, GTSAM, build, tests, package, in one command
- [x] All upstream tests pass on Windows 11 (MSVC 14.50), the viewer's included, except one that Windows cannot run (a locked
      folder)
- [x] Presets for tuning the mapping, from lio-sam-offline (Settings > Preset)
- [x] Trajectory tools, from lio-sam-offline: import, compare, correct and export the path;
      errors at surveyed points in the survey report
- [x] H and V boxes for each surveyed point, from lio-sam-offline: correct it horizontally, vertically or both
- [x] Move the whole map onto known control as the last step, from lio-sam-offline: shift and turn, no bending
- [x] Menu bar and a Help window with a step-by-step guide, from lio-sam-offline; its Install page covers Windows
- [x] Record an Ouster without ROS, from lio-sam-offline: with Python from the zip's `recorder` folder (tried on an
      OS1-64 standing still), and in the viewer
- [x] Trajectory editor, measuring, snapping, path shift and height grips, saving and closing maps, and the methodology
      paper, from lio-sam-offline
- [x] Scans straightened for the sensor's own travel, from lio-sam-offline: the campus map is closer to GPS
- [x] Rebuild a map from its recording along the corrected path, and an audit trail of every change, from lio-sam-offline.
      Tried on the campus recording: rebuilt in 34 s with 27 million points instead of 5 million, and the trail checked by a
      separate program
- [x] LAS and LAZ files, certifying maps or an outlined part of one, signature files, measuring in 3D, adding and snapping
      path nodes, and localizing the finished map, from lio-sam-offline. Tried with the zip's programs on five real LAZ
      scans of another maker (names with special characters too), a folder that may not be read, a file changed after
      sealing, and the campus map
- [x] Licences of MCAP and laz-perf, which are compiled into the programs, in the zip
- [x] Portable zip: every DLL, Qt plugins, PROJ data and the C++ runtime, nothing to install
- [x] GitHub Actions workflow on `windows-2025`

## Next
- [ ] Try **Record from Ouster** in the viewer on the real OS1-64, then in motion. So far the viewer found the scanner, but
      recorded only made-up data; the Python recorder was tried on it standing still
  - [ ] Connect the scanner's network cable and power; File > Record from Ouster finds it and connects
  - [ ] Start recording, and allow LIO-SAM Viewer in Windows Firewall when asked (needs an administrator)
  - [ ] Keep still for 3 seconds with nobody moving close by, then walk slowly; stop, open the recording and run it
  - [ ] Check the recording (gaps, lost data) and the map
- [x] Publish a release: v0.5.0, 2026-12-28. It came before the test above, so it calls Record from Ouster experimental
- [x] Release v0.6.0, 2026-12-31: rebuilding, the audit trail, LAS and LAZ files, certifying maps, sealing, measuring in 3D
      and localizing
- [ ] Offer the patch in `patches/` to lio-sam-offline, then delete it here
- [ ] Next release: lio-sam-offline 0.3.0, with edges and lines over the map, a 0.5 m grid on scanned walls, and at least 20
      check points for a pass
- [ ] Try **Certifying map** on a real submittal with real surveyed check points; so far only with made-up ones and with
      scanner positions
- [ ] Draw an approved area and measure in 3D by hand in the viewer; so far only the automatic tests did
- [x] Real recording (the campus VLP-16 bag) on Windows: median GPS error 0.274 m, as on Linux; runs are identical
      to the last digit. The path is 9 cm (median) to 34 cm from Linux's, so Windows has its own accepted path:
      [tests/campus](tests/campus/README.md)
- [ ] Try the trajectory tools with a real post-processed GNSS/INS file (such as SBET from POSPac) and real surveyed
      check points; so far only with files made by the tests and by the program itself
- [ ] Test the zip on clean Windows 10 22H2 and Windows 11 VMs, without Visual Studio or pixi. CI now tests it on a
      second image, `windows-2022`, which is not clean (Windows Sandbox would do, but needs an administrator)
- [x] File names with non-ASCII characters work (the zip ran from `Prüfung Ω test`)
- [ ] Paths over 260 characters: need Windows' LongPathsEnabled, which is off on the test machine; documented in
      the zip's README.txt, not tested
- [x] Offer `patches/` to lio-sam-offline, then delete them here (its pull request 7)
- [x] CI builds lio-sam-offline's latest main every Monday, to catch upstream changes that break Windows
- [x] CI passes on GitHub (`windows-2025`, about 20 minutes with GTSAM built)
- [x] CI is a required check on `main` (ruleset "main: Windows CI must pass")

## Later
- [x] Per-user install without admin rights: `installer\install-local.ps1` (Start menu, desktop, PATH, Settings > Apps)
- [ ] Installer for download (WiX or MSIX): the same, plus `.mcap`/`.bag` file association
- [x] Icon for the shortcuts and Settings > Apps: `installer/icon/lio-sam-viewer.ico`, made from upstream's SVG
- [ ] The same icon inside `lio-sam-viewer.exe` (taskbar, Explorer): needs a Windows resource file in lio-sam-offline
- [x] Clear message instead of a silent crash on a processor without AVX2: `install-local.ps1` checks, and
      `lio-sam-offline.cmd` explains the crash
- [ ] Code signing (Azure Artifact Signing or an OV certificate) so SmartScreen does not warn
- [ ] Drop the `msvc-14.50-unit3` GTSAM patch once a Visual Studio update fixes its optimizer
- [ ] Move to GTSAM 4.3 when lio-sam-offline does
- [ ] Before Windows 10 ESU ends (2027-10-12), drop Windows 10
