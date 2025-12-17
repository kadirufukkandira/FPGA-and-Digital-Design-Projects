// 8N1 UART Transmitter with Baud Rate Generator (12 MHz clk to 9600 baud)

module uart_tx_8n1 (
    input clk,                  // 12 MHz system clock
    input [7:0] tx_byte,        // byte to send
    input tx_senddata,          // trigger signal
    output reg tx_done,         // transmission complete
    output wire tx              // UART TX line
);

    localparam [1:0] 
        TX_IDLE   = 2'd0,
        TX_START  = 2'd1,
        TX_SEND   = 2'd2,
        TX_STOP   = 2'd3;

    localparam BAUD_DIV = 1250; // 12 MHz / 9600 baud

    reg [1:0] tx_state = TX_IDLE;
    reg [7:0] tx_buf = 0;
    reg [3:0] bit_idx = 0;
    reg [12:0] baud_cnt = 0;
    reg tx_out = 1;

    assign tx = tx_out;

    always @(posedge clk) begin
        case (tx_state)
            TX_IDLE: begin
                tx_done <= 0;
                bit_idx <= 0;
                tx_out <= 1;
                if (tx_senddata) begin
                    tx_buf <= tx_byte;
                    tx_state <= TX_START;
                    baud_cnt <= 0;
                end
            end

            TX_START: begin
                if (baud_cnt == BAUD_DIV - 1) begin
                    baud_cnt <= 0;
                    tx_out <= 0; // start bit
                    tx_state <= TX_SEND;
                end else begin
                    baud_cnt <= baud_cnt + 1;
                end
            end

            TX_SEND: begin
                if (baud_cnt == BAUD_DIV - 1) begin
                    baud_cnt <= 0;
                    tx_out <= tx_buf[0];
                    tx_buf <= tx_buf >> 1;
                    bit_idx <= bit_idx + 1;
                    if (bit_idx == 7)
                        tx_state <= TX_STOP;
                end else begin
                    baud_cnt <= baud_cnt + 1;
                end
            end

            TX_STOP: begin
                if (baud_cnt == BAUD_DIV - 1) begin
                    baud_cnt <= 0;
                    tx_out <= 1; // stop bit
                    tx_done <= 1;
                    tx_state <= TX_IDLE;
                end else begin
                    baud_cnt <= baud_cnt + 1;
                end
            end
        endcase
    end

endmodule
