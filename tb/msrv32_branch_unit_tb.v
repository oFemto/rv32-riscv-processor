// =============================================================================
// Testbench : msrv32_branch_unit_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_branch_unit_tb;
    reg  [31:0] rs1_in, rs2_in;
    reg  [4:0]  opcode_6_to_2_in;
    reg  [2:0]  funct3_in;
    wire        branch_taken_out;
    integer pass = 0, fail = 0;

    msrv32_branch_unit uut (.*);

    task check;
        input [255:0] name;
        input         expected;
        begin
            #5;
            if (branch_taken_out === expected) begin
                $display("PASS | %0s -> taken=%b", name, branch_taken_out);
                pass = pass + 1;
            end else begin
                $display("FAIL | %0s -> got=%b, expected=%b",
                    name, branch_taken_out, expected);
                fail = fail + 1;
            end
        end
    endtask

    initial begin
        $display("===== msrv32_branch_unit Testbench =====");
        opcode_6_to_2_in = 5'b11000; // BRANCH

        // BEQ taken
        rs1_in=32'd5; rs2_in=32'd5; funct3_in=3'b000; check("BEQ 5==5", 1'b1);
        // BEQ not taken
        rs1_in=32'd5; rs2_in=32'd6; funct3_in=3'b000; check("BEQ 5!=6", 1'b0);
        // BNE taken
        rs1_in=32'd5; rs2_in=32'd6; funct3_in=3'b001; check("BNE 5!=6", 1'b1);
        // BLT (signed): -1 < 1
        rs1_in=32'hFFFFFFFF; rs2_in=32'd1; funct3_in=3'b100; check("BLT -1<1", 1'b1);
        // BGE: 5 >= 5
        rs1_in=32'd5; rs2_in=32'd5; funct3_in=3'b101; check("BGE 5>=5", 1'b1);
        // BLTU: 1 < 0xFFFFFFFF unsigned
        rs1_in=32'd1; rs2_in=32'hFFFFFFFF; funct3_in=3'b110; check("BLTU 1<MAX", 1'b1);
        // BGEU: 0xFFFFFFFF >= 1
        rs1_in=32'hFFFFFFFF; rs2_in=32'd1; funct3_in=3'b111; check("BGEU MAX>=1", 1'b1);

        // JAL always taken
        opcode_6_to_2_in = 5'b11011; funct3_in = 3'b000;
        check("JAL", 1'b1);

        // JALR always taken
        opcode_6_to_2_in = 5'b11001;
        check("JALR", 1'b1);

        // Non-branch opcode (e.g. ALU) should not take
        opcode_6_to_2_in = 5'b01100;
        check("R-type no branch", 1'b0);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
