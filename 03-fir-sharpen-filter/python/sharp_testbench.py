"""Generate golden stimuli/expected data for tb/sharp_tb.v.

Uses the fixed-point streaming model (sharp_fixed.py), which follows the
RTL clock by clock. Output rows 0..6 depend on uninitialised line memory
contents in hardware (warm-up), so the expected image carries the
impossible colour 0x55AAEE there and the testbench skips those rows.
Rows 7 and up are compared at every column.

Usage: python3 python/sharp_testbench.py <input.bmp> <outdir>
Writes <outdir>/<name>_stimuli.hex and <outdir>/<name>_expected.hex.
"""

import os
import sys

import numpy as np

from bmp24 import read_bmp
from sharp_fixed import simulate

WARMUP_ROWS = 7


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

    out = simulate(rgb).astype(np.uint32)
    expected = (out[..., 0] << 16) | (out[..., 1] << 8) | out[..., 2]
    expected[:WARMUP_ROWS] = 0x55AAEE

    os.makedirs(outdir, exist_ok=True)
    write_hex(os.path.join(outdir, f"{name}_stimuli.hex"), stim)
    write_hex(os.path.join(outdir, f"{name}_expected.hex"), expected)
    print(f"{name}: {h}x{w} -> {outdir}/{name}_{{stimuli,expected}}.hex")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print(f"USAGE: {sys.argv[0]} <input.bmp> <outdir>", file=sys.stderr)
        sys.exit(1)
    generate(sys.argv[1], sys.argv[2])
