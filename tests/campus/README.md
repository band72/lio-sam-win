# Campus check on Windows

lio-sam-offline's campus regression check ([upstream/tests/baseline](../../upstream/tests/baseline/README.md)), run
against the Windows build. The campus bag (Velodyne VLP-16, 408 s, 1.7 GB) is not in CI, so run it by hand before
merging anything that can change the map: a move of `upstream/`, `pixi.lock`, GTSAM or the compiler flags.

```powershell
py -3 -m venv $env:USERPROFILE\lio-sam-checks
& $env:USERPROFILE\lio-sam-checks\Scripts\python -m pip install numpy pyproj rosbags   # once
.\build.ps1 -Package
& $env:USERPROFILE\lio-sam-checks\Scripts\python tests\campus\check_campus.py C:\data\campus_small_dataset.bag   # about 6 minutes
```

It fails if the median GPS error reaches 0.35 m, or if the path is not exactly `accepted-windows.csv`. After an
intended change, store the new path with `--accept` and commit it.

## Windows against Linux (2026-12-25)

lio-sam-offline af27e8a and c2c61c8 (the same path), the campus bag, `campus.yaml`. Windows: this repository's package, MSVC 14.50, AVX2,
conda-forge's libraries. Linux: upstream's `accepted.csv` (Ubuntu 24.04, GCC, Ubuntu's libraries).

| | Windows | Linux |
|---|---|---|
| Median GPS error | 0.307 m | 0.31 m (upstream's README) |
| Keyframes | 588 | 588 |
| Two runs on the same machine | identical, to the last digit | identical |
| Distance between the paths at the same moment | median 0.040 m, 90% 0.116 m, max 0.154 m, over 548 m | |

The two paths start to differ at the second keyframe, by 3 mm: Windows builds with different versions of Eigen
(5.0 against 3.4), PCL (1.15 against 1.14) and GTSAM's build, a different compiler and AVX2, so the arithmetic
differs from the start. 180 of the 588 keyframes are taken at a slightly different moment, which is why upstream's
check, comparing keyframe by keyframe, reports up to 1.28 m. Accuracy against GPS is the same, so Windows keeps
its own accepted path.

## New accepted path (2026-12-27)

From 97d29af on, the start of the path is held firmly, so that recordings of many kilometres can be mapped. That changes
only rounding, but rounding adds up. Paths compared with the one accepted before:

| | Difference | Median GPS error |
|---|---|---|
| Everything new except the start (the long recordings' other fix) | none | 0.307 m |
| 97d29af | up to 4.3 mm and 0.0003 rad, 588 keyframes | 0.307 m |
| For comparison: the old, loose start, changed by a meaningless 1% | 589 keyframes instead of 588 | 0.307 m |

## New accepted path (2026-12-28)

lio-sam-offline now corrects each scan for the sensor's own travel while it turns, not only for its rotation. Points
move, so the path does too, on purpose:

| | Before | Now |
|---|---|---|
| Median GPS error | 0.307 m | 0.274 m |
| Keyframes | 588 | 586 |
| Two runs on the same machine | identical | identical |

At the same moment the new path is 0.09 m (median) to 0.21 m from the one before, and 0.09 m (median), 0.29 m (90%) and
0.34 m (max) from Linux's new one, which also has 586 keyframes. Linux's median GPS error is 0.28 m (upstream's README). So
the two systems are now further apart than before (0.04 m median), at the same accuracy against GPS.
