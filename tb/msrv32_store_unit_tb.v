// =============================================================================
// Testbench : msrv32_store_unit_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_store_unit_tb;
    reg  [1:0]  funct3_in;
    reg  [31:0] iadder_in, rs2_in;
    reg         mem_wr_req_in, ahb_ready_in;
    wire [31:0] ms_riscv32_mp_dmdata_out, ms_riscv32_mp_dmaddr_out;
    wire [3:0]  ms_riscv32_mp_dmwr_mask_out;
    wire        ms_riscv32_mp_dmwr_req_out;
    wire [1:0]  ahb_htrans_out;
    integer pass = 0, fail = 0;

    msrv32_store_unit uut (.*);

    task check;
        input [255:0] name;
        input         cond;
        begin
            if (cond) begin
                $display("PASS | %0s", name);
                pass = pass + 1;
            end else begin
                $display("FAIL | %0s | data=%h mask=%b addr=%h",
                    name, ms_riscv32_mp_dmdata_out,
                    ms_riscv32_mp_dmwr_mask_out, ms_riscv32_mp_dmaddr_out);
                fail = fail + 1;
            end
        end
    endtask

    initial begin
        $display("===== msrv32_store_unit Testbench =====");
        mem_wr_req_in = 1; ahb_ready_in = 1;
        rs2_in = 32'hDEADBEEF;

        // SB to addr 0x1000 (offset 0)
        funct3_in = 2'b00; iadder_in = 32'h00001000; #5;
        check("SB off=0 data=...EF",
              ms_riscv32_mp_dmdata_out===32'h000000EF &&
              ms_riscv32_mp_dmwr_mask_out===4'b0001);

        // SB to offset 1
        iadder_in = 32'h00001001; #5;
        check("SB off=1",
              ms_riscv32_mp_dmdata_out===32'h0000EF00 &&
              ms_riscv32_mp_dmwr_mask_out===4'b0010);

        // SB to offset 2
        iadder_in = 32'h00001002; #5;
        check("SB off=2",
              ms_riscv32_mp_dmdata_out===32'h00EF0000 &&
              ms_riscv32_mp_dmwr_mask_out===4'b0100);

        // SB to offset 3
        iadder_in = 32'h00001003; #5;
        check("SB off=3",
              ms_riscv32_mp_dmdata_out===32'hEF000000 &&
              ms_riscv32_mp_dmwr_mask_out===4'b1000);

        // SH to offset 0 (lower halfword)
        funct3_in = 2'b01; iadder_in = 32'h00001000; #5;
        check("SH off=0 data=...BEEF",
              ms_riscv32_mp_dmdata_out===32'h0000BEEF &&
              ms_riscv32_mp_dmwr_mask_out===4'b0011);

        // SH to offset 2 (upper halfword)
        iadder_in = 32'h00001002; #5;
        check("SH off=2 data=BEEF0000",
              ms_riscv32_mp_dmdata_out===32'hBEEF0000 &&
              ms_riscv32_mp_dmwr_mask_out===4'b1100);

        // SW
        funct3_in = 2'b10; iadder_in = 32'h00001000; #5;
        check("SW full word",
              ms_riscv32_mp_dmdata_out===32'hDEADBEEF &&
              ms_riscv32_mp_dmwr_mask_out===4'b1111);

        // Aligned address: bottom 2 bits always 00
        iadder_in = 32'h00001003; #5;
        check("Address aligned", ms_riscv32_mp_dmaddr_out===32'h00001000);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
