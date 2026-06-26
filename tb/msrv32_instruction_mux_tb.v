// =============================================================================
// Testbench : msrv32_instruction_mux_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_instruction_mux_tb;
    reg         flush_in;
    reg  [31:0] ms_riscv32_mp_instr_in;
    wire [6:0]  opcode_out;
    wire [2:0]  funct3_out;
    wire [6:0]  funct7_out;
    wire [4:0]  rs1addr_out, rs2addr_out, rdaddr_out;
    wire [11:0] csr_addr_out;
    wire [24:0] instr_out;
    integer pass = 0, fail = 0;

    msrv32_instruction_mux uut (.*);

    task check;
        input [255:0] name;
        input         cond;
        begin
            if (cond) begin
                $display("PASS | %0s", name);
                pass = pass + 1;
            end else begin
                $display("FAIL | %0s", name);
                fail = fail + 1;
            end
        end
    endtask

    initial begin
        $display("===== msrv32_instruction_mux Testbench =====");
        // Test 1: ADD x3, x1, x2 = 0x002081B3
        // opcode=0110011, rd=x3, funct3=000, rs1=x1, rs2=x2, funct7=0000000
        ms_riscv32_mp_instr_in = 32'h002081B3;
        flush_in = 0; #10;
        check("opcode=0110011", opcode_out===7'b0110011);
        check("rs1=x1",       rs1addr_out===5'd1);
        check("rs2=x2",       rs2addr_out===5'd2);
        check("rd=x3",        rdaddr_out===5'd3);
        check("funct3=000",   funct3_out===3'b000);
        check("funct7=00",    funct7_out===7'b0000000);

        // Test 2: Flush -> NOP (0x00000013)
        ms_riscv32_mp_instr_in = 32'hDEADBEEF;
        flush_in = 1; #10;
        check("flush opcode=NOP", opcode_out===7'b0010011);
        check("flush rs1=0",      rs1addr_out===5'd0);
        check("flush rd=0",       rdaddr_out===5'd0);

        // Test 3: CSRRW: csr_addr field
        // csrrw x1, mscratch(0x340), x2 = 0x340110F3
        ms_riscv32_mp_instr_in = 32'h340110F3;
        flush_in = 0; #10;
        check("csr_addr=0x340", csr_addr_out===12'h340);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
