# MIPS 5-Stage Pipeline

Full MIPS pipelined processor in Verilog, simulated in AMD Vivado. The Fetch, Decode, Execute, Memory, and Writeback stages are connected in `mips_pipeline.v`.

```
 IF ──[IF/ID]── ID ──[ID/EX]── EX ──[EX/MEM]── MEM ──[MEM/WB]── WB
  ^              ^                               |               |
  |              └──── RegWrite, WriteReg, WriteData ────────────┘
  └──────────── PCSrc, branch target ────────────┘
```

## Files

| Stage | Files |
|---|---|
| Fetch (IF) | `pc.v`, `incrementer.v`, `mux.v`, `instrMem.v`, `ifIdLatch.v`, `fetch.v` |
| Decode (ID) | `regfile.v`, `control.v`, `signExt.v`, `idExLatch.v`, `decode.v` |
| Execute (EX) | `adder.v`, `top_mux.v`, `bottom_mux.v`, `alu_control.v`, `alu.v`, `ex_mem.v`, `execute.v` |
| Memory + Writeback | `and_gate.v`, `data_memory.v`, `mem_wb.v`, `wb_mux.v`, `memory.v` |
| Top level | `mips_pipeline.v`, `mips_pipeline_tb.v` |
| Memory files | `instr.mem` (program), `data.mem` (data memory) |

## Changes for the full pipeline

- `instrMem.v` loads `instr.mem` with `$readmemb` and indexes by `PC / 4` (`addr[31:2]`).
- `data_memory.v` loads `data.mem` with `$readmemb`.
- `regfile.v` initializes and resets all registers to 0.
- `ex_mem.v`, `mem_wb.v`, `execute.v`, `memory.v` gained a reset input so every latch starts at 0.
- `funct` for ALU control comes from `SignExtend[5:0]` (the same bits as `Instr[5:0]`).

## Program

`0x80000000` is used as a NOP (its opcode is not one of the four supported, so control outputs all 0s).

| Index | Instruction | Result |
|---|---|---|
| 0 | `lw $1, 1($0)` | $1 = DMEM[1] = 1 |
| 1 | `lw $2, 2($0)` | $2 = DMEM[2] = 2 |
| 2 | `lw $3, 3($0)` | $3 = DMEM[3] = 3 |
| 5 | `add $1, $1, $2` | $1 = 1 + 2 = 3 |
| 9 | `add $1, $1, $3` | $1 = 3 + 3 = 6 |
| 13 | `add $1, $1, $1` | $1 = 6 + 6 = 12 |
| 18 | `add $1, $1, $0` | $1 = 12 + 0 = 12 |

The NOPs between instructions prevent data hazards: there is no forwarding unit, so a result must be written back before a later instruction reads it.

## Results

Writebacks printed by the testbench:

```
 55 ns: WRITEBACK $1 = 1
 65 ns: WRITEBACK $2 = 2
 75 ns: WRITEBACK $3 = 3
105 ns: WRITEBACK $1 = 3
145 ns: WRITEBACK $1 = 6
185 ns: WRITEBACK $1 = 12
235 ns: WRITEBACK $1 = 12
FINAL: $1 = 12, $2 = 2, $3 = 3
```

## Simulation Waveform

![Full Pipeline Waveform](pipeline_waveform.png)

## Tools

- Verilog
- AMD Vivado Simulator
