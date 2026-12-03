# MIPS Pipeline Optimization: Forwarding

Our full pipeline only worked because the program had NOPs between dependent instructions. For this assignment we added a **forwarding unit** so the pipeline handles data hazards in hardware, plus the two small pieces forwarding needs to stay correct: a **load-use stall** and a **branch flush**.

![Modified pipeline](docs/hazard_pipeline.png)

## 1. The Problem: Hazards

| Hazard | Example | What goes wrong |
|---|---|---|
| Data hazard | `lw $2, 2($0)` then `add $1, $1, $2` | `add` reads `$2` before the `lw` writes it back |
| Load-use hazard | `lw $7, 12($0)` then `add $8, $7, $7` | loaded data isn't ready until after the MEM stage |
| Control hazard | `beq` | the branch is decided in MEM, so 3 instructions after it already entered the pipeline |

When we removed the NOPs from the full pipeline program, `$1` ended at **1 instead of 12**.

## 2. Common Solutions

| Solution | Pros | Cons |
|---|---|---|
| NOPs (what we had) | No extra hardware | Wastes cycles, programmer has to insert them correctly |
| Stalling | Automatic, always correct | Wastes the same cycles as NOPs |
| **Forwarding (our choice)** | Removes most data stalls | Extra muxes and comparison logic, can't fix load-use alone |
| Branch prediction | Fewer wasted cycles on branches | More hardware, wrong guesses must be flushed |
| Caches | Faster average memory access | Cache misses stall the pipeline |

## 3. Our Design

- **Forwarding unit (new):** if the instruction in EX needs a register that the instruction in EX/MEM or MEM/WB is about to write, it takes that value directly instead of the old register value.
- **Forwarding muxes (new):** a 3-to-1 mux in front of each ALU input (register file / EX/MEM / MEM/WB).
- **Hazard detection unit (new):** if a `lw` is followed by an instruction using its result, insert 1 stall.
- **Register file:** if Writeback writes a register in the same cycle Decode reads it, Decode gets the new value.
- **Branch flush:** on a taken branch, the 3 wrong instructions behind it are turned into NOPs. The branch target was also fixed to NPC + (offset × 4).

Forwarding rule (Patterson & Hennessy, Sec. 4.7):
```
if (EX/MEM.RegWrite and EX/MEM.Rd != 0 and EX/MEM.Rd == ID/EX.Rs)  ForwardA = 10
else if (MEM/WB.RegWrite and MEM/WB.Rd != 0 and MEM/WB.Rd == ID/EX.Rs)  ForwardA = 01
else ForwardA = 00
```
(Same for ForwardB with Rt.)

**New files:** `forwarding_unit.v`, `forward_mux.v`, `hazard_detection_unit.v`
**Modified files:** `regfile.v`, `pc.v`, `ifIdLatch.v`, `idExLatch.v`, `ex_mem.v`, `fetch.v`, `decode.v`, `execute.v`, `instrMem.v`, `mips_pipeline.v`

## 4. Constraints and Objectives

**Constraints:** output must be correct, same 4 instruction types (R-type, lw, sw, beq), same 5 stages.

**Objectives:**
1. All register values (and memory for `sw`) are correct.
2. Fewer cycles than the NOP version.

## 5. Tests

Each testbench runs the NOP version and the forwarding version side by side, checks every register, and counts cycles.

**Test 1 (`tb_test1_prof.v`):** the full pipeline program with the NOPs removed.
```
lw  $1, 1($0)
lw  $2, 2($0)
lw  $3, 3($0)
add $1, $1, $2
add $1, $1, $3
add $1, $1, $1
add $1, $1, $0
```
Expected: `$1 = 12, $2 = 2, $3 = 3`

**Test 2 (`tb_test2_book.v`):** based on the textbook forwarding and load-use examples, plus branches.
```
lw  $1, 5($0)       # $1 = 5
lw  $3, 3($0)       # $3 = 3
lw  $5, 3($0)       # $5 = 3
lw  $6, 4($0)       # $6 = 4
sub $2, $1, $3      # $2 = 2
and $12, $2, $5     # $12 = 2  (forward from EX/MEM)
or  $13, $6, $2     # $13 = 6  (forward from MEM/WB)
add $14, $2, $2     # $14 = 4
sw  $14, 10($2)     # DMEM[12] = 4
lw  $7, 12($0)      # $7 = 4
add $8, $7, $7      # $8 = 8   (load-use: 1 stall)
beq $8, $8, skip    # taken    (flush)
add $20, $8, $8     # skipped, $20 stays 0
add $21, $8, $8     # skipped, $21 stays 0
skip: sub $9, $8, $1    # $9 = 3
slt $10, $9, $8     # $10 = 1
beq $10, $0, done   # not taken
add $11, $10, $9    # $11 = 4
done:
```

