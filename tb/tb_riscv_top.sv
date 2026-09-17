// ============================================================
// tb_riscv_top.sv
// Testbench for the single-cycle RISC-V processor. Since this
// processor supports R-type instructions only (no way to load
// an immediate into a register via the instruction stream
// itself), x1 and x2 are set directly via a hierarchical
// backdoor reference before running the program - a standard,
// deliberate verification technique for testing a component
// ahead of features (I-type/immediates) not yet built.
//
// Program under test (see instruction_memory.sv for full listing
// and encoding): 10 instructions, one per R-type ALU operation,
// writing results to x3 through x12.
// ============================================================

`timescale 1ns / 1ps

module tb_riscv_top;

    logic clk;
    logic rst_n;

    riscv_top dut (
        .clk   (clk),
        .rst_n (rst_n)
    );

    always #5 clk = ~clk;

    // Expected results, precomputed by hand from x1=10, x2=3
    // (see the comment table in instruction_memory.sv).
    logic [31:0] expected [3:12];

    initial begin
        expected[3]  = 32'd13;  // ADD
        expected[4]  = 32'd7;   // SUB
        expected[5]  = 32'd2;   // AND
        expected[6]  = 32'd11;  // OR
        expected[7]  = 32'd9;   // XOR
        expected[8]  = 32'd80;  // SLL
        expected[9]  = 32'd1;   // SRL
        expected[10] = 32'd1;   // SRA
        expected[11] = 32'd1;   // SLT
        expected[12] = 32'd1;   // SLTU
    end

    int pass_count;
    int fail_count;

    initial begin
        clk        = 1'b0;
        rst_n      = 1'b0;
        pass_count = 0;
        fail_count = 0;

        repeat (2) @(posedge clk);

        // Small delay AFTER the last reset-holding clock edge, before
        // the backdoor write. This guarantees the write happens
        // strictly after any pending nonblocking updates from that
        // edge (register_file's own reset loop, clearing ALL
        // registers including 1 and 2) have already been applied -
        // eliminating a race where our blocking backdoor write could
        // otherwise be silently overwritten by the reset's own
        // nonblocking zeroing within the same simulation time step.
        #1;

        // Backdoor preload, BEFORE releasing reset, reaching
        // directly into the register file's internal array via
        // hierarchical path: dut (this module) -> rf (register_file
        // instance name in riscv_top.sv) -> regs (internal array).
        dut.rf.regs[1] = 32'd10; // x1 = 10
        dut.rf.regs[2] = 32'd3;  // x2 = 3

        rst_n = 1'b1;

        // Wait long enough for all 10 instructions to execute.
        // Single-cycle = 1 instruction per clock, so 10 instructions
        // need >=10 clock edges; add margin for safety.
        repeat (12) @(posedge clk);

        // Check every destination register against its expected
        // value, again via the same backdoor path - this time
        // reading rather than writing.
        for (int i = 3; i <= 12; i++) begin
            if (dut.rf.regs[i] === expected[i]) begin
                pass_count++;
                $display("[PASS] x%0d = %0d (expected %0d)", i, dut.rf.regs[i], expected[i]);
            end
            else begin
                fail_count++;
                $error("[FAIL] x%0d = %0d (expected %0d)", i, dut.rf.regs[i], expected[i]);
            end
        end

        $display("========================================");
        $display(" RESULT: PASS=%0d FAIL=%0d", pass_count, fail_count);
        $display("========================================");

        $display("Testbench complete.");
        $finish;
    end

endmodule