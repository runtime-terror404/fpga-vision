# 02: LCD luminance (Rec.709) adjustment

Week 2 follow-up task: the lane detector converts RGB to luminance with the old
CRT (Rec.601) weights `0.299 / 0.587 / 0.114`. Modern LED/LCD displays use the
Rec.709 weights `0.2126 / 0.7152 / 0.0722`. This task swaps the weights in the
lane-detection design and checks whether the output changes.

The rest of the design is identical to `01-lane-detection/` (same modules,
same 7-clock pipeline, same ROM).

## Coefficient choice

| Set | Weights | Scale | Y range | Result |
|---|---|---|---|---|
| Rec.601, task 01 | 5 / 9 / 2 | 16 | 0..4080 | `5R + 9G + 2B` |
| Rec.709, ×16 | 3.40 / 11.44 / 1.16 | 16 | 0..4080 | rounding gives 3/11/1 (sum 15, not 16) or 3/12/1 (red off by ~12 %) |
| **Rec.709, ×32 (used)** | 6.80 / 22.89 / 2.31 | 32 | 0..8160 | **`7R + 23G + 2B`**, sum exactly 32, coefficient error ≤ 0.01 |
| Rec.709, ×256 | 54.4 / 183.1 / 18.5 | 256 | 0..65280 | `54R + 183G + 19B`, more accurate but much wider datapath |

Factor 32 was chosen because the rounded weights still sum to the scale
(32), so the luminance range stays full scale (32 × 255 = 8160) and the
output scaling is unchanged. With ×16 the rounded weights do not sum to the
scale, and forcing the sum gives a large error.

## Consequences for the code

- `rtl/lane_g_matrix.v`: `rgb2y` weights 7/23/2; sum register grows from 15
  to 16 bit (range ±32640); square output from 29 to 30 bit
  (max 1,065,369,400). The 14-bit luminance registers still fit (max 8160).
- `rtl/lane_sobel.v`: `g_x_2`/`g_y_2` 30 bit, sum wire 31 bit, the shift goes
  from 13 to 15 (`>>15`, divide by 32768 instead of 8192).
  The ROM address stays `a = G²/32` in the 0..255 luminance scale, so the
  8192×8 ROM, its contents and the saturation point are unchanged.
- Everything else (`lane_linemem`, `lane_sync`, `lane`, `lane_g_root`,
  `lane_g_root.hex`) is untouched; pipeline latency stays 7 clocks.
- Synthesis: ALMs rise from 167 to 264, registers from 403 to 439 and DSP
  blocks from 1 to 14 (the wider constants are not free). Memory bits stay at
  126,976 and the setup slack drops from 4.641 to 3.593 ns at 74.25 MHz.

## Results

Module testbenches and the full-frame testbench pass with the new Rec.709
golden data: 0 mismatches over 921,600 pixels for `street_A`, `street_B` and
`street_C`.

The difference against the task 01 (Rec.601) output (fixed-point models):

| Image | Differing pixels | Mean abs. difference | Max difference |
|---|---|---|---|
| street_A | 260,500 (28.27 %) | 0.45 | 18 |
| street_B | 476,939 (51.75 %) | 1.05 | 42 |
| street_C | 217,910 (23.65 %) | 0.41 | 22 |

The new float and fixed models differ by mean 0.43 / 0.31 / 0.70 gray levels
and at most 3 / 4 / 3 (street_A / B / C).

## Directory layout

Same as task 01 (`rtl/`, `tb/`, `python/`, `assets/`, `docs/`, Quartus files,
`Makefile`). The block diagrams of task 01 apply unchanged:
[top level](../01-lane-detection/docs/assets/lane_block_diagram.png),
[inside lane_sobel](../01-lane-detection/docs/assets/lane_sobel_diagram.png).

Python scripts: `bmp24.py`, `lane_float.py` (Rec.709 float), `lane_fixed.py`
(7R+23G+2B, >>15, same ROM), `lane_testbench.py` (golden generator),
`compare_outputs.py` (difference report between two BMPs).

## How to run

Requires Questa FSE, Python 3 with numpy, Quartus Prime.

```bash
cd 02-lcd-luminance

make gen               # Python model -> sim/street_{A,B,C}_{stimuli,expected}.hex
make py                # Python float/fixed models -> sim/street_*_edge_{float,fixed}.bmp
make tb                # module testbenches
make run               # full-frame simulation vs golden (street_A)
make run SIM=street_B  # ... or street_B / street_C
make gui               # Questa GUI with the saved wave layout (tb/lane_waves.do)
make clean
```

Quartus:

```bash
quartus_sh --flow compile lane     # -> output_files/lane.sof
```

Compare two result images:

```bash
python3 python/compare_outputs.py ../01-lane-detection/sim/street_A_edge_fixed.bmp sim/street_A_edge_fixed.bmp
```

## Report

LaTeX source (`docs/report.tex`) and the compiled `docs/report.pdf`;
remote-lab screenshots go in `docs/assets/`.

## Credits

Original lane-detection design: Prof. Dr. Marco Winzker, Hochschule
Bonn-Rhein-Sieg, FPGA Vision Remote Lab (https://www.h-brs.de/de/fpga-vision-lab),
CC BY 4.0. Original repository: https://github.com/Marco-Winzker/FPGA-Vision.
