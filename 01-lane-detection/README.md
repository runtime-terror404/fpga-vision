# 01: Lane detection (Sobel edge filter)

Course tasks for weeks 1 and 2:

- Week 1: simulate the lane-detection algorithm (Python model) and simulate the design with a self-checking testbench.
- Week 2: implement the algorithm on the FPGA (Verilog RTL), synthesize, and test in the FPGA Vision remote lab.

The original lecture design is VHDL (Prof. Dr. Marco Winzker, Hochschule Bonn-Rhein-Sieg, FPGA Vision Remote Lab, CC BY 4.0). This directory holds a Verilog implementation of the same circuit, a Python reference model, and self-checking testbenches. The pixel output is verified against the reference simulation and the course test images.

## Directory layout

| Path | Contents |
|---|---|
| `rtl/` | Verilog RTL (6 modules) |
| `tb/` | Questa testbenches: 4 module benches and the full-frame `lane_tb` |
| `python/` | Python reference models and golden-data generator |
| `assets/` | Input test images (`street_A/B/C.bmp`, 1280×720) |
| `docs/` | Report (`report.pdf`); diagrams and remote-lab screenshots in `docs/assets/` |
| `lane.qpf`, `lane.qsf`, `lane.sdc` | Quartus project (Cyclone V `5CEBA2F17C6`), pin assignments and 74.25 MHz timing constraints |
| `lane_g_root.hex` | ROM initialisation, converted from the reference MIF |
| `Makefile` | build, simulation and data-generation commands |
| `sim/` | generated simulation data and logs (not tracked) |

## Design

The pipeline takes one pixel per clock at 74.25 MHz (720p). It computes the Sobel magnitude of the luminance and outputs it inverted (dark edges on a white background) as grayscale RGB. `lane_sync` delays vs/hs/de by 7 clocks to match the processing latency.

![Lane detector top-level block diagram](docs/assets/lane_block_diagram.png)

Inside `lane_sobel`:

![lane_sobel block diagram](docs/assets/lane_sobel_diagram.png)

| Module | Role |
|---|---|
| `lane_linemem` | 1280×24 line buffer; the read pointer runs one address ahead of the write pointer, so a sample comes out 1279 writes later |
| `lane_g_matrix` | RGB→Y (`5R+9G+2B`), weighted Sobel sum, square; 3 pipeline stages |
| `lane_g_root` | 8192×8 square-root ROM, `q[a] = max(0, 255 − ⌊√(8a)⌋)`; 2-cycle read (address register + output register) |
| `lane_sync` | vs/hs/de delay, parameter `DELAY=7` |
| `lane_sobel` | 3×3 window, X/Y Sobel, `(gx²+gy²)>>13`, saturate to 8191, ROM lookup, grayscale out |
| `lane` | top level: input/output registers, black blanking, `clk_o`, `led` |

## Python reference model

Same arithmetic as the reference C programs (`lane_float.c`, `lane_fixed.c`, `lane_testbench.c`):

| Script | Purpose |
|---|---|
| `python/bmp24.py` | 24-bit BMP reader/writer (numpy) |
| `python/lane_float.py` | floating-point model (Rec.601 luminance, sqrt, /2, invert) |
| `python/lane_fixed.py` | fixed-point model, bit-exact with the RTL arithmetic |
| `python/lane_testbench.py` | golden generator for `tb/lane_tb.v` (fixed-point + 1-pixel shift, `0x55AAEE` border) |

## How to run

Requires Questa FSE (with Quartus 25.1), Python 3 with numpy, and Quartus Prime.

```bash
cd 01-lane-detection

make gen               # Python model -> sim/street_{A,B,C}_{stimuli,expected}.hex
make py                # Python float/fixed models -> sim/street_*_edge_{float,fixed}.bmp
make tb                # module testbenches (all PASS expected)
make run               # full-frame simulation vs golden (street_A)
make run SIM=street_B  # ... or street_B / street_C
make gui               # Questa GUI with the saved wave layout (tb/lane_waves.do)
make clean
```

Quartus:

```bash
quartus_sh --flow compile lane     # -> output_files/lane.sof
```

`lane.sof` goes to the FPGA Vision remote lab (Cyclone V board). The lab supplies the test image and returns the processed image plus a power measurement.

## Verification results

- Module testbenches pass: `lane_linemem_tb`, `lane_g_matrix_tb` (1500 vectors), `lane_g_root_tb` (all 8192 addresses), `lane_sync_tb` (delay 7).
- Full-frame simulation: 0 mismatches over 921,600 pixels for `street_A`, `street_B` and `street_C`, against the course golden data.
- The output pixel stream is identical to the original VHDL simulation response; only the hex letter case differs.
- The Python golden generator matches the C reference output (stimuli and expected) for all three images.
- Float vs fixed models: mean |Δ| 0.47 / 0.40 / 0.73 gray levels, max |Δ| 4 / 7 / 3 (street_A / B / C).
- Quartus 25.1, Cyclone V 5CEBA2F17C6: 167 ALMs (2 %), 403 registers, 18 M10K (10 %), 1 DSP, 126,976 block-memory bits. Setup slack at 74.25 MHz: +4.641 ns (input_clk) and +11.401 ns (output_clk).

## Credits

Original lane-detection design and test images: Prof. Dr. Marco Winzker, Hochschule Bonn-Rhein-Sieg, FPGA Vision Remote Lab (https://www.h-brs.de/de/fpga-vision-lab), CC BY 4.0. Original repository: https://github.com/Marco-Winzker/FPGA-Vision.
