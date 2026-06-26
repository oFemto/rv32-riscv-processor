// =============================================================================
// Module : ms_riscv32_mp
// Description : Top-level integration of Maven Silicon 3-stage pipelined RISC-V
//               processor. Instantiates and wires all 16 sub-modules together.
//
// Pipeline Stages:
//   Stage 1 (Fetch):     pc_mux -> reg_block_1
//   Stage 2 (Decode):    instruction_mux, imm_generator, immediate_adder,
//                        integer_file, branch_unit, decoder, wr_en_generator,
//                        machine_control, csr_file, store_unit -> reg_block_2
//   Stage 3 (Execute):   alu, load_unit, wb_mux_sel_unit -> integer_file (wr port)
// =============================================================================
module ms_riscv32_mp (
    // --------- Inputs (from external/system) -----------------------------------
    input  wire        ms_riscv32_mp_clk_in,
    input  wire        ms_riscv32_mp_rst_in,
    input  wire        ms_riscv32_mp_instr_hready_in,  // I-mem ready
    input  wire [31:0] ms_riscv32_mp_instr_in,          // Instruction from I-mem
    input  wire        ms_riscv32_mp_data_hready_in,    // D-mem write ready
    input  wire        ms_riscv32_mp_hresp_in,          // D-mem read response (active low)
    input  wire [31:0] ms_riscv32_mp_dmdata_in,         // D-mem read data
    input  wire [63:0] ms_riscv32_mp_rc_in,             // Real-time counter
    input  wire        ms_riscv32_mp_eirq_in,           // External interrupt
    input  wire        ms_riscv32_mp_tirq_in,           // Timer interrupt
    input  wire        ms_riscv32_mp_sirq_in,           // Software interrupt
    // --------- Outputs (to external memory subsystem) -------------------------
    output wire [31:0] ms_riscv32_mp_imaddr_out,        // Instruction address
    output wire [31:0] ms_riscv32_mp_dmaddr_out,        // Data address
    output wire [31:0] ms_riscv32_mp_dmdata_out,        // Data to write
    output wire        ms_riscv32_mp_dmwr_req_out,      // Data write request
    output wire [3:0]  ms_riscv32_mp_dmwr_mask_out,     // Byte-write mask
    output wire [1:0]  ms_riscv32_mp_data_htrans_out    // AHB transfer type
);
    // ==========================================================================
    // INTERNAL WIRE DECLARATIONS
    // ==========================================================================

    // ---- Stage 1 wires ----
    wire [31:0] pc_mux_out;          // pc_mux  -> reg_block_1
    wire [31:0] pc_out;              // reg_block_1 -> imm_adder, pc_mux, reg_block_2
    wire [31:0] pc_plus_4_out;       // pc_mux -> reg_block_2
    wire        misaligned_instr_logic_out; // pc_mux -> machine_control

    // ---- Stage 2: instruction_mux outputs ----
    wire [6:0]  opcode_out;
    wire [2:0]  funct3_out;
    wire [6:0]  funct7_out;
    wire [4:0]  rs1addr_out;
    wire [4:0]  rs2addr_out;
    wire [4:0]  rdaddr_out;
    wire [11:0] csr_addr_out;
    wire [24:0] instr_out;           // instr[31:7] -> imm_generator

    // ---- Stage 2: imm_generator output ----
    wire [31:0] imm_out;

    // ---- Stage 2: immediate_adder output ----
    wire [31:0] iadder_out;

    // ---- Stage 2: integer_file outputs ----
    wire [31:0] rs1_out;
    wire [31:0] rs2_out;

    // ---- Stage 2: branch_unit output ----
    wire        branch_taken_out;

    // ---- Stage 2: decoder outputs ----
    wire [3:0]  alu_opcode_out;
    wire        mem_wr_req_out;
    wire [1:0]  load_size_out;
    wire        load_unsigned_out;
    wire        alu_src_out;
    wire        iadder_src_out;
    wire        csr_wr_en_out;
    wire        rf_wr_en_out;
    wire [2:0]  wb_mux_sel_out;
    wire [2:0]  imm_type_out;
    wire [2:0]  csr_op_out;
    wire        illegal_instr_out;
    wire        misaligned_load_out;
    wire        misaligned_store_out;

    // ---- Stage 2: machine_control outputs ----
    wire        i_or_e_out;
    wire [3:0]  cause_out;
    wire        set_cause_out;
    wire        set_epc_out;
    wire        instret_inc_out;
    wire        mie_clear_out;
    wire        mie_set_out;
    wire        misaligned_exception_out;
    wire        flush_out;
    wire        trap_taken_out;
    wire [1:0]  pc_src_out;

    // ---- Stage 2: csr_file outputs ----
    wire [31:0] csr_data_out;
    wire [31:0] epc_out;
    wire [31:0] trap_address_out;
    wire        mie_csr_out, meie_out, mtie_out, msie_out;
    wire        meip_out, mtip_out, msip_out;

    // ---- Stage 2: wr_en_generator outputs ----
    wire        wr_en_integer_file_out;
    wire        wr_en_csr_file_out;

    // ---- Stage 2 -> Stage 3: reg_block_2 outputs (pipeline register) ----
    wire [4:0]  rd_addr_reg_out;
    wire [11:0] csr_addr_reg_out;
    wire [31:0] rs1_reg_out;
    wire [31:0] rs2_reg_out;
    wire [31:0] pc_reg_out;
    wire [31:0] pc_plus_4_reg_out;
    wire [31:0] iadder_out_reg_out;
    wire [3:0]  alu_opcode_reg_out;
    wire [1:0]  load_size_reg_out;
    wire        load_unsigned_reg_out;
    wire        alu_src_reg_out;
    wire        csr_wr_en_reg_out;
    wire        rf_wr_en_reg_out;
    wire [2:0]  wb_mux_sel_reg_out;
    wire [2:0]  csr_op_reg_out;
    wire [31:0] imm_reg_out;

    // ---- Stage 3: ALU output ----
    wire [31:0] alu_result_out;

    // ---- Stage 3: load_unit output ----
    wire [31:0] lu_output_out;

    // ---- Stage 3: wb_mux_sel_unit outputs ----
    wire [31:0] wb_mux_out;
    wire [31:0] alu_2nd_src_mux_out;

    // ==========================================================================
    // STAGE 1 : Fetch
    // ==========================================================================
    msrv32_pc_mux u_pc_mux (
        .rst_in           (ms_riscv32_mp_rst_in),
        .pc_src_in        (pc_src_out),
        .ahb_ready_in     (ms_riscv32_mp_instr_hready_in),
        .epc_in           (epc_out),
        .trap_address_in  (trap_address_out),
        .branch_taken_in  (branch_taken_out),
        .iaddr_in         (iadder_out),
        .pc_in            (pc_out),
        .iaddr_out        (ms_riscv32_mp_imaddr_out),
        .pc_plus_4_out    (pc_plus_4_out),
        .misaligned_instr_logic_out(misaligned_instr_logic_out),
        .pc_mux_out       (pc_mux_out)
    );

    msrv32_reg_block_1 u_reg_block_1 (
        .ms_riscv32_mp_clk_in(ms_riscv32_mp_clk_in),
        .ms_riscv32_mp_rst_in(ms_riscv32_mp_rst_in),
        .pc_mux_in           (pc_mux_out),
        .pc_out              (pc_out)
    );

    // ==========================================================================
    // STAGE 2 : Decode / Execute Address
    // ==========================================================================
    msrv32_instruction_mux u_instruction_mux (
        .flush_in              (flush_out),
        .ms_riscv32_mp_instr_in(ms_riscv32_mp_instr_in),
        .opcode_out            (opcode_out),
        .funct3_out            (funct3_out),
        .funct7_out            (funct7_out),
        .rs1addr_out           (rs1addr_out),
        .rs2addr_out           (rs2addr_out),
        .rdaddr_out            (rdaddr_out),
        .csr_addr_out          (csr_addr_out),
        .instr_out             (instr_out)
    );

    msrv32_imm_generator u_imm_generator (
        .instr_in   (instr_out),
        .imm_type_in(imm_type_out),
        .imm_out    (imm_out)
    );

    msrv32_immediate_adder u_immediate_adder (
        .pc_in        (pc_out),
        .rs1_in       (rs1_out),
        .iadder_src_in(iadder_src_out),
        .imm_in       (imm_out),
        .iadder_out   (iadder_out)
    );

    msrv32_integer_file u_integer_file (
        .ms_riscv32_mp_clk_in(ms_riscv32_mp_clk_in),
        .ms_riscv32_mp_rst_in(ms_riscv32_mp_rst_in),
        .rs1_addr_in         (rs1addr_out),
        .rs2_addr_in         (rs2addr_out),
        .rd_addr_in          (rd_addr_reg_out),      // From stage 3 writeback
        .rd_in               (wb_mux_out),           // From stage 3 writeback
        .wr_en_in            (wr_en_integer_file_out),
        .rs1_out             (rs1_out),
        .rs2_out             (rs2_out)
    );

    msrv32_branch_unit u_branch_unit (
        .rs1_in           (rs1_out),
        .rs2_in           (rs2_out),
        .opcode_6_to_2_in (opcode_out[6:2]),
        .funct3_in        (funct3_out),
        .branch_taken_out (branch_taken_out)
    );

    msrv32_decoder u_decoder (
        .opcode_in           (opcode_out),
        .funct7_5_in         (funct7_out[5]),
        .funct3_in           (funct3_out),
        .iadder_out_1_to_0_in(iadder_out[1:0]),
        .trap_taken_in       (trap_taken_out),
        .alu_opcode_out      (alu_opcode_out),
        .mem_wr_req_out      (mem_wr_req_out),
        .load_size_out       (load_size_out),
        .load_unsigned_out   (load_unsigned_out),
        .alu_src_out         (alu_src_out),
        .iadder_src_out      (iadder_src_out),
        .csr_wr_en_out       (csr_wr_en_out),
        .rf_wr_en_out        (rf_wr_en_out),
        .wb_mux_sel_out      (wb_mux_sel_out),
        .imm_type_out        (imm_type_out),
        .csr_op_out          (csr_op_out),
        .illegal_instr_out   (illegal_instr_out),
        .misaligned_load_out (misaligned_load_out),
        .misaligned_store_out(misaligned_store_out)
    );

    msrv32_wr_en_generator u_wr_en_generator (
        .flush_in              (flush_out),
        .rf_wr_en_reg_in       (rf_wr_en_reg_out),
        .csr_wr_en_reg_in      (csr_wr_en_reg_out),
        .wr_en_integer_file_out(wr_en_integer_file_out),
        .wr_en_csr_file_out    (wr_en_csr_file_out)
    );

    msrv32_machine_control u_machine_control (
        .ms_riscv32_mp_clk_in   (ms_riscv32_mp_clk_in),
        .ms_riscv32_mp_rst_in   (ms_riscv32_mp_rst_in),
        .ms_riscv32_mp_eirq_in  (ms_riscv32_mp_eirq_in),
        .ms_riscv32_mp_tirq_in  (ms_riscv32_mp_tirq_in),
        .ms_riscv32_mp_sirq_in  (ms_riscv32_mp_sirq_in),
        .illegal_instr_in       (illegal_instr_out),
        .misaligned_load_in     (misaligned_load_out),
        .misaligned_store_in    (misaligned_store_out),
        .misaligned_instr_in    (misaligned_instr_logic_out),
        .opcode_6_to_2_in       (opcode_out[6:2]),
        .funct3_in              (funct3_out),
        .funct7_in              (funct7_out),
        .rs1_addr_in            (rs1addr_out),
        .rs2_addr_in            (rs2addr_out),
        .rd_addr_in             (rdaddr_out),
        .mie_in                 (mie_csr_out),
        .meie_in                (meie_out),
        .mtie_in                (mtie_out),
        .msie_in                (msie_out),
        .meip_in                (meip_out),
        .mtip_in                (mtip_out),
        .msip_in                (msip_out),
        .i_or_e_out             (i_or_e_out),
        .cause_out              (cause_out),
        .set_cause_out          (set_cause_out),
        .set_epc_out            (set_epc_out),
        .instret_inc_out        (instret_inc_out),
        .mie_clear_out          (mie_clear_out),
        .mie_set_out            (mie_set_out),
        .misaligned_exception_out(misaligned_exception_out),
        .flush_out              (flush_out),
        .trap_taken_out         (trap_taken_out),
        .pc_src_out             (pc_src_out)
    );

    msrv32_csr_file u_csr_file (
        .ms_riscv32_mp_clk_in (ms_riscv32_mp_clk_in),
        .ms_riscv32_mp_rst_in (ms_riscv32_mp_rst_in),
        .wr_en_in             (wr_en_csr_file_out),
        .csr_addr_in          (csr_addr_reg_out),
        .csr_op_in            (csr_op_reg_out),
        .csr_uimm_in          (imm_reg_out[4:0]),
        .csr_data_in          (rs1_reg_out),
        .pc_in                (pc_reg_out),
        .ms_riscv32_mp_eirq_in(ms_riscv32_mp_eirq_in),
        .ms_riscv32_mp_tirq_in(ms_riscv32_mp_tirq_in),
        .ms_riscv32_mp_sirq_in(ms_riscv32_mp_sirq_in),
        .ms_riscv32_mp_rc_in  (ms_riscv32_mp_rc_in),
        .i_or_e_in            (i_or_e_out),
        .cause_in             (cause_out),
        .set_cause_in         (set_cause_out),
        .set_epc_in           (set_epc_out),
        .instret_inc_in       (instret_inc_out),
        .mie_clear_in         (mie_clear_out),
        .mie_set_in           (mie_set_out),
        .iadder_in            (iadder_out_reg_out),
        .csr_data_out         (csr_data_out),
        .epc_out              (epc_out),
        .trap_address_out     (trap_address_out),
        .mie_out              (mie_csr_out),
        .meie_out             (meie_out),
        .mtie_out             (mtie_out),
        .msie_out             (msie_out),
        .meip_out             (meip_out),
        .mtip_out             (mtip_out),
        .msip_out             (msip_out)
    );

    msrv32_store_unit u_store_unit (
        .funct3_in                   (funct3_out[1:0]),
        .iadder_in                   (iadder_out),
        .rs2_in                      (rs2_out),
        .mem_wr_req_in               (mem_wr_req_out),
        .ahb_ready_in                (ms_riscv32_mp_data_hready_in),
        .ms_riscv32_mp_dmdata_out    (ms_riscv32_mp_dmdata_out),
        .ms_riscv32_mp_dmaddr_out    (ms_riscv32_mp_dmaddr_out),
        .ms_riscv32_mp_dmwr_mask_out (ms_riscv32_mp_dmwr_mask_out),
        .ms_riscv32_mp_dmwr_req_out  (ms_riscv32_mp_dmwr_req_out),
        .ahb_htrans_out              (ms_riscv32_mp_data_htrans_out)
    );

    // -------- Pipeline register: Stage 2 -> Stage 3 --------
    msrv32_reg_block_2 u_reg_block_2 (
        .clk_in               (ms_riscv32_mp_clk_in),
        .reset_in             (ms_riscv32_mp_rst_in),
        // Inputs from Stage 2
        .rd_addr_in           (rdaddr_out),
        .csr_addr_in          (csr_addr_out),
        .rs1_in               (rs1_out),
        .rs2_in               (rs2_out),
        .pc_in                (pc_out),
        .pc_plus_4_in         (pc_plus_4_out),
        .branch_taken_in      (branch_taken_out),
        .iadder_in            (iadder_out),
        .alu_opcode_in        (alu_opcode_out),
        .load_size_in         (load_size_out),
        .load_unsigned_in     (load_unsigned_out),
        .alu_src_in           (alu_src_out),
        .csr_wr_en_in         (csr_wr_en_out),
        .rf_wr_en_in          (rf_wr_en_out),
        .wb_mux_sel_in        (wb_mux_sel_out),
        .csr_op_in            (csr_op_out),
        .imm_in               (imm_out),
        // Registered outputs to Stage 3
        .rd_addr_reg_out      (rd_addr_reg_out),
        .csr_addr_reg_out     (csr_addr_reg_out),
        .rs1_reg_out          (rs1_reg_out),
        .rs2_reg_out          (rs2_reg_out),
        .pc_reg_out           (pc_reg_out),
        .pc_plus_4_reg_out    (pc_plus_4_reg_out),
        .iadder_out_reg_out   (iadder_out_reg_out),
        .alu_opcode_reg_out   (alu_opcode_reg_out),
        .load_size_reg_out    (load_size_reg_out),
        .load_unsigned_reg_out(load_unsigned_reg_out),
        .alu_src_reg_out      (alu_src_reg_out),
        .csr_wr_en_reg_out    (csr_wr_en_reg_out),
        .rf_wr_en_reg_out     (rf_wr_en_reg_out),
        .wb_mux_sel_reg_out   (wb_mux_sel_reg_out),
        .csr_op_reg_out       (csr_op_reg_out),
        .imm_reg_out          (imm_reg_out)
    );

    // ==========================================================================
    // STAGE 3 : Execute / Memory Access / Writeback
    // ==========================================================================
    msrv32_alu u_alu (
        .op_1_in   (rs1_reg_out),
        .op_2_in   (alu_2nd_src_mux_out),
        .opcode_in (alu_opcode_reg_out),
        .result_out(alu_result_out)
    );

    msrv32_load_unit u_load_unit (
        .ahb_resp_in             (ms_riscv32_mp_hresp_in),
        .ms_riscv32_mp_dmdata_in (ms_riscv32_mp_dmdata_in),
        .iadder_out_1_to_0_in    (iadder_out_reg_out[1:0]),
        .load_unsigned_in        (load_unsigned_reg_out),
        .load_size_in            (load_size_reg_out),
        .lu_output_out           (lu_output_out)
    );

    msrv32_wb_mux_sel_unit u_wb_mux_sel_unit (
        .wb_mux_sel_reg_in   (wb_mux_sel_reg_out),
        .alu_result_in       (alu_result_out),
        .lu_output_in        (lu_output_out),
        .imm_reg_in          (imm_reg_out),
        .iadder_out_reg_in   (iadder_out_reg_out),
        .csr_data_in         (csr_data_out),
        .pc_plus_4_reg_in    (pc_plus_4_reg_out),
        .rs2_reg_in          (rs2_reg_out),
        .alu_src_reg_in      (alu_src_reg_out),
        .wb_mux_out          (wb_mux_out),
        .alu_2nd_src_mux_out (alu_2nd_src_mux_out)
    );

endmodule
