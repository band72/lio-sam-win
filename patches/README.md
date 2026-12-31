# patches/

Changes to lio-sam-offline that only Windows needs, and that upstream does not have yet:

| Patch | Why |
|---|---|
| `0001-Windows-build-the-edges-and-lines-tests.patch` | The tests of edges and lines use Linux's `unistd.h`. Only a test changes, not the programs |

Earlier ones (portable system calls, MSVC, Qt 6) are in lio-sam-offline since its
[pull request 7](https://github.com/band72/lio-sam-offline/pull/7).

`build.ps1` applies every `*.patch` here, in name order, to a copy of the commit pinned in `upstream/`; `upstream/`
itself is never changed. Fix things in lio-sam-offline where possible. Use a patch only until upstream has the change,
then delete it here and move `upstream/` forward.

## Making a patch

Work in a clone of lio-sam-offline at the pinned commit. Edit and commit, keeping Linux as it is, then:

```powershell
git format-patch --zero-commit --no-signature -o ..\lio-sam-win\patches <upstream commit>
```
