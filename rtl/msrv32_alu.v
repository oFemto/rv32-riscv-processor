// =============================================================================
// Module : msrv32_alu
// Description : 32-bit ALU for ms_riscv32_mp core
//               Opcode encoding matches funct7[5] | funct3[2:0]
// =============================================================================
module msrv32_alu (
    input  wire [31:0] op_1_in,    // Operand 1 (from reg_block_2 rs1)
    input  wire [31:0] op_2_in,    // Operand 2 (from wb_mux: rs2 or imm)
    input  wire [3:0]  opcode_in,  // ALU opcode (from reg_block_2)
    output reg  [31:0] result_out  // Result (to wb_mux_sel_unit)
);
    // ALU Opcode definitions (from spec section 2.15.4)
    localparam ALU_ADD  = 4'b0000;
    localparam ALU_SLL  = 4'b0001;
    localparam ALU_SLT  = 4'b0010;
    localparam ALU_SLTU = 4'b0011;
    localparam ALU_XOR  = 4'b0100;
    localparam ALU_SRL  = 4'b0101;
    localparam ALU_OR   = 4'b0110;
    localparam ALU_AND  = 4'b0111;
    localparam ALU_SUB  = 4'b1000;
    localparam ALU_SRA  = 4'b1101;

    always @(*) begin
        case (opcode_in)
            ALU_ADD  : result_out = op_1_in + op_2_in;
            ALU_SUB  : result_out = op_1_in - op_2_in;
            ALU_SLL  : result_out = op_1_in << op_2_in[4:0];
            ALU_SLT  : result_out = ($signed(op_1_in) < $signed(op_2_in)) ? 32'd1 : 32'd0;
            ALU_SLTU : result_out = (op_1_in < op_2_in) ? 32'd1 : 32'd0;
            ALU_XOR  : result_out = op_1_in ^ op_2_in;
            ALU_SRL  : result_out = op_1_in >> op_2_in[4:0];
            ALU_SRA  : result_out = $signed(op_1_in) >>> op_2_in[4:0];
            ALU_OR   : result_out = op_1_in | op_2_in;
            ALU_AND  : result_out = op_1_in & op_2_in;
            default  : result_out = op_1_in + op_2_in;
        endcase
    end
endmodule
