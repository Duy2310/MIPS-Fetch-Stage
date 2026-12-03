`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: pc
// Purpose: Program Counter register.
//
// HAZARD CHANGE: added pc_write. When the hazard unit stalls (pc_write = 0)
// the PC holds its value so the same instruction is fetched again.
//////////////////////////////////////////////////////////////////////////////////

module pc(
    input  wire        clk,
    input  wire        rst,
    input  wire        pc_write,   // 0 = hold (stall), 1 = update
    input  wire [31:0] pc_in,
    output reg  [31:0] pc_out
);

    always @(posedge clk or posedge rst) begin
        if (rst)
            pc_out <= 32'd0;
        else if (pc_write)
            pc_out <= pc_in;
    end

endmodule
