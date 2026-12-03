`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module: hazard_detection_unit   (NEW - Decode stage)
// Purpose: Detects the ONE data hazard forwarding cannot fix: the load-use
//          hazard.
//
//   lw  $7, 12($0)      <- data only exists AFTER the Memory stage
//   add $8, $7, $7      <- needs $7 at the START of Execute (one cycle too early)
//
// Forwarding can't send data backwards in time, so we insert exactly ONE
// bubble: hold the PC and IF/ID for a cycle, and send a "do nothing" into
// ID/EX. Next cycle the load is in MEM/WB and normal forwarding finishes it.
//
// Condition (Patterson & Hennessy, Sec. 4.7):
//   ID/EX.MemRead and (ID/EX.Rt == IF/ID.Rs or ID/EX.Rt == IF/ID.Rt)
//////////////////////////////////////////////////////////////////////////////////

module hazard_detection_unit(
    input  wire       id_ex_memread,   // instr in EX is a load
    input  wire [4:0] id_ex_rt,        // ...and this is the register it loads
    input  wire [4:0] if_id_rs,        // sources of the instr in Decode
    input  wire [4:0] if_id_rt,
    output wire       stall            // 1 = insert one bubble
);

    assign stall = id_ex_memread &&
                   (id_ex_rt != 5'd0) &&
                   ((id_ex_rt == if_id_rs) || (id_ex_rt == if_id_rt));

endmodule
