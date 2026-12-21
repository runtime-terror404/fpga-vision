// lane_sync.v
//
// Delay vs/hs/de by DELAY clock cycles (Verilog port of lane_sync.vhd).
// DELAY must be >= 2 (indexed part of the shift register) and must match
// the signal-processing pipeline latency; the top level uses 7.
// The reference design ignores reset here, and so does this module.

module lane_sync #(
    parameter DELAY = 7
) (
    input  wire clk,
    input  wire reset,        // unused in the reference design
    input  wire vs_in,
    input  wire hs_in,
    input  wire de_in,
    output wire vs_out,
    output wire hs_out,
    output wire de_out
);

    reg [DELAY-1:0] vs_delay;
    reg [DELAY-1:0] hs_delay;
    reg [DELAY-1:0] de_delay;

    always @(posedge clk) begin
        vs_delay <= {vs_delay[DELAY-2:0], vs_in};
        hs_delay <= {hs_delay[DELAY-2:0], hs_in};
        de_delay <= {de_delay[DELAY-2:0], de_in};
    end

    assign vs_out = vs_delay[DELAY-1];
    assign hs_out = hs_delay[DELAY-1];
    assign de_out = de_delay[DELAY-1];

endmodule
