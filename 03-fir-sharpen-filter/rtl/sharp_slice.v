// sharp_slice.v
//
// One colour channel of the 2D sharpening filter.
// Verilog port of sharp_slice.vhd (M. Winzker, FPGA Vision Remote Lab).
//
// Vertical pass: data_in enters a chain of 6 line memories; v_tap(0..6)
// feed sharp_arith with the center tap three lines back (tap_00 =
// v_tap(3)). Horizontal pass: v_out is shifted through a 7-tap register
// chain h_tap that shifts on every clock (not gated by de_in, as in the
// reference design) and feeds a second sharp_arith.

module sharp_slice (
    input  wire       clk,
    input  wire       reset,
    input  wire       de_in,
    input  wire [7:0] data_in,
    output wire [7:0] data_out
);

    wire [7:0] v_tap0 = data_in;
    wire [7:0] v_tap1, v_tap2, v_tap3, v_tap4, v_tap5, v_tap6;
    wire [7:0] v_out;

    sharp_linemem mem0 (.clk(clk), .reset(reset), .write_en(de_in),
                        .data_in(v_tap0), .data_out(v_tap1));
    sharp_linemem mem1 (.clk(clk), .reset(reset), .write_en(de_in),
                        .data_in(v_tap1), .data_out(v_tap2));
    sharp_linemem mem2 (.clk(clk), .reset(reset), .write_en(de_in),
                        .data_in(v_tap2), .data_out(v_tap3));
    sharp_linemem mem3 (.clk(clk), .reset(reset), .write_en(de_in),
                        .data_in(v_tap3), .data_out(v_tap4));
    sharp_linemem mem4 (.clk(clk), .reset(reset), .write_en(de_in),
                        .data_in(v_tap4), .data_out(v_tap5));
    sharp_linemem mem5 (.clk(clk), .reset(reset), .write_en(de_in),
                        .data_in(v_tap5), .data_out(v_tap6));

    sharp_arith ver_filt (
        .clk(clk), .reset(reset),
        .tap_m3(v_tap0), .tap_m2(v_tap1), .tap_m1(v_tap2), .tap_00(v_tap3),
        .tap_p1(v_tap4), .tap_p2(v_tap5), .tap_p3(v_tap6),
        .data_out(v_out)
    );

    reg [7:0] h_tap0, h_tap1, h_tap2, h_tap3, h_tap4, h_tap5, h_tap6;

    always @(posedge clk) begin
        h_tap0 <= v_out;
        h_tap1 <= h_tap0;
        h_tap2 <= h_tap1;
        h_tap3 <= h_tap2;
        h_tap4 <= h_tap3;
        h_tap5 <= h_tap4;
        h_tap6 <= h_tap5;
    end

    sharp_arith hor_filt (
        .clk(clk), .reset(reset),
        .tap_m3(h_tap0), .tap_m2(h_tap1), .tap_m1(h_tap2), .tap_00(h_tap3),
        .tap_p1(h_tap4), .tap_p2(h_tap5), .tap_p3(h_tap6),
        .data_out(data_out)
    );

endmodule
