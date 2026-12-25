# 03: FIR sharpening filter

Weeks 3 and 4: 2D FIR high-pass (sharpening) filter, from coefficient design
to the FPGA and the remote lab. The course reference is VHDL; this directory
has a Verilog implementation of the same circuit, a Python reference model,
self-checking testbenches and the Quartus project.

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
after each pass. The taps are unsigned 8-bit ports; `sharp_arith` widens them
to signed 16-bit values and scales the sum with an arithmetic shift by 5.

| Module | Role |
|---|---|
| `sharp_linemem` | 1280×8 line memory; same scheme as `lane_linemem` (read pointer one ahead, sample returns 1279 writes later) |
| `sharp_arith` | 7-tap arithmetic above, 1 clock latency, clip to 0..255 |
| `sharp_slice` | one colour channel: 6 line memories + vertical `sharp_arith`, 7-tap shift register + horizontal `sharp_arith` |
| `sharp_control` | vs/hs/de delay, parameter `DELAY=6` |
| `sharp` | top level: 3 slices, control delay, output registers (no blanking gating), `clk_o`, `led` |

The control path is 7 clocks in total (input register, 6-clock delay, output
register), matching the data path. The output is shifted down by three lines
(center tap three lines back), and the horizontal shift register keeps shifting
during blanking, as in the reference design.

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
- Float vs fixed model (rows aligned three lines apart): mean |Δ| 0.44 / 0.43
  / 0.43 gray levels, max |Δ| 64 / 64 / 44 (street_A / B / C); the difference
  comes from the +16 rounding and 0..255 clipping after each pass.

> [!NOTE]
> Output rows 0..6 depend on the uninitialised line memory contents in
> hardware (warm-up), so the golden expected image marks them `0x55AAEE` and
> the testbench skips them. Two model runs with different memory initial
> contents differ only in rows 0..6 (7,105 pixels); rows 7 and up are
> independent of the initial contents.

Quartus 25.1, Cyclone V 5CEBA2F17C6. Both task 03 builds are shown against
task 01:

| Resource | Task 01 (lane) | Task 03 (unsigned) | Task 03 (signed) |
|---|---|---|---|
| ALMs | 167 / 9430 (2 %) | 270 / 9430 (3 %) | 213 / 9430 (2 %) |
| Registers | 403 | 317 | 317 |
| Block memory (M10K) | 18 / 176 (10 %) | 29 / 176 (16 %) | 29 / 176 (16 %) |
| Block memory bits | 126,976 | 184,320 | 184,320 |
| DSP blocks | 1 / 25 (4 %) | 0 / 25 (0 %) | 0 / 25 (0 %) |
| Pins | 63 / 128 (49 %) | 63 / 128 (49 %) | 63 / 128 (49 %) |
| Setup slack, input_clk | +4.641 ns | +2.301 ns | +2.929 ns |
| Setup slack, output_clk | +11.401 ns | +11.397 ns | +11.352 ns |

Remote lab, core current at 1.1 V. Power is for the signed build:

| Input scene | Task 01 | Task 03 (unsigned) | Task 03 (signed) | Power (signed) |
|---|---|---|---|---|
| motorway | 29.07 mA | 35.54 mA | 34.81 mA | 38.29 mW |
| rural road with 60 sign | 30.23 mA | 36.71 mA | 35.68 mA | 39.25 mW |
| motorway, overhead signs | 27.82 mA | 34.50 mA | 33.70 mA | 37.07 mW |
| motorway, Autobahnkreuz sign | 28.98 mA | 35.52 mA | 34.64 mA | 38.10 mW |

The signed build is about 5.7 mA above task 01 and within 1.7 mA of task 02.

## Signed arithmetic finding

> [!IMPORTANT]
> The taps are unsigned 8-bit inputs, so the sum needs explicit signed
> arithmetic. The first build, Task 03 (unsigned), evaluated the sum with
> Verilog `integer` variables: RTL simulation matched the golden data, but the
> synthesized hardware produced isolated wrong pixels in the remote lab
> (magenta and blue speckles on bright edges, 2,496 pixels in the motorway
> frame).

Task 03 (signed) rewrites `sharp_arith` with explicit `signed [15:0]` signals
for the taps and an arithmetic shift by 5. It gives the same simulation result,
a clean hardware output, 213 instead of 270 ALMs, setup slack of 2.929 instead
of 2.301 ns and 0.7 to 1.0 mA less core current. The screenshots and a
comparison crop of the unsigned build are in `docs/assets/signed_fix_before/`.

## Report

Compiled report: `docs/report.pdf`. Remote-lab screenshots: `docs/assets/`
(signed build) and `docs/assets/signed_fix_before/` (unsigned build).

## Credits

Original FIR filter design: Prof. Dr. Marco Winzker, Hochschule
Bonn-Rhein-Sieg, FPGA Vision Remote Lab (https://www.h-brs.de/de/fpga-vision-lab),
CC BY 4.0. Original repository: https://github.com/Marco-Winzker/FPGA-FIR-Filter.
