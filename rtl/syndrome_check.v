`timescale 1ns/1ps
// Combinational checker. It reports errors and never corrects the word.
module syndrome_check (
    input  wire [14:0] word_in,
    output wire [10:0] data_out,
    output wire [3:0]  syndrome,
    output wire        word_err
);
    wire [3:0] expected_parity;

    assign data_out = word_in[14:4];
    parity_gen u_parity_gen (
        .data_in(data_out),
        .parity_out(expected_parity)
    );

    assign syndrome = word_in[3:0] ^ expected_parity;
    assign word_err = |syndrome;
endmodule
