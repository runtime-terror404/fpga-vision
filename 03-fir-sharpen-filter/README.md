# 03: FIR sharpening filter

Weeks 3 and 4: 2D FIR high-pass (sharpening) filter. Coefficient design and
image simulation in Python, Verilog RTL implementation, self-checking
testbench, Quartus build and remote-lab test.

The original lecture design is VHDL (Prof. Dr. Marco Winzker, Hochschule
Bonn-Rhein-Sieg, FPGA Vision Remote Lab, CC BY 4.0). This directory holds a
Verilog implementation of the same circuit, a Python reference model and
self-checking testbenches.

## Design

The sharpening kernel is a 7-tap high-pass filter `[1, 0, -9, 16, -9, 0, 1]/32`
added to the original image (center tap 16 + 32 = 48):

```
sharpening kernel: [1, 0, -9, 48, -9, 0, 1] / 32
```

It comes from the course Octave script `fir1(8, 0.5, 'high')` (Hamming-windowed
sinc high-pass, 9 taps), scaled by 32 and rounded:
`[0, 1, 0, -9, 16, -9, 0, 1, 0]` reduces to the 7-tap high-pass above.

The 2D filter runs vertically and then horizontally on each RGB channel. Each
`sharp_arith` pass computes

```
sum = (tap_m3 + tap_p3 + 48*tap_00 - 9*(tap_m1 + tap_p1) + 16) / 32
data_out = clip(sum, 0, 255)
```

The +16 rounds to the nearest integer, and the result is clipped to 0..255
after each pass. The vertical filter uses 6 line memories per channel (center tap three
lines back), the horizontal filter a 7-tap shift register that shifts on
every clock, also during blanking. Output appears three lines after the
corresponding input line (the reference testbench notes the same vertical
shift of three lines).

| Module | Role |
|---|---|
| `sharp_linemem` | 1280×8 line memory; same scheme as `lane_linemem` (read pointer one ahead, sample returns 1279 writes later) |
| `sharp_arith` | 7-tap arithmetic above, 1 clock latency, clip to 0..255 |
| `sharp_slice` | one colour channel: 6 line memories + vertical `sharp_arith`, 7-tap shift register + horizontal `sharp_arith` |
| `sharp_control` | vs/hs/de delay, parameter `DELAY=6` |
| `sharp` | top level: 3 slices, control delay, output registers (no blanking gating), `clk_o`, `led` |

The control path is 7 clocks in total (input register, 6-clock delay, output
register), matching the data path.

## Directory layout

| Path | Contents |
|---|---|
| `rtl/` | Verilog RTL (5 modules) |
| `tb/` | Questa testbenches: 3 module benches and the full-frame `sharp_tb` |
| `python/` | Python models, coefficient design and golden-data generator |
| `assets/` | Input test images (`street_A/B/C.bmp`, 1280×720) |
| `docs/` | Report (`report.pdf`); remote-lab screenshots in `docs/assets/` |
| `sharp.qpf`, `sharp.qsf`, `sharp.sdc` | Quartus project (Cyclone V `5CEBA2F17C6`), pin assignments and 74.25 MHz timing constraints |
| `Makefile` | build, simulation and data-generation commands |
| `sim/` | generated simulation data and logs (not tracked) |

## Python reference

| Script | Purpose |
|---|---|
| `python/bmp24.py` | 24-bit BMP reader/writer (numpy) |
| `python/sharp_filter_coefficients.py` | windowed-sinc high-pass design (`fir1(8, 0.5, 'high')` equivalent), ×32 rounding, sharpening kernel |
| `python/sharp_image_filter.py` | float reference: 2D sharpening on a BMP, vertical then horizontal pass, zero outside the image |
| `python/sharp_fixed.py` | clock-level fixed-point model following the RTL (memories, shift registers, control delay); bit-exact with the simulation |
| `python/sharp_testbench.py` | golden generator for `tb/sharp_tb.v` |

## How to run

Requires Questa FSE (with Quartus 25.1), Python 3 with numpy, and Quartus Prime.

```bash
cd 03-fir-sharpen-filter

make gen               # Python model -> sim/street_{A,B,C}_{stimuli,expected}.hex
make py                # Python float/fixed models -> sim/street_*_sharp_{float,fixed}.bmp
make tb                # module testbenches (all PASS expected)
make run               # full-frame simulation vs golden (street_A)
make run SIM=street_B  # ... or street_B / street_C
make gui               # Questa GUI with the saved wave layout (tb/sharp_waves.do)
make clean
```

Quartus:

```bash
quartus_sh --flow compile sharp     # -> output_files/sharp.sof
```

## Verification results

- Module testbenches pass: `sharp_linemem_tb`, `sharp_arith_tb` (506 vectors),
  `sharp_control_tb` (delay 6).
- Full-frame simulation: 0 mismatches over 921,600 pixels for `street_A`,
  `street_B` and `street_C`, comparing rows 7..719 at every column.
- Output rows 0..6 depend on the uninitialised line memory contents in
  hardware (warm-up), so the golden expected image marks them `0x55AAEE` and
  the testbench skips them. Two model runs with different memory initial
  contents differ only in rows 0..6 (7,105 pixels); rows 7 and up are
  independent of the initial contents.
- Float vs fixed model (rows aligned three lines apart): mean |Δ| 0.44 / 0.43
  / 0.43 gray levels, max |Δ| 64 / 64 / 44 (street_A / B / C); the difference
  comes from the +16 rounding and 0..255 clipping after each pass.
- Quartus 25.1, Cyclone V 5CEBA2F17C6: 270 ALMs (3 %), 317 registers,
  184,320 block-memory bits (29 M10K blocks, 16 %), 0 DSP blocks (the constant
  multiplies are implemented in logic), 63 pins. Setup slack at 74.25 MHz:
  +2.301 ns (input_clk) and +11.397 ns (output_clk).
- Remote lab: 4 runs, core current 35.54 / 36.71 / 34.50 / 35.52 mA at 1.1 V
  (39.09 / 40.38 / 37.95 / 39.07 mW), about 6.5 mA above task 01. Screenshots
  in `docs/assets/`.

## Report

LaTeX source (`docs/report.tex`) and the compiled `docs/report.pdf`;
remote-lab screenshots are in `docs/assets/`.

## Credits

Original FIR filter design: Prof. Dr. Marco Winzker, Hochschule
Bonn-Rhein-Sieg, FPGA Vision Remote Lab (https://www.h-brs.de/de/fpga-vision-lab),
CC BY 4.0. Original repository: https://github.com/Marco-Winzker/FPGA-FIR-Filter.
