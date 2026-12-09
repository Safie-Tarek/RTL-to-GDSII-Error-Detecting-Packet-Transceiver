`timescale 1ns/1ps
module tb_tx;
    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg tx_start = 1'b0;
    reg [10:0] tx_data = 11'h000;
    wire tx_busy;
    wire [14:0] tx_link_out;
    integer checks = 0;

    always #5 clk = ~clk;

    tx dut (
        .clk(clk), .rst_n(rst_n), .tx_start(tx_start), .tx_data(tx_data),
        .tx_busy(tx_busy), .tx_link_out(tx_link_out)
    );

    function automatic [14:0] make_word(input [10:0] d);
        reg [3:0] p;
        begin
            p[3] = d[0] ^ d[1] ^ d[2] ^ d[4] ^ d[6] ^ d[7] ^ d[10];
            p[2] = d[2] ^ d[3] ^ d[4] ^ d[5] ^ d[7] ^ d[9] ^ d[10];
            p[1] = d[1] ^ d[2] ^ d[3] ^ d[4] ^ d[6] ^ d[8] ^ d[9];
            p[0] = d[0] ^ d[1] ^ d[2] ^ d[3] ^ d[5] ^ d[7] ^ d[8];
            make_word = {d, p};
        end
    endfunction

    task automatic check_tx(input [14:0] expected_word,
                            input expected_busy, input [255:0] label_text);
        begin
            if (tx_link_out !== expected_word || tx_busy !== expected_busy) begin
                $display("FAIL tb_tx %0s: busy=%b link=%04h expected busy=%b link=%04h",
                         label_text, tx_busy, tx_link_out, expected_busy, expected_word);
                $fatal(1);
            end
            checks = checks + 1;
        end
    endtask

    initial begin
        $dumpfile("sim_out/tb_tx.vcd");
        $dumpvars(0, tb_tx);
        repeat (2) @(posedge clk);
        @(negedge clk); rst_n = 1'b1;

        // Header and payload are one cycle each; input changes after acceptance
        // must not change the latched payload.
        @(negedge clk); tx_data = 11'h7EB; tx_start = 1'b1;
        @(posedge clk); #1; check_tx(make_word(11'h7EB), 1'b1, "header");
        @(negedge clk); tx_start = 1'b0; tx_data = 11'h001;
        @(posedge clk); #1; check_tx(make_word(11'h7EB), 1'b1, "latched payload");
        @(posedge clk); #1; check_tx(15'h0000, 1'b0, "idle after payload");

        // Boundary values and a held start. A held level is accepted again
        // when TX returns to IDLE; it is not accepted during either word.
        @(negedge clk); tx_data = 11'h000; tx_start = 1'b1;
        @(posedge clk); #1; check_tx(make_word(11'h7EB), 1'b1, "zero payload header");
        @(posedge clk); #1; check_tx(make_word(11'h000), 1'b1, "zero payload");
        @(posedge clk); #1; check_tx(15'h0000, 1'b0, "held start idle interval");
        @(posedge clk); #1; check_tx(make_word(11'h7EB), 1'b1, "held start accepted");
        @(negedge clk); tx_start = 1'b0; tx_data = 11'h7FF;
        @(posedge clk); #1; check_tx(make_word(11'h000), 1'b1, "held transaction payload");
        @(posedge clk); #1; check_tx(15'h0000, 1'b0, "idle");

        @(negedge clk); tx_start = 1'b1;
        @(posedge clk); #1; check_tx(make_word(11'h7EB), 1'b1, "all-one header");
        @(negedge clk); tx_start = 1'b0;
        @(posedge clk); #1; check_tx(make_word(11'h7FF), 1'b1, "all-one payload");
        @(posedge clk); #1; check_tx(15'h0000, 1'b0, "final idle");

        $display("PASS tb_tx: %0d checks", checks);
        $finish;
    end
endmodule
