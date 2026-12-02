`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: mips_pipeline_tb
// Purpose: Testbench for the full pipeline (provided TB + debug signals).
//          Load instr.mem and data.mem, release reset, and just run the clock.
//
// Program (from instr.mem), NOP = 0x80000000:
//   0  lw  $1, 1($0)      $1 = DMEM[1] = 1
//   1  lw  $2, 2($0)      $2 = DMEM[2] = 2
//   2  lw  $3, 3($0)      $3 = DMEM[3] = 3
//   5  add $1, $1, $2     $1 = 1 + 2  = 3
//   9  add $1, $1, $3     $1 = 3 + 3  = 6
//   13 add $1, $1, $1     $1 = 6 + 6  = 12
//   18 add $1, $1, $0     $1 = 12 + 0 = 12
// The NOPs between instructions keep a result from being read before it is
// written back (no forwarding / hazard unit in this design).
//
// Expected final registers: $1 = 12 (0xC), $2 = 2, $3 = 3
//////////////////////////////////////////////////////////////////////////////////

module mips_pipeline_tb;

    reg clk;
    reg rst;

    wire [31:0] pc_current, instr_in_id, alu_result_mem, wb_data;
    wire        wb_regwrite;
    wire [4:0]  wb_reg;

    mips_pipeline uut (
        .clk(clk),
        .rst(rst),
        .pc_current(pc_current),
        .instr_in_id(instr_in_id),
        .alu_result_mem(alu_result_mem),
        .wb_regwrite(wb_regwrite),
        .wb_reg(wb_reg),
        .wb_data(wb_data)
    );

    // Peek inside the register file so $1, $2, $3 show up in the waveform
    wire [31:0] reg1 = uut.ID_stage.rf0.registers[1];
    wire [31:0] reg2 = uut.ID_stage.rf0.registers[2];
    wire [31:0] reg3 = uut.ID_stage.rf0.registers[3];

    initial begin
        clk = 0;
        forever #5 clk = ~clk;   // 10 ns clock period
    end

    initial begin
        $timeformat(-9, 0, " ns", 6);
        rst = 1;
        #10 rst = 0;
        #1000;
        $display("FINAL: $1 = %0d, $2 = %0d, $3 = %0d", reg1, reg2, reg3);
        $finish;
    end

    // Print every register write (shows in the Tcl Console)
    always @(posedge clk) begin
        if (!rst && wb_regwrite && wb_reg != 0)
            $display("%t: WRITEBACK $%0d = %0d", $time, wb_reg, wb_data);
    end

endmodule
