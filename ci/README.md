# ci/

The Windows build runs on GitHub Actions: [../.github/workflows/windows.yml](../.github/workflows/windows.yml). It runs
`build.ps1 -Package` on `windows-2025` (Visual Studio 2026 as of 2026-12), caches the GTSAM build and uploads the zip.
