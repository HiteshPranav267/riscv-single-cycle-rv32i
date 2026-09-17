// ============================================================
// control_unit.sv
// Decodes an R-type instruction's opcode/funct3/funct7 fields
// into alu_ctrl (matching alu.sv's encoding) and reg_write.
// Purely combinational - decode must complete within the same
// cycle the instruction is fetched, for a single-cycle design.
// ============================================================

module control_unit (
    input  logic [6:0] opcode,
    input  logic [2:0] funct3,
    input  logic [6:0] funct7,
    output logic [3:0] alu_ctrl,
    output logic       reg_write
);

    // The single R-type opcode, per the RV32I spec. Every
    // instruction this processor supports uses this same opcode -
    // funct3/funct7 are what actually distinguish them.
    localparam logic [6:0] OPCODE_RTYPE = 7'b0110011;

    // Must match alu.sv's encoding exactly.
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
        // Defaults - important for avoiding inferred latches (see
        // note below): every output is assigned on every path
        // through this block, even the "invalid instruction" case.
        alu_ctrl  = ALU_ADD;
        reg_write = 1'b0;

        if (opcode == OPCODE_RTYPE) begin
            reg_write = 1'b1; // every R-type instruction writes rd

            // funct3 narrows down the operation; funct7 breaks the
            // remaining ties (ADD/SUB share funct3=000, SRL/SRA
            // share funct3=101 - this exactly mirrors the RV32I
            // spec's actual encoding table).
            case (funct3)
                3'b000: alu_ctrl = (funct7 == 7'b0100000) ? ALU_SUB : ALU_ADD;
                3'b001: alu_ctrl = ALU_SLL;
                3'b010: alu_ctrl = ALU_SLT;
                3'b011: alu_ctrl = ALU_SLTU;
                3'b100: alu_ctrl = ALU_XOR;
                3'b101: alu_ctrl = (funct7 == 7'b0100000) ? ALU_SRA : ALU_SRL;
                3'b110: alu_ctrl = ALU_OR;
                3'b111: alu_ctrl = ALU_AND;
                default: alu_ctrl = ALU_ADD; // unreachable (funct3 covers all 3-bit values), kept for safety
            endcase
        end
        // else: opcode isn't R-type - reg_write stays 0, alu_ctrl
        // stays at its default. This processor doesn't support any
        // other instruction type yet (see design_decisions.md), so
        // this is a deliberate "do nothing safely" fallback, not a
        // bug or omission.
    end

endmodule
