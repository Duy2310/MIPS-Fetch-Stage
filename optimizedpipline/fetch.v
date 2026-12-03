`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: fetch
// Purpose: Instruction Fetch stage: mux, pc, incrementer, instrMem, ifIdLatch.
//
// HAZARD CHANGES:
//   stall (from hazard unit): PC and IF/ID hold, so the stalled instruction
//         is fetched/decoded again next cycle.
//   ex_mem_pc_src (taken branch): PC loads the target AND IF/ID is flushed,
//         because the instruction fetched behind the branch is wrong-path.
//         A taken branch always wins over a stall.
//////////////////////////////////////////////////////////////////////////////////

module fetch #(
    parameter INSTR_FILE = "prof_fwd.mem"
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        stall,          // from hazard detection unit
    input  wire        ex_mem_pc_src,  // 1 = branch taken (also = flush)
    input  wire [31:0] ex_mem_npc,     // branch target
    output wire [31:0] if_id_instr,
    output wire [31:0] if_id_npc
);

    wire [31:0] pc_out, pc_mux, next_pc, instr_data;

    mux m0(
        .y(pc_mux),
        .a_true(ex_mem_npc),
        .b_false(next_pc),
        .sel(ex_mem_pc_src)
    );

    pc pc0(
        .clk(clk),
        .rst(rst),
        .pc_write(~stall | ex_mem_pc_src),   // hold on stall unless branching
        .pc_in(pc_mux),
        .pc_out(pc_out)
    );

    incrementer in0(
        .clk(clk),
        .rst(rst),
        .pcin(pc_out),
        .pcout(next_pc)
    );

    instrMem #(.INSTR_FILE(INSTR_FILE)) inMem0(
        .clk(clk),
        .rst(rst),
        .addr(pc_out),
        .data(instr_data)
    );

    ifIdLatch ifIdLatch0(
        .clk(clk),
        .rst(rst),
        .write(~stall),
        .flush(ex_mem_pc_src),
        .pc_in(next_pc),
        .instr_in(instr_data),
        .pc_out(if_id_npc),
        .instr_out(if_id_instr)
    );

endmodule
