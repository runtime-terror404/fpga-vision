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

    // signed integer temporaries so negative terms keep their sign
    integer m3, m1, c0, p1, p3, sum;

    always @(posedge clk) begin
        m3 = tap_m3;
        m1 = tap_m1;
        c0 = tap_00;
        p1 = tap_p1;
        p3 = tap_p3;
        sum = (m3 + p3 + 48 * c0 - 9 * (m1 + p1) + 16) / 32;

        if (sum > 255)
            data_out <= 8'd255;
        else if (sum < 0)
            data_out <= 8'd0;
        else
            data_out <= sum;
    end

endmodule
