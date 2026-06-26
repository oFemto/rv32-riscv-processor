// =============================================================================
// Testbench : msrv32_wr_en_generator_tb
// =============================================================================
`timescale 1ns/1ps
module msrv32_wr_en_generator_tb;
    reg  flush_in, rf_wr_en_reg_in, csr_wr_en_reg_in;
    wire wr_en_integer_file_out, wr_en_csr_file_out;
    integer pass = 0, fail = 0;

    msrv32_wr_en_generator uut (
        .flush_in              (flush_in),
        .rf_wr_en_reg_in       (rf_wr_en_reg_in),
        .csr_wr_en_reg_in      (csr_wr_en_reg_in),
        .wr_en_integer_file_out(wr_en_integer_file_out),
        .wr_en_csr_file_out    (wr_en_csr_file_out)
    );

    task check;
        input [255:0] name;
        input         exp_int, exp_csr;
        begin
            #5;
            if (wr_en_integer_file_out===exp_int && wr_en_csr_file_out===exp_csr) begin
                $display("PASS | %0s -> int=%b csr=%b",
                    name, wr_en_integer_file_out, wr_en_csr_file_out);
                pass = pass + 1;
            end else begin
                $display("FAIL | %0s -> int=%b csr=%b (expected %b %b)",
                    name, wr_en_integer_file_out, wr_en_csr_file_out, exp_int, exp_csr);
                fail = fail + 1;
            end
        end
    endtask

    initial begin
        $display("===== msrv32_wr_en_generator Testbench =====");
        flush_in=0; rf_wr_en_reg_in=1; csr_wr_en_reg_in=1;
        check("no flush, both en", 1'b1, 1'b1);

        flush_in=1; rf_wr_en_reg_in=1; csr_wr_en_reg_in=1;
        check("flush=1, both forced low", 1'b0, 1'b0);

        flush_in=0; rf_wr_en_reg_in=0; csr_wr_en_reg_in=0;
        check("no flush, both off", 1'b0, 1'b0);

        flush_in=0; rf_wr_en_reg_in=1; csr_wr_en_reg_in=0;
        check("rf only", 1'b1, 1'b0);

        flush_in=0; rf_wr_en_reg_in=0; csr_wr_en_reg_in=1;
        check("csr only", 1'b0, 1'b1);

        $display("===== Results: %0d PASS, %0d FAIL =====", pass, fail);
        $stop;
    end
endmodule
