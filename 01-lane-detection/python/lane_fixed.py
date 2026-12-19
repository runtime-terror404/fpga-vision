"""Fixed-point Sobel lane-edge model (matches the hardware arithmetic).

  Y      = 5R + 9G + 2B                       (0..4080, 12 bit)
  sum_x  = (Y_rt + 2*Y_rc + Y_rb) - (Y_lt + 2*Y_lc + Y_lb)
  sum_y  = (Y_lt + 2*Y_ct + Y_rt) - (Y_lb + 2*Y_cb + Y_rb)   (+-16320)
  g_sq   = (sum_x^2 + sum_y^2) // 256
  g_lim  = min(g_sq, 262143)
  g_lim13 = 32 * (g_lim // 32)
  g_int  = trunc(sqrt(g_lim13) / 2)           (0..255)
  pixel  = 255 - g_int                        (R = G = B)

Out-of-frame neighbours are black (Y = 0), matching the reference model.
"""

import sys

import numpy as np

from bmp24 import read_bmp, write_bmp


def lane_fixed(rgb):
    """HxWx3 uint8 RGB input -> HxWx3 uint8 grayscale edge image."""
    rgb = rgb.astype(np.int64)
    y = 5 * rgb[..., 0] + 9 * rgb[..., 1] + 2 * rgb[..., 2]

    h, w = y.shape
    yp = np.pad(y, 1, mode="constant", constant_values=0)
    lt, ct, rt = yp[0:h, 0:w], yp[0:h, 1:w + 1], yp[0:h, 2:w + 2]
    lc, rc = yp[1:h + 1, 0:w], yp[1:h + 1, 2:w + 2]
    lb, cb, rb = yp[2:h + 2, 0:w], yp[2:h + 2, 1:w + 1], yp[2:h + 2, 2:w + 2]

    sum_x = (rt + 2 * rc + rb) - (lt + 2 * lc + lb)
    sum_y = (lt + 2 * ct + rt) - (lb + 2 * cb + rb)

    g_square = (sum_x * sum_x + sum_y * sum_y) // 256
    g_limit = np.minimum(g_square, 262143)
    g_limit_13bit = 32 * (g_limit // 32)
    g_int = np.trunc(np.sqrt(g_limit_13bit.astype(np.float64)) / 2.0).astype(np.int64)

    lum_new = (255 - g_int).astype(np.uint8)
    return np.repeat(lum_new[..., None], 3, axis=2)


def main():
    if len(sys.argv) not in (2, 3):
        print(f"USAGE: {sys.argv[0]} <input.bmp> [output.bmp]", file=sys.stderr)
        sys.exit(1)
    out = lane_fixed(read_bmp(sys.argv[1]))
    out_path = sys.argv[2] if len(sys.argv) == 3 else sys.argv[1].replace(".bmp", "_edge_fixed.bmp")
    write_bmp(out_path, out)
    print(f"wrote {out_path}")


if __name__ == "__main__":
    main()
