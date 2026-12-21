"""Generate golden stimuli/expected data for tb/lane_tb.v.

Uses the fixed-point model (lane_fixed.py, Rec.709 weights x32, matches the hardware arithmetic).
The expected image is shifted one pixel down-right and the first two rows and
columns carry the impossible colour 0x55AAEE, exactly like the reference C
testbench generator (lane_testbench.c).

Usage: python3 python/lane_testbench.py <input.bmp> <outdir>
Writes <outdir>/<name>_stimuli.hex and <outdir>/<name>_expected.hex.
"""

import os
import sys

import numpy as np

from bmp24 import read_bmp
from lane_fixed import lane_fixed


def write_hex(path, words):
    """One 6-digit uppercase hex word per line (loaded with $readmemh)."""
    with open(path, "w") as f:
        f.write("\n".join(f"{int(v):06X}" for v in np.asarray(words).ravel()))
        f.write("\n")


def generate(bmp_path, outdir):
    name = os.path.splitext(os.path.basename(bmp_path))[0]
    rgb = read_bmp(bmp_path)
    h, w, _ = rgb.shape

    stim = rgb.astype(np.uint32)
    stim = (stim[..., 0] << 16) | (stim[..., 1] << 8) | stim[..., 2]

    out = lane_fixed(rgb)
    expected = np.full((h, w), 0x55AAEE, dtype=np.uint32)
    gray = out[1:h - 1, 1:w - 1, 0].astype(np.uint32)
    expected[2:, 2:] = (gray << 16) | (gray << 8) | gray

    os.makedirs(outdir, exist_ok=True)
    write_hex(os.path.join(outdir, f"{name}_stimuli.hex"), stim)
    write_hex(os.path.join(outdir, f"{name}_expected.hex"), expected)
    print(f"{name}: {h}x{w} -> {outdir}/{name}_{{stimuli,expected}}.hex")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print(f"USAGE: {sys.argv[0]} <input.bmp> <outdir>", file=sys.stderr)
        sys.exit(1)
    generate(sys.argv[1], sys.argv[2])
