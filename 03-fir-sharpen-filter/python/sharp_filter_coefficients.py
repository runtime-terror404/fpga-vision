"""High-pass FIR coefficient design for the sharpening filter.

Python equivalent of the course's Octave script sharp_filter_coefficients.m:
fir1(8, 0.5, "high") is a Hamming-windowed ideal high-pass of order 8
(9 taps). Multiplying by the scale factor 32 and rounding gives the
fixed-point high-pass taps; adding the identity (center tap +32) gives the
sharpening kernel used by the design:

    high-pass  : [0, 1, 0, -9, 16, -9, 0, 1, 0] / 32
    sharpening : [0, 1, 0, -9, 48, -9, 0, 1, 0] / 32  (= [1, 0, -9, 48, -9, 0, 1] / 32)

Usage: python3 python/sharp_filter_coefficients.py [order] [cutoff] [scale]
"""

import sys

import numpy as np


def fir1_highpass(order, cutoff):
    """Hamming-windowed ideal high-pass (Octave fir1(order, cutoff, 'high'))."""
    if order % 2 != 0:
        raise ValueError("order must be even for a high-pass filter")
    k = np.arange(order + 1) - order / 2.0
    h = cutoff * np.sinc(cutoff * k)
    h *= np.hamming(order + 1)
    hp = -h
    hp[order // 2] += 1.0
    return hp


def main():
    order = int(sys.argv[1]) if len(sys.argv) > 1 else 8
    cutoff = float(sys.argv[2]) if len(sys.argv) > 2 else 0.5
    scale = int(sys.argv[3]) if len(sys.argv) > 3 else 32

    hp = fir1_highpass(order, cutoff)
    sharp = hp.copy()
    sharp[order // 2] += 1.0

    np.set_printoptions(precision=6, suppress=True)
    print("high-pass (float)         :", hp)
    print(f"high-pass x{scale} rounded :", np.round(scale * hp).astype(int))
    print("sharpening (float)        :", sharp)
    print(f"sharpening x{scale} rounded:", np.round(scale * sharp).astype(int))


if __name__ == "__main__":
    main()
