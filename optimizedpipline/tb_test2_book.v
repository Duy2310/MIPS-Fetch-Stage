`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Testbench: tb_test2_book
// Test 2: hazard program built from the Patterson & Hennessy examples
//         (forwarding sequence, load-use, taken + not-taken branches).
//
// Runs TWO copies side by side:
//   nop_cpu : same program with NOPs between dependent instructions (book_nop.mem)
//   fwd_cpu : no NOPs, hardware handles hazards (book_fwd.mem)
//
// Expected: $1=5 $2=2 $3=3 $5=3 $6=4 $7=4 $8=8 $9=3 $10=1 $11=4
//           $12=2 $13=6 $14=4, $20=0 $21=0 (squashed), DMEM[12]=4
//////////////////////////////////////////////////////////////////////////////////

module tb_test2_book;

    reg clk, rst;

    // ---------------- NOP version ----------------
    wire [31:0] n_pc, n_instr, n_alu, n_wbdata;
    wire [1:0]  n_fa, n_fb;
    wire        n_stall, n_flush, n_wbwrite;
    wire [4:0]  n_wbreg;

    mips_pipeline #(.INSTR_FILE("book_nop.mem")) nop_cpu (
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

    mips_pipeline #(.INSTR_FILE("book_fwd.mem")) fwd_cpu (
        .clk(clk), .rst(rst),
        .pc_current(pc_current), .instr_in_id(instr_in_id), .alu_result_mem(alu_result_mem),
        .stall(stall), .flush(flush), .forward_a(forward_a), .forward_b(forward_b),
        .wb_regwrite(wb_regwrite), .wb_reg(wb_reg), .wb_data(wb_data)
    );

    // Registers to watch in the waveform (forwarding CPU)
    wire [31:0] r2  = fwd_cpu.ID_stage.rf0.registers[2];
    wire [31:0] r7  = fwd_cpu.ID_stage.rf0.registers[7];
    wire [31:0] r8  = fwd_cpu.ID_stage.rf0.registers[8];
    wire [31:0] r9  = fwd_cpu.ID_stage.rf0.registers[9];
    wire [31:0] r11 = fwd_cpu.ID_stage.rf0.registers[11];
    wire [31:0] r12 = fwd_cpu.ID_stage.rf0.registers[12];
    wire [31:0] r13 = fwd_cpu.ID_stage.rf0.registers[13];
    wire [31:0] r14 = fwd_cpu.ID_stage.rf0.registers[14];
    wire [31:0] r20 = fwd_cpu.ID_stage.rf0.registers[20];
    wire [31:0] r21 = fwd_cpu.ID_stage.rf0.registers[21];
    wire [31:0] dmem12 = fwd_cpu.MEM_WB_stage.data_memory4.DMEM[12];

    // ---------------- Cycle counting ----------------
    integer cycle = 0, nop_done = 0, fwd_done = 0, errors = 0;
    integer stalls = 0, flushes = 0;
    integer i;
    reg [31:0] expected [0:31];

    always @(posedge clk) begin
        if (!rst) begin
            cycle = cycle + 1;
            if (n_wbwrite && n_wbreg != 0) nop_done = cycle;
            if (stall) stalls = stalls + 1;
            if (flush) flushes = flushes + 1;
            if (wb_regwrite && wb_reg != 0) begin
                fwd_done = cycle;
                $display("%t  [FWD] cycle %0d: WRITEBACK $%0d = %0d", $time, cycle, wb_reg, wb_data);
            end
        end
    end

    task check_cpu(input integer which);   // 0 = nop_cpu, 1 = fwd_cpu
        reg [31:0] got;
        begin
            for (i = 1; i < 32; i = i + 1) begin
                got = which ? fwd_cpu.ID_stage.rf0.registers[i]
                            : nop_cpu.ID_stage.rf0.registers[i];
                if (got !== expected[i]) begin
                    $display("  FAIL  $%0d = %0d (expected %0d)", i, got, expected[i]);
                    errors = errors + 1;
                end
            end
            got = which ? fwd_cpu.MEM_WB_stage.data_memory4.DMEM[12]
                        : nop_cpu.MEM_WB_stage.data_memory4.DMEM[12];
            if (got !== 32'd4) begin
                $display("  FAIL  DMEM[12] = %0d (expected 4)", got);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        for (i = 0; i < 32; i = i + 1) expected[i] = 0;
        expected[1] = 5;  expected[2] = 2;  expected[3] = 3;  expected[5] = 3;
        expected[6] = 4;  expected[7] = 4;  expected[8] = 8;  expected[9] = 3;
        expected[10] = 1; expected[11] = 4; expected[12] = 2; expected[13] = 6;
        expected[14] = 4; // $20, $21 stay 0

        $timeformat(-9, 0, " ns", 6);
        rst = 1;
        #10 rst = 0;
        #600;

        $display("\n===== TEST 2: book hazard program =====");
        $display("Checking all 31 registers + DMEM[12] on both CPUs...");
        check_cpu(0);
        check_cpu(1);
        $display("  Forwarding CPU: $2=%0d $7=%0d $8=%0d $9=%0d $11=%0d $12=%0d $13=%0d $14=%0d $20=%0d $21=%0d DMEM[12]=%0d",
                 r2, r7, r8, r9, r11, r12, r13, r14, r20, r21, dmem12);

        $display("\nCycles to finish (last writeback):");
        $display("  NOPs       : %0d cycles", nop_done);
        $display("  Forwarding : %0d cycles  (%0d load-use stall, %0d branch flush)",
                 fwd_done, stalls, flushes);
        $display("  Speedup    : %0d.%02dx", (nop_done * 100 / fwd_done) / 100,
                                              (nop_done * 100 / fwd_done) % 100);
        if (errors == 0) $display("\nTEST 2 PASSED\n");
        else             $display("\nTEST 2 FAILED (%0d errors)\n", errors);
        $finish;
    end

endmodule
