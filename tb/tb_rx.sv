`timescale 1ns/1ps
module tb_rx;
    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg [14:0] rx_link_in = 15'h0000;
    wire [10:0] rx_data;
    wire rx_valid, rx_error;
    integer checks = 0;

    always #5 clk = ~clk;

    rx dut (
        .clk(clk), .rst_n(rst_n), .rx_link_in(rx_link_in),
        .rx_data(rx_data), .rx_valid(rx_valid), .rx_error(rx_error)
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

    task automatic drive_check(input [14:0] word,
                               input expected_valid, input expected_error,
                               input check_data, input [10:0] expected_data,
                               input [255:0] label_text);
        begin
            @(negedge clk); rx_link_in = word;
            @(posedge clk); #1;
            if (rx_valid !== expected_valid || rx_error !== expected_error ||
                (check_data && rx_data !== expected_data)) begin
                $display("FAIL tb_rx %0s: valid=%b err=%b data=%03h word=%04h",
                         label_text, rx_valid, rx_error, rx_data, word);
                $fatal(1);
            end
            checks = checks + 1;
        end
    endtask

    initial begin
        $dumpfile("sim_out/tb_rx.vcd");
        $dumpvars(0, tb_rx);
        repeat (2) @(posedge clk);
        @(negedge clk); rst_n = 1'b1;

        drive_check(15'h0000, 1'b0, 1'b0, 1'b0, 11'h000, "idle");
        drive_check(make_word(11'h7EB), 1'b1, 1'b0, 1'b0, 11'h000, "valid header");
        drive_check(make_word(11'h123), 1'b1, 1'b0, 1'b1, 11'h123, "valid payload");

        // A payload equal to the header is payload in RX_PAYLOAD state.
        drive_check(make_word(11'h7EB), 1'b1, 1'b0, 1'b0, 11'h000, "header before equal payload");
        drive_check(make_word(11'h7EB), 1'b1, 1'b0, 1'b1, 11'h7EB, "payload equals header");
        drive_check(15'h0000, 1'b0, 1'b0, 1'b0, 11'h000, "idle after equal payload");

        // Corrupt header data and parity. The following word is discarded as
        // payload, even when its data value itself equals the SOF constant.
        drive_check(make_word(11'h7EB) ^ 15'h0010, 1'b0, 1'b1, 1'b0, 11'h000,
                    "header data-bit error");
        drive_check(make_word(11'h7EB), 1'b0, 1'b0, 1'b0, 11'h000,
                    "drop payload after bad header");
        drive_check(make_word(11'h7EB) ^ 15'h0001, 1'b0, 1'b1, 1'b0, 11'h000,
                    "header parity-bit error");
        drive_check(make_word(11'h001), 1'b0, 1'b0, 1'b0, 11'h000,
                    "drop payload after parity error");

        drive_check(make_word(11'h7EB), 1'b1, 1'b0, 1'b0, 11'h000, "header before payload error");
        drive_check(make_word(11'h7FF) ^ 15'h0010, 1'b0, 1'b1, 1'b1, 11'h7FE,
                    "payload data-bit error");
        drive_check(make_word(11'h7EB), 1'b1, 1'b0, 1'b0, 11'h000, "header before parity error");
        drive_check(make_word(11'h000) ^ 15'h0001, 1'b0, 1'b1, 1'b1, 11'h000,
                    "payload parity-bit error");

        // Two-bit header and payload errors, including mixed data/parity.
        drive_check(make_word(11'h7EB) ^ 15'h0030, 1'b0, 1'b1, 1'b0, 11'h000,
                    "double data header error");
        drive_check(make_word(11'h000), 1'b0, 1'b0, 1'b0, 11'h000,
                    "drop after double header error");
        drive_check(make_word(11'h7EB) ^ 15'h0011, 1'b0, 1'b1, 1'b0, 11'h000,
                    "mixed double header error");
        drive_check(make_word(11'h000), 1'b0, 1'b0, 1'b0, 11'h000,
                    "drop after mixed header error");
        drive_check(make_word(11'h7EB), 1'b1, 1'b0, 1'b0, 11'h000, "header before double payload");
        drive_check(make_word(11'h321) ^ 15'h0030, 1'b0, 1'b1, 1'b1, 11'h322,
                    "double data payload error");
        drive_check(make_word(11'h7EB), 1'b1, 1'b0, 1'b0, 11'h000, "header before mixed payload");
        drive_check(make_word(11'h321) ^ 15'h0011, 1'b0, 1'b1, 1'b1, 11'h320,
                    "mixed double payload error");

        drive_check(make_word(11'h7EB), 1'b1, 1'b0, 1'b0, 11'h000, "header before reset");
        @(negedge clk); rst_n = 1'b0; rx_link_in = make_word(11'h321);
        @(posedge clk); #1;
        if (rx_valid !== 1'b0 || rx_error !== 1'b0 || rx_data !== 11'h000)
            $fatal(1, "FAIL tb_rx reset did not clear state/output");
        checks = checks + 1;
        @(negedge clk); rst_n = 1'b1; rx_link_in = 15'h0000;
        drive_check(15'h0000, 1'b0, 1'b0, 1'b0, 11'h000, "recovered idle");

        $display("PASS tb_rx: %0d checks", checks);
        $finish;
    end
endmodule
