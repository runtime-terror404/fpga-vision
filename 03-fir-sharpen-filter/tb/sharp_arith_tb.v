// sharp_arith_tb.v - checks the 7-tap FIR arithmetic against a reference
// expression (rounding +16, clipping 0..255): corner cases and random taps.

`timescale 1ns/1ps

module sharp_arith_tb;

    reg clk = 1'b0;
    always #5 clk = ~clk;

    reg  [7:0] tap_m3 = 0, tap_m2 = 0, tap_m1 = 0, tap_00 = 0;
    reg  [7:0] tap_p1 = 0, tap_p2 = 0, tap_p3 = 0;
    wire [7:0] data_out;

    sharp_arith duv (
        .clk(clk), .reset(1'b0),
        .tap_m3(tap_m3), .tap_m2(tap_m2), .tap_m1(tap_m1),
        .tap_00(tap_00),
        .tap_p1(tap_p1), .tap_p2(tap_p2), .tap_p3(tap_p3),
        .data_out(data_out)
    );

    integer seed = 32'h5EED1234;
    integer i, errors = 0;
    integer ref_sum;
    integer m3, m1, c0, p1, p3;
    reg [7:0] expected;

    task check;
        begin
            @(posedge clk);
            #1;
            // signed integer temporaries so negative terms keep their sign
            m3 = tap_m3;
            m1 = tap_m1;
            c0 = tap_00;
            p1 = tap_p1;
            p3 = tap_p3;
            ref_sum = (m3 + p3 + 48 * c0 - 9 * (m1 + p1) + 16) / 32;
            if (ref_sum < 0) ref_sum = 0;
            if (ref_sum > 255) ref_sum = 255;
            expected = ref_sum;
            if (data_out !== expected) begin
                errors = errors + 1;
                if (errors <= 10)
                    $display("FAIL m3=%0d m1=%0d c0=%0d p1=%0d p3=%0d: got %0d expected %0d",
                             tap_m3, tap_m1, tap_00, tap_p1, tap_p3, data_out, expected);
            end
        end
    endtask

    initial begin
        // corner cases: zero, flat 255, high saturation, low saturation,
        // rounding, single positive tap
        tap_m3 = 0;   tap_m2 = 0;   tap_m1 = 0;   tap_00 = 0;   tap_p1 = 0;   tap_p2 = 0;   tap_p3 = 0;   check;
        tap_m3 = 255; tap_m2 = 255; tap_m1 = 255; tap_00 = 255; tap_p1 = 255; tap_p2 = 255; tap_p3 = 255; check;
        tap_m3 = 0;   tap_m2 = 0;   tap_m1 = 0;   tap_00 = 255; tap_p1 = 0;   tap_p2 = 0;   tap_p3 = 0;   check;
        tap_m3 = 0;   tap_m2 = 0;   tap_m1 = 255; tap_00 = 0;   tap_p1 = 255; tap_p2 = 0;   tap_p3 = 0;   check;
        tap_m3 = 255; tap_m2 = 0;   tap_m1 = 0;   tap_00 = 0;   tap_p1 = 0;   tap_p2 = 0;   tap_p3 = 255; check;
        tap_m3 = 32;  tap_m2 = 0;   tap_m1 = 0;   tap_00 = 0;   tap_p1 = 0;   tap_p2 = 0;   tap_p3 = 0;   check;

        for (i = 0; i < 500; i = i + 1) begin
            tap_m3 = $random(seed);
            tap_m2 = $random(seed);
            tap_m1 = $random(seed);
            tap_00 = $random(seed);
            tap_p1 = $random(seed);
            tap_p2 = $random(seed);
            tap_p3 = $random(seed);
            check;
        end

        if (errors == 0) begin
            $display("sharp_arith_tb: ALL TESTS PASS");
            $finish;
        end else begin
            $display("sharp_arith_tb: %0d FAILURES", errors);
            $fatal(1, "sharp_arith_tb FAILED");
        end
    end

endmodule
