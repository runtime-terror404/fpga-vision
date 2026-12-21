// lane_sobel.v
//
// 3x3 window + Sobel magnitude (Verilog port of lane_sobel.vhd):
//   - two line memories produce the rows y-1 / y-2
//   - tap shift registers move the right taps to center/left
//   - one lane_g_matrix per Sobel direction; both squares are added,
//     shifted right by 15 and saturated to 13 bits
//   - the ROM returns 255 - sqrt(8*addr), giving inverted edge strength
//     replicated on R, G and B
//
// Luminance uses the Rec.709 (LED/LCD) weights scaled by 32 (7R + 23G + 2B),
// so the squared sums are divided by 2^15 instead of 2^13. That keeps the
// ROM address a = G^2/32 in the same 0..255 luminance scale, so the 8192x8
// ROM and the saturation point are unchanged from task 01.

module lane_sobel (
    input  wire        clk,
    input  wire        reset,
    input  wire        de_in,
    input  wire [23:0] data_in,
    output wire [23:0] data_out
);

    // 3x3 window taps; the current input pixel is the right-bottom tap
    reg  [23:0] tap_ct, tap_lt;
    reg  [23:0] tap_cc, tap_lc;
    reg  [23:0] tap_cb, tap_lb;
    wire [23:0] tap_rc, tap_rt;
    wire [23:0] tap_rb = data_in;

    // two line memories: rc is one line up, rt is two lines up
    lane_linemem mem_0 (
        .clk(clk), .reset(reset), .write_en(de_in),
        .data_in(tap_rb), .data_out(tap_rc)
    );

    lane_linemem mem_1 (
        .clk(clk), .reset(reset), .write_en(de_in),
        .data_in(tap_rc), .data_out(tap_rt)
    );

    // right -> center -> left shift registers
    always @(posedge clk) begin
        tap_ct <= tap_rt;
        tap_lt <= tap_ct;
        tap_cc <= tap_rc;
        tap_lc <= tap_cc;
        tap_cb <= tap_rb;
        tap_lb <= tap_cb;
    end

    wire [29:0] g_x_2;
    wire [29:0] g_y_2;

    // horizontal Sobel: right column minus left column
    lane_g_matrix g_x (
        .clk(clk), .reset(reset),
        .in_p1a(tap_rt), .in_p2(tap_rc), .in_p1b(tap_rb),
        .in_m1a(tap_lt), .in_m2(tap_lc), .in_m1b(tap_lb),
        .data_out(g_x_2)
    );

    // vertical Sobel: top row minus bottom row
    lane_g_matrix g_y (
        .clk(clk), .reset(reset),
        .in_p1a(tap_lt), .in_p2(tap_ct), .in_p1b(tap_rt),
        .in_m1a(tap_lb), .in_m2(tap_cb), .in_m1b(tap_rb),
        .data_out(g_y_2)
    );

    // one extra bit so the 30-bit squares can be added without overflow
    wire [30:0] g_2_sum = {1'b0, g_x_2} + {1'b0, g_y_2};

    reg [15:0] g_sum_2;
    reg [12:0] g2_limit;

    always @(posedge clk) begin
        g_sum_2 <= g_2_sum >> 15;           // (gx^2 + gy^2) / 32768
        if (g_sum_2 > 16'd8191)             // uses previous g_sum_2
            g2_limit <= 13'h1FFF;
        else
            g2_limit <= g_sum_2[12:0];
    end

    wire [7:0] lum_new;

    lane_g_root square_root (
        .clock(clk), .address(g2_limit), .q(lum_new)
    );

    assign data_out = {lum_new, lum_new, lum_new};

endmodule
