// sharp_control_tb.v - random vs/hs/de patterns; the outputs must equal
// the inputs delayed by DELAY cycles. Also verifies reset has no effect
// (as in the reference design).

`timescale 1ns/1ps

module sharp_control_tb;

    localparam DELAY = 6;

    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg reset = 1'b0;
    reg vs_in = 1'b0, hs_in = 1'b0, de_in = 1'b0;
    wire vs_out, hs_out, de_out;

    sharp_control #(.DELAY(DELAY)) duv (
        .clk(clk), .reset(reset),
        .vs_in(vs_in), .hs_in(hs_in), .de_in(de_in),
        .vs_out(vs_out), .hs_out(hs_out), .de_out(de_out)
    );

    reg [DELAY-1:0] vs_model, hs_model, de_model;
    integer i, seed, errors;

    initial begin
        errors   = 0;
        seed     = 32'h00C0FFEE;
        vs_model = 0;
        hs_model = 0;
        de_model = 0;

        for (i = 0; i < 400; i = i + 1) begin
            @(negedge clk);

            if (i >= DELAY + 1) begin
                if (vs_out !== vs_model[DELAY-1] ||
                    hs_out !== hs_model[DELAY-1] ||
                    de_out !== de_model[DELAY-1]) begin
                    errors = errors + 1;
                    if (errors <= 10)
                        $display("FAIL at cycle %0d: got %b%b%b expected %b%b%b",
                                 i, vs_out, hs_out, de_out,
                                 vs_model[DELAY-1], hs_model[DELAY-1],
                                 de_model[DELAY-1]);
                end
            end

            vs_in = $random(seed) & 1;
            hs_in = $random(seed) & 1;
            de_in = $random(seed) & 1;
            reset = ((i % 37) == 0);   // must be ignored by the design

            vs_model = {vs_model[DELAY-2:0], vs_in};
            hs_model = {hs_model[DELAY-2:0], hs_in};
            de_model = {de_model[DELAY-2:0], de_in};
        end

        if (errors == 0) begin
            $display("sharp_control_tb: ALL TESTS PASS (delay %0d)", DELAY);
            $finish;
        end else begin
            $display("sharp_control_tb: %0d FAILURES", errors);
            $fatal(1, "sharp_control_tb FAILED");
        end
    end

endmodule
