// =============================================================================
// Testbench : msrv32_csr_file_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_csr_file_tb;
    reg         clk, rst, wr_en;
    reg  [11:0] csr_addr;
    reg  [2:0]  csr_op;
    reg  [4:0]  csr_uimm;
    reg  [31:0] csr_data, pc, iadder;
    reg         eirq, tirq, sirq;
    reg  [63:0] rc;
    reg         i_or_e, set_cause, set_epc, instret_inc, mie_clear, mie_set;
    reg  [3:0]  cause;

    wire [31:0] csr_data_out, epc_out, trap_address_out;
    wire        mie_out, meie_out, mtie_out, msie_out;
    wire        meip_out, mtip_out, msip_out;

    integer pass = 0, fail = 0;

    msrv32_csr_file uut (
        .ms_riscv32_mp_clk_in(clk),
        .ms_riscv32_mp_rst_in(rst),
        .wr_en_in(wr_en), .csr_addr_in(csr_addr),
        .csr_op_in(csr_op), .csr_uimm_in(csr_uimm),
        .csr_data_in(csr_data), .pc_in(pc),
        .ms_riscv32_mp_eirq_in(eirq),
        .ms_riscv32_mp_tirq_in(tirq),
        .ms_riscv32_mp_sirq_in(sirq),
        .ms_riscv32_mp_rc_in(rc),
        .i_or_e_in(i_or_e), .cause_in(cause),
        .set_cause_in(set_cause), .set_epc_in(set_epc),
        .instret_inc_in(instret_inc),
        .mie_clear_in(mie_clear), .mie_set_in(mie_set),
        .iadder_in(iadder),
        .csr_data_out(csr_data_out),
        .epc_out(epc_out), .trap_address_out(trap_address_out),
        .mie_out(mie_out), .meie_out(meie_out),
        .mtie_out(mtie_out), .msie_out(msie_out),
        .meip_out(meip_out), .mtip_out(mtip_out), .msip_out(msip_out)
    );

    always #5 clk = ~clk;

    task check;
        input [255:0] name;
        input         cond;
        begin
            if (cond) begin $display("PASS | %0s", name); pass = pass + 1; end
            else      begin $display("FAIL | %0s | csr_data_out=%h epc=%h",
                                     name, csr_data_out, epc_out);
                            fail = fail + 1; end
        end
    endtask

    initial begin
        $display("===== msrv32_csr_file Testbench =====");
        clk = 0; rst = 1;
        wr_en = 0; csr_addr = 0; csr_op = 0; csr_uimm = 0;
        csr_data = 0; pc = 0; iadder = 0;
        eirq = 0; tirq = 0; sirq = 0; rc = 64'h0;
        i_or_e = 0; cause = 0;
        set_cause = 0; set_epc = 0; instret_inc = 0;
        mie_clear = 0; mie_set = 0;

        #12; rst = 0;
        check("After reset MSTATUS=0", csr_data_out===32'h0);

        // Write to MTVEC = 0x80000000 via CSRRW
        @(posedge clk);
        csr_addr = 12'h305; csr_op = 3'b001; csr_data = 32'h80000000; wr_en = 1;
        @(posedge clk); #1; wr_en = 0;
        // Read back
        csr_addr = 12'h305; #2;
        check("MTVEC=0x80000000",   csr_data_out===32'h80000000);
        check("trap_address_out",   trap_address_out===32'h80000000);

        // Write MIE: enable MEIE bit (bit 11)
        @(posedge clk);
        csr_addr = 12'h304; csr_op = 3'b001; csr_data = 32'h00000800; wr_en = 1;
        @(posedge clk); #1; wr_en = 0;
        check("MEIE bit set",       meie_out===1'b1);

        // CSRRS - set bits in MIE (also enable MTIE bit 7)
        @(posedge clk);
        csr_addr = 12'h304; csr_op = 3'b010; csr_data = 32'h00000080; wr_en = 1;
        @(posedge clk); #1; wr_en = 0;
        check("MTIE bit set",       mtie_out===1'b1);
        check("MEIE still set",     meie_out===1'b1);

        // CSRRC - clear MEIE bit
        @(posedge clk);
        csr_addr = 12'h304; csr_op = 3'b011; csr_data = 32'h00000800; wr_en = 1;
        @(posedge clk); #1; wr_en = 0;
        check("MEIE bit cleared",   meie_out===1'b0);
        check("MTIE still set",     mtie_out===1'b1);

        // Set EPC on trap
        @(posedge clk);
        set_epc = 1; pc = 32'h00001234;
        @(posedge clk); #1; set_epc = 0;
        check("EPC=0x1234",         epc_out===32'h1234);

        // Set cause
        @(posedge clk);
        set_cause = 1; i_or_e = 1; cause = 4'd11;
        @(posedge clk); #1; set_cause = 0;
        csr_addr = 12'h342; #2;
        check("MCAUSE has bit31|11", csr_data_out===32'h8000000B);

        // Interrupt pending bits driven by external signals
        eirq = 1; tirq = 1; sirq = 0; #5;
        check("MEIP=1", meip_out===1'b1);
        check("MTIP=1", mtip_out===1'b1);
        check("MSIP=0", msip_out===1'b0);

        // Read MIP CSR
        csr_addr = 12'h344; #2;
        check("MIP register has eirq|tirq",
              csr_data_out[11]===1'b1 && csr_data_out[7]===1'b1);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
