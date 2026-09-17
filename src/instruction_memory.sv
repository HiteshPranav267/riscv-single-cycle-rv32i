// ============================================================
// instruction_memory.sv
// Small ROM, word-addressed (PC increments by 4, but we index
// by PC[5:2] since instructions are 4-byte aligned - the bottom
// 2 bits of PC are always 0 and not used as an address bit).
//
// Pre-loaded with a fixed test program: 10 instructions, one
// per R-type operation, all operating on x1 and x2 as sources.
// x1 and x2 themselves are NOT set by any instruction in this
// program (there's no I-type/immediate support in this R-type-only
// processor - see design_decisions.md) - the testbench sets their
// initial values directly via a hierarchical backdoor before
// running the program. This is a deliberate, documented technique,
// not an oversight.
//
// Program (assuming x1=10, x2=3, set by testbench beforehand):
//   0: ADD  x3,  x1, x2   -> x3  = 13
//   1: SUB  x4,  x1, x2   -> x4  = 7
//   2: AND  x5,  x1, x2   -> x5  = 2
//   3: OR   x6,  x1, x2   -> x6  = 11
//   4: XOR  x7,  x1, x2   -> x7  = 9
//   5: SLL  x8,  x1, x2   -> x8  = 80
//   6: SRL  x9,  x1, x2   -> x9  = 1
//   7: SRA  x10, x1, x2   -> x10 = 1
//   8: SLT  x11, x2, x1   -> x11 = 1   (3 < 10)
//   9: SLTU x12, x2, x1   -> x12 = 1   (3 < 10, unsigned)
// ============================================================

module instruction_memory (
    input  logic [31:0] pc,
    output logic [31:0] instruction
);

    localparam int MEM_DEPTH = 16; // 16 words = 64 bytes, plenty for this program

    logic [31:0] mem [0:MEM_DEPTH-1];

    initial begin
        mem[0]  = 32'h002081B3; // ADD  x3,  x1, x2
        mem[1]  = 32'h40208233; // SUB  x4,  x1, x2
        mem[2]  = 32'h0020F2B3; // AND  x5,  x1, x2
        mem[3]  = 32'h0020E333; // OR   x6,  x1, x2
        mem[4]  = 32'h0020C3B3; // XOR  x7,  x1, x2
        mem[5]  = 32'h00209433; // SLL  x8,  x1, x2
        mem[6]  = 32'h0020D4B3; // SRL  x9,  x1, x2
        mem[7]  = 32'h4020D533; // SRA  x10, x1, x2
        mem[8]  = 32'h001125B3; // SLT  x11, x2, x1
        mem[9]  = 32'h00113633; // SLTU x12, x2, x1
        // Remaining entries default to 0 - opcode 0000000 is not
        // the R-type opcode, so the control unit safely produces
        // reg_write=0 for these (acts as a harmless idle/NOP).
        for (int i = 10; i < MEM_DEPTH; i++) begin
            mem[i] = 32'h0;
        end
    end

    // Combinational read - must return the instruction the SAME
    // cycle PC changes, required for single-cycle operation.
    // pc[5:2] gives a 4-bit word address (16 entries): bits [1:0]
    // are always 0 (word-aligned), bits above [5:2] are ignored
    // since this small ROM doesn't need the full 32-bit PC range.
    always_comb begin
        instruction = mem[pc[5:2]];
    end

endmodule
