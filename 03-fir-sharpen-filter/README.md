# 03 — FIR sharpening filter

Weeks 3 and 4: 2D FIR high-pass (sharpening) filter in Python / Octave
(simulation and coefficients), Verilog RTL implementation, self-checking
testbench, Quartus build and remote-lab test.

Status: started. The Python algorithm simulation and the coefficient design
are in `python/`; RTL, testbench, Quartus and report come next.

## Reference

Course reference: Marco Winzker's `FPGA-FIR-Filter` (VHDL, CC BY 4.0). The
design uses a 7-tap high-pass kernel `[1, 0, -9, 16, -9, 0, 1] / 32` added to
the original image (center tap 16 + 32 = 48), applied once vertically and
once horizontally. The hardware rounds with +16 and clips each pass to 0..255.

## Files so far

- `python/sharp_filter_coefficients.py` — windowed-sinc high-pass design
  (Octave `fir1(8, 0.5, 'high')` equivalent), fixed-point rounding (x32) and
  the sharpening kernel.
- `python/sharp_image_filter.py` — 2D sharpening simulation on a BMP image
  (vertical pass, then horizontal pass, float `[1, 0, -9, 48, -9, 0, 1] / 32`).
- `python/bmp24.py` — 24-bit BMP reader/writer (same as task 01).
- `assets/` — test images (1280x720).

## Quick run

```bash
python3 python/sharp_filter_coefficients.py
python3 python/sharp_image_filter.py assets/street_A.bmp sim/street_A_sharp.bmp
```

## Credits

Original FIR filter design: Prof. Dr. Marco Winzker, Hochschule
Bonn-Rhein-Sieg, FPGA Vision Remote Lab (https://www.h-brs.de/de/fpga-vision-lab),
CC BY 4.0. Original repository: https://github.com/Marco-Winzker/FPGA-FIR-Filter.
