// =============================================================================
// Testbench : msrv32_wb_mux_sel_unit_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_wb_mux_sel_unit_tb;
    reg  [2:0]  wb_mux_sel_reg_in;
    reg  [31:0] alu_result_in, lu_output_in, imm_reg_in;
    reg  [31:0] iadder_out_reg_in, csr_data_in, pc_plus_4_reg_in, rs2_reg_in;
    reg         alu_src_reg_in;
    wire [31:0] wb_mux_out, alu_2nd_src_mux_out;
    integer pass = 0, fail = 0;

    msrv32_wb_mux_sel_unit uut (.*);

    task check_wb;
        input [255:0] name;
        input [31:0] expected;
        begin
            #5;
            if (wb_mux_out === expected) begin
                $display("PASS | %0s -> wb=%h", name, wb_mux_out);
                pass = pass + 1;
            end else begin
                $display("FAIL | %0s -> got=%h, expected=%h",
                    name, wb_mux_out, expected);
                fail = fail + 1;
            end
        end
    endtask

    task check_alu_src;
        input [255:0] name;
        input [31:0] expected;
        begin
            #5;
            if (alu_2nd_src_mux_out === expected) begin
                $display("PASS | %0s -> alu_src=%h", name, alu_2nd_src_mux_out);
                pass = pass + 1;
            end else begin
                $display("FAIL | %0s -> got=%h, expected=%h",
                    name, alu_2nd_src_mux_out, expected);
                fail = fail + 1;
            end
        end
    endtask

    initial begin
        $display("===== msrv32_wb_mux_sel_unit Testbench =====");
        alu_result_in     = 32'hAAAA0001;
        lu_output_in      = 32'hBBBB0002;
        imm_reg_in        = 32'hCCCC0003;
        iadder_out_reg_in = 32'hDDDD0004;
        csr_data_in       = 32'hEEEE0005;
        pc_plus_4_reg_in  = 32'hFFFF0006;
        rs2_reg_in        = 32'h11110007;
        alu_src_reg_in    = 1'b0;

        wb_mux_sel_reg_in = 3'b000; check_wb("WB_ALU",     32'hAAAA0001);
        wb_mux_sel_reg_in = 3'b001; check_wb("WB_LU",      32'hBBBB0002);
        wb_mux_sel_reg_in = 3'b010; check_wb("WB_IMM",     32'hCCCC0003);
        wb_mux_sel_reg_in = 3'b011; check_wb("WB_IADDER",  32'hDDDD0004);
        wb_mux_sel_reg_in = 3'b100; check_wb("WB_CSR",     32'hEEEE0005);
        wb_mux_sel_reg_in = 3'b101; check_wb("WB_PC_PLUS", 32'hFFFF0006);

        // alu_2nd_src test: alu_src=1 -> rs2; alu_src=0 -> imm
        alu_src_reg_in = 1'b1; check_alu_src("ALU 2nd=rs2", 32'h11110007);
        alu_src_reg_in = 1'b0; check_alu_src("ALU 2nd=imm", 32'hCCCC0003);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
