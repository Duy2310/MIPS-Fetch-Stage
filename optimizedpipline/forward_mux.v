`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: forward_mux   (NEW - Execute stage)
// Purpose: 3-to-1 mux in front of each ALU input. Picks where the operand
//          comes from, based on the forwarding unit:
//   sel = 00 -> ID/EX register value (normal)
//   sel = 10 -> EX/MEM ALU result    (forwarded from 1 instruction ahead)
//   sel = 01 -> MEM/WB write data    (forwarded from 2 instructions ahead)
//////////////////////////////////////////////////////////////////////////////////

module forward_mux(
    input  wire [31:0] id_ex_val,    // value read from the register file
    input  wire [31:0] ex_mem_val,   // EX/MEM ALU result
    input  wire [31:0] mem_wb_val,   // Writeback mux output
    input  wire [1:0]  sel,
    output reg  [31:0] y
);

    always @(*) begin
        case (sel)
            2'b10:   y = ex_mem_val;
            2'b01:   y = mem_wb_val;
            default: y = id_ex_val;
        endcase
    end

endmodule
