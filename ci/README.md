# ci/

The Windows build runs on GitHub Actions: [../.github/workflows/windows.yml](../.github/workflows/windows.yml). It runs
`build.ps1 -Package` on `windows-2025` (Visual Studio 2026 as of 2026-12), caches the GTSAM build and the
conda-forge libraries, and uploads the zip. The libraries' cache is written only by pushes to `main`; pull
requests reuse it.

It runs on every pull request and push to `main`, and every Monday against lio-sam-offline's latest `main` instead of
the pinned commit, so a change upstream that breaks Windows shows up within a week. Run that by hand with
**Actions > Windows > Run workflow > Build lio-sam-offline's latest main**.

A second job, `test-zip`, unpacks the zip on `windows-2022` (an older Windows, and a machine that did not build it)
and runs the same smoke test as `build.ps1 -Package`.
