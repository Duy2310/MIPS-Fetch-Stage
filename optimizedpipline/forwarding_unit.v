`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: forwarding_unit   (NEW - Execute stage)
// Purpose: Detects RAW (read-after-write) data hazards and tells the ALU input
//          muxes to grab a result that hasn't been written to the register
//          file yet, instead of the stale value read in Decode.
//
// Analogy: instead of waiting for the cook to put the sauce back on the shelf
// (Writeback), the next cook grabs it straight off the counter.
//
// Forward select codes (same as Patterson & Hennessy, Sec. 4.7):
//   00 -> use the register file value (no hazard)
//   10 -> forward from EX/MEM  (result of the instruction 1 ahead)
//   01 -> forward from MEM/WB  (result of the instruction 2 ahead)
//
// EX/MEM has priority because it holds the NEWER value
// (e.g. add $1,$1,$2 ; add $1,$1,$3 ; add $1,$1,$1 -> use the most recent $1).
// Register $0 is never forwarded (it is always 0).
//////////////////////////////////////////////////////////////////////////////////

module forwarding_unit(
    input  wire [4:0] id_ex_rs,          // source reg 1 of the instr in EX
    input  wire [4:0] id_ex_rt,          // source reg 2 of the instr in EX
    input  wire       ex_mem_regwrite,   // instr 1 ahead writes a register?
    input  wire [4:0] ex_mem_rd,         // ...which one
    input  wire       mem_wb_regwrite,   // instr 2 ahead writes a register?
    input  wire [4:0] mem_wb_rd,         // ...which one
    output reg  [1:0] forward_a,         // select for ALU input A
    output reg  [1:0] forward_b          // select for ALU input B
);

    always @(*) begin
        // ---------- ALU input A (rs) ----------
        if (ex_mem_regwrite && (ex_mem_rd != 5'd0) && (ex_mem_rd == id_ex_rs))
            forward_a = 2'b10;                       // EX hazard
        else if (mem_wb_regwrite && (mem_wb_rd != 5'd0) && (mem_wb_rd == id_ex_rs))
            forward_a = 2'b01;                       // MEM hazard
        else
            forward_a = 2'b00;

        // ---------- ALU input B (rt) ----------
        if (ex_mem_regwrite && (ex_mem_rd != 5'd0) && (ex_mem_rd == id_ex_rt))
            forward_b = 2'b10;
        else if (mem_wb_regwrite && (mem_wb_rd != 5'd0) && (mem_wb_rd == id_ex_rt))
            forward_b = 2'b01;
        else
            forward_b = 2'b00;
    end

endmodule
