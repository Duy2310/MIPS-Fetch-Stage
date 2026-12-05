`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: writeback
// Purpose: Top-level Writeback (WB) stage. Takes the outputs of the MEM/WB
//          latch and produces the three signals the register file in Decode
//          needs to finish an instruction:
//
//   wb_reg_write  = RegWrite   (1 = write a register this cycle)
//   wb_write_reg  = MemWriteReg (which register, 5 bits, 0-31)
//   wb_write_data = WriteData  (what value, chosen by wb_mux)
//
//   MEM/WB latch --regwrite-----------------------------------> wb_reg_write
//                --mem_write_reg------------------------------> wb_write_reg
//                --read_data------+
//                --mem_alu_result-+--> [WB MUX] --write_data--> wb_write_data
//                --memtoreg--------------^
//
// There is no latch after Writeback: the register file inside Decode does
// the actual write on the next rising clock edge.
//////////////////////////////////////////////////////////////////////////////////

module writeback(
    // ---------- inputs (from the MEM/WB latch) ----------
    input  wire        regwrite,        // RegWrite
    input  wire        memtoreg,        // MemtoReg (mux select)
    input  wire [31:0] read_data,       // ReadData (from data memory)
    input  wire [31:0] mem_alu_result,  // Mem_ALU_Result
    input  wire [4:0]  mem_write_reg,   // MemWriteReg (destination register)

    // ---------- outputs (back to Decode's register file) ----------
    output wire        wb_reg_write,
    output wire [4:0]  wb_write_reg,
    output wire [31:0] wb_write_data
);

    wb_mux wb_mux5 (
        .read_data(read_data),
        .mem_alu_result(mem_alu_result),
        .memtoreg(memtoreg),
        .write_data(wb_write_data)
    );

    // Pass-through: these just travel back to Decode
    assign wb_reg_write = regwrite;
    assign wb_write_reg = mem_write_reg;

endmodule
