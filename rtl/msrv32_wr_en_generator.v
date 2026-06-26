// =============================================================================
// Module : msrv32_wr_en_generator
// Description : Generates write enable signals for integer file and CSR file.
//               When flush_in is asserted, outputs are forced to 0.
// =============================================================================
module msrv32_wr_en_generator (
    input  wire flush_in,
    input  wire rf_wr_en_reg_in,
    input  wire csr_wr_en_reg_in,
    output wire wr_en_integer_file_out,
    output wire wr_en_csr_file_out
);
    assign wr_en_integer_file_out = flush_in ? 1'b0 : rf_wr_en_reg_in;
    assign wr_en_csr_file_out     = flush_in ? 1'b0 : csr_wr_en_reg_in;
endmodule
