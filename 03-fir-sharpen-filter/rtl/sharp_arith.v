// sharp_arith.v
//
// 7-tap FIR filter arithmetic, 1 clock latency.
// Verilog port of sharp_arith.vhd (M. Winzker, FPGA Vision Remote Lab).
//
// Coefficients [1, 0, -9, 48, -9, 0, 1] / 32, rounded with +16 and clipped
// to 0..255:
//     sum = (tap_m3 + tap_p3 + 48*tap_00 - 9*(tap_m1 + tap_p1) + 16) / 32
// tap_m2 and tap_p2 have coefficient 0 and are kept to match the reference
// ports. reset is unused in the reference design.
//
// The taps are unsigned 8-bit ports, so they are widened to signed 16-bit
// values before the subtraction; otherwise the negative terms wrap around.
// The sum range is -4590..+12766. Scaling by 32 is an arithmetic shift; a
// negative sum clips to 0 either way.

module sharp_arith (
    input  wire       clk,
    input  wire       reset,        // unused in the reference design
    input  wire [7:0] tap_m3,
    input  wire [7:0] tap_m2,
    input  wire [7:0] tap_m1,
    input  wire [7:0] tap_00,
    input  wire [7:0] tap_p1,
    input  wire [7:0] tap_p2,
    input  wire [7:0] tap_p3,
    output reg  [7:0] data_out
);

    wire signed [15:0] m3 = {8'd0, tap_m3};
    wire signed [15:0] m1 = {8'd0, tap_m1};
    wire signed [15:0] c0 = {8'd0, tap_00};
    wire signed [15:0] p1 = {8'd0, tap_p1};
    wire signed [15:0] p3 = {8'd0, tap_p3};

    wire signed [15:0] sum = m3 + p3 + 48 * c0 - 9 * (m1 + p1) + 16;
    wire signed [15:0] scaled = sum >>> 5;

    always @(posedge clk) begin
        if (scaled > 16'sd255)
            data_out <= 8'd255;
        else if (scaled < 16'sd0)
            data_out <= 8'd0;
        else
            data_out <= scaled[7:0];
    end

endmodule
