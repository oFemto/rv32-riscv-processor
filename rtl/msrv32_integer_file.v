// =============================================================================
// Module : msrv32_integer_file
// Description : 32 x 32-bit general purpose register file.
//               - x0 is hardwired to 0 (no writes to reg[0])
//               - Reads are asynchronous
//               - Writes are synchronous (posedge clk)
//               - RAW hazard forwarding: if write address matches read address
//                 and wr_en is high, forward rd_in directly to output
// =============================================================================
module msrv32_integer_file (
    input  wire        ms_riscv32_mp_clk_in,
    input  wire        ms_riscv32_mp_rst_in,
    input  wire [4:0]  rs1_addr_in,   // Read port 1 address (from instr_mux)
    input  wire [4:0]  rs2_addr_in,   // Read port 2 address (from instr_mux)
    input  wire [4:0]  rd_addr_in,    // Write port address (from reg_block_2)
    input  wire [31:0] rd_in,         // Write data (from wb_mux)
    input  wire        wr_en_in,      // Write enable (from wr_en_generator)
    output wire [31:0] rs1_out,       // Read data port 1
    output wire [31:0] rs2_out        // Read data port 2
);
    reg [31:0] reg_file [0:31];
    integer i;

    // Synchronous write with async reset
    always @(posedge ms_riscv32_mp_clk_in or posedge ms_riscv32_mp_rst_in) begin
        if (ms_riscv32_mp_rst_in) begin
            for (i = 0; i < 32; i = i + 1)
                reg_file[i] <= 32'b0;
        end else if (wr_en_in && rd_addr_in != 5'b00000) begin
            reg_file[rd_addr_in] <= rd_in;
        end
    end

    // Asynchronous read with RAW forwarding to avoid data hazard
    // If stage 3 is writing to the same register stage 2 is reading,
    // forward the write data directly.
    assign rs1_out = (wr_en_in && (rs1_addr_in == rd_addr_in) && rd_addr_in != 5'b0)
                     ? rd_in : reg_file[rs1_addr_in];

    assign rs2_out = (wr_en_in && (rs2_addr_in == rd_addr_in) && rd_addr_in != 5'b0)
                     ? rd_in : reg_file[rs2_addr_in];

endmodule
