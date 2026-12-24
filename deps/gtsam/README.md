# GTSAM

`build.ps1` builds GTSAM 4.2.2 from the release tarball (SHA-256 checked) with the patches in
[patches/](patches/), into `build\gtsam\install`. It is rebuilt only when the version, the patches, the compiler
flags or `pixi.lock` change.

## Why not conda-forge's GTSAM

conda-forge's PCL for Windows is compiled for AVX2 (`/arch:AVX2`, which `PCLConfig.cmake` passes on to every
program that uses PCL), and its GTSAM is not. Eigen aligns and allocates its objects differently with AVX:
32-byte instead of 16-byte alignment. lio-sam-offline passes Eigen objects to both libraries, so with the two
packages together GTSAM frees memory that was allocated the other way, and the heap is corrupted
(exit code `0xc0000374` in every test that uses GTSAM). PCL refuses to compile without AVX
(`pcl/memory.h`: "aligned malloc mismatch"), so GTSAM is built with `/arch:AVX2` to match.

This also means the programs need a processor with AVX2 (Intel Haswell, 2013, or AMD Excavator, 2015, and
later), as conda-forge's PCL already does.

## Patches

From the [conda-forge GTSAM feedstock](https://github.com/conda-forge/gtsam-feedstock) at the commit that built
4.2.2 (`3c8601a`), BSD 3-Clause, see [patches/LICENSE-conda-forge-gtsam-feedstock.txt](patches/LICENSE-conda-forge-gtsam-feedstock.txt).
The Python, macOS and `gtsam_unstable` patches are left out: those parts are not built. One patch is this
project's own, `msvc-14.50-unit3.patch` (MIT).

| Patch | What it does |
|---|---|
| `nobuild-examples-timing.patch` | skips the examples and timing programs |
| `unvendor-findtbb.patch` | a newer `FindTBB.cmake` that finds oneTBB 2021 and later |
| `fix-boost.patch` | links Boost as DLLs on Windows |
| `1553_1584.patch` | MSVC fixes from GTSAM pull requests 1553 and 1584: linker flags and DLL exports in the geometry headers. Context refreshed for 4.2.2 (the same changed lines): the feedstock's version applies only with fuzz |
| `fix-gtsam-export-4.2.0.patch` | exports the symbols the DLL needs |
| `fix-missing-includes.patch` | missing includes in GTSAM's own tests (kept to match the feedstock; the tests are not built) |
| `fix-eigen5.patch` | builds with Eigen 5 (identity and zero constants become plain matrices) |
| `msvc-14.50-unit3.patch` | compiles `geometry/Unit3.cpp` without optimization on MSVC 14.50 and later, whose optimizer never finishes it (over 30 minutes at `/O1` and `/O2`, with or without AVX2; 5 seconds at `/Od`). lio-sam-offline does not use `Unit3` in its mapping loop |
