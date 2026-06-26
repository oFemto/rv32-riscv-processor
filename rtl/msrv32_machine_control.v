// =============================================================================
// Module : msrv32_machine_control
// Description : FSM-based machine control unit. Manages core states:
//               RESET, OPERATING, TRAP_TAKEN, TRAP_RETURN.
//               Handles interrupts, exceptions, flush, and PC source select.
// =============================================================================
module msrv32_machine_control (
    input  wire        ms_riscv32_mp_clk_in,
    input  wire        ms_riscv32_mp_rst_in,
    // Interrupt requests
    input  wire        ms_riscv32_mp_eirq_in,
    input  wire        ms_riscv32_mp_tirq_in,
    input  wire        ms_riscv32_mp_sirq_in,
    // Exception sources (from decoder)
    input  wire        illegal_instr_in,
    input  wire        misaligned_load_in,
    input  wire        misaligned_store_in,
    input  wire        misaligned_instr_in,  // from PC mux
    // Instruction fields (from instruction_mux)
    input  wire [4:0]  opcode_6_to_2_in,
    input  wire [2:0]  funct3_in,
    input  wire [6:0]  funct7_in,
    input  wire [4:0]  rs1_addr_in,
    input  wire [4:0]  rs2_addr_in,
    input  wire [4:0]  rd_addr_in,
    // CSR inputs
    input  wire        mie_in,
    input  wire        meie_in,
    input  wire        mtie_in,
    input  wire        msie_in,
    input  wire        meip_in,
    input  wire        mtip_in,
    input  wire        msip_in,
    // Outputs to CSR file
    output wire        i_or_e_out,
    output wire [3:0]  cause_out,
    output wire        set_cause_out,
    output wire        set_epc_out,
    output wire        instret_inc_out,
    output wire        mie_clear_out,
    output wire        mie_set_out,
    output wire        misaligned_exception_out,
    // Pipeline control outputs
    output wire        flush_out,
    output wire        trap_taken_out,
    output wire [1:0]  pc_src_out
);
    // State encoding
    localparam STATE_RESET       = 2'b00;
    localparam STATE_OPERATING   = 2'b11;
    localparam STATE_TRAP_TAKEN  = 2'b10;
    localparam STATE_TRAP_RETURN = 2'b01;

    // PC source encoding
    localparam PC_BOOT = 2'b00;
    localparam PC_EPC  = 2'b01;
    localparam PC_TRAP = 2'b10;
    localparam PC_NEXT = 2'b11;

    reg [1:0] curr_state, next_state;

    // ------------------------------------------------------------------
    // Internal control signals from Internal Control Logic
    // ------------------------------------------------------------------
    // Identify special instructions
    wire funct7_wfi   = (funct7_in == 7'b0001000);
    wire funct7_mret  = (funct7_in == 7'b0011000);
    wire is_system    = (opcode_6_to_2_in == 5'b11100);
    wire funct3_zero  = (funct3_in == 3'b000);
    wire funct7_zero  = (funct7_in == 7'b0000000);
    wire rs1_zero     = (rs1_addr_in == 5'b00000);
    wire rs2_zero     = (rs2_addr_in == 5'b00000);
    wire rd_zero      = (rd_addr_in  == 5'b00000);
    wire rs2_wfi      = (rs2_addr_in == 5'b00101);
    wire rs2_mret     = (rs2_addr_in == 5'b00010);
    wire rs2_ebreak   = (rs2_addr_in == 5'b00001);
    wire is_csr       = is_system & (funct3_in[2] | funct3_in[1] | funct3_in[0]);

    // Trap conditions
    wire exception    = illegal_instr_in | misaligned_load_in |
                        misaligned_store_in | misaligned_instr_in;
    wire ip           = meip_in | mtip_in | msip_in;
    wire eip          = meip_in & meie_in;
    wire tip          = mtip_in & mtie_in;
    wire sip          = msip_in & msie_in;
    wire is_system_f3z= is_system & funct3_zero & funct7_zero & rs1_zero & rd_zero;
    wire is_ecall     = is_system_f3z & rs2_zero;
    wire is_ebreak    = is_system_f3z & rs2_ebreak;
    wire mret         = is_system & funct3_zero & funct7_mret & rs1_zero & rd_zero & rs2_mret;
    wire wfi          = is_system & funct3_zero & funct7_wfi  & rs1_zero & rd_zero & rs2_wfi;

    wire interrupt    = (eip | tip | sip) & mie_in;
    wire trap_taken   = exception | interrupt | is_ecall | is_ebreak;

    // ------------------------------------------------------------------
    // State register
    // ------------------------------------------------------------------
    always @(posedge ms_riscv32_mp_clk_in or posedge ms_riscv32_mp_rst_in) begin
        if (ms_riscv32_mp_rst_in)
            curr_state <= STATE_RESET;
        else
            curr_state <= next_state;
    end

    // ------------------------------------------------------------------
    // Next state logic
    // ------------------------------------------------------------------
    always @(*) begin
        case (curr_state)
            STATE_RESET      : next_state = STATE_OPERATING;
            STATE_OPERATING  : next_state = trap_taken ? STATE_TRAP_TAKEN  :
                                            mret       ? STATE_TRAP_RETURN :
                                                         STATE_OPERATING;
            STATE_TRAP_TAKEN : next_state = STATE_OPERATING;
            STATE_TRAP_RETURN: next_state = STATE_OPERATING;
            default          : next_state = STATE_OPERATING;
        endcase
    end

    // (mret transition handled directly in next-state logic above)

    // ------------------------------------------------------------------
    // Output logic per state (Moore-style with some Mealy)
    // ------------------------------------------------------------------
    // pc_src
    assign pc_src_out = (curr_state == STATE_RESET)        ? PC_BOOT :
                        (curr_state == STATE_TRAP_RETURN)  ? PC_EPC  :
                        (curr_state == STATE_TRAP_TAKEN)   ? PC_TRAP :
                                                              PC_NEXT;

    assign flush_out        = (curr_state == STATE_RESET)       |
                              (curr_state == STATE_TRAP_TAKEN)  |
                              (curr_state == STATE_TRAP_RETURN);

    assign trap_taken_out   = (curr_state == STATE_TRAP_TAKEN);
    assign instret_inc_out  = (curr_state == STATE_OPERATING);
    assign set_epc_out      = (curr_state == STATE_TRAP_TAKEN);
    assign set_cause_out    = (curr_state == STATE_TRAP_TAKEN);
    assign mie_clear_out    = (curr_state == STATE_TRAP_TAKEN);
    assign mie_set_out      = (curr_state == STATE_TRAP_RETURN);

    // Cause encoding (priority: external > timer > software > exceptions)
    assign i_or_e_out       = interrupt;   // 1=interrupt, 0=exception
    assign cause_out        = eip       ? 4'd11 :  // M-mode external interrupt
                              tip       ? 4'd7  :  // M-mode timer interrupt
                              sip       ? 4'd3  :  // M-mode software interrupt
                              is_ecall  ? 4'd11 :  // ecall from M-mode (11)
                              is_ebreak ? 4'd3  :  // breakpoint
                              illegal_instr_in    ? 4'd2  :
                              misaligned_instr_in ? 4'd0  :
                              misaligned_load_in  ? 4'd4  :
                              misaligned_store_in ? 4'd6  :
                                                    4'd0;

    assign misaligned_exception_out = misaligned_load_in | misaligned_store_in |
                                       misaligned_instr_in;

endmodule
