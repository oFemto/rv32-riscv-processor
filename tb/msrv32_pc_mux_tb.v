// =============================================================================
// Testbench : msrv32_pc_mux_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_pc_mux_tb;
    reg         rst_in, ahb_ready_in, branch_taken_in;
    reg  [1:0]  pc_src_in;
    reg  [31:0] epc_in, trap_address_in, iaddr_in, pc_in;
    wire [31:0] iaddr_out, pc_plus_4_out, pc_mux_out;
    wire        misaligned_instr_logic_out;
    integer pass = 0, fail = 0;

    msrv32_pc_mux uut (.*);

    task check;
        input [255:0] name;
        input         cond;
        begin
            if (cond) begin
                $display("PASS | %0s", name);
                pass = pass + 1;
            end else begin
                $display("FAIL | %0s | mux=%h iaddr=%h pc+4=%h",
                    name, pc_mux_out, iaddr_out, pc_plus_4_out);
                fail = fail + 1;
            end
        end
    endtask

    initial begin
        $display("===== msrv32_pc_mux Testbench =====");
        rst_in = 0; ahb_ready_in = 1; branch_taken_in = 0;
        pc_in = 32'h00001000; iaddr_in = 32'h00002000;
        epc_in = 32'h00003000; trap_address_in = 32'h00004000;

        // Normal: PC_NEXT (no branch) -> PC+4
        pc_src_in = 2'b11; #5;
        check("PC_NEXT pc+4=1004",
              pc_mux_out===32'h1004 && pc_plus_4_out===32'h1004);

        // Branch taken: target = iaddr_in with LSB cleared
        branch_taken_in = 1;
        iaddr_in = 32'h00005003; #5;
        check("Branch taken: target=5002",
              pc_mux_out===32'h5002);

        // PC_BOOT -> 0
        branch_taken_in = 0; pc_src_in = 2'b00; #5;
        check("PC_BOOT=0", pc_mux_out===32'h0);

        // PC_EPC -> epc_in
        pc_src_in = 2'b01; #5;
        check("PC_EPC", pc_mux_out===32'h3000);

        // PC_TRAP -> trap_address_in
        pc_src_in = 2'b10; #5;
        check("PC_TRAP", pc_mux_out===32'h4000);

        // Reset -> iaddr_out = BOOT_ADDRESS (0)
        rst_in = 1; #5;
        check("Reset iaddr=BOOT", iaddr_out===32'h0);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
