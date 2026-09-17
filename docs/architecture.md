# Architecture

## Module Hierarchy

```
riscv_top (top-level datapath)
├── instruction_memory  (imem)
├── control_unit        (ctrl)
├── register_file       (rf)
└── alu                 (alu_inst)
```

All four submodules are purely combinational except `register_file`'s write port and `riscv_top`'s own program counter register - these are the only two pieces of clocked state in the entire processor.

## R-type Instruction Encoding

```
 31        25 24     20 19     15 14   12 11      7 6       0
┌────────────┬─────────┬─────────┬───────┬─────────┬─────────┐
│   funct7   │   rs2   │   rs1   │funct3 │    rd   │  opcode │
│   7 bits   │  5 bits │  5 bits │3 bits │  5 bits │  7 bits │
└────────────┴─────────┴─────────┴───────┴─────────┴─────────┘
```

`opcode` is always `0110011` for R-type instructions - it only identifies the instruction *type*, not which specific operation. `funct3` narrows it down; `funct7` breaks the remaining ties for the two pairs that share a `funct3` value:

| Instruction | funct3 | funct7 |
|---|---|---|
| ADD | 000 | 0000000 |
| SUB | 000 | 0100000 |
| SLL | 001 | 0000000 |
| SLT | 010 | 0000000 |
| SLTU | 011 | 0000000 |
| XOR | 100 | 0000000 |
| SRL | 101 | 0000000 |
| SRA | 101 | 0100000 |
| OR | 110 | 0000000 |
| AND | 111 | 0000000 |

## Data Flow (Single Cycle)

```
   PC ──▶ instruction_memory ──▶ instruction[31:0]
                                       │
                        ┌──────────────┼──────────────┐
                        ▼              ▼               ▼
                   [field extraction: opcode, rd, funct3, rs1, rs2, funct7]
                        │                              │
                        ▼                              │
                  control_unit ──▶ alu_ctrl, reg_write  │
                                       │                │
                                       │      ┌─────────┘
                                       ▼      ▼
   rs1_addr, rs2_addr ──▶ register_file ──▶ rs1_data, rs2_data
                                                   │
                                                   ▼
                                                  alu ──▶ result
                                                   │
                                                   ▼
                                    (feeds back into register_file's
                                     write port, same cycle)
```

Every one of these steps - fetch, field extraction, decode, register read, ALU compute - happens **within a single clock cycle**. The only clocked elements are the PC register (incrementing by 4 every cycle) and the register file's write port (capturing the ALU's result at the end of the cycle). This is what "single-cycle" architecture means in practice: no pipeline registers anywhere between fetch and write-back.

## Register File

32 x 32-bit registers. `x0` is hardwired to always read as zero - enforced both on the read side (`always_comb` forces a zero read regardless of stored content) and the write side (writes to `x0` are explicitly ignored), matching the true RISC-V architectural rule rather than relying on convention alone. Reads are combinational (required so the ALU can use operand values the same cycle they're fetched from the register file); writes are synchronous, gated by `reg_write` from the control unit.

## Control Unit

Purely combinational decode from `opcode`/`funct3`/`funct7` to `alu_ctrl` (matching the ALU's internal operation encoding) and `reg_write`. Every output is explicitly defaulted at the top of the `always_comb` block before the decision logic runs, on every code path (including the "not an R-type instruction" fallback) - this avoids SystemVerilog inferring an unintended latch for any output that isn't assigned on some path.

## Instruction Memory

A small ROM (16 words), pre-loaded at simulation/elaboration time with a fixed 10-instruction test program (see the README for the full listing). Addressed by `pc[5:2]` - the bottom two bits of the PC are never used as an address bit, since instructions are always 4-byte aligned.

## Program Counter

The only sequencing state in the processor besides the register file. Increments by 4 unconditionally every clock cycle - there are no branch or jump instructions in this instruction subset, so PC+4 is the only possible next value, and no branch-target logic exists anywhere in the datapath.
