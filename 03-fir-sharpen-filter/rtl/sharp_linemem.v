// sharp_linemem.v
//
// 1280 x 8-bit line memory (one colour channel, one video line).
// Verilog port of sharp_linemem.vhd (M. Winzker, FPGA Vision Remote Lab).
//
// Same addressing scheme as lane_linemem.v: the read address runs one
// address ahead of the write address, so a sample written at accepted
// write index n appears on data_out at index n+1279. Address updates are
// gated by write_en, which must be the line's data-enable. Reset is
// synchronous, active high.

module sharp_linemem (
    input  wire       clk,
    input  wire       reset,
    input  wire       write_en,
    input  wire [7:0] data_in,
    output reg  [7:0] data_out
);

    reg [7:0] ram [0:1279];
    reg [10:0] wr_address;
    reg [10:0] rd_address;

    always @(posedge clk) begin
        if (write_en) begin
            data_out <= ram[rd_address];
            ram[wr_address] <= data_in;
        end

        if (reset) begin
            wr_address <= 11'd0;
            rd_address <= 11'd1;
        end else if (write_en) begin
            wr_address <= rd_address;
            if (rd_address == 11'd1279)
                rd_address <= 11'd0;
            else
                rd_address <= rd_address + 11'd1;
        end
    end

endmodule
