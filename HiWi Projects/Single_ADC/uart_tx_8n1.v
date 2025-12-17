// 8N1 UART Module, transmit only

module uart_tx_8n1 (
    input clk,        // input clock
    input [7:0] tx_byte,     // outgoing byte
    input tx_senddata,   // trigger tx
    output reg tx_done,     // outgoing byte sent
    output tx         // tx wire
    );

    /* Parameters */
    localparam [1:0] 
        TX_IDLE   =   2'd0,
        TX_START  =   2'd1,
        TX_SEND   =   2'd2,
        TX_DONE   =   2'd3;

    /* tx_state variables */
    reg[7:0] tx_state;
    reg[7:0] buf_tx;
    reg[7:0] bits_sent;
    reg tx_out;
    
    initial begin 
        tx_state = TX_IDLE;
        tx_done = 1'b0;
        buf_tx = 1'b0;
        bits_sent = 1'b0;
        tx_out = 1'b1;
    end

    /* Wiring */
    assign tx = tx_out;

    /* always */
    always @ (posedge clk) begin
        
        case (tx_state)
            TX_IDLE: begin
                if(tx_senddata) begin
                    tx_state <= TX_START;
                    buf_tx <= tx_byte;
                    tx_done <= 1'b0;
                end
                else begin
                    tx_out <= 1'b1;
                    tx_done <= 1'b0;
                end
            end

            TX_START: begin
                //start bit of UART Transmission
                tx_out <= 1'b0;
                tx_state <= TX_SEND;
            end

            TX_SEND: begin
                //8 bit data
                if(bits_sent < 8'd8) begin
                    tx_out <= buf_tx[0];
                    buf_tx <= buf_tx>>1;
                    bits_sent = bits_sent + 1;

                end
                else begin
                    //stop bit
                    tx_out <= 1'b1;
                    bits_sent <= 8'b0;
                    tx_state <= TX_DONE;
                end
            end

            TX_DONE: begin
                tx_done <= 1'b1;
                tx_state <= TX_IDLE;
            end

        endcase
    end

endmodule
