`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: instrMem
// Purpose: Instruction memory. Give it an address, it returns the 32-bit
//          instruction stored there.
//
// FULL PIPELINE CHANGE: the program is now loaded from instr.mem with
// $readmemb. Each line of the file is one instruction, stored in consecutive
// slots (0, 1, 2, ...). The PC is a BYTE address (0, 4, 8, ...), so we use
// addr[31:2] (= addr / 4) to turn it into a slot number:
//   PC 0x00 -> slot 0, PC 0x04 -> slot 1, PC 0x14 -> slot 5, ...
//
// 2^32 words would be 16 GB, which the simulator can't allocate, so we use
// 64 words. Unused slots hold 0x80000000, the same "do nothing" instruction
// the provided program uses as a NOP (opcode 100000 -> control outputs 0s).
//
// Read is combinational: data updates as soon as addr changes.
//////////////////////////////////////////////////////////////////////////////////

module instrMem(
    input  wire        clk,     // unused (required by skeleton)
    input  wire        rst,     // when high, output 0
    input  wire [31:0] addr,    // byte address from the PC
    output reg  [31:0] data     // instruction at that address
);

    reg [31:0] memory [0:63];   // 64 instructions, 32 bits each
    integer i;

    initial begin
        for (i = 0; i < 64; i = i + 1)
            memory[i] = 32'h80000000;          // NOP everywhere first
        $readmemb("instr.mem", memory, 0, 23);        // then load the program
    end

    always @(*) begin
        if (rst)
            data = 32'h00000000;
        else if (addr[31:2] < 64)
            data = memory[addr[31:2]];         // byte address / 4 = slot
        else
            data = 32'h80000000;
    end

endmodule
