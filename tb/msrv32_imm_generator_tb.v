// =============================================================================
// Testbench : msrv32_imm_generator_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_imm_generator_tb;
    reg  [24:0] instr_in;
    reg  [2:0]  imm_type_in;
    wire [31:0] imm_out;
    integer pass = 0, fail = 0;

    msrv32_imm_generator uut (
        .instr_in(instr_in),
        .imm_type_in(imm_type_in),
        .imm_out(imm_out)
    );

    task check;
        input [255:0] name;
        input [31:0] expected;
        begin
            #5;
            if (imm_out === expected) begin
                $display("PASS | %0s -> %h", name, imm_out);
                pass = pass + 1;
            end else begin
                $display("FAIL | %0s -> got=%h, expected=%h",
                    name, imm_out, expected);
                fail = fail + 1;
            end
        end
    endtask

    initial begin
        $display("===== msrv32_imm_generator Testbench =====");
        // R-type -> imm = 0
        instr_in = 25'h0; imm_type_in = 3'b000; check("R_TYPE zero", 32'h0);

        // I-type: ADDI x1, x0, 5
        // instr[31:20]=000000000101 = imm[11:0]=5
        // instr_in = instr[31:7] = {000000000101_00000_000_00001} = 25'h00500_8
        // Actually: instr=0x00500093; instr[31:7]=25'h00A012 -> let's compute:
        // 0x00500093 = 32'b0000000_00101_00000_000_00001_0010011
        // instr[31:7]=0000000_00101_00000_000_00001 = 0000000001010000000000001
        // bin: 0_000_000_000_101_000_000_000_001 = 25-bit:
        // Hex: 0x000A01 = ...
        // Easier: imm[11:0]=000000000101 -> sign extend to 32'h00000005
        instr_in = {7'b0000000, 5'b00101, 5'b00000, 3'b000, 5'b00001}; // instr[31:7]
        imm_type_in = 3'b001; check("I_TYPE +5", 32'h5);

        // I-type negative: imm = -1 (0xFFF)
        instr_in = {7'b1111111, 5'b11111, 5'b00000, 3'b000, 5'b00001};
        imm_type_in = 3'b001; check("I_TYPE -1", 32'hFFFFFFFF);

        // U-type: LUI x1, 0x12345 -> imm = 0x12345000
        // instr[31:12] = 0x12345
        // instr_in[24:5] = instr[31:12]
        instr_in = {20'h12345, 5'b00000}; // instr[31:7] = imm20|rd5
        imm_type_in = 3'b100; check("U_TYPE 0x12345000", 32'h12345000);

        // S-type: SW x2, 8(x1)
        // imm[11:5]=0, imm[4:0]=01000
        // instr[31:25]=0000000, instr[11:7]=01000
        // instr_in = {7'b0000000, 5'b00010, 5'b00001, 3'b010, 5'b01000}
        instr_in = {7'b0000000, 5'b00010, 5'b00001, 3'b010, 5'b01000};
        imm_type_in = 3'b010; check("S_TYPE +8", 32'h8);

        // CSR-type: uimm[4:0] = instr[19:15]
        instr_in = {7'b0000000, 5'b00000, 5'b10101, 3'b101, 5'b00000};
        imm_type_in = 3'b110; check("CSR_TYPE uimm=21", 32'd21);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
