# patches/

The changes lio-sam-offline needs to build and run on Windows. `build.ps1` applies them, in name order, to a
copy of the commit pinned in `upstream/`; `upstream/` itself is never changed.

Each patch keeps Linux behaviour as it is, so each can be offered to lio-sam-offline as it stands. Once upstream
has them, delete them here and move `upstream/` forward.

| Patch | What it does |
|---|---|
| `0001-Portable-system-calls-for-Windows.patch` | `getpid`, `isatty`, `access`, `mkstemp` and `gmtime_r` through a new `src/platform.hpp`; renames variables called `near` (a macro in Windows headers); signed OpenMP loop counters for MSVC's OpenMP 2.0 |
| `0002-Build-with-MSVC.patch` | MSVC compiler flags instead of GCC's; `M_PI`; an embedded manifest for UTF-8 file names and long paths |
| `0003-Viewer-Qt-6-and-Windows.patch` | the viewer builds with the Qt that VTK uses (Qt 6 from conda-forge, Qt 5 on Ubuntu), as a window program without a console; the Linux desktop entry is installed only on Linux |

## Changing a patch

```powershell
.\build.ps1 -SkipTests                     # makes build\src: upstream plus these patches, as a git repository
cd build\src
git add -A; git commit -m base             # once: the patched state as a starting point
# ...edit, build with ..\..\build.ps1 (it rebuilds build\src only when upstream\ or patches\ change)...
```

Or work in a clone of lio-sam-offline: `git am ..\lio-sam-win\patches\*.patch`, edit and commit, then
`git format-patch --zero-commit --no-signature -o ..\lio-sam-win\patches <upstream commit>`.
