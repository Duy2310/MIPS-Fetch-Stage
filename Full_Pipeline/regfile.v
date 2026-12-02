`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: regfile
// Purpose: The 32 general-purpose MIPS registers ($0 - $31), each 32 bits.
//
//   READ  (always on, instant):  rs, rt  -> A_readdat1, B_readdat2
//   WRITE (on the clock tick):   if regwrite == 1, put writedata into reg[rd]
//
// 'rd' here = "which register to WRITE", wired to the Writeback stage.
// $0 is hardwired to 0, so writes to register 0 are ignored.
//
// FULL PIPELINE CHANGE: all registers start at 0 and reset to 0
// (per the assignment: "Reset the Regfile to 0's").
//////////////////////////////////////////////////////////////////////////////////

module regfile(
    input  wire        clk,
    input  wire        rst,         // reset: clear every register to 0
    input  wire        regwrite,    // 1 = write writedata into reg[rd]
    input  wire [4:0]  rs,          // read register 1 number (instr[25:21])
    input  wire [4:0]  rt,          // read register 2 number (instr[20:16])
    input  wire [4:0]  rd,          // register number to write (from WB)
    input  wire [31:0] writedata,   // value to write (from WB)
    output wire [31:0] A_readdat1,  // value in reg[rs]
    output wire [31:0] B_readdat2   // value in reg[rt]
);

    reg [31:0] registers [0:31];
    integer i;

    initial begin
        for (i = 0; i < 32; i = i + 1)
            registers[i] = 32'd0;
    end

    // WRITE: clocked
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1)
                registers[i] <= 32'd0;
        end
        else if (regwrite && rd != 5'd0) begin
            registers[rd] <= writedata;
        end
    end

    // READ: combinational
    assign A_readdat1 = registers[rs];
    assign B_readdat2 = registers[rt];

endmodule
