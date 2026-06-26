// =============================================================================
// Module : msrv32_immediate_adder
// Description : Adds immediate to either PC or RS1 depending on iadder_src_in.
//               Used for branch target, load/store address, JALR, JAL, AUIPC.
// =============================================================================
module msrv32_immediate_adder (
    input  wire [31:0] pc_in,           // Program counter (from reg_block_1)
    input  wire [31:0] rs1_in,          // Source register 1 (from integer_file)
    input  wire        iadder_src_in,   // 1=rs1+imm, 0=pc+imm (from decoder)
    input  wire [31:0] imm_in,          // Immediate value (from imm_generator)
    output wire [31:0] iadder_out       // Result address
);
    assign iadder_out = (iadder_src_in ? rs1_in : pc_in) + imm_in;
endmodule
