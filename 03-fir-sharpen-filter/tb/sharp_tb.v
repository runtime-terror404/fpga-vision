// sharp_tb.v - full-frame testbench for the Verilog FIR sharpening filter.
//
// Drives a 1280x720 RGB frame from the golden stimuli, captures the
// de_out pixels and compares them with the golden expected image
// (python/sharp_testbench.py runs the clock-level model sharp_fixed.py).
// Output rows 0..6 are skipped: the vertical filter still reads
// uninitialised line memories there (warm-up). Rows 7 and up are
// compared at every column.
//
// Usage (from 03-fir-sharpen-filter/):
//   vsim sharp_tb +STIM=sim/street_A_stimuli.hex \
//                 +EXPECTED=sim/street_A_expected.hex \
//                 +RESPONSE=sim/street_A_response.txt

`timescale 1ns/1ps

module sharp_tb;

    localparam X_SIZE  = 1280;
    localparam Y_SIZE  = 720;
    localparam PIXELS  = X_SIZE * Y_SIZE;
    localparam X_BLANK = 100;
    localparam TRAIL   = 1000;
    localparam WARMUP  = 7;

    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg        reset_n   = 1'b0;
    reg  [2:0] enable_in = 3'b111;
    reg        vs_in = 1'b0, hs_in = 1'b0, de_in = 1'b0;
    reg  [7:0] r_in = 8'h00, g_in = 8'h00, b_in = 8'h00;
    wire       vs_out, hs_out, de_out;
    wire [7:0] r_out, g_out, b_out;
    wire       clk_o;
    wire [2:0] led;

    sharp duv (
        .clk(clk), .reset_n(reset_n), .enable_in(enable_in),
        .vs_in(vs_in), .hs_in(hs_in), .de_in(de_in),
        .r_in(r_in), .g_in(g_in), .b_in(b_in),
        .vs_out(vs_out), .hs_out(hs_out), .de_out(de_out),
        .r_out(r_out), .g_out(g_out), .b_out(b_out),
        .clk_o(clk_o), .led(led)
    );

    reg [23:0] stim_mem [0:PIXELS-1];
    reg [23:0] exp_mem  [0:PIXELS-1];

    reg [8*512-1:0] stim_file, expected_file, response_file;
    integer f_resp;
    integer x_pos = 0, y_pos = 0, seen = 0, mismatches = 0;
    reg done = 1'b0;
    reg files_ready = 1'b0;
    integer yl, xl;
    reg [23:0] pix;
    reg in_questa_dir;

    // stimulus: 720p frame with simple sync timing (vs high for line 0 only)
    initial begin
        // Data directory: sim/ when run from the task directory (make run,
        // standalone Questa), ../../sim/ when Questa is started by Quartus
        // in simulation/questa/. +STIM/EXPECTED/RESPONSE override either.
        in_questa_dir = ($system("test -r sim/street_A_stimuli.hex") != 0);

        if (in_questa_dir) begin
            if (!$value$plusargs("STIM=%s", stim_file))
                stim_file = "../../sim/street_A_stimuli.hex";
            if (!$value$plusargs("EXPECTED=%s", expected_file))
                expected_file = "../../sim/street_A_expected.hex";
            if (!$value$plusargs("RESPONSE=%s", response_file))
                response_file = "../../sim/street_A_response.txt";
        end else begin
            if (!$value$plusargs("STIM=%s", stim_file))
                stim_file = "sim/street_A_stimuli.hex";
            if (!$value$plusargs("EXPECTED=%s", expected_file))
                expected_file = "sim/street_A_expected.hex";
            if (!$value$plusargs("RESPONSE=%s", response_file))
                response_file = "sim/street_A_response.txt";
        end
        files_ready = 1'b1;

        $readmemh(stim_file, stim_mem);
        $readmemh(expected_file, exp_mem);

        #50 reset_n = 1'b1;
        #50;

        for (yl = 0; yl < Y_SIZE; yl = yl + 1) begin
            vs_in = (yl == 0);
            hs_in = 1'b1;
            repeat (X_BLANK) @(negedge clk);

            hs_in = 1'b0;
            de_in = 1'b1;
            for (xl = 0; xl < X_SIZE; xl = xl + 1) begin
                pix  = stim_mem[yl*X_SIZE + xl];
                r_in = pix[23:16];
                g_in = pix[15:8];
                b_in = pix[7:0];
                @(negedge clk);
            end
            de_in = 1'b0;
            r_in = 8'h00; g_in = 8'h00; b_in = 8'h00;
        end

        repeat (TRAIL) @(negedge clk);
        done = 1'b1;
    end

    // capture and comparison
    initial begin
        wait (files_ready);
        f_resp = $fopen(response_file, "w");
        if (f_resp == 0) begin
            $display("ERROR: cannot open response file %0s", response_file);
            $finish;
        end
        $fwrite(f_resp, "# Output from verilog testbench\n");

        wait (hs_out == 1'b1);

        while (!done) begin
            @(negedge clk);
            if (de_out) begin
                if (y_pos >= WARMUP) begin
                    $fwrite(f_resp, "%02X %02X %02X\n", r_out, g_out, b_out);
                    if ({r_out, g_out, b_out} !== exp_mem[seen]) begin
                        mismatches = mismatches + 1;
                        if (mismatches <= 20)
                            $display("MISMATCH at x=%0d y=%0d: got %02X%02X%02X expected %02X%02X%02X",
                                     x_pos, y_pos, r_out, g_out, b_out,
                                     exp_mem[seen][23:16], exp_mem[seen][15:8],
                                     exp_mem[seen][7:0]);
                    end
                end else begin
                    // warm-up rows depend on uninitialised memories: not compared
                    $fwrite(f_resp, "FF FF FF\n");
                end
                seen = seen + 1;
                x_pos = x_pos + 1;
                if (x_pos == X_SIZE) begin
                    x_pos = 0;
                    y_pos = y_pos + 1;
                end
            end
        end

        $fclose(f_resp);

        if (seen != PIXELS)
            $display("WARNING: captured %0d pixels, expected %0d", seen, PIXELS);

        if (mismatches == 0)
            $display("Simulation completed, EVERYTHING OK (%0d pixels captured)", seen);
        else
            $display("Simulation completed, %0d MISMATCHES", mismatches);

        if (mismatches != 0)
            $fatal(1, "sharp_tb FAILED");
        $stop;
    end

endmodule
