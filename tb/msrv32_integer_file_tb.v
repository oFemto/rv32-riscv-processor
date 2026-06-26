// =============================================================================
// Testbench : msrv32_integer_file_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_integer_file_tb;
    reg         clk, rst, wr_en;
    reg  [4:0]  rs1_addr, rs2_addr, rd_addr;
    reg  [31:0] rd_data;
    wire [31:0] rs1_out, rs2_out;
    integer pass = 0, fail = 0;

    msrv32_integer_file uut (
        .ms_riscv32_mp_clk_in(clk),
        .ms_riscv32_mp_rst_in(rst),
        .rs1_addr_in(rs1_addr),
        .rs2_addr_in(rs2_addr),
        .rd_addr_in(rd_addr),
        .rd_in(rd_data),
        .wr_en_in(wr_en),
        .rs1_out(rs1_out),
        .rs2_out(rs2_out)
    );

    always #5 clk = ~clk;

    task check;
        input [255:0] name;
        input [31:0] actual;
        input [31:0] expected;
        begin
            if (actual === expected) begin
                $display("PASS | %0s -> %h", name, actual);
                pass = pass + 1;
            end else begin
                $display("FAIL | %0s -> got=%h, expected=%h",
                    name, actual, expected);
                fail = fail + 1;
            end
        end
    endtask

    initial begin
        $display("===== msrv32_integer_file Testbench =====");
        clk = 0; rst = 1; wr_en = 0;
        rs1_addr = 5'd0; rs2_addr = 5'd0; rd_addr = 5'd0; rd_data = 32'h0;
        #12;

        // x0 always reads 0
        rs1_addr = 5'd0; #2;
        check("x0 read", rs1_out, 32'h0);

        rst = 0;

        // Write x1 = 0xAAAA
        @(posedge clk);
        wr_en = 1; rd_addr = 5'd1; rd_data = 32'hAAAA;
        @(posedge clk); #1;
        wr_en = 0;
        rs1_addr = 5'd1; #2;
        check("x1 read after write", rs1_out, 32'hAAAA);

        // Write x2 = 0xBBBB
        @(posedge clk);
        wr_en = 1; rd_addr = 5'd2; rd_data = 32'hBBBB;
        @(posedge clk); #1;
        wr_en = 0;
        rs2_addr = 5'd2; #2;
        check("x2 read", rs2_out, 32'hBBBB);

        // Write to x0 should be ignored
        @(posedge clk);
        wr_en = 1; rd_addr = 5'd0; rd_data = 32'hDEADBEEF;
        @(posedge clk); #1;
        wr_en = 0;
        rs1_addr = 5'd0; #2;
        check("x0 still zero", rs1_out, 32'h0);

        // RAW forwarding: write x3 while reading x3 same cycle
        @(posedge clk); #1;
        wr_en = 1; rd_addr = 5'd3; rd_data = 32'hCAFE;
        rs1_addr = 5'd3; #2;
        check("RAW forward x3", rs1_out, 32'hCAFE);

        wr_en = 0;
        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
