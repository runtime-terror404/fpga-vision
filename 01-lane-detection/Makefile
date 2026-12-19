# Verilog flow for the FPGA-Vision lane detector (Quartus/Questa 25.1).
#
# Run from 01-lane-detection/:
#   make                # full-frame sim, street_A vs golden expected
#   make SIM=street_B   # other test image (street_A/B/C)
#   make tb             # per-module testbenches
#   make gui            # Questa GUI with the saved wave layout (tb/lane_waves.do)
#   make gen            # regenerate golden hex data with the Python model
#   make py             # run the Python float/fixed reference models
#   make clean
#
# Simulation requires the ROM init file lane_g_root.hex and the golden
# data under sim/, both resolved relative to this directory.

VLOG ?= vlog
VSIM ?= vsim
VLIB ?= vlib
PYTHON ?= python3

SIM ?= street_A
IMAGES = street_A street_B street_C

RTL = rtl/lane_linemem.v rtl/lane_g_matrix.v rtl/lane_g_root.v \
      rtl/lane_sync.v rtl/lane_sobel.v rtl/lane.v
TBS = tb/lane_linemem_tb.v tb/lane_g_matrix_tb.v tb/lane_g_root_tb.v \
      tb/lane_sync_tb.v tb/lane_tb.v

.PHONY: all build run gui tb gen py clean

all: run

build:
	@if [ ! -d work ]; then $(VLIB) work; fi
	$(VLOG) -sv -quiet $(RTL) $(TBS)

run: build
	$(VSIM) -c -quiet -do "run -all; quit -f" lane_tb \
	  +STIM=sim/$(SIM)_stimuli.hex +EXPECTED=sim/$(SIM)_expected.hex \
	  +RESPONSE=sim/$(SIM)_response.txt \
	  -wlf sim/$(SIM).wlf -l sim/$(SIM).log

gui: build
	$(VSIM) -gui -voptargs="+acc" -do tb/lane_waves.do lane_tb \
	  +STIM=sim/$(SIM)_stimuli.hex +EXPECTED=sim/$(SIM)_expected.hex \
	  +RESPONSE=sim/$(SIM)_response.txt \
	  -wlf sim/$(SIM).wlf -l sim/$(SIM).log

tb: build
	$(VSIM) -c -quiet -do "run -all; quit -f" lane_linemem_tb \
	  -wlf sim/lane_linemem_tb.wlf -l sim/lane_linemem_tb.log
	$(VSIM) -c -quiet -do "run -all; quit -f" lane_g_matrix_tb \
	  -wlf sim/lane_g_matrix_tb.wlf -l sim/lane_g_matrix_tb.log
	$(VSIM) -c -quiet -do "run -all; quit -f" lane_g_root_tb \
	  -wlf sim/lane_g_root_tb.wlf -l sim/lane_g_root_tb.log
	$(VSIM) -c -quiet -do "run -all; quit -f" lane_sync_tb \
	  -wlf sim/lane_sync_tb.wlf -l sim/lane_sync_tb.log

gen:
	@mkdir -p sim
	@for img in $(IMAGES); do \
	  $(PYTHON) python/lane_testbench.py assets/$$img.bmp sim || exit 1; \
	done

py:
	@mkdir -p sim
	@for img in $(IMAGES); do \
	  $(PYTHON) python/lane_float.py assets/$$img.bmp sim/$${img}_edge_float.bmp || exit 1; \
	  $(PYTHON) python/lane_fixed.py assets/$$img.bmp sim/$${img}_edge_fixed.bmp || exit 1; \
	done

clean:
	rm -rf work modelsim.ini transcript
	rm -f sim/*.wlf sim/*.log sim/*_response.txt
