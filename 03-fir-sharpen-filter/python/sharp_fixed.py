"""Fixed-point streaming model of the FIR sharpening hardware.

Clock-by-clock model of the reference RTL (sharp.v, sharp_slice.v,
sharp_arith.v, sharp_linemem.v, sharp_control.v): three colour slices,
six line memories per channel for the vertical pass, a 7-tap shift
register (shifted on every clock, also during blanking) for the
horizontal pass, and the register stages of the top level. The stimulus
timing matches tb/sharp_tb.v: reset, 100 blank clocks before every line,
1280 active pixels per line, trailing clocks to flush the pipeline.

Each pass uses coefficients [1, 0, -9, 48, -9, 0, 1] / 32:
    sum = (tap_m3 + tap_p3 + 48*tap_00 - 9*(tap_m1 + tap_p1) + 16) // 32
    data_out = clip(sum, 0, 255)

The vertical filter runs three lines ahead: out[y] corresponds to the
float model's filtered row y+3 (sharp_image_filter.py). Output rows 0..6
depend on uninitialised memory contents; rows >= 7 do not.

Usage: python3 python/sharp_fixed.py <input.bmp> [output.bmp]
"""

import sys

import numpy as np

from bmp24 import read_bmp, write_bmp

X_SIZE = 1280
X_BLANK = 100
TRAIL = 1000


def sharp_arith(t):
    """One 7-tap pass; t = [tap_m3, tap_m2, tap_m1, tap_00, tap_p1, tap_p2, tap_p3]."""
    s = (t[0] + t[6] + 48 * t[3] - 9 * (t[2] + t[4]) + 16) // 32
    return 0 if s < 0 else (255 if s > 255 else s)


class SharpModel:
    """Hardware state; one clock() call is one rising clock edge."""

    def __init__(self, init=0):
        # memory and register contents before reset (X in hardware)
        self.mem = [[[init] * X_SIZE for _ in range(6)] for _ in range(3)]
        self.wr = 0
        self.rd = 1
        self.reset = 0                       # registered reset (= not reset_n)
        self.vtap = [[init] * 7 for _ in range(3)]  # v_tap(0..6) per channel
        self.vout = [init] * 3               # vertical sharp_arith output
        self.htap = [[init] * 7 for _ in range(3)]  # h_tap(0..6) per channel
        self.r1 = [init] * 3                 # horizontal sharp_arith output
        self.de0 = 0                         # registered de_in
        self.de_delay = [0] * 6              # sharp_control stages 1..6
        self.de1 = 0                         # sharp_control output
        self.captured = []

    def clock(self, pix, de, reset_n):
        old_vtap = [row[:] for row in self.vtap]
        old_vout = self.vout
        old_htap = [row[:] for row in self.htap]

        # vertical pass: line memory chain, write_en is the old de_0
        if self.de0:
            for ch in range(3):
                reads = [self.mem[ch][k][self.rd] for k in range(6)]
                for k in range(6):
                    self.mem[ch][k][self.wr] = old_vtap[ch][k]
                self.vtap[ch] = [pix[ch]] + reads
        else:
            for ch in range(3):
                self.vtap[ch] = old_vtap[ch][:]
                self.vtap[ch][0] = pix[ch]

        if self.reset:
            self.wr, self.rd = 0, 1
        elif self.de0:
            self.wr = self.rd
            self.rd = 0 if self.rd == 1279 else self.rd + 1

        # sharp_arith registers: vertical out, horizontal taps, horizontal out
        self.vout = [sharp_arith(old_vtap[ch]) for ch in range(3)]
        self.htap = [[old_vout[ch]] + old_htap[ch][:6] for ch in range(3)]
        r1 = [sharp_arith(old_htap[ch]) for ch in range(3)]

        # sharp_control delay chain (delay 6) and top-level output register
        new_delay = [self.de0] + self.de_delay[:5]
        if self.de1:
            self.captured.append(list(self.r1))
        self.de_delay = new_delay
        self.de1 = new_delay[5]
        self.r1 = r1

        self.de0 = de
        self.reset = 0 if reset_n else 1


def simulate(rgb, init=0):
    """HxWx3 uint8 frame -> HxWx3 uint8 output, same timing as tb/sharp_tb.v."""
    h, w, _ = rgb.shape
    model = SharpModel(init=init)
    zero = (0, 0, 0)

    # reset low for 5 clocks, then 5 clocks high before the frame starts
    for _ in range(5):
        model.clock(zero, 0, 0)
    for _ in range(5):
        model.clock(zero, 0, 1)

    for y in range(h):
        for _ in range(X_BLANK):
            model.clock(zero, 0, 1)
        for x in range(w):
            p = rgb[y, x]
            model.clock((int(p[0]), int(p[1]), int(p[2])), 1, 1)
    for _ in range(TRAIL):
        model.clock(zero, 0, 1)

    out = np.array(model.captured, dtype=np.uint8)
    return out.reshape(h, w, 3)


def main():
    if len(sys.argv) not in (2, 3):
        print(f"USAGE: {sys.argv[0]} <input.bmp> [output.bmp]", file=sys.stderr)
        sys.exit(1)
    out = simulate(read_bmp(sys.argv[1]))
    out_path = sys.argv[2] if len(sys.argv) == 3 else sys.argv[1].replace(".bmp", "_sharp_fixed.bmp")
    write_bmp(out_path, out)
    print(f"wrote {out_path}")


if __name__ == "__main__":
    main()
