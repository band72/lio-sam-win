# deps/

Where the libraries come from.

| Library | Source |
|---|---|
| PCL, OpenCV, Eigen, Boost, TBB, METIS, yaml-cpp, LZ4, Zstandard, PROJ, SQLite, bzip2, Qt 6, VTK, GoogleTest | conda-forge, through pixi: [`../pixi.toml`](../pixi.toml), locked in [`../pixi.lock`](../pixi.lock) |
| GTSAM 4.2.2 | built from source by [`../build.ps1`](../build.ps1), see [gtsam/](gtsam/README.md) |
| MCAP (header-only) | downloaded by upstream's CMake at a pinned commit and hash |

To update the conda-forge libraries: `pixi update`, then `.\build.ps1` and check that every test passes.
