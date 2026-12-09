`timescale 1ns/1ps
// Two-word packet transmitter.
// Handshake: tx_start is sampled only in TX_IDLE. tx_data is latched on that
// edge. Header and payload are each driven for one full clock cycle. A held
// tx_start is accepted again after the transmitter returns to TX_IDLE; a
// one-cycle tx_start pulse while busy is ignored.
module tx (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        tx_start,
    input  wire [10:0] tx_data,
    output wire        tx_busy,
    output wire [14:0] tx_link_out
);
    localparam [1:0] TX_IDLE    = 2'b00;
    localparam [1:0] TX_HDR     = 2'b01;
    localparam [1:0] TX_PAYLOAD = 2'b10;

    localparam [10:0] SOF_DATA = 11'h7EB;

    reg [1:0] state;
    reg [10:0] payload_latched;
    reg [10:0] frame_data;
    wire [3:0] frame_parity;

    always @(posedge clk) begin
        if (!rst_n) begin
            state           <= TX_IDLE;
            payload_latched <= 11'h000;
        end else begin
            case (state)
                TX_IDLE: begin
                    if (tx_start) begin
                        payload_latched <= tx_data;
                        state <= TX_HDR;
                    end
                end
                TX_HDR:     state <= TX_PAYLOAD;
                TX_PAYLOAD: state <= TX_IDLE;
                default: begin
                    state           <= TX_IDLE;
                    payload_latched <= 11'h000;
                end
            endcase
        end
    end

    always @* begin
        case (state)
            TX_HDR:     frame_data = SOF_DATA;
            TX_PAYLOAD: frame_data = payload_latched;
            default:    frame_data = 11'h000;
        endcase
    end

    parity_gen u_parity_gen (
        .data_in(frame_data),
        .parity_out(frame_parity)
    );

    assign tx_link_out = {frame_data, frame_parity};
    assign tx_busy = (state != TX_IDLE);
endmodule
