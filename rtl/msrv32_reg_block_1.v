// =============================================================================
// Module : msrv32_reg_block_1
// Description : Pipeline register for Stage 1. Registers PC on posedge clk.
//               Async active-high reset.
// =============================================================================
module msrv32_reg_block_1 (
    input  wire        ms_riscv32_mp_clk_in,
    input  wire        ms_riscv32_mp_rst_in,
    input  wire [31:0] pc_mux_in,
    output reg  [31:0] pc_out
);
    always @(posedge ms_riscv32_mp_clk_in or posedge ms_riscv32_mp_rst_in) begin
        if (ms_riscv32_mp_rst_in)
            pc_out <= 32'h00000000;
        else
            pc_out <= pc_mux_in;
    end
endmodule
