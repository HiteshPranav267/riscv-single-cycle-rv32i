# Test Plan

## What was tested

A single 10-instruction program, exercising every one of the 10 supported R-type operations exactly once, with known operand values (`x1=10`, `x2=3`, set via testbench backdoor) and hand-computed expected results for each destination register.

**Result: PASS=10, FAIL=0** - every destination register (`x3` through `x12`) matched its expected value exactly, confirmed in Vivado behavioral simulation.

This also incidentally validates the full instruction decode table (every `funct3`/`funct7` combination this processor supports was exercised at least once, including both `funct3`-sharing pairs: ADD/SUB and SRL/SRA), not just the ALU's arithmetic correctness in isolation.

## Why this single program is meaningful coverage for this scope

Because the program deliberately includes one instruction per supported operation, a passing result confirms: (1) the control unit correctly decodes every supported `opcode`/`funct3`/`funct7` combination, including the two ambiguous-by-funct3-alone pairs, (2) the ALU correctly implements all 10 operations, including the signed/unsigned distinctions (`SLT` vs `SLTU`) and the sign-extension distinction (`SRA` vs `SRL`), and (3) the register file correctly reads two sources and writes one destination within a single cycle, for 10 different (rd, rs1, rs2) combinations. A single program covering every operation once is a reasonably strong claim for a fixed 10-operation ISA subset, though it is not exhaustive (see below).

## What this test plan does NOT cover

- **Only one specific pair of operand values (10, 3) was tested.** Every operation was checked once, but not against multiple different operand pairs - a systematic bug affecting only certain bit patterns (e.g., a sign-extension issue that happens to not manifest with these particular small positive values) could exist undetected.
- **No negative-number test cases.** `SLT`, `SRA`, and `SUB` all have behavior that specifically depends on correctly handling negative (two's-complement) values, and the current test only exercises them with positive operands.
- **No boundary/edge-value testing** - e.g., shifting by the maximum amount (31), operating on `0xFFFFFFFF`, or writing to `x31` (the highest-numbered register) were not specifically tested.
- **`x0`'s hardwired-zero behavior was not directly tested** - no instruction in the current program writes to or reads from `x0` to confirm it truly cannot be written and always reads as zero.
- **No synthesis or timing analysis has been performed yet** - all results so far are functional/behavioral simulation only.

## What would be added with more time (in priority order)

1. **Negative-number and boundary-value test cases** - directly targeting `SLT`/`SRA`/`SUB` with negative operands, and shift operations at boundary amounts, since these are the operations most likely to have a subtle, undetected sign-handling bug.
2. **An explicit `x0` test** - an instruction attempting to write to `x0`, followed by a read confirming it is still zero.
3. **Multiple operand-value test programs**, not just one fixed pair, to reduce the chance of an undetected bug that only manifests for specific bit patterns.
4. **Synthesis, resource utilization, and timing analysis** in Vivado - not yet performed for this project at the time of writing.
