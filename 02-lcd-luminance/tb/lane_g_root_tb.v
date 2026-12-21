// lane_g_root_tb.v - sweeps all 8192 ROM addresses and checks the closed
// form q[a] = max(0, 255 - floor(sqrt(8*a))) against the MIF-derived hex.

`timescale 1ns/1ps

module lane_g_root_tb;

    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg  [12:0] address = 13'd0;
    wire [7:0]  q;

    lane_g_root duv (
        .clock(clk), .address(address), .q(q)
    );

    function integer isqrt;
        input integer value;
        integer r;
        begin
            r = 0;
            while ((r + 1) * (r + 1) <= value)
                r = r + 1;
            isqrt = r;
        end
    endfunction

    integer a, root, expected, errors;

    initial begin
        errors = 0;
        for (a = 0; a < 8192; a = a + 1) begin
            @(negedge clk);
            address = a;
            @(negedge clk);   // posedge: address register
            @(negedge clk);   // posedge: output register
            root = isqrt(8 * a);
            expected = (root > 255) ? 0 : 255 - root;
            if (q !== expected[7:0]) begin
                errors = errors + 1;
                if (errors <= 10)
                    $display("FAIL addr %0d: got %0d expected %0d", a, q, expected);
            end
        end

        if (errors == 0) begin
            $display("lane_g_root_tb: ALL 8192 ADDRESSES PASS");
            $finish;
        end else begin
            $display("lane_g_root_tb: %0d FAILURES", errors);
            $fatal(1, "lane_g_root_tb FAILED");
        end
    end

endmodule
