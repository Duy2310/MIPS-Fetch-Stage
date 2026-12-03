`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: wb_mux   (the Writeback stage)
// Purpose: Picks which value gets written back into the register file.
//
//   MemtoReg = 1 -> ReadData        (lw: the value loaded from memory)
//   MemtoReg = 0 -> Mem_ALU_Result  (add/R-type: the value the ALU computed)
//
// Output = WriteData -> Decode's register file (mem_wb_write_data).
// Same 32-bit 2-to-1 mux as the ones in Fetch and Execute.
//////////////////////////////////////////////////////////////////////////////////

module wb_mux(
    input  wire [31:0] read_data,       // from MEM/WB latch (memory value)
    input  wire [31:0] mem_alu_result,  // from MEM/WB latch (ALU value)
    input  wire        memtoreg,        // select
    output wire [31:0] write_data       // to Decode register file
);

    assign write_data = memtoreg ? read_data : mem_alu_result;

endmodule
