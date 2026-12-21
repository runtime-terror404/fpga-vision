"""2D sharpening filter simulation (vertical pass, then horizontal pass).

Reference: course Octave script sharp_image_filter.m. Kernel
[1, 0, -9, 48, -9, 0, 1] / 32 (high-pass plus original), zero outside the
image. This is the floating-point reference simulation; the fixed-point
hardware model (rounding +16, clip after each pass) comes with the RTL.

Usage: python3 python/sharp_image_filter.py <input.bmp> [output.bmp]
"""

import sys

import numpy as np

from bmp24 import read_bmp, write_bmp

KERNEL = np.array([1, 0, -9, 48, -9, 0, 1], dtype=np.float64) / 32.0


def filter_rows(img, kernel):
    """Convolve along axis 0 with zero padding; img is HxWxC."""
    r = len(kernel) // 2
    padded = np.pad(img, ((r, r), (0, 0), (0, 0)), mode="constant")
    out = np.zeros_like(img)
    for i, c in enumerate(kernel):
        if c:
            out += c * padded[i:i + img.shape[0], :, :]
    return out


def sharp_image(rgb):
    x = rgb.astype(np.float64)
    x = filter_rows(x, KERNEL)                          # vertical pass
    x = filter_rows(np.transpose(x, (1, 0, 2)), KERNEL) # horizontal pass
    x = np.transpose(x, (1, 0, 2))
    return np.clip(np.rint(x), 0, 255).astype(np.uint8)


def main():
    if len(sys.argv) not in (2, 3):
        print(f"USAGE: {sys.argv[0]} <input.bmp> [output.bmp]", file=sys.stderr)
        sys.exit(1)
    out = sharp_image(read_bmp(sys.argv[1]))
    out_path = sys.argv[2] if len(sys.argv) == 3 else sys.argv[1].replace(".bmp", "_sharp.bmp")
    write_bmp(out_path, out)
    print(f"wrote {out_path}")


if __name__ == "__main__":
    main()
