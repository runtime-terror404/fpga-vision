// lane_g_matrix_tb.v - random + corner-case vectors against an integer
// golden model (Rec.709 x32 luminance 7R+23G+2B, signed Sobel sum, square)
// with a 3-cycle latency pipeline check.

`timescale 1ns/1ps

module lane_g_matrix_tb;

    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg         reset = 1'b1;
    reg  [23:0] p1a, p2, p1b, m1a, m2, m1b;
    wire [29:0] data_out;

    lane_g_matrix duv (
        .clk(clk), .reset(reset),
        .in_p1a(p1a), .in_p2(p2), .in_p1b(p1b),
        .in_m1a(m1a), .in_m2(m2), .in_m1b(m1b),
        .data_out(data_out)
    );

    function integer rgb2y;
        input [23:0] vec;
        begin
            rgb2y = 7*vec[23:16] + 23*vec[15:8] + 2*vec[7:0];
        end
    endfunction

    function integer golden_square;
        input [23:0] a, b, c, d, e, f;
        integer s;
        begin
            s = (rgb2y(a) + 2*rgb2y(b) + rgb2y(c))
              - (rgb2y(d) + 2*rgb2y(e) + rgb2y(f));
            golden_square = s * s;
        end
    endfunction

    integer errors = 0;
    integer i, seed, idx;
    integer hist [0:3];

    initial begin
        seed = 32'h5EED1234;
        p1a = 0; p2 = 0; p1b = 0; m1a = 0; m2 = 0; m1b = 0;
        @(negedge clk);
        @(negedge clk);
        reset = 1'b0;

        for (i = 0; i < 1500 + 3; i = i + 1) begin
            @(negedge clk);

            // output now belongs to the stimulus driven three cycles ago
            if (i >= 3) begin
                idx = (i - 3) & 3;
                if (data_out !== hist[idx]) begin
                    errors = errors + 1;
                    if (errors <= 10)
                        $display("FAIL at i=%0d: got %0d expected %0d",
                                 i, data_out, hist[idx]);
                end
            end

            if (i < 1500) begin
                case (i)
                    0: begin
                        p1a = 0; p2 = 0; p1b = 0;
                        m1a = 0; m2 = 0; m1b = 0;
                    end
                    1: begin
                        p1a = 24'hFFFFFF; p2 = 24'hFFFFFF; p1b = 24'hFFFFFF;
                        m1a = 24'hFFFFFF; m2 = 24'hFFFFFF; m1b = 24'hFFFFFF;
                    end
                    2: begin
                        p1a = 24'hFFFFFF; p2 = 24'hFFFFFF; p1b = 24'hFFFFFF;
                        m1a = 0; m2 = 0; m1b = 0;
                    end
                    3: begin
                        p1a = 0; p2 = 0; p1b = 0;
                        m1a = 24'hFFFFFF; m2 = 24'hFFFFFF; m1b = 24'hFFFFFF;
                    end
                    default: begin
                        p1a = $random(seed);
                        p2  = $random(seed);
                        p1b = $random(seed);
                        m1a = $random(seed);
                        m2  = $random(seed);
                        m1b = $random(seed);
                    end
                endcase
                hist[i & 3] = golden_square(p1a, p2, p1b, m1a, m2, m1b);
            end else begin
                p1a = 0; p2 = 0; p1b = 0; m1a = 0; m2 = 0; m1b = 0;
                hist[i & 3] = golden_square(0, 0, 0, 0, 0, 0);
            end
        end

        if (errors == 0) begin
            $display("lane_g_matrix_tb: ALL TESTS PASS (1500 vectors)");
            $finish;
        end else begin
            $display("lane_g_matrix_tb: %0d FAILURES", errors);
            $fatal(1, "lane_g_matrix_tb FAILED");
        end
    end

endmodule
