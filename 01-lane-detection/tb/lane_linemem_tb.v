// lane_linemem_tb.v - checks the 1280x24 line memory.
// After accepted write n, data_out holds the sample written 1279 writes ago
// (read pointer runs one address ahead of the write pointer).

`timescale 1ns/1ps

module lane_linemem_tb;

    reg         clk = 1'b0;
    always #5 clk = ~clk;

    reg         reset    = 1'b1;
    reg         write_en = 1'b0;
    reg  [23:0] data_in  = 24'h0;
    wire [23:0] data_out;

    lane_linemem duv (
        .clk(clk), .reset(reset), .write_en(write_en),
        .data_in(data_in), .data_out(data_out)
    );

    integer errors = 0;
    integer w = 0;
    integer k;
    reg [23:0] held;

    initial begin
        @(negedge clk);
        @(negedge clk);
        reset = 1'b0;

        // Phase 1: continuous writes
        for (k = 1; k <= 1300; k = k + 1) begin
            w = k;
            data_in  = w[23:0];
            write_en = 1'b1;
            @(negedge clk);
            if (w >= 1280 && data_out !== (w - 1279)) begin
                errors = errors + 1;
                if (errors <= 10)
                    $display("FAIL phase1: after write %0d got %0d expected %0d",
                             w, data_out, w - 1279);
            end
        end
        held = data_out;

        // Phase 2: write_en low freezes the output
        write_en = 1'b0;
        repeat (5) begin
            @(negedge clk);
            if (data_out !== held) begin
                errors = errors + 1;
                if (errors <= 10)
                    $display("FAIL phase2: output changed while write_en=0");
            end
        end

        // Phase 3: resume; the delay counts accepted writes only
        for (k = 1; k <= 300; k = k + 1) begin
            w = w + 1;
            data_in  = w[23:0];
            write_en = 1'b1;
            @(negedge clk);
            if (data_out !== (w - 1279)) begin
                errors = errors + 1;
                if (errors <= 10)
                    $display("FAIL phase3: after write %0d got %0d expected %0d",
                             w, data_out, w - 1279);
            end
        end

        // Phase 4: synchronous reset restarts the address counters
        reset    = 1'b1;
        write_en = 1'b0;
        @(negedge clk);
        reset = 1'b0;
        w = 0;
        for (k = 1; k <= 1300; k = k + 1) begin
            w = k;
            data_in  = w[23:0];
            write_en = 1'b1;
            @(negedge clk);
            if (w >= 1280 && data_out !== (w - 1279)) begin
                errors = errors + 1;
                if (errors <= 10)
                    $display("FAIL phase4: after write %0d got %0d expected %0d",
                             w, data_out, w - 1279);
            end
        end

        if (errors == 0) begin
            $display("lane_linemem_tb: ALL TESTS PASS");
            $finish;
        end else begin
            $display("lane_linemem_tb: %0d FAILURES", errors);
            $fatal(1, "lane_linemem_tb FAILED");
        end
    end

endmodule
