// =============================================================================
// Module : msrv32_store_unit
// Description : Prepares data and byte-enable mask for store to external memory.
//               Handles byte (SB), halfword (SH), word (SW) stores.
// =============================================================================
module msrv32_store_unit (
    input  wire [1:0]  funct3_in,                   // [1:0] of funct3: size
    input  wire [31:0] iadder_in,                   // Store address (from imm adder)
    input  wire [31:0] rs2_in,                      // Data to store (from int file)
    input  wire        mem_wr_req_in,               // Write request (from decoder)
    input  wire        ahb_ready_in,                // AHB ready signal
    output reg  [31:0] ms_riscv32_mp_dmdata_out,    // Data to memory
    output wire [31:0] ms_riscv32_mp_dmaddr_out,    // Aligned address to memory
    output reg  [3:0]  ms_riscv32_mp_dmwr_mask_out, // Byte write mask
    output wire        ms_riscv32_mp_dmwr_req_out,  // Write enable to memory
    output wire [1:0]  ahb_htrans_out               // AHB transfer type
);
    // Aligned address: always word-aligned (force [1:0]=00)
    assign ms_riscv32_mp_dmaddr_out = {iadder_in[31:2], 2'b00};

    // Write request passes through
    assign ms_riscv32_mp_dmwr_req_out = mem_wr_req_in;

    // AHB htrans: 2'b10 during valid store, 2'b00 when idle
    assign ahb_htrans_out = mem_wr_req_in ? 2'b10 : 2'b00;

    always @(*) begin
        ms_riscv32_mp_dmdata_out    = 32'b0;
        ms_riscv32_mp_dmwr_mask_out = 4'b0000;

        case (funct3_in)
            //------------------------------------------------------------------
            // BYTE store (SB): place byte in correct lane, mask one byte
            //------------------------------------------------------------------
            2'b00: begin
                case (iadder_in[1:0])
                    2'b00: begin
                        ms_riscv32_mp_dmdata_out    = {24'b0, rs2_in[7:0]};
                        ms_riscv32_mp_dmwr_mask_out = {3'b000, mem_wr_req_in};
                    end
                    2'b01: begin
                        ms_riscv32_mp_dmdata_out    = {16'b0, rs2_in[7:0], 8'b0};
                        ms_riscv32_mp_dmwr_mask_out = {2'b00, mem_wr_req_in, 1'b0};
                    end
                    2'b10: begin
                        ms_riscv32_mp_dmdata_out    = {8'b0, rs2_in[7:0], 16'b0};
                        ms_riscv32_mp_dmwr_mask_out = {1'b0, mem_wr_req_in, 2'b00};
                    end
                    2'b11: begin
                        ms_riscv32_mp_dmdata_out    = {rs2_in[7:0], 24'b0};
                        ms_riscv32_mp_dmwr_mask_out = {mem_wr_req_in, 3'b000};
                    end
                endcase
            end
            //------------------------------------------------------------------
            // HALFWORD store (SH): place 16-bit value, mask two bytes
            //------------------------------------------------------------------
            2'b01: begin
                if (iadder_in[1]) begin
                    ms_riscv32_mp_dmdata_out    = {rs2_in[15:0], 16'b0};
                    ms_riscv32_mp_dmwr_mask_out = {{2{mem_wr_req_in}}, 2'b00};
                end else begin
                    ms_riscv32_mp_dmdata_out    = {16'b0, rs2_in[15:0]};
                    ms_riscv32_mp_dmwr_mask_out = {2'b00, {2{mem_wr_req_in}}};
                end
            end
            //------------------------------------------------------------------
            // WORD store (SW): full 32-bit, mask all four bytes
            //------------------------------------------------------------------
            default: begin
                ms_riscv32_mp_dmdata_out    = rs2_in;
                ms_riscv32_mp_dmwr_mask_out = {4{mem_wr_req_in}};
            end
        endcase
    end
endmodule
