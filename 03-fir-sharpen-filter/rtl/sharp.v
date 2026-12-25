// sharp.v
//
// Top level (Verilog port of sharp.vhd, M. Winzker, FPGA Vision Remote Lab).
// 720p video in/out at 74.25 MHz; output is the 2D sharpened image.
// enable_in, led and clk_o match the reference design; enable_in is
// registered but not used by the processing (as in the reference).
// Outputs are not gated with de (the reference leaves the blanking
// branch commented out).

module sharp (
    input  wire        clk,
    input  wire        reset_n,
    input  wire [2:0]  enable_in,
    // video in
    input  wire        vs_in,
    input  wire        hs_in,
    input  wire        de_in,
    input  wire [7:0]  r_in,
    input  wire [7:0]  g_in,
    input  wire [7:0]  b_in,
    // video out
    output reg         vs_out,
    output reg         hs_out,
    output reg         de_out,
    output reg  [7:0]  r_out,
    output reg  [7:0]  g_out,
    output reg  [7:0]  b_out,
    // do not modify
    output wire        clk_o,
    output wire [2:0]  led
);

    reg        reset;
    reg [2:0]  enable;
    reg        vs_0, hs_0, de_0;
    reg [7:0]  r_0, g_0, b_0;
    wire       vs_1, hs_1, de_1;
    wire [7:0] r_1, g_1, b_1;

    // input registers for control and video signals
    always @(posedge clk) begin
        reset  <= ~reset_n;
        enable <= enable_in;
        vs_0   <= vs_in;
        hs_0   <= hs_in;
        de_0   <= de_in;
        r_0    <= r_in;
        g_0    <= g_in;
        b_0    <= b_in;
    end

    // per-channel 2D FIR filter
    sharp_slice r_slice (
        .clk(clk), .reset(reset), .de_in(de_0),
        .data_in(r_0), .data_out(r_1)
    );
    sharp_slice g_slice (
        .clk(clk), .reset(reset), .de_in(de_0),
        .data_in(g_0), .data_out(g_1)
    );
    sharp_slice b_slice (
        .clk(clk), .reset(reset), .de_in(de_0),
        .data_in(b_0), .data_out(b_1)
    );

    // delay control signals to match the pipeline latency
    sharp_control #(.DELAY(6)) control (
        .clk(clk), .reset(reset),
        .vs_in(vs_0), .hs_in(hs_0), .de_in(de_0),
        .vs_out(vs_1), .hs_out(hs_1), .de_out(de_1)
    );

    // output registers
    always @(posedge clk) begin
        vs_out <= vs_1;
        hs_out <= hs_1;
        de_out <= de_1;
        r_out  <= r_1;
        g_out  <= g_1;
        b_out  <= b_1;
    end

    // do not modify
    assign clk_o = clk;
    assign led   = 3'b000;

endmodule
