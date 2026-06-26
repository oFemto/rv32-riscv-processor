// =============================================================================
// Testbench : msrv32_reg_block_2_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_reg_block_2_tb;
    reg         clk_in, reset_in;
    reg  [4:0]  rd_addr_in;
    reg  [11:0] csr_addr_in;
    reg  [31:0] rs1_in, rs2_in, pc_in, pc_plus_4_in, iadder_in, imm_in;
    reg         branch_taken_in, alu_src_in, csr_wr_en_in, rf_wr_en_in;
    reg         load_unsigned_in;
    reg  [3:0]  alu_opcode_in;
    reg  [1:0]  load_size_in;
    reg  [2:0]  wb_mux_sel_in, csr_op_in;

    wire [4:0]  rd_addr_reg_out;
    wire [11:0] csr_addr_reg_out;
    wire [31:0] rs1_reg_out, rs2_reg_out, pc_reg_out, pc_plus_4_reg_out;
    wire [31:0] iadder_out_reg_out, imm_reg_out;
    wire [3:0]  alu_opcode_reg_out;
    wire [1:0]  load_size_reg_out;
    wire        load_unsigned_reg_out, alu_src_reg_out;
    wire        csr_wr_en_reg_out, rf_wr_en_reg_out;
    wire [2:0]  wb_mux_sel_reg_out, csr_op_reg_out;

    integer pass = 0, fail = 0;

    msrv32_reg_block_2 uut (.*);

    always #5 clk_in = ~clk_in;

    task check;
        input [255:0] name;
        input         cond;
        begin
            if (cond) begin $display("PASS | %0s", name); pass = pass + 1; end
            else      begin $display("FAIL | %0s", name); fail = fail + 1; end
        end
    endtask

    initial begin
        $display("===== msrv32_reg_block_2 Testbench =====");
        clk_in = 0; reset_in = 1;
        rd_addr_in = 5'h0; csr_addr_in = 12'h0;
        rs1_in = 0; rs2_in = 0; pc_in = 0; pc_plus_4_in = 0;
        branch_taken_in = 0; iadder_in = 0;
        alu_opcode_in = 0; load_size_in = 0; load_unsigned_in = 0;
        alu_src_in = 0; csr_wr_en_in = 0; rf_wr_en_in = 0;
        wb_mux_sel_in = 0; csr_op_in = 0; imm_in = 0;
        #12;
        check("Reset rd=0", rd_addr_reg_out===5'h0);
        check("Reset iadder=0", iadder_out_reg_out===32'h0);

        // Load values, no branch
        reset_in = 0;
        rd_addr_in = 5'h0A; rs1_in = 32'hAAAA; rs2_in = 32'hBBBB;
        pc_in = 32'h100; pc_plus_4_in = 32'h104;
        iadder_in = 32'h00000200; branch_taken_in = 0;
        alu_opcode_in = 4'h5; imm_in = 32'h12345678;
        @(posedge clk_in); #1;
        check("rd register",  rd_addr_reg_out===5'h0A);
        check("rs1 register", rs1_reg_out===32'hAAAA);
        check("rs2 register", rs2_reg_out===32'hBBBB);
        check("imm register", imm_reg_out===32'h12345678);
        check("iadder no-branch",   iadder_out_reg_out===32'h00000200);
        check("alu_opcode",         alu_opcode_reg_out===4'h5);

        // Branch taken: LSB should be cleared
        iadder_in = 32'h00000203; branch_taken_in = 1;
        @(posedge clk_in); #1;
        check("Branch LSB cleared", iadder_out_reg_out===32'h00000202);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
