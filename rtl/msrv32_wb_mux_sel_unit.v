// =============================================================================
// Module : msrv32_wb_mux_sel_unit
// Description : Writeback multiplexer. Selects data to write back to the
//               integer register file. Also selects ALU 2nd operand.
// =============================================================================
module msrv32_wb_mux_sel_unit (
    input  wire [2:0]  wb_mux_sel_reg_in,   // Select (from reg_block_2)
    input  wire [31:0] alu_result_in,       // ALU output
    input  wire [31:0] lu_output_in,        // Load unit output
    input  wire [31:0] imm_reg_in,          // Immediate (from reg_block_2)
    input  wire [31:0] iadder_out_reg_in,   // Imm adder result (from reg_block_2)
    input  wire [31:0] csr_data_in,         // CSR read data (from csr_file)
    input  wire [31:0] pc_plus_4_reg_in,    // PC+4 (from reg_block_2)
    input  wire [31:0] rs2_reg_in,          // RS2 (from reg_block_2)
    input  wire        alu_src_reg_in,      // ALU 2nd src select (from reg_block_2)
    output reg  [31:0] wb_mux_out,          // Data to write to integer file
    output wire [31:0] alu_2nd_src_mux_out  // ALU operand 2 (to ALU)
);
    // WB_MUX select encoding (from spec section 2.16.3)
    localparam WB_ALU     = 3'b000; // R-type, I-type ALU
    localparam WB_LU      = 3'b001; // LOAD
    localparam WB_IMM     = 3'b010; // LUI
    localparam WB_IADDER  = 3'b011; // AUIPC, JALR (RS1+IMM / PC+IMM)
    localparam WB_CSR     = 3'b100; // CSR
    localparam WB_PC_PLUS = 3'b101; // JAL, JALR (PC+4)

    // ALU second operand: rs2 when alu_src=1, immediate when alu_src=0
    assign alu_2nd_src_mux_out = alu_src_reg_in ? rs2_reg_in : imm_reg_in;

    // Writeback mux
    always @(*) begin
        case (wb_mux_sel_reg_in)
            WB_ALU    : wb_mux_out = alu_result_in;
            WB_LU     : wb_mux_out = lu_output_in;
            WB_IMM    : wb_mux_out = imm_reg_in;
            WB_IADDER : wb_mux_out = iadder_out_reg_in;
            WB_CSR    : wb_mux_out = csr_data_in;
            WB_PC_PLUS: wb_mux_out = pc_plus_4_reg_in;
            default   : wb_mux_out = alu_result_in;
        endcase
    end
endmodule
