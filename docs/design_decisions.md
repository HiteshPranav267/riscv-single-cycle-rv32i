# Design Decisions

## Why single-cycle, not pipelined

Single-cycle architecture was chosen deliberately as the right first RISC-V build: every instruction's entire execution (fetch through write-back) is visible and traceable within one clock cycle, with no pipeline hazards, forwarding logic, or stall conditions to reason about. This keeps every signal in the design fully explainable. The real cost, worth stating plainly: every instruction's critical path (instruction memory read, decode, register read, ALU compute, register write setup) must fit within a single clock period, which caps achievable clock frequency far below what a pipelined design could reach - single-cycle trades performance for simplicity and full understandability, which was the right tradeoff for this project's purpose.

## Why R-type instructions only

R-type alone is enough to demonstrate the complete datapath (fetch, decode, register read, ALU execute, write-back) and real instruction decoding against the actual RV32I encoding table, without needing data memory (no loads/stores), branch-target logic (no branches/jumps), or immediate-generation logic (no I/S/B/U/J-type immediate encoding, which differs by instruction format and is a meaningful chunk of additional decode complexity on its own). This keeps the project fully finishable and fully explainable rather than a partially-working larger ISA subset.

## Why a testbench backdoor was necessary, and why that's a legitimate technique

Because this processor has no I-type/immediate support, there is no instruction in this ISA subset capable of loading a specific value into a register - every register starts at 0 after reset, and R-type operations on two zero operands only ever produce zero. To meaningfully test the ALU/register file/control unit against non-trivial values, the testbench reaches directly into `register_file`'s internal `regs` array via a hierarchical reference (`dut.rf.regs[1] = 10;`) before running the program.

This is a standard, deliberate verification technique for testing a component ahead of a feature (here, immediate-loading) that hasn't been built yet - not a workaround or a hack being hidden. It only works in simulation (hierarchical references are not synthesizable) and is clearly documented here and in the testbench comments rather than left unexplained.

## Bug found and fixed: backdoor-write race with the register file's own reset

**The bug:** the testbench originally performed the `x1`/`x2` backdoor write immediately after the last reset-holding clock edge, in the same simulation time step reset was still being released. `register_file`'s own reset logic, triggered by that same clock edge, schedules a nonblocking (`<=`) update zeroing *every* register - including 1 and 2 - as part of its reset `for` loop. Since the testbench's backdoor write used a *blocking* assignment (`=`), there was a real risk that the reset's nonblocking zeroing (which applies at the end of the same time step, after blocking assignments have already taken effect) silently overwrote the backdoor values before the first instruction (`ADD`) ever read them.

**The observed symptom:** exactly one failure, on the very first checked register (`x3`, the `ADD` result) - `x3 = 0` instead of the expected `13` - while all 9 subsequent registers passed correctly. This pattern (only the earliest-computed value affected) was the key clue pointing at a same-timestep race rather than a logic error in the ALU, control unit, or register file itself, since a genuine logic bug in any of those modules would have affected every instruction depending on the same operands, not just the first.

**The fix:** inserted a small explicit delay (`#1;`) between the last reset-holding clock edge and the backdoor write, guaranteeing the write happens strictly after any pending reset-related nonblocking updates for that edge have already been applied - eliminating the ordering ambiguity entirely rather than relying on assumptions about simulator-specific event scheduling.

**Result after the fix:** PASS=10, FAIL=0 - confirmed by re-running the exact same simulation.

**Why this is included here rather than hidden:** this is a genuinely realistic verification bug - a race between testbench setup code and a DUT's own reset logic - and diagnosing it required reading the *specific pattern* of the failure (which register failed, and which didn't) rather than only looking at the final pass/fail count. That diagnostic process, not just the fix itself, is the more transferable and interview-relevant part of this story.

## Known limitations (accepted, not fixed)

- No I-type/S-type/B-type/U-type/J-type instruction support - by design, per the stated scope.
- No hazard detection or forwarding - not applicable to a single-cycle design (there is no pipeline to have hazards in), but would become necessary immediately if this were ever extended to a pipelined implementation.
- The register file's write-conflict behavior (if `reg_write` were somehow asserted with `rd_addr` pointing at a register currently mid-read elsewhere) was not specifically stress-tested, though the design's read/write structure (combinational read, synchronous write) does not create an actual conflict case given this processor's single-instruction-at-a-time execution model.
