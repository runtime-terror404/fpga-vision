// lane_g_root.v
//
// Square-root ROM. Contents identical to lane_g_root_IP (altsyncram) + .mif:
//
//   q[a] = 255 - floor(sqrt(8*a)),  saturating at 0 for a >= 8129
//
// Latency matches the altsyncram configuration in the reference design
// (outdata_reg_a = CLOCK0): the megafunction model has TWO clock cycles of
// read latency -- one address register and one output register (verified
// with rom_tb against altera_mf: q is still the old value after one clock).
// lane_g_root.hex is resolved relative to the simulator/project working
// directory, which is 01-lane-detection/ for both Questa and Quartus.

module lane_g_root (
    input  wire        clock,
    input  wire [12:0] address,
    output reg  [7:0]  q
);

    reg [7:0]  rom [0:8191];
    reg [12:0] address_reg;

    initial $readmemh("lane_g_root.hex", rom);

    always @(posedge clock) begin
        address_reg <= address;        // altsyncram address register
        q           <= rom[address_reg]; // altsyncram output register
    end

endmodule
