// =============================================================================
// Testbench : msrv32_decoder_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_decoder_tb;
    reg  [6:0]  opcode_in;
    reg         funct7_5_in, trap_taken_in;
    reg  [2:0]  funct3_in;
    reg  [1:0]  iadder_out_1_to_0_in;

    wire [3:0]  alu_opcode_out;
    wire        mem_wr_req_out, load_unsigned_out, alu_src_out, iadder_src_out;
    wire        csr_wr_en_out, rf_wr_en_out, illegal_instr_out;
    wire        misaligned_load_out, misaligned_store_out;
    wire [1:0]  load_size_out;
    wire [2:0]  wb_mux_sel_out, imm_type_out, csr_op_out;

    integer pass = 0, fail = 0;

    msrv32_decoder uut (.*);

    task check;
        input [255:0] name;
        input         cond;
        begin
            if (cond) begin $display("PASS | %0s", name); pass = pass + 1; end
            else      begin $display("FAIL | %0s", name); fail = fail + 1; end
        end
    endtask

    initial begin
        $display("===== msrv32_decoder Testbench =====");
        trap_taken_in = 0; iadder_out_1_to_0_in = 2'b00;

        // -------- R-TYPE: ADD x3, x1, x2 (opcode=0110011, funct3=000, funct7=0)
        opcode_in = 7'b0110011; funct3_in = 3'b000; funct7_5_in = 0; #5;
        check("ADD: rf_wr=1",      rf_wr_en_out===1'b1);
        check("ADD: alu_src=0 (reg)", alu_src_out===1'b0);
        check("ADD: alu_opc=0000", alu_opcode_out===4'b0000);
        check("ADD: illegal=0",    illegal_instr_out===1'b0);

        // -------- R-TYPE: SUB (funct7[5]=1)
        opcode_in = 7'b0110011; funct3_in = 3'b000; funct7_5_in = 1; #5;
        check("SUB: alu_opc=1000", alu_opcode_out===4'b1000);

        // -------- I-TYPE: ADDI x3, x1, 100
        opcode_in = 7'b0010011; funct3_in = 3'b000; funct7_5_in = 0; #5;
        check("ADDI: rf_wr=1",   rf_wr_en_out===1'b1);
        check("ADDI: alu_src=1 (imm)", alu_src_out===1'b1);
        check("ADDI: imm_type=I", imm_type_out===3'b001);

        // -------- LOAD: LW x1, 0(x2)
        opcode_in = 7'b0000011; funct3_in = 3'b010; funct7_5_in = 0; #5;
        check("LW: rf_wr=1",       rf_wr_en_out===1'b1);
        check("LW: iadder_src=1",  iadder_src_out===1'b1);
        check("LW: wb_sel=001",    wb_mux_sel_out===3'b001);

        // -------- STORE: SW x2, 0(x1)
        opcode_in = 7'b0100011; funct3_in = 3'b010; funct7_5_in = 0; #5;
        check("SW: rf_wr=0",       rf_wr_en_out===1'b0);
        check("SW: mem_wr_req=1",  mem_wr_req_out===1'b1);
        check("SW: iadder_src=1",  iadder_src_out===1'b1);

        // -------- BRANCH: BEQ
        opcode_in = 7'b1100011; funct3_in = 3'b000; #5;
        check("BEQ: rf_wr=0",      rf_wr_en_out===1'b0);
        check("BEQ: imm_type=B",   imm_type_out===3'b011);

        // -------- LUI
        opcode_in = 7'b0110111; #5;
        check("LUI: rf_wr=1",      rf_wr_en_out===1'b1);
        check("LUI: wb=imm",       wb_mux_sel_out===3'b010);
        check("LUI: imm_type=U",   imm_type_out===3'b100);

        // -------- JAL
        opcode_in = 7'b1101111; #5;
        check("JAL: rf_wr=1",      rf_wr_en_out===1'b1);
        check("JAL: wb=pc+4",      wb_mux_sel_out===3'b101);

        // -------- Illegal opcode
        opcode_in = 7'b1111111; #5;
        check("Illegal opcode",    illegal_instr_out===1'b1);

        // -------- Misaligned word load
        opcode_in = 7'b0000011; funct3_in = 3'b010; iadder_out_1_to_0_in = 2'b01; #5;
        check("Misaligned LW",     misaligned_load_out===1'b1);

        // -------- Misaligned halfword load
        opcode_in = 7'b0000011; funct3_in = 3'b001; iadder_out_1_to_0_in = 2'b01; #5;
        check("Misaligned LH",     misaligned_load_out===1'b1);

        // -------- Misaligned store
        opcode_in = 7'b0100011; funct3_in = 3'b010; iadder_out_1_to_0_in = 2'b10; #5;
        check("Misaligned SW",     misaligned_store_out===1'b1);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
