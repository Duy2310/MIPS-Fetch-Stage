`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Testbench: tb_test1_prof
// Test 1: the provided full-pipeline program.
//
// Runs TWO copies of the pipeline side by side on the same clock:
//   nop_cpu : the provided program WITH NOPs   (prof_nop.mem = original instr.mem)
//   fwd_cpu : the same program with NO NOPs    (prof_fwd.mem)
//
// Both must end with $1 = 12, $2 = 2, $3 = 3. The testbench counts the clock
// cycle of each pipeline's last register write and prints PASS/FAIL + speedup.
// Cycle 1 = first rising edge after reset (15 ns).
//////////////////////////////////////////////////////////////////////////////////

module tb_test1_prof;

    reg clk, rst;

    // ---------------- NOP version ----------------
    wire [31:0] n_pc, n_instr, n_alu, n_wbdata;
    wire [1:0]  n_fa, n_fb;
    wire        n_stall, n_flush, n_wbwrite;
    wire [4:0]  n_wbreg;

    mips_pipeline #(.INSTR_FILE("prof_nop.mem")) nop_cpu (
        .clk(clk), .rst(rst),
        .pc_current(n_pc), .instr_in_id(n_instr), .alu_result_mem(n_alu),
        .stall(n_stall), .flush(n_flush), .forward_a(n_fa), .forward_b(n_fb),
        .wb_regwrite(n_wbwrite), .wb_reg(n_wbreg), .wb_data(n_wbdata)
    );

    // ---------------- Forwarding version ----------------
    wire [31:0] pc_current, instr_in_id, alu_result_mem, wb_data;
    wire [1:0]  forward_a, forward_b;
    wire        stall, flush, wb_regwrite;
    wire [4:0]  wb_reg;

    mips_pipeline #(.INSTR_FILE("prof_fwd.mem")) fwd_cpu (
        .clk(clk), .rst(rst),
        .pc_current(pc_current), .instr_in_id(instr_in_id), .alu_result_mem(alu_result_mem),
        .stall(stall), .flush(flush), .forward_a(forward_a), .forward_b(forward_b),
        .wb_regwrite(wb_regwrite), .wb_reg(wb_reg), .wb_data(wb_data)
    );

    // Registers to watch in the waveform
    wire [31:0] fwd_r1 = fwd_cpu.ID_stage.rf0.registers[1];
    wire [31:0] fwd_r2 = fwd_cpu.ID_stage.rf0.registers[2];
    wire [31:0] fwd_r3 = fwd_cpu.ID_stage.rf0.registers[3];
    wire [31:0] nop_r1 = nop_cpu.ID_stage.rf0.registers[1];
    wire [31:0] nop_r2 = nop_cpu.ID_stage.rf0.registers[2];
    wire [31:0] nop_r3 = nop_cpu.ID_stage.rf0.registers[3];

    // ---------------- Cycle counting ----------------
    integer cycle = 0, nop_done = 0, fwd_done = 0, errors = 0;

    always @(posedge clk) begin
        if (!rst) begin
            cycle = cycle + 1;
            if (n_wbwrite && n_wbreg != 0) nop_done = cycle;
            if (wb_regwrite && wb_reg != 0) begin
                fwd_done = cycle;
                $display("%t  [FWD] cycle %0d: WRITEBACK $%0d = %0d", $time, cycle, wb_reg, wb_data);
            end
        end
    end

    task check(input [8*16-1:0] name, input [31:0] got, input [31:0] exp);
        begin
            if (got === exp) $display("  PASS  %0s = %0d", name, got);
            else begin
                $display("  FAIL  %0s = %0d (expected %0d)", name, got, exp);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        $timeformat(-9, 0, " ns", 6);
        rst = 1;
        #10 rst = 0;
        #400;

        $display("\n===== TEST 1: provided program =====");
        $display("NOP version:");
        check("$1", nop_r1, 12); check("$2", nop_r2, 2); check("$3", nop_r3, 3);
        $display("Forwarding version (no NOPs):");
        check("$1", fwd_r1, 12); check("$2", fwd_r2, 2); check("$3", fwd_r3, 3);

        $display("\nCycles to finish (last writeback):");
        $display("  NOPs       : %0d cycles", nop_done);
        $display("  Forwarding : %0d cycles", fwd_done);
        $display("  Speedup    : %0d.%02dx", (nop_done * 100 / fwd_done) / 100,
                                              (nop_done * 100 / fwd_done) % 100);
        if (errors == 0) $display("\nTEST 1 PASSED\n");
        else             $display("\nTEST 1 FAILED (%0d errors)\n", errors);
        $finish;
    end

endmodule
