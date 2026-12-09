`timescale 1ns/1ps
// Fixed-frame receiver. Any nonzero non-header word in RX_IDLE is treated as
// a malformed header candidate. RX_DROP consumes the following word as that
// candidate frame's payload, preventing it from being mistaken for a new SOF.
module rx (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [14:0] rx_link_in,
    output reg  [10:0] rx_data,
    output reg         rx_valid,
    output reg         rx_error
);
    localparam [1:0] RX_IDLE    = 2'b00;
    localparam [1:0] RX_PAYLOAD = 2'b01;
    localparam [1:0] RX_DROP    = 2'b10;
    localparam [10:0] SOF_DATA  = 11'h7EB;

    reg [1:0] state;
    wire [10:0] checked_data;
    wire [3:0] syndrome;
    wire word_err;

    syndrome_check u_syndrome_check (
        .word_in(rx_link_in),
        .data_out(checked_data),
        .syndrome(syndrome),
        .word_err(word_err)
    );

    always @(posedge clk) begin
        if (!rst_n) begin
            state    <= RX_IDLE;
            rx_data  <= 11'h000;
            rx_valid <= 1'b0;
            rx_error <= 1'b0;
        end else begin
            // Status outputs are one-clock pulses unless set below.
            rx_valid <= 1'b0;
            rx_error <= 1'b0;

            case (state)
                RX_IDLE: begin
                    if (rx_link_in != 15'h0000) begin
                        if (checked_data == SOF_DATA) begin
                            if (!word_err) begin
                                rx_valid <= 1'b1; // Valid header indication.
                                state <= RX_PAYLOAD;
                            end else begin
                                rx_error <= 1'b1;
                                state <= RX_DROP;
                            end
                        end else begin
                            // Includes a header whose data bits were corrupted.
                            rx_error <= 1'b1;
                            state <= RX_DROP;
                        end
                    end
                end
                RX_PAYLOAD: begin
                    rx_data <= checked_data;
                    if (word_err)
                        rx_error <= 1'b1;
                    else
                        rx_valid <= 1'b1;
                    state <= RX_IDLE;
                end
                RX_DROP: begin
                    // Discard exactly one following word as the bad frame payload.
                    state <= RX_IDLE;
                end
                default: state <= RX_IDLE;
            endcase
        end
    end
endmodule
