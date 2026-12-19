// lane.v
//
// Top level (Verilog port of lane.vhd, M. Winzker, FPGA Vision Remote Lab).
// 720p video in/out at 74.25 MHz; output is the inverted Sobel magnitude.
// enable_in, led and clk_o match the reference design; enable_in is
// registered but not used by the processing (as in the reference).

module lane (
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
    reg [23:0] rgb_in;
    reg        vs_0, hs_0, de_0;
    wire       vs_1, hs_1, de_1;
    wire [23:0] rgb_out;

    // input registers for control and video signals
    always @(posedge clk) begin
        reset  <= ~reset_n;
        enable <= enable_in;
        vs_0   <= vs_in;
        hs_0   <= hs_in;
        de_0   <= de_in;
        rgb_in <= {r_in, g_in, b_in};
    end

    // signal processing
    lane_sobel sobel (
        .clk(clk), .reset(reset), .de_in(de_0),
        .data_in(rgb_in), .data_out(rgb_out)
    );

    // delay control signals to match the pipeline latency
    lane_sync #(.DELAY(7)) control (
        .clk(clk), .reset(reset),
        .vs_in(vs_0), .hs_in(hs_0), .de_in(de_0),
        .vs_out(vs_1), .hs_out(hs_1), .de_out(de_1)
    );

    // output registers; black outside active video
    always @(posedge clk) begin
        vs_out <= vs_1;
        hs_out <= hs_1;
        de_out <= de_1;

        if (de_1) begin
            r_out <= rgb_out[23:16];
            g_out <= rgb_out[15:8];
            b_out <= rgb_out[7:0];
        end else begin
            r_out <= 8'h00;
            g_out <= 8'h00;
            b_out <= 8'h00;
        end
    end

    // do not modify
    assign clk_o = clk;
    assign led   = 3'b000;

endmodule
