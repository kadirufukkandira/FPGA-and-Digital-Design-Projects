/* Top level module for counter + UART demo */
module top (
    input hwclk,           // input hardware clock (12 MHz)
    output led1,           // LED output
    output ftdi_tx         // UART TX output
);

    /* 9600 Hz clock generation (from 12 MHz) */
    reg clk_9600 = 0;
    reg [31:0] cntr_9600 = 32'b0;
    parameter period_9600 = 625;

    /* 1 Hz clock generation (from 12 MHz) */
    reg clk_1 = 0;
    reg [31:0] cntr_1 = 32'b0;
    parameter period_1 = 6000000;

    /* UART registers */
    reg [7:0] counter_value = 8'd0; // Counter value to be transmitted
    reg uart_send = 1'b1;
    wire uart_txed;

    /* LED register */
    reg ledval = 0;

    /* UART transmitter module */
    uart_tx_8n1 transmitter (
        .clk (clk_9600),
        .txbyte (counter_value),
        .senddata (uart_send),
        .txdone (uart_txed),
        .tx (ftdi_tx)
    );

    /* LED output assignment */
    assign led1 = ledval;

    /* Clock generation */
    always @ (posedge hwclk) begin
        // Generate 9600 Hz clock
        cntr_9600 <= cntr_9600 + 1;
        if (cntr_9600 == period_9600) begin
            clk_9600 <= ~clk_9600;
            cntr_9600 <= 32'b0;
        end

        // Generate 1 Hz clock
        cntr_1 <= cntr_1 + 1;
        if (cntr_1 == period_1) begin
            clk_1 <= ~clk_1;
            cntr_1 <= 32'b0;
        end
    end

    /* Counter update and LED blink */
    always @ (posedge clk_1) begin
        ledval <= ~ledval;
        counter_value <= counter_value + 1; // Increment counter value
        uart_send <= 1'b1; // Trigger UART send
    end

endmodule
