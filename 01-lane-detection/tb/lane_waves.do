# Wave setup for the full-frame lane testbench (lane_tb).
#
# In the Questa transcript, from 01-lane-detection/:
#     do tb/lane_waves.do
# or when Questa was started by Quartus from simulation/questa/:
#     do ../../tb/lane_waves.do
#
# The file ends with `run -all`, so it also works as the Quartus NativeLink
# setup script (Assignments > Settings > EDA Tool Settings > Simulation >
# NativeLink settings > Setup script). In that flow Quartus runs this script
# instead of its default add-wave/view/run commands.
#
# `make gui` loads this file automatically.
# To re-save your own layout: add/remove signals in the wave window, then run
# `write format wave -window .wave tb/lane_waves.do` in the transcript.

add wave -divider "inputs"
add wave /lane_tb/clk
add wave /lane_tb/reset_n
add wave /lane_tb/vs_in
add wave /lane_tb/hs_in
add wave /lane_tb/de_in
add wave -radix hex /lane_tb/r_in
add wave -radix hex /lane_tb/g_in
add wave -radix hex /lane_tb/b_in

add wave -divider "outputs"
add wave /lane_tb/vs_out
add wave /lane_tb/hs_out
add wave /lane_tb/de_out
add wave -radix hex /lane_tb/r_out
add wave -radix hex /lane_tb/g_out
add wave -radix hex /lane_tb/b_out
add wave /lane_tb/clk_o
add wave -radix hex /lane_tb/led

add wave -divider "scoreboard"
add wave -radix unsigned /lane_tb/x_pos
add wave -radix unsigned /lane_tb/y_pos
add wave -radix unsigned /lane_tb/seen
add wave -radix unsigned /lane_tb/mismatches

run -all
