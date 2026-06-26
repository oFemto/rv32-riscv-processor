// =============================================================================
// Testbench : ms_riscv32_mp_tb
// Description : Smoke test for top-level integration.
//               Provides clock/reset, drives instruction memory with a small
//               program, and checks that the PC advances correctly.
// =============================================================================
`timescale 1ns/1ps
module ms_riscv32_mp_tb;
    reg         clk, rst;
    reg         instr_hready, data_hready, hresp;
    reg  [31:0] dmdata_in, instr_in;
    reg  [63:0] rc;
    reg         eirq, tirq, sirq;

    wire [31:0] imaddr_out, dmaddr_out, dmdata_out;
    wire        dmwr_req_out;
    wire [3:0]  dmwr_mask_out;
    wire [1:0]  data_htrans_out;

    integer pass = 0, fail = 0;

    // ---- Tiny instruction memory (8 words) ----
    reg [31:0] imem [0:7];

    ms_riscv32_mp uut (
        .ms_riscv32_mp_clk_in         (clk),
        .ms_riscv32_mp_rst_in         (rst),
        .ms_riscv32_mp_instr_hready_in(instr_hready),
        .ms_riscv32_mp_instr_in       (instr_in),
        .ms_riscv32_mp_data_hready_in (data_hready),
        .ms_riscv32_mp_hresp_in       (hresp),
        .ms_riscv32_mp_dmdata_in      (dmdata_in),
        .ms_riscv32_mp_rc_in          (rc),
        .ms_riscv32_mp_eirq_in        (eirq),
        .ms_riscv32_mp_tirq_in        (tirq),
        .ms_riscv32_mp_sirq_in        (sirq),
        .ms_riscv32_mp_imaddr_out     (imaddr_out),
        .ms_riscv32_mp_dmaddr_out     (dmaddr_out),
        .ms_riscv32_mp_dmdata_out     (dmdata_out),
        .ms_riscv32_mp_dmwr_req_out   (dmwr_req_out),
        .ms_riscv32_mp_dmwr_mask_out  (dmwr_mask_out),
        .ms_riscv32_mp_data_htrans_out(data_htrans_out)
    );

    always #5 clk = ~clk;

    // Drive instruction from imem based on imaddr_out
    always @(*) begin
        if (imaddr_out[31:2] < 8)
            instr_in = imem[imaddr_out[4:2]];
        else
            instr_in = 32'h00000013;  // NOP
    end

    task check;
        input [255:0] name;
        input         cond;
        begin
            if (cond) begin $display("PASS | %0s | imaddr=%h", name, imaddr_out);
                            pass = pass + 1; end
            else      begin $display("FAIL | %0s | imaddr=%h", name, imaddr_out);
                            fail = fail + 1; end
        end
    endtask

    initial begin
        $display("===== ms_riscv32_mp Top-level Smoke Test =====");

        // Tiny program (all NOPs for now -- just verify PC advances)
        // ADDI x0, x0, 0  (NOP = 0x00000013)
        imem[0] = 32'h00000013;  // NOP
        imem[1] = 32'h00100093;  // ADDI x1, x0, 1
        imem[2] = 32'h00200113;  // ADDI x2, x0, 2
        imem[3] = 32'h002081B3;  // ADD  x3, x1, x2
        imem[4] = 32'h00000013;  // NOP
        imem[5] = 32'h00000013;  // NOP
        imem[6] = 32'h00000013;  // NOP
        imem[7] = 32'h00000013;  // NOP

        // Initial state
        clk = 0; rst = 1;
        instr_hready = 1; data_hready = 1; hresp = 0;
        dmdata_in = 0; rc = 0;
        eirq = 0; tirq = 0; sirq = 0;

        #20;
        check("Reset: imaddr=BOOT", imaddr_out===32'h00000000);

        // Release reset
        rst = 0;
        @(posedge clk); #1;
        check("After 1 clk: PC moves", imaddr_out !== 32'h0);

        // Run for a few more cycles
        repeat(8) @(posedge clk);
        #1;
        $display("After 8 clks: imaddr=%h", imaddr_out);
        check("PC is advancing", imaddr_out !== 32'h0);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end

    // Safety net to prevent infinite simulation
    initial begin
        #2000 $display("Simulation timeout");
        $stop;
    end
endmodule
