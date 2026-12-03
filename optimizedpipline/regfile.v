`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: regfile
// Purpose: 32 x 32-bit MIPS registers. Reads combinational, writes on the clock.
//          $0 is hardwired to 0. Registers reset to 0.
//
// HAZARD CHANGE: write-first bypass ("write in the first half, read in the
// second half" from the textbook). If Writeback is writing the same register
// Decode is reading in the SAME cycle, Decode gets the new value immediately.
// This covers the hazard 3 instructions apart, which forwarding doesn't reach.
//////////////////////////////////////////////////////////////////////////////////

module regfile(
    input  wire        clk,
    input  wire        rst,
    input  wire        regwrite,
    input  wire [4:0]  rs,
    input  wire [4:0]  rt,
    input  wire [4:0]  rd,          // register to WRITE (from WB)
    input  wire [31:0] writedata,   // value to write (from WB)
    output wire [31:0] A_readdat1,
    output wire [31:0] B_readdat2
);

    reg [31:0] registers [0:31];
    integer i;

    initial begin
        for (i = 0; i < 32; i = i + 1)
            registers[i] = 32'd0;
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1)
                registers[i] <= 32'd0;
        end
        else if (regwrite && rd != 5'd0) begin
            registers[rd] <= writedata;
        end
    end

    // READ with bypass: same-cycle write wins
    assign A_readdat1 = (regwrite && rd != 5'd0 && rd == rs) ? writedata : registers[rs];
    assign B_readdat2 = (regwrite && rd != 5'd0 && rd == rt) ? writedata : registers[rt];

endmodule
