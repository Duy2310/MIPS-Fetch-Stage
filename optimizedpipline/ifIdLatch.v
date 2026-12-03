`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: ifIdLatch
// Purpose: IF/ID pipeline register.
//
// HAZARD CHANGES:
//   write = 0 -> hold the current instruction (load-use stall)
//   flush = 1 -> replace the instruction with a NOP (taken branch: the
//                instruction fetched after the branch was the wrong path)
//
// NOP = 0x80000000 (same NOP as the provided program: its opcode is not
// R/LW/SW/BEQ, so control outputs all 0s and nothing happens).
//////////////////////////////////////////////////////////////////////////////////

module ifIdLatch(
    input  wire        clk,
    input  wire        rst,
    input  wire        write,      // 0 = stall (hold)
    input  wire        flush,      // 1 = squash to NOP
    input  wire [31:0] pc_in,
    input  wire [31:0] instr_in,
    output reg  [31:0] pc_out,
    output reg  [31:0] instr_out
);

    localparam NOP = 32'h80000000;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pc_out    <= 32'd0;
            instr_out <= NOP;
        end
        else if (flush) begin
            pc_out    <= 32'd0;
            instr_out <= NOP;
        end
        else if (write) begin
            pc_out    <= pc_in;
            instr_out <= instr_in;
        end
        // else: hold (stall)
    end

endmodule
