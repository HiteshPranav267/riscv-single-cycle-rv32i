// ============================================================
// register_file.sv
// 32 registers, 32 bits each (RV32). x0 (register 0) is
// hardwired to always read as zero - a real RISC-V architectural
// rule, not a simplification: writes to x0 are silently ignored.
//
// Combinational reads (values available same cycle, no clock
// delay - real RISC-V register files work this way so the ALU
// can use operands in the SAME cycle they're read, which is
// required for a single-cycle design).
// Synchronous write (on clock edge only) - this is what makes
// it a real hardware register bank, not just a lookup table.
// ============================================================

module register_file (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [4:0]  rs1_addr,   // source register 1 address
    input  logic [4:0]  rs2_addr,   // source register 2 address
    input  logic [4:0]  rd_addr,    // destination register address
    input  logic [31:0] rd_data,    // data to write into rd
    input  logic        reg_write,  // write enable
    output logic [31:0] rs1_data,   // source register 1 value
    output logic [31:0] rs2_data    // source register 2 value
);

    // 32 registers x 32 bits. Modeled as an array of registers -
    // this becomes real flip-flop storage in hardware (or possibly
    // distributed RAM, depending on how synthesis interprets it -
    // worth checking at synthesis time, similar to the AES S-box).
    logic [31:0] regs [0:31];

    // ---- Reads: combinational, with x0 hardwired to zero ----
    always_comb begin
        rs1_data = (rs1_addr == 5'd0) ? 32'h0 : regs[rs1_addr];
        rs2_data = (rs2_addr == 5'd0) ? 32'h0 : regs[rs2_addr];
    end

    // ---- Write: synchronous, on clock edge, gated by reg_write ----
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i = 0; i < 32; i++) begin
                regs[i] <= 32'h0;
            end
        end
        else if (reg_write && (rd_addr != 5'd0)) begin
            // Explicitly guard against writing x0, even though reads
            // already force it to zero - without this guard, x0
            // could silently hold a nonzero value internally that
            // just never gets read, which is confusing to debug and
            // not how real hardware is built. Being explicit here
            // matches the actual architectural rule, not just its
            // visible effect.
            regs[rd_addr] <= rd_data;
        end
    end

endmodule
