// lane_g_matrix.v
//
// Arithmetic for one Sobel direction (Verilog port of lane_g_matrix.vhd):
//
//   Y  = 5R + 9G + 2B                     (~16x the Rec.601 weights)
//   sum = Y(p1a) + 2*Y(p2) + Y(p1b)
//       - Y(m1a) - 2*Y(m2) - Y(m1b)
//   data_out = sum * sum
//
// Three pipeline stages: luminance -> sum -> square.
// Range: Y is 0..4080 (12 bit), sum is -16320..16320 (15 bit signed),
// sum*sum <= 266,342,400, which fits in 29 bits.

module lane_g_matrix (
    input  wire        clk,
    input  wire        reset,          // unused; kept for interface parity
    input  wire [23:0] in_p1a,
    input  wire [23:0] in_p2,
    input  wire [23:0] in_p1b,
    input  wire [23:0] in_m1a,
    input  wire [23:0] in_m2,
    input  wire [23:0] in_m1b,
    output reg  [28:0] data_out
);

    function [13:0] rgb2y;
        input [23:0] vec;
        begin
            rgb2y = 5*vec[23:16] + 9*vec[15:8] + 2*vec[7:0];
        end
    endfunction

    reg signed [13:0] lum_p1a, lum_p2, lum_p1b;
    reg signed [13:0] lum_m1a, lum_m2, lum_m1b;
    reg signed [14:0] sum;

    always @(posedge clk) begin
        lum_p1a <= rgb2y(in_p1a);
        lum_p2  <= rgb2y(in_p2);
        lum_p1b <= rgb2y(in_p1b);
        lum_m1a <= rgb2y(in_m1a);
        lum_m2  <= rgb2y(in_m2);
        lum_m1b <= rgb2y(in_m1b);

        sum <= lum_p1a + 2*lum_p2 + lum_p1b
             - lum_m1a - 2*lum_m2 - lum_m1b;

        data_out <= sum * sum;
    end

endmodule
