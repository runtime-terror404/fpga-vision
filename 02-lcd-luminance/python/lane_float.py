"""Floating-point Sobel lane-edge model (algorithm reference).

  Y      = 0.2126 R + 0.7152 G + 0.0722 B     (Rec.709 / sRGB luminance)
  sum_x / sum_y = Sobel 3x3 window sums
  g_sq   = sum_x^2 + sum_y^2
  g_int  = trunc(sqrt(g_sq) / 2), clamped to 255
  pixel  = 255 - g_int                        (R = G = B)

Out-of-frame neighbours are black (Y = 0).
"""

import sys

import numpy as np

from bmp24 import read_bmp, write_bmp


def lane_float(rgb):
    """HxWx3 uint8 RGB input -> HxWx3 uint8 grayscale edge image."""
    rgb = rgb.astype(np.float64)
    y = 0.2126 * rgb[..., 0] + 0.7152 * rgb[..., 1] + 0.0722 * rgb[..., 2]

    h, w = y.shape
    yp = np.pad(y, 1, mode="constant", constant_values=0.0)
    lt, ct, rt = yp[0:h, 0:w], yp[0:h, 1:w + 1], yp[0:h, 2:w + 2]
    lc, rc = yp[1:h + 1, 0:w], yp[1:h + 1, 2:w + 2]
    lb, cb, rb = yp[2:h + 2, 0:w], yp[2:h + 2, 1:w + 1], yp[2:h + 2, 2:w + 2]

    sum_x = (rt + 2.0 * rc + rb) - (lt + 2.0 * lc + lb)
    sum_y = (lt + 2.0 * ct + rt) - (lb + 2.0 * cb + rb)

    g_square = sum_x * sum_x + sum_y * sum_y
    g_root = np.sqrt(g_square)
    g_int = np.trunc(g_root / 2.0).astype(np.int64)
    g_int = np.minimum(g_int, 255)

    lum_new = (255 - g_int).astype(np.uint8)
    return np.repeat(lum_new[..., None], 3, axis=2)


def main():
    if len(sys.argv) not in (2, 3):
        print(f"USAGE: {sys.argv[0]} <input.bmp> [output.bmp]", file=sys.stderr)
        sys.exit(1)
    out = lane_float(read_bmp(sys.argv[1]))
    out_path = sys.argv[2] if len(sys.argv) == 3 else sys.argv[1].replace(".bmp", "_edge_float.bmp")
    write_bmp(out_path, out)
    print(f"wrote {out_path}")


if __name__ == "__main__":
    main()
