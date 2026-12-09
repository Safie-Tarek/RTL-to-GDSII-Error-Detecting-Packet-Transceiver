`timescale 1ns/1ps
// Top-level wrapper for the TX and RX datapaths.
module packet_transceiver_top (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        tx_start,
    input  wire [10:0] tx_data,
    input  wire [14:0] rx_link_in,
    output wire        tx_busy,
    output wire [14:0] tx_link_out,
    output wire [10:0] rx_data,
    output wire        rx_valid,
    output wire        rx_error
);
    tx u_tx (
        .clk(clk), .rst_n(rst_n), .tx_start(tx_start), .tx_data(tx_data),
        .tx_busy(tx_busy), .tx_link_out(tx_link_out)
    );

    rx u_rx (
        .clk(clk), .rst_n(rst_n), .rx_link_in(rx_link_in),
        .rx_data(rx_data), .rx_valid(rx_valid), .rx_error(rx_error)
    );
endmodule
