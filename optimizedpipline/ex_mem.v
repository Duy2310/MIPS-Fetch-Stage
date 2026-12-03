`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: ex_mem
// Purpose: EX/MEM pipeline register.
//
// HAZARD CHANGE: flush. When a branch in MEM is taken, the instruction
// currently in Execute is wrong-path, so its control bits are cleared as it
// enters EX/MEM (no register write, no memory write, no branch).
//////////////////////////////////////////////////////////////////////////////////

module ex_mem(
    input wire clk,
    input wire rst,
    input wire flush,
    input wire [1:0]  ctlwb_in,
    input wire [2:0]  ctlm_in,
    input wire [31:0] adder_in,
    input wire        zero_in,
    input wire [31:0] alu_in,
    input wire [31:0] rdata2_in,
    input wire [4:0]  mux_in,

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
            ctlwb_out <= 0; ctlm_out <= 0; adder_out <= 0; zero_out <= 0;
            alu_result_out <= 0; rdata2_out <= 0; muxout_out <= 0;
        end
        else begin
            ctlwb_out      <= flush ? 2'b0 : ctlwb_in;
            ctlm_out       <= flush ? 3'b0 : ctlm_in;
            adder_out      <= adder_in;
            zero_out       <= zero_in;
            alu_result_out <= alu_in;
            rdata2_out     <= rdata2_in;
            muxout_out     <= mux_in;
        end
    end

endmodule
