`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: mips_pipeline   (hazard-handling version)
// Purpose: 5-stage MIPS pipeline with:
//   1. Forwarding unit          (EX)  - fixes RAW data hazards with no stall
//   2. Load-use hazard detector (ID)  - 1 bubble only when forwarding can't help
//   3. Register file bypass     (ID)  - write-then-read in the same cycle
//   4. Branch flush             (IF/ID, ID/EX, EX/MEM) - predict-not-taken;
//      on a taken branch the 3 wrong-path instructions are squashed
//
//   fetch --[IF/ID]--> decode --[ID/EX]--> execute --[EX/MEM]--> MEMORY (MEM+WB)
//     ^  stall <-- hazard unit      forwarding unit <-- EX/MEM, MEM/WB results
//     +--- PCSrc / flush / branch target <-------------------+
//////////////////////////////////////////////////////////////////////////////////

module mips_pipeline #(
    parameter INSTR_FILE = "prof_fwd.mem"
)(
    input  wire        clk,
    input  wire        rst,

    // Debug outputs for the timing diagram
    output wire [31:0] pc_current,
    output wire [31:0] instr_in_id,
    output wire [31:0] alu_result_mem,
    output wire        stall,          // load-use bubble inserted
    output wire        flush,          // taken branch squash
    output wire [1:0]  forward_a,      // 00 none, 10 from EX/MEM, 01 from MEM/WB
    output wire [1:0]  forward_b,
    output wire        wb_regwrite,
    output wire [4:0]  wb_reg,
    output wire [31:0] wb_data
);

    // IF -> ID
    wire [31:0] if_id_instr, if_id_npc;

    // ID -> EX
    wire [1:0]  id_ex_wb;
    wire [2:0]  id_ex_mem;
    wire [3:0]  id_ex_execute;
    wire [31:0] id_ex_npc, id_ex_readdat1, id_ex_readdat2, id_ex_sign_ext;
    wire [4:0]  id_ex_rs, id_ex_rt, id_ex_rd;

    // EX -> MEM
    wire [1:0]  ex_mem_wb;
    wire [2:0]  ex_mem_m;
    wire [31:0] ex_mem_add_result, ex_mem_alu_result, ex_mem_rdata2;
    wire        ex_mem_zero;
    wire [4:0]  ex_mem_five_bit_muxout;

    // MEM/WB -> back
    wire        mem_pcsrc, mem_wb_regwrite, mem_wb_memtoreg;
    wire [31:0] mem_wb_read_data, mem_wb_alu_result, wb_write_data;
    wire [4:0]  mem_wb_write_reg;

    // ===================== FETCH =====================
    fetch #(.INSTR_FILE(INSTR_FILE)) IF_stage (
        .clk(clk),
        .rst(rst),
        .stall(stall),
        .ex_mem_pc_src(mem_pcsrc),
        .ex_mem_npc(ex_mem_add_result),
        .if_id_instr(if_id_instr),
        .if_id_npc(if_id_npc)
    );

    // ===================== DECODE =====================
    decode ID_stage (
        .clk(clk),
        .rst(rst),
        .flush(mem_pcsrc),
        .wb_reg_write(mem_wb_regwrite),
        .wb_write_reg_location(mem_wb_write_reg),
        .mem_wb_write_data(wb_write_data),
        .if_id_instr(if_id_instr),
        .if_id_npc(if_id_npc),
        .stall(stall),
        .id_ex_wb(id_ex_wb),
        .id_ex_mem(id_ex_mem),
        .id_ex_execute(id_ex_execute),
        .id_ex_npc(id_ex_npc),
        .id_ex_readdat1(id_ex_readdat1),
        .id_ex_readdat2(id_ex_readdat2),
        .id_ex_sign_ext(id_ex_sign_ext),
        .id_ex_instr_bits_25_21(id_ex_rs),
        .id_ex_instr_bits_20_16(id_ex_rt),
        .id_ex_instr_bits_15_11(id_ex_rd)
    );

    // ===================== EXECUTE =====================
    execute EX_stage (
        .clk(clk),
        .rst(rst),
        .flush(mem_pcsrc),
        .ctlwb_in(id_ex_wb),
        .ctlm_in(id_ex_mem),
        .npc(id_ex_npc),
        .rdata1(id_ex_readdat1),
        .rdata2(id_ex_readdat2),
        .s_extend(id_ex_sign_ext),
        .instr_2521(id_ex_rs),
        .instr_2016(id_ex_rt),
        .instr_1511(id_ex_rd),
        .alu_op(id_ex_execute[2:1]),
        .funct(id_ex_sign_ext[5:0]),
        .alusrc(id_ex_execute[0]),
        .regdst(id_ex_execute[3]),
        .mem_wb_regwrite(mem_wb_regwrite),
        .mem_wb_rd(mem_wb_write_reg),
        .mem_wb_data(wb_write_data),
        .ctlwb_out(ex_mem_wb),
        .ctlm_out(ex_mem_m),
        .adder_out(ex_mem_add_result),
        .zero_out(ex_mem_zero),
        .alu_result_out(ex_mem_alu_result),
        .rdata2_out(ex_mem_rdata2),
        .muxout_out(ex_mem_five_bit_muxout),
        .forward_a(forward_a),
        .forward_b(forward_b)
    );

    // ================ MEMORY + WRITEBACK ================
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

    assign pc_current     = IF_stage.pc_out;
    assign instr_in_id    = if_id_instr;
    assign alu_result_mem = ex_mem_alu_result;
    assign flush          = mem_pcsrc;
    assign wb_regwrite    = mem_wb_regwrite;
    assign wb_reg         = mem_wb_write_reg;
    assign wb_data        = wb_write_data;

endmodule
