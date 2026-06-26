// =============================================================================
// Testbench : msrv32_immediate_adder_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_immediate_adder_tb;
    reg  [31:0] pc_in, rs1_in, imm_in;
    reg         iadder_src_in;
    wire [31:0] iadder_out;
    integer pass = 0, fail = 0;

    msrv32_immediate_adder uut (
        .pc_in(pc_in), .rs1_in(rs1_in),
        .iadder_src_in(iadder_src_in), .imm_in(imm_in),
        .iadder_out(iadder_out)
    );

    task check;
        input [31:0] expected;
        begin
            #5;
            if (iadder_out === expected) begin
                $display("PASS | src=%b pc=%h rs1=%h imm=%h -> %h",
                    iadder_src_in, pc_in, rs1_in, imm_in, iadder_out);
                pass = pass + 1;
            end else begin
                $display("FAIL | src=%b pc=%h rs1=%h imm=%h -> got=%h, expected=%h",
                    iadder_src_in, pc_in, rs1_in, imm_in, iadder_out, expected);
                fail = fail + 1;
            end
        end
    endtask

    initial begin
        $display("===== msrv32_immediate_adder Testbench =====");
        // PC + imm
        pc_in=32'h1000; rs1_in=32'hDEAD; imm_in=32'h10; iadder_src_in=0; check(32'h1010);
        // RS1 + imm
        pc_in=32'h1000; rs1_in=32'h2000; imm_in=32'h4; iadder_src_in=1; check(32'h2004);
        // Negative immediate (sign-extended)
        pc_in=32'h1000; rs1_in=32'h0; imm_in=32'hFFFFFFFC; iadder_src_in=0; check(32'hFFC);
        // Zero case
        pc_in=32'h0; rs1_in=32'h0; imm_in=32'h0; iadder_src_in=0; check(32'h0);
        // Large add
        pc_in=32'h0; rs1_in=32'hFFFFFFFF; imm_in=32'h1; iadder_src_in=1; check(32'h0);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
