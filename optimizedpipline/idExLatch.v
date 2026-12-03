`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: idExLatch
// Purpose: ID/EX pipeline register.
//
// HAZARD CHANGES:
//   + instr_bits_25_21 (rs): the forwarding unit needs to know which register
//     the instruction in Execute reads.
//   + bubble: when 1 (load-use stall OR taken-branch flush), the control bits
//     are cleared to 0. The instruction becomes a "do nothing": no register
//     write, no memory access, no branch.
//
// Control bits: wb = {RegWrite, MemToReg}, mem = {Branch, MemRead, MemWrite},
//               ex = {RegDst, ALUOp1, ALUOp0, ALUSrc}
//////////////////////////////////////////////////////////////////////////////////

module idExLatch(
    input  wire        clk,
    input  wire        rst,
    input  wire        bubble,             // 1 = zero the control bits

    input  wire [1:0]  ctl_wb,
    input  wire [2:0]  ctl_mem,
    input  wire [3:0]  ctl_ex,
    input  wire [31:0] npc,
    input  wire [31:0] readdat1,
    input  wire [31:0] readdat2,
    input  wire [31:0] sign_ext,
    input  wire [4:0]  instr_bits_25_21,   // rs (NEW)
    input  wire [4:0]  instr_bits_20_16,   // rt
    input  wire [4:0]  instr_bits_15_11,   // rd

    output reg  [1:0]  wb_out,
    output reg  [2:0]  mem_out,
    output reg  [3:0]  ctl_out,
    output reg  [31:0] npc_out,
    output reg  [31:0] readdat1_out,
    output reg  [31:0] readdat2_out,
    output reg  [31:0] sign_ext_out,
    output reg  [4:0]  instr_bits_25_21_out,
    output reg  [4:0]  instr_bits_20_16_out,
    output reg  [4:0]  instr_bits_15_11_out
);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wb_out <= 0; mem_out <= 0; ctl_out <= 0;
            npc_out <= 0; readdat1_out <= 0; readdat2_out <= 0; sign_ext_out <= 0;
            instr_bits_25_21_out <= 0; instr_bits_20_16_out <= 0; instr_bits_15_11_out <= 0;
        end
        else begin
            // control: cleared when bubbling
            wb_out  <= bubble ? 2'b0 : ctl_wb;
            mem_out <= bubble ? 3'b0 : ctl_mem;
            ctl_out <= bubble ? 4'b0 : ctl_ex;
            // data: passes through either way (harmless once control is 0)
            npc_out              <= npc;
            readdat1_out         <= readdat1;
            readdat2_out         <= readdat2;
            sign_ext_out         <= sign_ext;
            instr_bits_25_21_out <= instr_bits_25_21;
            instr_bits_20_16_out <= instr_bits_20_16;
            instr_bits_15_11_out <= instr_bits_15_11;
        end
    end

endmodule
