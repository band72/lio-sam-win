"""Makes lio-sam-viewer.ico from lio-sam-offline's SVG icon. Run again only when that SVG changes:

    pixi run python installer/icon/make-icon.py     (or any Python 3, with rsvg-convert on PATH)
"""
import struct
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
SVG = HERE.parents[1] / "upstream/plugins/viewer/desktop/lio-sam-viewer.svg"
SIZES = (16, 20, 24, 32, 40, 48, 64, 256)


def main():
    pngs = [subprocess.run(["rsvg-convert", "-w", str(s), "-h", str(s), str(SVG)], check=True, capture_output=True).stdout
            for s in SIZES]
    # An .ico file: a header, one directory entry per size, then the images. PNG images are allowed since Vista.
    out = struct.pack("<HHH", 0, 1, len(SIZES))
    offset = 6 + 16 * len(SIZES)
    for size, png in zip(SIZES, pngs):
        out += struct.pack("<BBBBHHII", size % 256, size % 256, 0, 0, 1, 32, len(png), offset)
        offset += len(png)
    (HERE / "lio-sam-viewer.ico").write_bytes(out + b"".join(pngs))


if __name__ == "__main__":
    main()
