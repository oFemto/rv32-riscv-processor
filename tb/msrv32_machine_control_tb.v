// =============================================================================
// Testbench : msrv32_machine_control_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_machine_control_tb;
    reg         clk, rst;
    reg         eirq, tirq, sirq;
    reg         illegal_instr, misaligned_load, misaligned_store, misaligned_instr;
    reg  [4:0]  opcode_6_to_2_in;
    reg  [2:0]  funct3_in;
    reg  [6:0]  funct7_in;
    reg  [4:0]  rs1_addr_in, rs2_addr_in, rd_addr_in;
    reg         mie, meie, mtie, msie, meip, mtip, msip;

    wire        i_or_e_out, set_cause_out, set_epc_out, instret_inc_out;
    wire        mie_clear_out, mie_set_out, misaligned_exception_out;
    wire        flush_out, trap_taken_out;
    wire [3:0]  cause_out;
    wire [1:0]  pc_src_out;

    integer pass = 0, fail = 0;

    msrv32_machine_control uut (
        .ms_riscv32_mp_clk_in(clk),
        .ms_riscv32_mp_rst_in(rst),
        .ms_riscv32_mp_eirq_in(eirq),
        .ms_riscv32_mp_tirq_in(tirq),
        .ms_riscv32_mp_sirq_in(sirq),
        .illegal_instr_in(illegal_instr),
        .misaligned_load_in(misaligned_load),
        .misaligned_store_in(misaligned_store),
        .misaligned_instr_in(misaligned_instr),
        .opcode_6_to_2_in(opcode_6_to_2_in),
        .funct3_in(funct3_in),
        .funct7_in(funct7_in),
        .rs1_addr_in(rs1_addr_in),
        .rs2_addr_in(rs2_addr_in),
        .rd_addr_in(rd_addr_in),
        .mie_in(mie), .meie_in(meie), .mtie_in(mtie), .msie_in(msie),
        .meip_in(meip), .mtip_in(mtip), .msip_in(msip),
        .i_or_e_out(i_or_e_out), .cause_out(cause_out),
        .set_cause_out(set_cause_out), .set_epc_out(set_epc_out),
        .instret_inc_out(instret_inc_out),
        .mie_clear_out(mie_clear_out), .mie_set_out(mie_set_out),
        .misaligned_exception_out(misaligned_exception_out),
        .flush_out(flush_out), .trap_taken_out(trap_taken_out),
        .pc_src_out(pc_src_out)
    );

    always #5 clk = ~clk;

    task check;
        input [255:0] name;
        input         cond;
        begin
            if (cond) begin $display("PASS | %0s", name); pass = pass + 1; end
            else      begin $display("FAIL | %0s | pc_src=%b flush=%b trap=%b",
                                     name, pc_src_out, flush_out, trap_taken_out);
                            fail = fail + 1; end
        end
    endtask

    initial begin
        $display("===== msrv32_machine_control Testbench =====");
        clk = 0; rst = 1;
        eirq = 0; tirq = 0; sirq = 0;
        illegal_instr = 0; misaligned_load = 0; misaligned_store = 0;
        misaligned_instr = 0;
        opcode_6_to_2_in = 0; funct3_in = 0; funct7_in = 0;
        rs1_addr_in = 0; rs2_addr_in = 0; rd_addr_in = 0;
        mie = 0; meie = 0; mtie = 0; msie = 0;
        meip = 0; mtip = 0; msip = 0;

        // RESET state -> PC_BOOT, flush
        #2; check("RESET: pc_src=PC_BOOT", pc_src_out===2'b00);
            check("RESET: flush=1", flush_out===1'b1);

        // Deassert reset -> OPERATING
        @(posedge clk); rst = 0;
        @(posedge clk); #1;
        check("OPERATING: pc_src=NEXT", pc_src_out===2'b11);
        check("OPERATING: flush=0",     flush_out===1'b0);
        check("OPERATING: instret_inc", instret_inc_out===1'b1);

        // Trigger illegal instruction -> TRAP_TAKEN
        illegal_instr = 1;
        @(posedge clk); #1;
        // Now in TRAP_TAKEN
        check("TRAP: pc_src=TRAP",    pc_src_out===2'b10);
        check("TRAP: flush=1",        flush_out===1'b1);
        check("TRAP: trap_taken=1",   trap_taken_out===1'b1);
        check("TRAP: set_epc=1",      set_epc_out===1'b1);
        check("TRAP: mie_clear=1",    mie_clear_out===1'b1);

        illegal_instr = 0;
        @(posedge clk); #1;
        check("Back to OPERATING",    pc_src_out===2'b11);

        // mret -> TRAP_RETURN
        // mret: opcode=11100, funct3=0, funct7=0011000, rs2=00010, rs1=0, rd=0
        opcode_6_to_2_in = 5'b11100;
        funct3_in = 3'b000;
        funct7_in = 7'b0011000;
        rs1_addr_in = 5'b00000;
        rs2_addr_in = 5'b00010;
        rd_addr_in  = 5'b00000;
        @(posedge clk); #1;
        check("MRET: pc_src=EPC",     pc_src_out===2'b01);
        check("MRET: mie_set=1",      mie_set_out===1'b1);

        // External interrupt with mie=1 and meie=1
        opcode_6_to_2_in = 5'b00100; funct7_in = 0; funct3_in = 0;
        rs1_addr_in = 0; rs2_addr_in = 0; rd_addr_in = 0;
        @(posedge clk); #1;  // back to OPERATING

        eirq = 1; meip = 1; meie = 1; mie = 1;
        @(posedge clk); #1;
        check("EIRQ: trap_taken=1",   trap_taken_out===1'b1);
        check("EIRQ: i_or_e=1",       i_or_e_out===1'b1);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
