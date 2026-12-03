`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: execute
// Purpose: Execute stage: forwarding_unit, 2 forward_mux, adder, top_mux,
//          bottom_mux, alu_control, alu, ex_mem.
//
// HAZARD CHANGES:
//   + forwarding_unit + forward_mux A/B: the ALU operands come from
//     ID/EX, EX/MEM or MEM/WB, whichever holds the newest value.
//   + Forwarded B is also what goes to EX/MEM as the sw data
//     (so "add $14..." then "sw $14..." stores the right value).
//   + Branch target = NPC + (offset << 2). Real MIPS beq offsets count
//     INSTRUCTIONS, and our PC counts bytes, so the offset is shifted by 2.
//   + flush passed to EX/MEM for taken branches.
//////////////////////////////////////////////////////////////////////////////////

module execute(
    input wire clk,
    input wire rst,
    input wire flush,                  // taken branch (PCSrc)
    input wire [1:0]  ctlwb_in,
    input wire [2:0]  ctlm_in,
    input wire [31:0] npc,
    input wire [31:0] rdata1,
    input wire [31:0] rdata2,
    input wire [31:0] s_extend,
    input wire [4:0]  instr_2521,      // rs (NEW)
    input wire [4:0]  instr_2016,      // rt
    input wire [4:0]  instr_1511,      // rd
    input wire [1:0]  alu_op,
    input wire [5:0]  funct,
    input wire        alusrc,
    input wire        regdst,

    // forwarding sources (NEW)
    input wire        mem_wb_regwrite,
    input wire [4:0]  mem_wb_rd,
    input wire [31:0] mem_wb_data,     // Writeback mux output

    output wire [1:0]  ctlwb_out,
    output wire [2:0]  ctlm_out,
    output wire [31:0] adder_out,
    output wire        zero_out,
    output wire [31:0] alu_result_out,
    output wire [31:0] rdata2_out,
    output wire [4:0]  muxout_out,
    output wire [1:0]  forward_a,      // exposed for the waveform
    output wire [1:0]  forward_b
);

    wire [31:0] branch_address, alu_input_a, fwd_b, alu_input_b, alu_result;
    wire [4:0]  destination_register;
    wire [2:0]  alu_control_signal;
    wire        alu_zero;

    // ---------- Forwarding ----------
    forwarding_unit fu0 (
        .id_ex_rs(instr_2521),
        .id_ex_rt(instr_2016),
        .ex_mem_regwrite(ctlwb_out[1]),     // RegWrite of instr 1 ahead
        .ex_mem_rd(muxout_out),
        .mem_wb_regwrite(mem_wb_regwrite),
        .mem_wb_rd(mem_wb_rd),
        .forward_a(forward_a),
        .forward_b(forward_b)
    );

    forward_mux fmA (
        .id_ex_val(rdata1),
        .ex_mem_val(alu_result_out),
        .mem_wb_val(mem_wb_data),
        .sel(forward_a),
        .y(alu_input_a)
    );

    forward_mux fmB (
        .id_ex_val(rdata2),
        .ex_mem_val(alu_result_out),
        .mem_wb_val(mem_wb_data),
        .sel(forward_b),
        .y(fwd_b)
    );

    // ---------- Original Execute blocks ----------
    adder adder3 (
        .add_in1(npc),
        .add_in2({s_extend[29:0], 2'b00}),   // offset * 4
        .add_out(branch_address)
    );

    bottom_mux bottom_mux3 (
        .a(instr_1511),
        .b(instr_2016),
        .sel(regdst),
        .y(destination_register)
    );

    alu_control alu_control3 (
        .funct(funct),
        .aluop(alu_op),
        .select(alu_control_signal)
    );

    top_mux top_mux3 (
        .a(s_extend),
        .b(fwd_b),              // forwarded register value
        .alusrc(alusrc),
        .y(alu_input_b)
    );

    alu alu3 (
        .a(alu_input_a),        // forwarded register value
        .b(alu_input_b),
        .control(alu_control_signal),
        .result(alu_result),
        .zero(alu_zero)
    );

    ex_mem ex_mem3 (
        .clk(clk),
        .rst(rst),
        .flush(flush),
        .ctlwb_in(ctlwb_in),
        .ctlm_in(ctlm_in),
        .adder_in(branch_address),
        .zero_in(alu_zero),
        .alu_in(alu_result),
        .rdata2_in(fwd_b),      // forwarded store data
        .mux_in(destination_register),
        .ctlwb_out(ctlwb_out),
        .ctlm_out(ctlm_out),
        .adder_out(adder_out),
        .zero_out(zero_out),
        .alu_result_out(alu_result_out),
        .rdata2_out(rdata2_out),
        .muxout_out(muxout_out)
    );

endmodule
