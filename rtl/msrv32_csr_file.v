// =============================================================================
// Module : msrv32_csr_file
// Description : Control and Status Register file for M-mode RISC-V.
//               Implements mstatus, mie, mip, mcause, mepc, mtvec, minstret,
//               mcycle, time CSRs. Supports read/write/set/clear operations.
// =============================================================================
module msrv32_csr_file (
    input  wire        ms_riscv32_mp_clk_in,
    input  wire        ms_riscv32_mp_rst_in,
    // Write control
    input  wire        wr_en_in,         // Write enable (from wr_en_generator)
    input  wire [11:0] csr_addr_in,      // CSR address (from reg_block_2)
    input  wire [2:0]  csr_op_in,        // Operation: RW/RS/RC (from reg_block_2)
    input  wire [4:0]  csr_uimm_in,      // Unsigned immediate (imm[4:0])
    input  wire [31:0] csr_data_in,      // Data to write (from reg_block_2 rs1)
    input  wire [31:0] pc_in,            // PC for mepc update (from reg_block_2)
    // Interrupt sources
    input  wire        ms_riscv32_mp_eirq_in,
    input  wire        ms_riscv32_mp_tirq_in,
    input  wire        ms_riscv32_mp_sirq_in,
    input  wire [63:0] ms_riscv32_mp_rc_in,  // Real-time counter
    // From machine control
    input  wire        i_or_e_in,
    input  wire [3:0]  cause_in,
    input  wire        set_cause_in,
    input  wire        set_epc_in,
    input  wire        instret_inc_in,
    input  wire        mie_clear_in,
    input  wire        mie_set_in,
    input  wire [31:0] iadder_in,        // Pipelined instruction address
    // Outputs
    output wire [31:0] csr_data_out,     // CSR read data
    output wire [31:0] epc_out,          // mepc value (to pc_mux)
    output wire [31:0] trap_address_out, // mtvec (to pc_mux)
    output wire        mie_out,          // MIE bit of mstatus
    output wire        meie_out,         // MEIE bit
    output wire        mtie_out,         // MTIE bit
    output wire        msie_out,         // MSIE bit
    output wire        meip_out,         // MEIP bit
    output wire        mtip_out,         // MTIP bit
    output wire        msip_out          // MSIP bit
);
    // CSR addresses (M-mode)
    localparam MSTATUS   = 12'h300;
    localparam MIE       = 12'h304;
    localparam MTVEC     = 12'h305;
    localparam MSCRATCH  = 12'h340;
    localparam MEPC      = 12'h341;
    localparam MCAUSE    = 12'h342;
    localparam MTVAL     = 12'h343;
    localparam MIP       = 12'h344;
    localparam MCYCLE    = 12'hB00;
    localparam MCYCLEH   = 12'hB80;
    localparam MINSTRET  = 12'hB02;
    localparam MINSTRETH = 12'hB82;
    localparam TIME      = 12'hC01;
    localparam TIMEH     = 12'hC81;

    // CSR operation codes
    localparam CSR_RW  = 3'b001;
    localparam CSR_RS  = 3'b010;
    localparam CSR_RC  = 3'b011;
    localparam CSR_RWI = 3'b101;
    localparam CSR_RSI = 3'b110;
    localparam CSR_RCI = 3'b111;

    // ------------------------------------------------------------------
    // CSR storage
    // ------------------------------------------------------------------
    reg [31:0] mstatus_r;
    reg [31:0] mie_r;
    reg [31:0] mtvec_r;
    reg [31:0] mscratch_r;
    reg [31:0] mepc_r;
    reg [31:0] mcause_r;
    reg [31:0] mtval_r;
    reg [63:0] mcycle_r;
    reg [63:0] minstret_r;

    // mip bits driven by external signals
    wire [31:0] mip_r = {20'b0, ms_riscv32_mp_eirq_in, 3'b0,
                          ms_riscv32_mp_tirq_in, 3'b0,
                          ms_riscv32_mp_sirq_in, 3'b0};

    // Output interrupt flag bits
    assign mie_out  = mstatus_r[3];
    assign meie_out = mie_r[11];
    assign mtie_out = mie_r[7];
    assign msie_out = mie_r[3];
    assign meip_out = mip_r[11];
    assign mtip_out = mip_r[7];
    assign msip_out = mip_r[3];

    assign epc_out          = mepc_r;
    assign trap_address_out = mtvec_r;

    // ------------------------------------------------------------------
    // Write data source (register or immediate)
    // ------------------------------------------------------------------
    wire use_imm = csr_op_in[2];
    wire [31:0] wr_data_src = use_imm ? {27'b0, csr_uimm_in} : csr_data_in;

    // ------------------------------------------------------------------
    // Pre-compute new values for each CSR (no function-in-always)
    // ------------------------------------------------------------------
    reg [31:0] new_val;
    reg [31:0] new_mstatus, new_mie, new_mtvec, new_mscratch;
    reg [31:0] new_mepc, new_mcause, new_mtval;

    always @(*) begin
        // Default: keep current value
        new_mstatus  = mstatus_r;
        new_mie      = mie_r;
        new_mtvec    = mtvec_r;
        new_mscratch = mscratch_r;
        new_mepc     = mepc_r;
        new_mcause   = mcause_r;
        new_mtval    = mtval_r;

        // Compute new value based on operation type and current CSR
        case (csr_addr_in)
            MSTATUS:  new_val = mstatus_r;
            MIE:      new_val = mie_r;
            MTVEC:    new_val = mtvec_r;
            MSCRATCH: new_val = mscratch_r;
            MEPC:     new_val = mepc_r;
            MCAUSE:   new_val = mcause_r;
            MTVAL:    new_val = mtval_r;
            default:  new_val = 32'b0;
        endcase

        case (csr_op_in)
            CSR_RW, CSR_RWI: new_val = wr_data_src;
            CSR_RS, CSR_RSI: new_val = new_val | wr_data_src;
            CSR_RC, CSR_RCI: new_val = new_val & ~wr_data_src;
            default:         ; // no change
        endcase

        // Route new_val to the right register
        case (csr_addr_in)
            MSTATUS:  new_mstatus  = new_val;
            MIE:      new_mie      = new_val;
            MTVEC:    new_mtvec    = new_val;
            MSCRATCH: new_mscratch = new_val;
            MEPC:     new_mepc     = new_val;
            MCAUSE:   new_mcause   = new_val;
            MTVAL:    new_mtval    = new_val;
            default:  ;
        endcase
    end

    // ------------------------------------------------------------------
    // Sequential CSR update
    // ------------------------------------------------------------------
    always @(posedge ms_riscv32_mp_clk_in or posedge ms_riscv32_mp_rst_in) begin
        if (ms_riscv32_mp_rst_in) begin
            mstatus_r  <= 32'b0;
            mie_r      <= 32'b0;
            mtvec_r    <= 32'b0;
            mscratch_r <= 32'b0;
            mepc_r     <= 32'b0;
            mcause_r   <= 32'b0;
            mtval_r    <= 32'b0;
            mcycle_r   <= 64'b0;
            minstret_r <= 64'b0;
        end else begin
            // Counters
            mcycle_r <= mcycle_r + 64'd1;
            if (instret_inc_in)
                minstret_r <= minstret_r + 64'd1;

            // Trap save: PC -> mepc
            if (set_epc_in)
                mepc_r <= pc_in;
            else if (wr_en_in && csr_addr_in == MEPC)
                mepc_r <= new_mepc;

            // Trap cause
            if (set_cause_in)
                mcause_r <= {i_or_e_in, 27'b0, cause_in};
            else if (wr_en_in && csr_addr_in == MCAUSE)
                mcause_r <= new_mcause;

            // MIE clear (on trap entry): MPIE <- MIE, MIE <- 0
            if (mie_clear_in) begin
                mstatus_r[7] <= mstatus_r[3];
                mstatus_r[3] <= 1'b0;
            end
            // MIE set (on mret): MIE <- MPIE, MPIE <- 1
            else if (mie_set_in) begin
                mstatus_r[3] <= mstatus_r[7];
                mstatus_r[7] <= 1'b1;
            end
            else if (wr_en_in && csr_addr_in == MSTATUS) begin
                mstatus_r <= new_mstatus;
            end

            // Other CSR writes
            if (wr_en_in) begin
                case (csr_addr_in)
                    MIE:      mie_r      <= new_mie;
                    MTVEC:    mtvec_r    <= new_mtvec;
                    MSCRATCH: mscratch_r <= new_mscratch;
                    MTVAL:    mtval_r    <= new_mtval;
                    default:  ;
                endcase
            end
        end
    end

    // ------------------------------------------------------------------
    // Read mux (combinational)
    // ------------------------------------------------------------------
    reg [31:0] csr_read;
    always @(*) begin
        case (csr_addr_in)
            MSTATUS  : csr_read = mstatus_r;
            MIE      : csr_read = mie_r;
            MTVEC    : csr_read = mtvec_r;
            MSCRATCH : csr_read = mscratch_r;
            MEPC     : csr_read = mepc_r;
            MCAUSE   : csr_read = mcause_r;
            MTVAL    : csr_read = mtval_r;
            MIP      : csr_read = mip_r;
            MCYCLE   : csr_read = mcycle_r[31:0];
            MCYCLEH  : csr_read = mcycle_r[63:32];
            MINSTRET : csr_read = minstret_r[31:0];
            MINSTRETH: csr_read = minstret_r[63:32];
            TIME     : csr_read = ms_riscv32_mp_rc_in[31:0];
            TIMEH    : csr_read = ms_riscv32_mp_rc_in[63:32];
            default  : csr_read = 32'b0;
        endcase
    end
    assign csr_data_out = csr_read;

endmodule
