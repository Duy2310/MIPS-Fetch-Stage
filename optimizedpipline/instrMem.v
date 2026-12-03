`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: instrMem
// Purpose: Instruction memory, loaded from a .mem file with $readmemb.
//          PC is a byte address, so slot = addr[31:2] (= PC / 4).
//
// HAZARD CHANGE: the program file is a parameter (INSTR_FILE) so the
// testbench can run different test programs on the same pipeline.
// Unused slots hold 0x80000000 (NOP).
//////////////////////////////////////////////////////////////////////////////////

module instrMem #(
    parameter INSTR_FILE = "prof_fwd.mem"
)(
    input  wire        clk,     // unused (required by skeleton)
    input  wire        rst,
    input  wire [31:0] addr,    // byte address from the PC
    output reg  [31:0] data
);

    reg [31:0] memory [0:63];
    integer i;

    initial begin
        for (i = 0; i < 64; i = i + 1)
            memory[i] = 32'h80000000;
        $readmemb(INSTR_FILE, memory);
    end

    always @(*) begin
        if (rst)
            data = 32'h80000000;
        else if (addr[31:2] < 64)
            data = memory[addr[31:2]];
        else
            data = 32'h80000000;
    end

endmodule
