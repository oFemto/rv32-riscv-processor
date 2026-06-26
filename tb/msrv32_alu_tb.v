// =============================================================================
// Testbench : msrv32_alu_tb
// Description : Verifies all 10 ALU operations
// =============================================================================
`timescale 1ns/1ps
module msrv32_alu_tb;
    reg  [31:0] op_1_in;
    reg  [31:0] op_2_in;
    reg  [3:0]  opcode_in;
    wire [31:0] result_out;

    integer pass = 0, fail = 0;

    msrv32_alu uut (
        .op_1_in   (op_1_in),
        .op_2_in   (op_2_in),
        .opcode_in (opcode_in),
        .result_out(result_out)
    );

    task check;
        input [31:0] expected;
        input [63:0] test_name; // not used directly, just for display
        begin
            #5;
            if (result_out === expected) begin
                $display("PASS | op1=%0h op2=%0h opc=%b -> result=%0h",
                          op_1_in, op_2_in, opcode_in, result_out);
                pass = pass + 1;
            end else begin
                $display("FAIL | op1=%0h op2=%0h opc=%b -> got=%0h, expected=%0h",
                          op_1_in, op_2_in, opcode_in, result_out, expected);
                fail = fail + 1;
            end
        end
    endtask

    initial begin
        $display("===== msrv32_alu Testbench =====");

        // ADD (4'b0000): 5 + 3 = 8
        op_1_in=32'd5; op_2_in=32'd3; opcode_in=4'b0000; check(32'd8, 0);

        // SUB (4'b1000): 10 - 4 = 6
        op_1_in=32'd10; op_2_in=32'd4; opcode_in=4'b1000; check(32'd6, 0);

        // SLL (4'b0001): 1 << 3 = 8
        op_1_in=32'd1; op_2_in=32'd3; opcode_in=4'b0001; check(32'd8, 0);

        // SLT (4'b0010): -1 < 1 = 1 (signed)
        op_1_in=32'hFFFFFFFF; op_2_in=32'd1; opcode_in=4'b0010; check(32'd1, 0);

        // SLTU (4'b0011): 0xFFFFFFFF > 1 unsigned, so result=0
        op_1_in=32'hFFFFFFFF; op_2_in=32'd1; opcode_in=4'b0011; check(32'd0, 0);

        // XOR (4'b0100): 0xF0 ^ 0x0F = 0xFF
        op_1_in=32'hF0; op_2_in=32'h0F; opcode_in=4'b0100; check(32'hFF, 0);

        // SRL (4'b0101): 0x80000000 >> 1 = 0x40000000
        op_1_in=32'h80000000; op_2_in=32'd1; opcode_in=4'b0101; check(32'h40000000, 0);

        // SRA (4'b1101): 0x80000000 >> 1 = 0xC0000000 (arithmetic)
        op_1_in=32'h80000000; op_2_in=32'd1; opcode_in=4'b1101; check(32'hC0000000, 0);

        // OR (4'b0110): 0xF0 | 0x0F = 0xFF
        op_1_in=32'hF0; op_2_in=32'h0F; opcode_in=4'b0110; check(32'hFF, 0);

        // AND (4'b0111): 0xFF & 0x0F = 0x0F
        op_1_in=32'hFF; op_2_in=32'h0F; opcode_in=4'b0111; check(32'h0F, 0);

        // Overflow check: ADD 0x7FFFFFFF + 1 = 0x80000000
        op_1_in=32'h7FFFFFFF; op_2_in=32'd1; opcode_in=4'b0000; check(32'h80000000, 0);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
