# Verilog flow for the FPGA-Vision FIR sharpening filter (Quartus/Questa 25.1).
#
# Run from 03-fir-sharpen-filter/:
#   make                # full-frame sim, street_A vs golden expected
#   make SIM=street_B   # other test image (street_A/B/C)
#   make tb             # per-module testbenches
#   make gui            # Questa GUI with the saved wave layout (tb/sharp_waves.do)
#   make gen            # regenerate golden hex data with the Python model
#   make py             # run the Python float/fixed reference models
#   make clean
#
# Simulation requires the golden data under sim/, resolved relative to this
# directory.

VLOG ?= vlog
VSIM ?= vsim
VLIB ?= vlib
PYTHON ?= python3

SIM ?= street_A
IMAGES = street_A street_B street_C

RTL = rtl/sharp_linemem.v rtl/sharp_arith.v rtl/sharp_slice.v \
      rtl/sharp_control.v rtl/sharp.v
TBS = tb/sharp_linemem_tb.v tb/sharp_arith_tb.v tb/sharp_control_tb.v \
      tb/sharp_tb.v

.PHONY: all build run gui tb gen py clean

all: run

build:
	@if [ ! -d work ]; then $(VLIB) work; fi
	$(VLOG) -sv -quiet $(RTL) $(TBS)

run: build
	$(VSIM) -c -quiet -do "run -all; quit -f" sharp_tb \
	  +STIM=sim/$(SIM)_stimuli.hex +EXPECTED=sim/$(SIM)_expected.hex \
	  +RESPONSE=sim/$(SIM)_response.txt \
	  -wlf sim/$(SIM).wlf -l sim/$(SIM).log

gui: build
	$(VSIM) -gui -voptargs="+acc" -do tb/sharp_waves.do sharp_tb \
	  +STIM=sim/$(SIM)_stimuli.hex +EXPECTED=sim/$(SIM)_expected.hex \
	  +RESPONSE=sim/$(SIM)_response.txt \
	  -wlf sim/$(SIM).wlf -l sim/$(SIM).log

tb: build
	$(VSIM) -c -quiet -do "run -all; quit -f" sharp_linemem_tb \
	  -wlf sim/sharp_linemem_tb.wlf -l sim/sharp_linemem_tb.log
	$(VSIM) -c -quiet -do "run -all; quit -f" sharp_arith_tb \
	  -wlf sim/sharp_arith_tb.wlf -l sim/sharp_arith_tb.log
	$(VSIM) -c -quiet -do "run -all; quit -f" sharp_control_tb \
	  -wlf sim/sharp_control_tb.wlf -l sim/sharp_control_tb.log

gen:
	@mkdir -p sim
	@for img in $(IMAGES); do \
	  $(PYTHON) python/sharp_testbench.py assets/$$img.bmp sim || exit 1; \
	done

py:
	@mkdir -p sim
	@for img in $(IMAGES); do \
	  $(PYTHON) python/sharp_image_filter.py assets/$$img.bmp sim/$${img}_sharp_float.bmp || exit 1; \
	  $(PYTHON) python/sharp_fixed.py assets/$$img.bmp sim/$${img}_sharp_fixed.bmp || exit 1; \
	done

clean:
	rm -rf work modelsim.ini transcript
	rm -f sim/*.wlf sim/*.log sim/*_response.txt
