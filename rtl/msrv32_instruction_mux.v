// =============================================================================
// Module : msrv32_instruction_mux
// Description : Selects between the real instruction and a NOP (ADDI x0,x0,0)
//               when flush_in is asserted. Extracts instruction fields.
// =============================================================================
module msrv32_instruction_mux (
    input  wire        flush_in,
    input  wire [31:0] ms_riscv32_mp_instr_in,
    output wire [6:0]  opcode_out,      // instr[6:0]
    output wire [2:0]  funct3_out,      // instr[14:12]
    output wire [6:0]  funct7_out,      // instr[31:25]
    output wire [4:0]  rs1addr_out,     // instr[19:15]
    output wire [4:0]  rs2addr_out,     // instr[24:20]
    output wire [4:0]  rdaddr_out,      // instr[11:7]
    output wire [11:0] csr_addr_out,    // instr[31:20]
    output wire [24:0] instr_out        // instr[31:7]
);
    // NOP = ADDI x0, x0, 0 = 32'h00000013
    wire [31:0] instr_mux = flush_in ? 32'h00000013 : ms_riscv32_mp_instr_in;

    assign opcode_out  = instr_mux[6:0];
    assign funct3_out  = instr_mux[14:12];
    assign funct7_out  = instr_mux[31:25];
    assign rs1addr_out = instr_mux[19:15];
    assign rs2addr_out = instr_mux[24:20];
    assign rdaddr_out  = instr_mux[11:7];
    assign csr_addr_out= instr_mux[31:20];
    assign instr_out   = instr_mux[31:7];
endmodule
