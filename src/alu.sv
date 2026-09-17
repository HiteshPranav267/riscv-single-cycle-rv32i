// ============================================================
// alu.sv
// Performs all 10 R-type RV32I operations, selected by a 4-bit
// alu_ctrl signal (produced by the control unit, next module).
// Purely combinational - result must be ready the same cycle,
// required for a single-cycle CPU (no clock here at all).
// ============================================================

module alu (
    input  logic [31:0] operand_a,   // rs1_data
    input  logic [31:0] operand_b,   // rs2_data
    input  logic [3:0]  alu_ctrl,    // operation select
    output logic [31:0] result
);

    // ALU operation encoding - arbitrary but fixed choice, matched
    // by the control unit's decode table (see control_unit.sv).
    localparam logic [3:0] ALU_ADD  = 4'b0000;
    localparam logic [3:0] ALU_SUB  = 4'b0001;
    localparam logic [3:0] ALU_AND  = 4'b0010;
    localparam logic [3:0] ALU_OR   = 4'b0011;
    localparam logic [3:0] ALU_XOR  = 4'b0100;
    localparam logic [3:0] ALU_SLL  = 4'b0101;
    localparam logic [3:0] ALU_SRL  = 4'b0110;
    localparam logic [3:0] ALU_SRA  = 4'b0111;
    localparam logic [3:0] ALU_SLT  = 4'b1000;
    localparam logic [3:0] ALU_SLTU = 4'b1001;

    always_comb begin
        case (alu_ctrl)
            ALU_ADD:  result = operand_a + operand_b;
            ALU_SUB:  result = operand_a - operand_b;
            ALU_AND:  result = operand_a & operand_b;
            ALU_OR:   result = operand_a | operand_b;
            ALU_XOR:  result = operand_a ^ operand_b;

            // Shift amount is only the bottom 5 bits of operand_b -
            // this matches the RISC-V spec exactly (shifts by more
            // than 31 don't make sense for a 32-bit value, so the
            // ISA defines only the low 5 bits as significant).
            ALU_SLL:  result = operand_a << operand_b[4:0];
            ALU_SRL:  result = operand_a >> operand_b[4:0];

            // Arithmetic right shift: sign-extends, unlike SRL.
            // $signed(...) tells the tool to treat operand_a as
            // signed for this operation, so >>> replicates the
            // sign bit into vacated positions instead of filling
            // with zero.
            ALU_SRA:  result = $signed(operand_a) >>> operand_b[4:0];

            // Set-less-than: result is 1 or 0, not a full comparison
            // flag - this is how RISC-V does comparisons, since
            // there's no separate flags register in this ISA.
            ALU_SLT:  result = ($signed(operand_a) < $signed(operand_b)) ? 32'h1 : 32'h0;
            ALU_SLTU: result = (operand_a < operand_b) ? 32'h1 : 32'h0; // unsigned compare

            default:  result = 32'h0;
        endcase
    end

endmodule
