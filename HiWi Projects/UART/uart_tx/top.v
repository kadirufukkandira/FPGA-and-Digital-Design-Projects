module top (
    input hwclk, 
    output ftdi_tx 
    );

    /* 9600 Hz clock generation (from 12 MHz) */
    reg clk_9600 = 0;
    reg [31:0] cntr_9600 = 32'b0;
    parameter period_9600 = 625;

    /* 1 Hz clock generation (from 12 MHz) */
    reg clk_1 = 0;
    reg [31:0] cntr_1 = 32'b0;
    parameter period_1 = 6000000;

    parameter ASCII_0 = 8'd48;
    parameter ASCII_9 = 8'd57;

    reg uart_send;
    wire uart_txed;
    reg [7:0] uart_buf;

    reg[7:0] str [6:0];
    reg [7:0] char_index;
    
    initial begin
        uart_send = 1'b0;
    end

    reg [7:0] uart_txbyte = "a";

    /* UART transmitter module designed for
       8 bits, no parity, 1 stop bit. 
    */
    uart_tx_8n1 transmitter (
        // 9600 baud rate clock
        .clk (clk_9600),
        // byte to be transmitted
        .tx_byte (uart_txbyte),
        // trigger a UART transmit on baud clock
        .tx_senddata (uart_send),
        // input: tx is finished
        .tx_done (uart_txed),
        // output UART tx pin
        .tx (ftdi_tx)
    );

    
    /* Low speed clock generation */
    always @ (posedge hwclk) begin
        /* generate 9600 Hz clock */
        cntr_9600 <= cntr_9600 + 1;
        if (cntr_9600 == period_9600) begin
            clk_9600 <= ~clk_9600;
            cntr_9600 <= 32'b0;
        end

        /* generate 1 Hz clock */
        cntr_1 <= cntr_1 + 1;
        if (cntr_1 == period_1) begin
            clk_1 <= ~clk_1;
            cntr_1 <= 32'b0;
        end
    end

    /* Increment ASCII digit and blink LED */
    always @ (posedge clk_1 ) begin
      /*  
        if (uart_txbyte == ASCII_9) begin
            uart_txbyte <= ASCII_0;
        end else begin
            uart_txbyte <= uart_txbyte + 1;
        end
      */
        uart_send <= ~uart_send;

end

endmodule
