// =============================================================================
// Module : msrv32_imm_generator
// Description : Reconstructs and sign-extends 32-bit immediate values from
//               instruction bits [31:7], based on instruction type.
// =============================================================================
module msrv32_imm_generator (
    input  wire [24:0] instr_in,     // instruction[31:7]
    input  wire [2:0]  imm_type_in,  // immediate type select (from decoder)
    output reg  [31:0] imm_out
);
    // imm_type encoding (from spec section 2.3.4)
    localparam R_TYPE   = 3'b000;
    localparam I_TYPE   = 3'b001;
    localparam S_TYPE   = 3'b010;
    localparam B_TYPE   = 3'b011;
    localparam U_TYPE   = 3'b100;
    localparam J_TYPE   = 3'b101;
    localparam CSR_TYPE = 3'b110;

    // Mapping: instr_in[24:0] = original instr[31:7]
    // instr_in[24]    = instr[31]  (sign bit)
    // instr_in[23:17] = instr[30:24]
    // instr_in[16:10] = instr[23:17]  -- Note: instr[24:20]=rs2, [19:15]=rs1
    // instr_in[13:0]  = instr[20:7]

    // I-type: imm[11:0] = instr[31:20] = instr_in[24:13]
    wire [31:0] i_type = {{20{instr_in[24]}}, instr_in[24:13]};

    // S-type: imm[11:5]=instr[31:25]=instr_in[24:18], imm[4:0]=instr[11:7]=instr_in[4:0]
    wire [31:0] s_type = {{20{instr_in[24]}}, instr_in[24:18], instr_in[4:0]};

    // B-type: imm[12]=instr[31]=instr_in[24], imm[11]=instr[7]=instr_in[0],
    //         imm[10:5]=instr[30:25]=instr_in[23:18], imm[4:1]=instr[11:8]=instr_in[4:1]
    wire [31:0] b_type = {{19{instr_in[24]}}, instr_in[24], instr_in[0],
                           instr_in[23:18], instr_in[4:1], 1'b0};

    // U-type: imm[31:12] = instr[31:12] = instr_in[24:5], imm[11:0] = 0
    wire [31:0] u_type = {instr_in[24:5], 12'h000};

    // J-type: imm[20]=instr[31]=instr_in[24], imm[19:12]=instr[19:12]=instr_in[12:5],
    //         imm[11]=instr[20]=instr_in[13],  imm[10:1]=instr[30:21]=instr_in[23:14]
    wire [31:0] j_type = {{11{instr_in[24]}}, instr_in[24], instr_in[12:5],
                           instr_in[13], instr_in[23:14], 1'b0};

    // CSR-type: zero-extended uimm[4:0] = instr[19:15] = instr_in[12:8]
    wire [31:0] csr_type = {27'b0, instr_in[12:8]};

    always @(*) begin
        case (imm_type_in)
            R_TYPE  : imm_out = 32'b0;
            I_TYPE  : imm_out = i_type;
            S_TYPE  : imm_out = s_type;
            B_TYPE  : imm_out = b_type;
            U_TYPE  : imm_out = u_type;
            J_TYPE  : imm_out = j_type;
            CSR_TYPE: imm_out = csr_type;
            default : imm_out = i_type;
        endcase
    end
endmodule
