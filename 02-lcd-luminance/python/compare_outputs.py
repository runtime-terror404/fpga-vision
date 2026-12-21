"""Compare two edge-image BMPs and report pixel differences.

Usage: python3 python/compare_outputs.py <a.bmp> <b.bmp>
"""

import sys

import numpy as np

from bmp24 import read_bmp


def main():
    if len(sys.argv) != 3:
        print(f"USAGE: {sys.argv[0]} <a.bmp> <b.bmp>", file=sys.stderr)
        sys.exit(1)
    a = read_bmp(sys.argv[1]).astype(np.int64)
    b = read_bmp(sys.argv[2]).astype(np.int64)
    d = np.abs(a - b)
    total = a.shape[0] * a.shape[1]
    n_diff = int(d.max(axis=2).astype(bool).sum())
    print(f"size: {a.shape[1]}x{a.shape[0]}")
    print(f"differing pixels: {n_diff} / {total} ({100.0 * n_diff / total:.3f}%)")
    print(f"max |diff|: {int(d.max())}")
    print(f"mean |diff|: {d.mean():.4f}")


if __name__ == "__main__":
    main()
