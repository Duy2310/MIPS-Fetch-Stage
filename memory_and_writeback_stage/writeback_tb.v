`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: writeback_tb
// Purpose: Self-checking testbench for the Writeback stage.
//
// The Writeback stage is combinational (no clock), so each test sets the
// MEM/WB latch values, waits 10 ns, and checks the outputs.
//
//  Time  Instruction        regwrite memtoreg read_data mem_alu_result reg | Expected write_data  reg_write
//  0     lw  $2, 4($0)          1       1     00000004   00000004      2   |  00000004 (memory)    1
//  10    add $9, ...            1       0     12345678   0000ABCD      9   |  0000ABCD (ALU)       1
//  20    sw  (no reg write)     0       0     00000000   00000010      0   |  00000010 (ignored)   0
//  30    beq (no reg write)     0       0     00000000   00000000      0   |  00000000 (ignored)   0
//  40    lw  $5, -4($7)         1       1     DEADBEEF   00000003      5   |  DEADBEEF (memory)    1
//
// The last test uses different read_data and mem_alu_result values so the
// waveform clearly shows the mux picking read_data when memtoreg = 1.
//////////////////////////////////////////////////////////////////////////////////

module writeback_tb;

    reg         regwrite, memtoreg;
    reg  [31:0] read_data, mem_alu_result;
    reg  [4:0]  mem_write_reg;

    wire        wb_reg_write;
    wire [4:0]  wb_write_reg;
    wire [31:0] wb_write_data;

    integer errors = 0;

    writeback uut (
        .regwrite(regwrite),
        .memtoreg(memtoreg),
        .read_data(read_data),
        .mem_alu_result(mem_alu_result),
        .mem_write_reg(mem_write_reg),
        .wb_reg_write(wb_reg_write),
        .wb_write_reg(wb_write_reg),
        .wb_write_data(wb_write_data)
    );

    task check(input [31:0] exp_data, input exp_write, input [4:0] exp_reg);
        begin
            if (wb_write_data === exp_data && wb_reg_write === exp_write && wb_write_reg === exp_reg)
                $display("[%0t ns] PASS  write=%b reg=$%0d data=%h", $time, wb_reg_write, wb_write_reg, wb_write_data);
            else begin
                $display("[%0t ns] FAIL  write=%b reg=$%0d data=%h (expected write=%b reg=$%0d data=%h)",
                         $time, wb_reg_write, wb_write_reg, wb_write_data, exp_write, exp_reg, exp_data);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        // 1. lw $2, 4($0): data comes from memory
        regwrite = 1; memtoreg = 1;
        read_data = 32'h00000004; mem_alu_result = 32'h00000004; mem_write_reg = 5'd2;
        #5 check(32'h00000004, 1'b1, 5'd2);

        // 2. add $9: data comes from the ALU
        #5 regwrite = 1; memtoreg = 0;
        read_data = 32'h12345678; mem_alu_result = 32'h0000ABCD; mem_write_reg = 5'd9;
        #5 check(32'h0000ABCD, 1'b1, 5'd9);

        // 3. sw: RegWrite = 0, so nothing is written (data is a don't care)
        #5 regwrite = 0; memtoreg = 0;
        read_data = 32'h00000000; mem_alu_result = 32'h00000010; mem_write_reg = 5'd0;
        #5 check(32'h00000010, 1'b0, 5'd0);

        // 4. beq: RegWrite = 0
        #5 regwrite = 0; memtoreg = 0;
        read_data = 32'h00000000; mem_alu_result = 32'h00000000; mem_write_reg = 5'd0;
        #5 check(32'h00000000, 1'b0, 5'd0);

        // 5. lw $5: memory value DEADBEEF, ALU value (the address) 3
        #5 regwrite = 1; memtoreg = 1;
        read_data = 32'hDEADBEEF; mem_alu_result = 32'h00000003; mem_write_reg = 5'd5;
        #5 check(32'hDEADBEEF, 1'b1, 5'd5);

        #5;
        if (errors == 0) $display("\nALL WRITEBACK TESTS PASSED\n");
        else             $display("\n%0d WRITEBACK TEST(S) FAILED\n", errors);
        $finish;
    end

endmodule
