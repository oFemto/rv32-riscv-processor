// =============================================================================
// Module : msrv32_branch_unit
// Description : Determines whether a branch/jump must be taken.
//               JAL/JALR are unconditional; BRANCH instructions are conditional.
// =============================================================================
module msrv32_branch_unit (
    input  wire [31:0] rs1_in,
    input  wire [31:0] rs2_in,
    input  wire [4:0]  opcode_6_to_2_in,  // opcode[6:2]
    input  wire [2:0]  funct3_in,
    output reg         branch_taken_out
);
    // opcode[6:2] values
    localparam BRANCH = 5'b11000;
    localparam JAL    = 5'b11011;
    localparam JALR   = 5'b11001;

    // Comparisons (only two primitives needed, others derived)
    wire eq  = (rs1_in == rs2_in);
    wire lt  = ($signed(rs1_in) < $signed(rs2_in));
    wire ltu = (rs1_in < rs2_in);

    always @(*) begin
        case (opcode_6_to_2_in)
            JAL, JALR: branch_taken_out = 1'b1;  // Always taken
            BRANCH: begin
                case (funct3_in)
                    3'b000: branch_taken_out =  eq;   // BEQ
                    3'b001: branch_taken_out = ~eq;   // BNE
                    3'b100: branch_taken_out =  lt;   // BLT
                    3'b101: branch_taken_out = ~lt;   // BGE
                    3'b110: branch_taken_out =  ltu;  // BLTU
                    3'b111: branch_taken_out = ~ltu;  // BGEU
                    default: branch_taken_out = 1'b0;
                endcase
            end
            default: branch_taken_out = 1'b0;
        endcase
    end
endmodule
