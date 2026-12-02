`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: MEMORY
// Purpose: Memory + Writeback stages. Combines AND, data_memory, mem_wb and
//          the Writeback mux (wb_mux).
//
//   AND:         PCSrc = Branch & Zero                       -> to Fetch
//   data_memory: lw reads DMEM[ALU_Result], sw writes ReadData2 into it
//   mem_wb:      MEM/WB latch, saves everything on the rising clock edge
//   wb_mux:      WriteData = MemtoReg ? ReadData : Mem_ALU_Result -> to Decode
//
// FULL PIPELINE CHANGE: added rst (passed to the MEM/WB latch).
//////////////////////////////////////////////////////////////////////////////////

module MEMORY (
    input  wire        clk,
    input  wire        rst,
    input  wire [1:0]  wb_ctlout,        // {RegWrite, MemtoReg}
    input  wire        branch,           // m_ctlout (Branch)
    input  wire        memread,
    input  wire        memwrite,
    input  wire        zero,
    input  wire [31:0] alu_result,       // ALU_Result
    input  wire [31:0] rdata2out,        // ReadData2_ex_mem
    input  wire [4:0]  five_bit_muxout,  // FiveBitMuxout
    output wire        MEM_PCSrc,        // PCSrc -> Fetch
    output wire        MEM_WB_regwrite,  // RegWrite -> Decode
    output wire        MEM_WB_memtoreg,  // MemtoReg -> WB mux
    output wire [31:0] read_data,        // ReadData (latched)
    output wire [31:0] mem_alu_result,   // Mem_ALU_Result (latched)
    output wire [4:0]  mem_write_reg,    // MemWriteReg -> Decode
    output wire [31:0] wb_write_data     // WriteData -> Decode
);
    wire [31:0] read_data_in;

    AND AND_4 (
        .membranch(branch),
        .zero(zero),
        .PCSrc(MEM_PCSrc)
    );

    data_memory data_memory4 (
        .clk(clk),
        .addr(alu_result),
        .write_data(rdata2out),
        .memread(memread),
        .memwrite(memwrite),
        .read_data(read_data_in)
    );

    mem_wb mem_wb4 (
        .clk(clk),
        .rst(rst),
        .control_wb_in(wb_ctlout),
        .read_data_in(read_data_in),
        .alu_result_in(alu_result),
        .write_reg_in(five_bit_muxout),
        .regwrite(MEM_WB_regwrite),
        .memtoreg(MEM_WB_memtoreg),
        .read_data(read_data),
        .mem_alu_result(mem_alu_result),
        .mem_write_reg(mem_write_reg)
    );

    wb_mux wb_mux5 (
        .read_data(read_data),
        .mem_alu_result(mem_alu_result),
        .memtoreg(MEM_WB_memtoreg),
        .write_data(wb_write_data)
    );
endmodule
