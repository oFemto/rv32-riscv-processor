// =============================================================================
// Testbench : msrv32_load_unit_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_load_unit_tb;
    reg         ahb_resp_in;
    reg  [31:0] ms_riscv32_mp_dmdata_in;
    reg  [1:0]  iadder_out_1_to_0_in, load_size_in;
    reg         load_unsigned_in;
    wire [31:0] lu_output_out;
    integer pass = 0, fail = 0;

    msrv32_load_unit uut (.*);

    task check;
        input [255:0] name;
        input [31:0] expected;
        begin
            #5;
            if (lu_output_out === expected) begin
                $display("PASS | %0s -> %h", name, lu_output_out);
                pass = pass + 1;
            end else begin
                $display("FAIL | %0s -> got=%h, expected=%h",
                    name, lu_output_out, expected);
                fail = fail + 1;
            end
        end
    endtask

    initial begin
        $display("===== msrv32_load_unit Testbench =====");
        ahb_resp_in = 0;  // active low: data valid

        // LB (load byte signed) from offset 0: data=0x12345680, byte=0x80 (negative)
        ms_riscv32_mp_dmdata_in = 32'h12345680;
        iadder_out_1_to_0_in = 2'b00; load_size_in = 2'b00; load_unsigned_in = 0;
        check("LB byte=0x80 signed", 32'hFFFFFF80);

        // LBU: same, unsigned
        load_unsigned_in = 1;
        check("LBU byte=0x80", 32'h00000080);

        // LB offset 2: byte=0x34
        iadder_out_1_to_0_in = 2'b10; load_unsigned_in = 0;
        check("LB byte=0x34 (offset 2)", 32'h00000034);

        // LH (load halfword): data=0x12348765, half=0x8765 signed
        ms_riscv32_mp_dmdata_in = 32'h12348765;
        iadder_out_1_to_0_in = 2'b00; load_size_in = 2'b01; load_unsigned_in = 0;
        check("LH half=0x8765 signed", 32'hFFFF8765);

        // LHU
        load_unsigned_in = 1;
        check("LHU half=0x8765", 32'h00008765);

        // LH upper halfword
        iadder_out_1_to_0_in = 2'b10; load_unsigned_in = 0;
        check("LH upper=0x1234", 32'h00001234);

        // LW (full word)
        ms_riscv32_mp_dmdata_in = 32'hDEADBEEF;
        load_size_in = 2'b10; load_unsigned_in = 0;
        check("LW full word", 32'hDEADBEEF);

        // AHB resp invalid -> output 0
        ahb_resp_in = 1;
        check("AHB not ready -> 0", 32'h0);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
