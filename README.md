# Single-Cycle RISC-V (RV32I) Processor - R-type Instructions

A single-cycle RISC-V processor core, implemented in SystemVerilog, supporting the R-type instruction subset of the RV32I base ISA (`ADD`, `SUB`, `AND`, `OR`, `XOR`, `SLL`, `SRL`, `SRA`, `SLT`, `SLTU`). Simulated and verified in AMD Vivado.

This project implements the fundamental CPU datapath and instruction-decoding logic that underlies every real processor: instruction fetch, decode, execute, and register write-back, all within a single clock cycle per instruction.

## What this demonstrates

- **ISA-compliant instruction decoding** - correctly distinguishing all 10 R-type operations using the real RV32I `opcode`/`funct3`/`funct7` encoding (including the two instruction pairs, ADD/SUB and SRL/SRA, that share `funct3` and are only disambiguated by `funct7`)
- **A complete single-cycle datapath** - program counter, instruction memory, register file, ALU, and control unit, wired together so fetch/decode/execute/write-back all complete within one clock cycle
- **Real hardware register file design** - `x0` hardwired to zero (a true RISC-V architectural rule), combinational reads (required for single-cycle timing), synchronous writes
- **A full 10-operation ALU**, including signed vs. unsigned arithmetic distinctions (`SLT` vs `SLTU`, `SRA`'s sign-extension vs `SRL`)
- **Latch-avoidance discipline** in the control unit - every combinational output explicitly defaulted on every code path
- **A deliberate, documented verification technique** - a testbench hierarchical backdoor used to preload register state, since this instruction subset alone cannot load an immediate value into a register

## Scope

**Implemented:** R-type instructions only, full datapath, single-cycle execution, no branches (unconditional PC+4 every cycle).

**Explicitly not implemented (see `design_decisions.md`):** I-type/S-type/B-type/U-type/J-type instructions (loads, stores, branches, jumps, immediates), data memory, pipelining/hazards/forwarding.

## Architecture

```
src/
    register_file.sv       - 32x32-bit register file, x0 hardwired to zero
    alu.sv                  - 10-operation ALU (all R-type operations)
    control_unit.sv          - Decodes opcode/funct3/funct7 into alu_ctrl + reg_write
    instruction_memory.sv     - ROM pre-loaded with a 10-instruction test program
    riscv_top.sv               - Top-level datapath: PC, fetch, decode, execute, write-back
tb/
    tb_riscv_top.sv              - Testbench: backdoor-preloads x1/x2, runs the program, checks all 10 results
docs/
    architecture.md
    design_decisions.md
    test_plan.md
```

## Test Program

10 instructions, one per R-type operation, all using `x1` and `x2` as source operands (preloaded via testbench backdoor to `x1=10`, `x2=3`, since this instruction subset has no way to load an immediate):

| # | Instruction | Result register | Expected value |
|---|---|---|---|
| 0 | ADD x3, x1, x2 | x3 | 13 |
| 1 | SUB x4, x1, x2 | x4 | 7 |
| 2 | AND x5, x1, x2 | x5 | 2 |
| 3 | OR x6, x1, x2 | x6 | 11 |
| 4 | XOR x7, x1, x2 | x7 | 9 |
| 5 | SLL x8, x1, x2 | x8 | 80 |
| 6 | SRL x9, x1, x2 | x9 | 1 |
| 7 | SRA x10, x1, x2 | x10 | 1 |
| 8 | SLT x11, x2, x1 | x11 | 1 |
| 9 | SLTU x12, x2, x1 | x12 | 1 |

## Results

**PASS=10, FAIL=0** - every destination register matches its expected value exactly, confirmed in Vivado behavioral simulation.

## How to reproduce this in Vivado

1. Create a new RTL Project (any target part - simulation only, no board required)
2. Add all five `src/` files as design sources
3. Add `tb/tb_riscv_top.sv` as a simulation source
4. Set `tb_riscv_top` as the simulation top
5. Run Behavioral Simulation
6. Check the Tcl console for the PASS/FAIL results per register
