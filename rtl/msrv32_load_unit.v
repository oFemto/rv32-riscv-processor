// =============================================================================
// Module : msrv32_load_unit
// Description : Reads 32-bit word from data memory and extracts the
//               correct byte/halfword, with optional sign extension.
// =============================================================================
module msrv32_load_unit (
    input  wire        ahb_resp_in,             // Active low: load data when asserted
    input  wire [31:0] ms_riscv32_mp_dmdata_in, // 32-bit word from data memory
    input  wire [1:0]  iadder_out_1_to_0_in,    // Address [1:0] for byte/hw select
    input  wire        load_unsigned_in,         // 1=zero-extend, 0=sign-extend
    input  wire [1:0]  load_size_in,             // 00=byte, 01=halfword, 1x=word
    output reg  [31:0] lu_output_out             // Data to write to integer file
);
    // Byte and halfword extraction helpers
    reg [7:0]  byte_data;
    reg [15:0] half_data;

    always @(*) begin
        // Default
        lu_output_out = 32'b0;

        // Select the byte from the 32-bit word based on address[1:0]
        case (iadder_out_1_to_0_in)
            2'b00: byte_data = ms_riscv32_mp_dmdata_in[7:0];
            2'b01: byte_data = ms_riscv32_mp_dmdata_in[15:8];
            2'b10: byte_data = ms_riscv32_mp_dmdata_in[23:16];
            2'b11: byte_data = ms_riscv32_mp_dmdata_in[31:24];
        endcase

        // Select the halfword based on address[1]
        case (iadder_out_1_to_0_in[1])
            1'b0: half_data = ms_riscv32_mp_dmdata_in[15:0];
            1'b1: half_data = ms_riscv32_mp_dmdata_in[31:16];
        endcase

        // Only output valid data when AHB response is OK (active low)
        if (!ahb_resp_in) begin
            case (load_size_in)
                2'b00: begin  // BYTE
                    if (load_unsigned_in)
                        lu_output_out = {24'b0, byte_data};
                    else
                        lu_output_out = {{24{byte_data[7]}}, byte_data};
                end
                2'b01: begin  // HALFWORD
                    if (load_unsigned_in)
                        lu_output_out = {16'b0, half_data};
                    else
                        lu_output_out = {{16{half_data[15]}}, half_data};
                end
                2'b10,
                2'b11: begin  // WORD
                    lu_output_out = ms_riscv32_mp_dmdata_in;
                end
            endcase
        end
    end
endmodule
