// =============================================================================
// Testbench : msrv32_reg_block_1_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_reg_block_1_tb;
    reg         clk, rst;
    reg  [31:0] pc_mux_in;
    wire [31:0] pc_out;
    integer pass = 0, fail = 0;

    msrv32_reg_block_1 uut (
        .ms_riscv32_mp_clk_in(clk),
        .ms_riscv32_mp_rst_in(rst),
        .pc_mux_in(pc_mux_in),
        .pc_out(pc_out)
    );

    always #5 clk = ~clk;

    task check;
        input [255:0] name;
        input [31:0] expected;
        begin
            if (pc_out === expected) begin
                $display("PASS | %0s -> pc=%h", name, pc_out);
                pass = pass + 1;
            end else begin
                $display("FAIL | %0s -> got=%h, expected=%h",
                    name, pc_out, expected);
                fail = fail + 1;
            end
        end
    endtask

    initial begin
        $display("===== msrv32_reg_block_1 Testbench =====");
        clk = 0; rst = 1; pc_mux_in = 32'hDEADBEEF;
        #12; check("After reset", 32'h0);

        rst = 0; pc_mux_in = 32'h00001000;
        @(posedge clk); #1;
        check("After 1 clk: 0x1000", 32'h1000);

        pc_mux_in = 32'h00002000;
        @(posedge clk); #1;
        check("After 1 clk: 0x2000", 32'h2000);

        // Assert reset mid-stream
        rst = 1;
        @(posedge clk); #1;
        check("Reset asserted", 32'h0);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
