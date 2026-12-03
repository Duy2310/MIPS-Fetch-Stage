`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: data_memory
// Purpose: Data RAM for the MEM stage (used by lw and sw).
//   READ  (lw): combinational, read_data = DMEM[addr] when memread = 1, else 0
//   WRITE (sw): on the rising clock edge, DMEM[addr] <= write_data
//
// addr = ALU_Result, write_data = ReadData2_ex_mem.
// 256 words, so only addr[7:0] is used. The address is used as a WORD index,
// so lw $1, 1($0) reads DMEM[1].
//
// FULL PIPELINE CHANGE: loads data.mem (per the assignment). Everything else
// starts at 0.
//////////////////////////////////////////////////////////////////////////////////

module data_memory (
    input  wire        clk,
    input  wire [31:0] addr,        // ALU_Result
    input  wire [31:0] write_data,  // ReadData2_ex_mem
    input  wire        memread,     // 1 = load
    input  wire        memwrite,    // 1 = store
    output wire [31:0] read_data
);
    reg [31:0] DMEM [0:255];
    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1)
            DMEM[i] = 32'd0;
        $readmemb("data.mem", DMEM, 0, 5);
    end

    assign read_data = memread ? DMEM[addr[7:0]] : 32'b0;

    always @(posedge clk) begin
        if (memwrite)
            DMEM[addr[7:0]] <= write_data;
    end
endmodule
