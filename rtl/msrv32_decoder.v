// =============================================================================
// Module : msrv32_decoder
// Description : Instruction decoder. Generates all control signals from the
//               instruction opcode, funct3, funct7 fields.
// =============================================================================
module msrv32_decoder (
    input  wire [6:0]  opcode_in,           // Full opcode [6:0]
    input  wire        funct7_5_in,         // funct7 bit 5 (instr[30])
    input  wire [2:0]  funct3_in,
    input  wire [1:0]  iadder_out_1_to_0_in,// [1:0] of iadder for misalign check
    input  wire        trap_taken_in,        // From machine control
    // Outputs
    output wire [3:0]  alu_opcode_out,
    output wire        mem_wr_req_out,
    output wire [1:0]  load_size_out,
    output wire        load_unsigned_out,
    output wire        alu_src_out,
    output wire        iadder_src_out,
    output wire        csr_wr_en_out,
    output wire        rf_wr_en_out,
    output wire [2:0]  wb_mux_sel_out,
    output wire [2:0]  imm_type_out,
    output wire [2:0]  csr_op_out,
    output wire        illegal_instr_out,
    output wire        misaligned_load_out,
    output wire        misaligned_store_out
);
    // ------------------------------------------------------------------
    // Instruction type decode from opcode[6:2]
    // ------------------------------------------------------------------
    wire [4:0] op = opcode_in[6:2];

    wire is_branch  = (op == 5'b11000);
    wire is_jal     = (op == 5'b11011);
    wire is_jalr    = (op == 5'b11001);
    wire is_lui     = (op == 5'b01101);
    wire is_auipc   = (op == 5'b00101);
    wire is_op      = (op == 5'b01100); // R-type ALU
    wire is_op_imm  = (op == 5'b00100); // I-type ALU
    wire is_load    = (op == 5'b00000);
    wire is_store   = (op == 5'b01000);
    wire is_system  = (op == 5'b11100);
    wire is_misc_mem= (op == 5'b00011); // FENCE

    // CSR instruction: system + funct3 != 000
    wire is_csr = is_system & (funct3_in[2] | funct3_in[1] | funct3_in[0]);

    // Valid implemented opcodes
    wire is_implemented_instr = is_branch | is_jal | is_jalr | is_lui |
                                 is_auipc | is_op | is_op_imm | is_load |
                                 is_store | is_system | is_misc_mem;

    // ------------------------------------------------------------------
    // a) ALU opcode[2:0] = funct3
    // b) ALU opcode[3] = funct7_5 & ~(is_addi|is_slti|is_sltiu|is_andi|is_ori|is_xori)
    // ------------------------------------------------------------------
    wire is_addi  = is_op_imm & (funct3_in == 3'b000);
    wire is_slti  = is_op_imm & (funct3_in == 3'b010);
    wire is_sltiu = is_op_imm & (funct3_in == 3'b011);
    wire is_andi  = is_op_imm & (funct3_in == 3'b111);
    wire is_ori   = is_op_imm & (funct3_in == 3'b110);
    wire is_xori  = is_op_imm & (funct3_in == 3'b100);

    assign alu_opcode_out[2:0] = funct3_in;
    assign alu_opcode_out[3]   = funct7_5_in &
                                  ~(is_addi | is_slti | is_sltiu |
                                    is_andi | is_ori  | is_xori);

    // ------------------------------------------------------------------
    // c) load_size = funct3[1:0],  load_unsigned = funct3[2]
    // ------------------------------------------------------------------
    assign load_size_out     = funct3_in[1:0];
    assign load_unsigned_out = funct3_in[2];

    // ------------------------------------------------------------------
    // d) alu_src: 1 when immediate is 2nd operand (all non R-type)
    //    5th bit of opcode = opcode[5]; R-type has opcode[5]=1, others 0
    // ------------------------------------------------------------------
    assign alu_src_out = ~opcode_in[5];

    // ------------------------------------------------------------------
    // e) iadder_src: 1 for load/store/jalr (rs1+imm), 0 for others (pc+imm)
    // ------------------------------------------------------------------
    assign iadder_src_out = is_load | is_store | is_jalr;

    // ------------------------------------------------------------------
    // f) csr_wr_en: enabled for CSR instructions
    // ------------------------------------------------------------------
    assign csr_wr_en_out = is_csr;

    // ------------------------------------------------------------------
    // g) rf_wr_en: write to register file
    // ------------------------------------------------------------------
    assign rf_wr_en_out = is_lui | is_auipc | is_jalr | is_jal |
                          is_op  | is_load  | is_csr  | is_op_imm;

    // ------------------------------------------------------------------
    // h) wb_mux_sel
    //    [0] = is_load | is_auipc | is_jal | is_jalr
    //    [1] = is_lui  | is_auipc
    //    [2] = is_csr  | is_jal   | is_jalr
    // ------------------------------------------------------------------
    assign wb_mux_sel_out[0] = is_load | is_auipc | is_jal | is_jalr;
    assign wb_mux_sel_out[1] = is_lui  | is_auipc;
    assign wb_mux_sel_out[2] = is_csr  | is_jal   | is_jalr;

    // ------------------------------------------------------------------
    // i) imm_type
    //    [0] = is_op_imm | is_load | is_jalr | is_branch | is_jal
    //    [1] = is_store  | is_branch | is_csr
    //    [2] = is_lui    | is_auipc  | is_jal | is_csr
    // ------------------------------------------------------------------
    assign imm_type_out[0] = is_op_imm | is_load | is_jalr | is_branch | is_jal;
    assign imm_type_out[1] = is_store  | is_branch | is_csr;
    assign imm_type_out[2] = is_lui    | is_auipc  | is_jal | is_csr;

    // ------------------------------------------------------------------
    // j) illegal_instr: no valid opcode
    // ------------------------------------------------------------------
    assign illegal_instr_out = ~is_implemented_instr;

    // ------------------------------------------------------------------
    // k) csr_op = funct3
    // ------------------------------------------------------------------
    assign csr_op_out = funct3_in;

    // ------------------------------------------------------------------
    // l/m) Misalignment detection
    //      mal_word: word access with iadder[1:0] != 00
    //      mal_half: half access with iadder[0] != 0
    // ------------------------------------------------------------------
    wire is_word = (funct3_in[1:0] == 2'b10);
    wire is_half = (funct3_in[1:0] == 2'b01);
    wire mal_word = is_word & (|iadder_out_1_to_0_in);
    wire mal_half = is_half & iadder_out_1_to_0_in[0];

    assign misaligned_load_out  = (mal_word | mal_half) & is_load;
    assign misaligned_store_out = (mal_word | mal_half) & is_store;

    // ------------------------------------------------------------------
    // n) mem_wr_req: store + no trap + no misalignment
    // ------------------------------------------------------------------
    assign mem_wr_req_out = is_store & ~trap_taken_in & ~mal_word & ~mal_half;

endmodule
