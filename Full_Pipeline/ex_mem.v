`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: ex_mem
// Purpose: EX/MEM pipeline latch. Handoff tray between Execute and Memory.
//          On each rising clock edge it saves everything Execute produced.
//
// ctlwb = {RegWrite, MemToReg}            (2 bits, for Writeback)
// ctlm  = {Branch, MemRead, MemWrite}     (3 bits, for Memory)
//
// FULL PIPELINE CHANGE: added rst so the latch starts at 0 instead of X.
//////////////////////////////////////////////////////////////////////////////////

module ex_mem(
    input wire clk,
    input wire rst,
    input wire [1:0]  ctlwb_in,
    input wire [2:0]  ctlm_in,
    input wire [31:0] adder_in,     // branch target address
    input wire        zero_in,      // ALU zero flag
    input wire [31:0] alu_in,       // ALU result
    input wire [31:0] rdata2_in,    // ReadData2 (the data for sw)
    input wire [4:0]  mux_in,       // destination register number

    output reg [1:0]  ctlwb_out,
    output reg [2:0]  ctlm_out,
    output reg [31:0] adder_out,
    output reg        zero_out,
    output reg [31:0] alu_result_out,
    output reg [31:0] rdata2_out,
    output reg [4:0]  muxout_out
);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ctlwb_out      <= 2'b0;
            ctlm_out       <= 3'b0;
            adder_out      <= 32'b0;
            zero_out       <= 1'b0;
            alu_result_out <= 32'b0;
            rdata2_out     <= 32'b0;
            muxout_out     <= 5'b0;
        end
        else begin
            ctlwb_out      <= ctlwb_in;
            ctlm_out       <= ctlm_in;
            adder_out      <= adder_in;
            zero_out       <= zero_in;
            alu_result_out <= alu_in;
            rdata2_out     <= rdata2_in;
            muxout_out     <= mux_in;
        end
    end

endmodule