## 6. Results

Both tests pass.

| Test | NOP version | Forwarding version | Speedup |
|---|---|---|---|
| Test 1 | 23 cycles | **11 cycles** | **2.09x** |
| Test 2 | 45 cycles | **24 cycles** | **1.87x** |

### Timing Diagrams

![Test 1 waveform](docs/test1_waveform.png)

![Test 2 waveform](docs/test2_waveform.png)

## 7. Future Work

- Move the branch decision to the ID stage so a taken branch only costs 1 cycle instead of 3.
- Add simple branch prediction.
- Reorder instructions to avoid the load-use stall.

## 8. How to Run (Vivado)

- **Design sources:** all `.v` files except the two testbenches
- **Simulation sources:** `tb_test1_prof.v`, `tb_test2_book.v`, `data.mem`, `prof_nop.mem`, `prof_fwd.mem`, `book_nop.mem`, `book_fwd.mem`
- Set a testbench as Top → Run Behavioral Simulation → Run All. Results print in the Tcl Console.

## 9. Resources Used

| Resource | What we used it for | Why it's credible |
|---|---|---|
| Patterson & Hennessy, *Computer Organization and Design, MIPS Edition*, Ch. 4 (Sec. 4.5 to 4.8) | Pipelining, data hazards, forwarding unit and hazard detection logic, control hazards | Course textbook, written by the designers of MIPS and RISC; standard reference in computer architecture courses |
| MIPS Reference Data ("green card") from the textbook | Opcodes, funct codes, and instruction formats (R-type, lw, sw, beq) to encode our test programs | Official instruction set reference that comes with the textbook |
| Hennessy & Patterson, *Computer Architecture: A Quantitative Approach*, Appendix C | Comparing hazard solutions (stalling, forwarding, branch prediction) and their tradeoffs | Graduate-level standard text by the same authors |
| Course lecture notes and the provided pipeline diagrams | Stage structure, control table, ALU control table, signal names | Provided by the professor, matches the course design |
| ChipVerify, "Verilog Arrays and Memories" (chipverify.com/verilog/verilog-arrays-memories) | Declaring the instruction and data memory arrays | Linked in the assignment; widely used Verilog tutorial site, checked against our simulation results |
| AMD Vivado Design Suite User Guide: Logic Simulation (UG900) | Running behavioral simulation, adding internal signals to the waveform, loading `.mem` files | Official documentation from the tool vendor |
| IEEE 1364 Verilog standard (via `$readmemb`, `$display` documentation) | Loading memories from files and printing test results | The official Verilog language standard |
| MIT OpenCourseWare 6.004 *Computation Structures* (Spring 2017), "Data Hazards" video (youtube.com/watch?v=6XV3uLfKzog) | How data hazards happen and how stalling vs. bypassing (forwarding) fixes them | MIT course published through OpenCourseWare |
| Onur Mutlu, Carnegie Mellon *Computer Architecture* (2013), Lecture 9: "Data Dependence Handling" (YouTube, Onur Mutlu Lectures) | Detecting dependences, forwarding paths, and when a stall is still required | University lecture by a well-known computer architecture professor (CMU, ETH Zurich) |
| Onur Mutlu, ETH Zurich *Digital Design and Computer Architecture* (Spring 2024), L19: "Pipelined Processor Architecture II" (YouTube, Onur Mutlu Lectures) | Hazard handling in a 5-stage pipeline: forwarding, stalling, flushing on branches | Recent university course lecture, follows the Harris & Harris / Patterson & Hennessy pipeline |

We checked every outside source against our own simulation: if a design or example did not produce the expected register values, we did not use it.

## 10. How We Learned It

1. **Review the theory:** read textbook Sec. 4.5 to 4.8 and the lecture notes on hazards.
2. **Find the problem ourselves:** removed the NOPs from the full pipeline program and confirmed it gives the wrong answer ($1 = 1 instead of 12).
3. **Compare solutions:** listed the options (NOPs, stalls, forwarding, prediction) and their tradeoffs, then picked forwarding.
4. **Build one piece at a time:** forwarding unit first, then load-use detection, then branch flush, testing after each step.
5. **Verify with tests:** used the provided program and textbook examples, checked every register, and counted cycles against the NOP version.
