#!/usr/bin/env python3
"""lio-sam-offline's campus check (upstream/tests/baseline/check_campus.py), against the Windows path.

usage: python tests/campus/check_campus.py BAG [--program PATH\\lio-sam-offline.exe] [--map FOLDER] [--accept]

The same checks as upstream: the median GPS error must stay below 0.35 m, and the path must be exactly the one
accepted before, here accepted-windows.csv. Windows needs its own accepted path: built with conda-forge's
libraries and MSVC, it differs from Linux by a few centimetres (see README.md here). The default program is the
one in the newest package under build\\package. Needs Python with numpy, rosbags and pyproj.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "upstream" / "tests" / "baseline"))
import check_campus  # noqa: E402  (upstream's script)

check_campus.ACCEPTED = HERE / "accepted-windows.csv"

if __name__ == "__main__":
    if "--program" not in sys.argv:
        packages = sorted((ROOT / "build" / "package").glob("*/bin/lio-sam-offline.exe"), key=lambda p: p.stat().st_mtime)
        if packages:
            sys.argv[1:1] = ["--program", str(packages[-1])]
    sys.exit(check_campus.main())
