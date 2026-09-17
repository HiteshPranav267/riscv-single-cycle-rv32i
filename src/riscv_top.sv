// ============================================================
// riscv_top.sv
// Single-cycle RISC-V (RV32I, R-type subset) processor top level.
// Wires together: PC register, instruction memory, instruction
// decode (field extraction), control unit, register file, ALU.
//
// "Single-cycle" means: fetch, decode, execute, and register
// write-back ALL happen within ONE clock cycle, for every
// instruction. This is why every module so far (instruction
// memory read, control unit decode, register file read, ALU
// compute) is purely combinational - only the PC and the
// register file's WRITE are actual clocked (always_ff) state.
// Everything else is "instant" logic computed fresh every cycle.
// ============================================================

module riscv_top (
    input  logic clk,
    input  logic rst_n
);

    // ---- Program Counter ----
    // The only piece of "sequencing" state in this whole processor
    // (besides the register file itself). Increments by 4 every
    // cycle, unconditionally - no branches exist in this
    // instruction subset, so PC+4 is the only possible next value.
    logic [31:0] pc;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            pc <= 32'h0;
        else
            pc <= pc + 32'd4;
    end

    // ---- Instruction Fetch ----
    logic [31:0] instruction;

    instruction_memory imem (
        .pc          (pc),
        .instruction (instruction)
    );

    // ---- Instruction Decode: field extraction ----
    // Pure wire slicing - free in hardware, same as ShiftRows was
    // in the AES project. No logic, just naming which bits are which.
    logic [6:0] opcode;
    logic [4:0] rd_addr;
    logic [2:0] funct3;
    logic [4:0] rs1_addr;
    logic [4:0] rs2_addr;
    logic [6:0] funct7;

    assign opcode   = instruction[6:0];
    assign rd_addr  = instruction[11:7];
    assign funct3   = instruction[14:12];
    assign rs1_addr = instruction[19:15];
    assign rs2_addr = instruction[24:20];
    assign funct7   = instruction[31:25];

    // ---- Control Unit ----
    logic [3:0] alu_ctrl;
    logic       reg_write;

    control_unit ctrl (
        .opcode    (opcode),
        .funct3    (funct3),
        .funct7    (funct7),
        .alu_ctrl  (alu_ctrl),
        .reg_write (reg_write)
    );

    // ---- Register File ----
    logic [31:0] rs1_data;
    logic [31:0] rs2_data;
    logic [31:0] alu_result;

    register_file rf (
        .clk       (clk),
        .rst_n     (rst_n),
        .rs1_addr  (rs1_addr),
        .rs2_addr  (rs2_addr),
        .rd_addr   (rd_addr),
        .rd_data   (alu_result),  // ALU result feeds STRAIGHT back
                                   // into the write port - this is
                                   // what "single-cycle" means in
                                   // practice: no pipeline register
                                   // between execute and write-back.
        .reg_write (reg_write),
        .rs1_data  (rs1_data),
        .rs2_data  (rs2_data)
    );

    // ---- ALU (Execute) ----
    alu alu_inst (
        .operand_a (rs1_data),
        .operand_b (rs2_data),
        .alu_ctrl  (alu_ctrl),
        .result    (alu_result)
    );

endmodule
