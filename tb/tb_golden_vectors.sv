`timescale 1ns/1ps
module tb_golden_vectors;
    reg clk = 1'b0;
    reg [10:0] data_in;
    reg [14:0] received_word;
    reg [14:0] expected_tx;
    reg [3:0] expected_syndrome;
    reg expected_word_err;
    wire [3:0] parity_out;
    wire [10:0] data_out;
    wire [3:0] syndrome;
    wire word_err;
    wire [14:0] encoded_word = {data_in, parity_out};
    integer fd, scan_result, vectors = 0, failures = 0;
    integer data_tmp, tx_tmp, rx_tmp, syndrome_tmp, err_tmp;

    always #5 clk = ~clk;

    parity_gen u_parity_gen (.data_in(data_in), .parity_out(parity_out));
    syndrome_check u_syndrome_check (
        .word_in(received_word), .data_out(data_out),
        .syndrome(syndrome), .word_err(word_err)
    );

    initial begin
        $dumpfile("sim_out/tb_golden_vectors.vcd");
        $dumpvars(0, tb_golden_vectors);
        fd = $fopen("matlab/hamming1511_rtl_vectors.mem", "r");
        if (fd == 0)
            $fatal(1, "Cannot open matlab/hamming1511_rtl_vectors.mem; run the MATLAB golden script first.");

        scan_result = $fscanf(fd, "%h %h %h %h %d\n",
                              data_tmp, tx_tmp, rx_tmp, syndrome_tmp, err_tmp);
        while (scan_result == 5) begin
            @(negedge clk);
            data_in = data_tmp[10:0];
            expected_tx = tx_tmp[14:0];
            received_word = rx_tmp[14:0];
            expected_syndrome = syndrome_tmp[3:0];
            expected_word_err = err_tmp[0];
            @(posedge clk); #1;
            vectors = vectors + 1;
            if (encoded_word !== expected_tx || data_out !== received_word[14:4] ||
                syndrome !== expected_syndrome || word_err !== expected_word_err) begin
                failures = failures + 1;
                $display("FAIL golden vector %0d: data=%03h tx=%04h/%04h rx=%04h syndrome=%h/%h err=%b/%b",
                         vectors, data_in, encoded_word, expected_tx, received_word,
                         syndrome, expected_syndrome, word_err, expected_word_err);
            end
            scan_result = $fscanf(fd, "%h %h %h %h %d\n",
                                  data_tmp, tx_tmp, rx_tmp, syndrome_tmp, err_tmp);
        end
        $fclose(fd);

        if (scan_result != -1) begin
            $display("FAIL: malformed MATLAB vector file near vector %0d", vectors + 1);
            failures = failures + 1;
        end
        if (vectors == 0) begin
            $fatal(1, "MATLAB vector file was empty");
        end
        if (failures != 0)
            $fatal(1, "FAIL tb_golden_vectors: %0d/%0d vectors failed", failures, vectors);
        $display("PASS tb_golden_vectors: %0d MATLAB-generated vectors", vectors);
        $finish;
    end
endmodule
