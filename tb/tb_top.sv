`timescale 1ns/1ps
module tb_top;
    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg tx_start = 1'b0;
    reg [10:0] tx_data = 11'h000;
    reg inject_enable = 1'b0;
    reg [14:0] inject_mask = 15'h0000;
    wire [14:0] tx_link_out;
    wire [14:0] rx_link_in;
    wire tx_busy;
    wire [10:0] rx_data;
    wire rx_valid, rx_error;
    integer checks = 0;

    always #5 clk = ~clk;
    assign rx_link_in = inject_enable ? (tx_link_out ^ inject_mask) : tx_link_out;

    packet_transceiver_top dut (
        .clk(clk), .rst_n(rst_n), .tx_start(tx_start), .tx_data(tx_data),
        .rx_link_in(rx_link_in), .tx_busy(tx_busy), .tx_link_out(tx_link_out),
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

    task automatic expect_status(input expected_valid, input expected_error,
                                 input check_data, input [10:0] expected_data,
                                 input [255:0] label_text);
        begin
            if (rx_valid !== expected_valid || rx_error !== expected_error ||
                (check_data && rx_data !== expected_data)) begin
                $display("FAIL tb_top %0s: valid=%b error=%b data=%03h rx_word=%04h",
                         label_text, rx_valid, rx_error, rx_data, rx_link_in);
                $fatal(1);
            end
            checks = checks + 1;
        end
    endtask

    task automatic send_packet(input [10:0] payload,
                               input [14:0] header_mask,
                               input [14:0] payload_mask,
                               input [255:0] label_text);
        reg header_bad;
        reg payload_bad;
        reg [10:0] observed_payload;
        begin
            header_bad = (header_mask != 15'h0000);
            payload_bad = (payload_mask != 15'h0000);
            observed_payload = payload ^ payload_mask[14:4];

            @(negedge clk);
            tx_data = payload;
            tx_start = 1'b1;
            inject_enable = 1'b0;
            inject_mask = 15'h0000;

            @(posedge clk); #1;
            if (tx_busy !== 1'b1 || tx_link_out !== make_word(11'h7EB)) begin
                $display("FAIL tb_top %0s: transmitter header tx=%04h busy=%b",
                         label_text, tx_link_out, tx_busy);
                $fatal(1);
            end
            checks = checks + 1;

            @(negedge clk);
            tx_start = 1'b0;
            inject_enable = header_bad;
            inject_mask = header_mask;
            @(posedge clk); #1;
            expect_status(!header_bad, header_bad, 1'b0, 11'h000,
                          {label_text, " header"});
            if (tx_link_out !== make_word(payload) || tx_busy !== 1'b1) begin
                $display("FAIL tb_top %0s: transmitter payload tx=%04h", label_text, tx_link_out);
                $fatal(1);
            end
            checks = checks + 1;

            @(negedge clk);
            inject_enable = payload_bad;
            inject_mask = payload_mask;
            @(posedge clk); #1;
            if (header_bad) begin
                // Receiver drops the payload paired with a rejected header.
                expect_status(1'b0, 1'b0, 1'b0, 11'h000, {label_text, " dropped payload"});
            end else begin
                expect_status(!payload_bad, payload_bad, 1'b1, observed_payload,
                              {label_text, " payload"});
            end

            @(negedge clk);
            inject_enable = 1'b0;
            inject_mask = 15'h0000;
            @(posedge clk); #1;
            if (tx_busy !== 1'b0 || tx_link_out !== 15'h0000)
                $fatal(1, "FAIL tb_top %0s: transmitter did not return to IDLE", label_text);
            expect_status(1'b0, 1'b0, 1'b0, 11'h000, {label_text, " idle"});
        end
    endtask

    initial begin
        $dumpfile("sim_out/tb_top.vcd");
        $dumpvars(0, tb_top);
        repeat (2) @(posedge clk);
        @(negedge clk); rst_n = 1'b1;

        send_packet(11'h123, 15'h0000, 15'h0000, "clean packet");
        send_packet(11'h000, 15'h0000, 15'h0000, "zero payload");
        send_packet(11'h7FF, 15'h0000, 15'h0000, "all-one payload");
        send_packet(11'h7EB, 15'h0000, 15'h0000, "payload equals header");
        send_packet(11'h456, 15'h0000, 15'h0000, "packet after equal payload");

        // Single-bit header errors: one data position and one parity position.
        send_packet(11'h111, 15'h0010, 15'h0000, "header data bit error");
        send_packet(11'h222, 15'h0001, 15'h0000, "header parity bit error");
        // Double-bit header errors: data/data and data/parity.
        send_packet(11'h333, 15'h0030, 15'h0000, "double data header error");
        send_packet(11'h7EB, 15'h0011, 15'h0000, "mixed header error with header-valued payload");

        // Single- and double-bit payload errors: data, parity, and mixed.
        send_packet(11'h123, 15'h0000, 15'h0010, "payload data bit error");
        send_packet(11'h123, 15'h0000, 15'h0001, "payload parity bit error");
        send_packet(11'h456, 15'h0000, 15'h0030, "double data payload error");
        send_packet(11'h456, 15'h0000, 15'h0003, "double parity payload error");
        send_packet(11'h7FF, 15'h0000, 15'h0011, "mixed payload error");

        // Reset after the header has been accepted and before its payload.
        @(negedge clk); tx_data = 11'h321; tx_start = 1'b1;
        @(posedge clk); #1;
        @(negedge clk); tx_start = 1'b0; inject_enable = 1'b0;
        @(posedge clk); #1; // RX consumes header; TX is now driving payload.
        @(negedge clk); rst_n = 1'b0;
        @(posedge clk); #1;
        if (tx_busy !== 1'b0 || tx_link_out !== 15'h0000 ||
            rx_valid !== 1'b0 || rx_error !== 1'b0 || rx_data !== 11'h000)
            $fatal(1, "FAIL tb_top: synchronous mid-frame reset did not clear state");
        checks = checks + 1;
        @(negedge clk); rst_n = 1'b1;
        @(posedge clk); #1;
        expect_status(1'b0, 1'b0, 1'b0, 11'h000, "post-reset idle");
        send_packet(11'h7EB, 15'h0000, 15'h0000, "recovered after reset");

        $display("PASS tb_top: %0d checks", checks);
        $finish;
    end
endmodule
