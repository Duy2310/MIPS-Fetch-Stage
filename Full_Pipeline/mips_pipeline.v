`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: mips_pipeline
// Purpose: The full 5-stage MIPS pipeline. Connects the 4 stage modules:
//
//   fetch  --[IF/ID]-->  decode  --[ID/EX]-->  execute  --[EX/MEM]-->  MEMORY (MEM + WB)
//     ^                    ^                                              |
//     |                    +----- RegWrite, MemWriteReg, WriteData -------+  (writeback)
//     +------------------------- PCSrc, Add_Result ---------------------------+  (branch)
//
// Only clk and rst come in. Everything else is internal, so the extra outputs
// below exist only to make the important values easy to see in the waveform.
//////////////////////////////////////////////////////////////////////////////////

module mips_pipeline(
    input  wire        clk,
    input  wire        rst,

    // Debug outputs (for the timing diagram)
    output wire [31:0] pc_current,     // current PC in Fetch
    output wire [31:0] instr_in_id,    // instruction in Decode (IF/ID)
    output wire [31:0] alu_result_mem, // ALU result in Memory (EX/MEM)
    output wire        wb_regwrite,    // Writeback: write a register?
    output wire [4:0]  wb_reg,         // Writeback: which register
    output wire [31:0] wb_data         // Writeback: what value
);

    // ---------------- IF -> ID ----------------
    wire [31:0] if_id_instr, if_id_npc;

    // ---------------- ID -> EX ----------------
    wire [1:0]  id_ex_wb;
    wire [2:0]  id_ex_mem;
    wire [3:0]  id_ex_execute;          // {RegDst, ALUOp1, ALUOp0, ALUSrc}
    wire [31:0] id_ex_npc, id_ex_readdat1, id_ex_readdat2, id_ex_sign_ext;
    wire [4:0]  id_ex_instr_bits_20_16, id_ex_instr_bits_15_11;

    // ---------------- EX -> MEM ----------------
    wire [1:0]  ex_mem_wb;
    wire [2:0]  ex_mem_m;               // {Branch, MemRead, MemWrite}
    wire [31:0] ex_mem_add_result, ex_mem_alu_result, ex_mem_rdata2;
    wire        ex_mem_zero;
    wire [4:0]  ex_mem_five_bit_muxout;

    // ---------------- MEM/WB -> back to ID and IF ----------------
    wire        mem_pcsrc;              // to Fetch mux select
    wire        mem_wb_regwrite;        // to regfile RegWrite
    wire        mem_wb_memtoreg;
    wire [31:0] mem_wb_read_data, mem_wb_alu_result;
    wire [4:0]  mem_wb_write_reg;       // to regfile Write Reg
    wire [31:0] wb_write_data;          // to regfile Write Data

    // ===================== STAGE 1: FETCH =====================
    fetch IF_stage (
        .clk(clk),
        .rst(rst),
        .ex_mem_pc_src(mem_pcsrc),         // branch taken? (from MEM AND gate)
        .ex_mem_npc(ex_mem_add_result),    // branch target (from EX/MEM)
        .if_id_instr(if_id_instr),
        .if_id_npc(if_id_npc)
    );

    // ===================== STAGE 2: DECODE =====================
    decode ID_stage (
        .clk(clk),
        .rst(rst),
        .wb_reg_write(mem_wb_regwrite),          // from Writeback
        .wb_write_reg_location(mem_wb_write_reg),// from Writeback
        .mem_wb_write_data(wb_write_data),       // from Writeback
        .if_id_instr(if_id_instr),
        .if_id_npc(if_id_npc),
        .id_ex_wb(id_ex_wb),
        .id_ex_mem(id_ex_mem),
        .id_ex_execute(id_ex_execute),
        .id_ex_npc(id_ex_npc),
        .id_ex_readdat1(id_ex_readdat1),
        .id_ex_readdat2(id_ex_readdat2),
        .id_ex_sign_ext(id_ex_sign_ext),
        .id_ex_instr_bits_20_16(id_ex_instr_bits_20_16),
        .id_ex_instr_bits_15_11(id_ex_instr_bits_15_11)
    );

    // ===================== STAGE 3: EXECUTE =====================
    execute EX_stage (
        .clk(clk),
        .rst(rst),
        .ctlwb_in(id_ex_wb),
        .ctlm_in(id_ex_mem),
        .npc(id_ex_npc),
        .rdata1(id_ex_readdat1),
        .rdata2(id_ex_readdat2),
        .s_extend(id_ex_sign_ext),
        .instr_2016(id_ex_instr_bits_20_16),
        .instr_1511(id_ex_instr_bits_15_11),
        .alu_op(id_ex_execute[2:1]),       // ALUOp1, ALUOp0
        .funct(id_ex_sign_ext[5:0]),       // funct = instr[5:0] = SignExtend[5:0]
        .alusrc(id_ex_execute[0]),         // ALUSrc
        .regdst(id_ex_execute[3]),         // RegDst
        .ctlwb_out(ex_mem_wb),
        .ctlm_out(ex_mem_m),
        .adder_out(ex_mem_add_result),
        .zero_out(ex_mem_zero),
        .alu_result_out(ex_mem_alu_result),
        .rdata2_out(ex_mem_rdata2),
        .muxout_out(ex_mem_five_bit_muxout)
    );

    // ================ STAGES 4 + 5: MEMORY + WRITEBACK ================
    MEMORY MEM_WB_stage (
        .clk(clk),
        .rst(rst),
        .wb_ctlout(ex_mem_wb),
        .branch(ex_mem_m[2]),
        .memread(ex_mem_m[1]),
        .memwrite(ex_mem_m[0]),
        .zero(ex_mem_zero),
        .alu_result(ex_mem_alu_result),
        .rdata2out(ex_mem_rdata2),
        .five_bit_muxout(ex_mem_five_bit_muxout),
        .MEM_PCSrc(mem_pcsrc),
        .MEM_WB_regwrite(mem_wb_regwrite),
        .MEM_WB_memtoreg(mem_wb_memtoreg),
        .read_data(mem_wb_read_data),
        .mem_alu_result(mem_wb_alu_result),
        .mem_write_reg(mem_wb_write_reg),
        .wb_write_data(wb_write_data)
    );

    // Debug outputs
    assign pc_current     = IF_stage.pc_out;
    assign instr_in_id    = if_id_instr;
    assign alu_result_mem = ex_mem_alu_result;
    assign wb_regwrite    = mem_wb_regwrite;
    assign wb_reg         = mem_wb_write_reg;
    assign wb_data        = wb_write_data;

endmodule
