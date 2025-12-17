module top (
    input hwclk,
    input adc_rdy,
    input adc_int_i,
    input [7:0] adc_db1, adc_db2, adc_db3,

    output adc_rd,
    output adc_cs,
    output ftdi_tx
);

    // UART Internal Signals
    reg [7:0] uart_txbyte;
    reg uart_send;
    wire uart_txed;

    // ADC Internal Signals
    wire [7:0] adc_data_out;
    wire [7:0] adc_data_out2;
    wire [7:0] adc_data_out3;
    wire adc_data_ready; 

    // Distance Match Index
    wire [2:0] match_index;

    // System matcher instantiation
    system #(.INDEX_WIDTH(3)) matcher (
        .clk(hwclk),
        .x(adc_data_out),
        .y(adc_data_out2),
        .z(adc_data_out3),
        .result(match_index)
    );

    uart_tx_8n1 transmitter (
        .clk (hwclk),
        .tx_byte (uart_txbyte),
        .tx_senddata (uart_send),
        .tx_done (uart_txed),
        .tx (ftdi_tx)
    );

    adc_interface adc_inst (
        .slow_clk(hwclk),
        .cs(adc_cs),
        .rd(adc_rd),
        .rdy(adc_rdy),
        .adc_int(adc_int_i),
        .db(adc_db1),
        .data_out(adc_data_out),
        .data_ready(adc_data_ready)
    );

    adc_interface adc_inst2 (
        .slow_clk(hwclk),
        .rdy(adc_rdy),
        .adc_int(adc_int_i),
        .db(adc_db2),
        .data_out(adc_data_out2)
    );

    adc_interface adc_inst3 (
        .slow_clk(hwclk),
        .rdy(adc_rdy),
        .adc_int(adc_int_i),
        .db(adc_db3),
        .data_out(adc_data_out3)
    );

    // STATE Internal Signals
    reg [1:0] state;

    // State encoding
    localparam IDLE  = 2'b00,
               SEND  = 2'b01,
               WAIT  = 2'b10;

    initial begin
        state = IDLE;
        uart_txbyte <= 8'b0;
        uart_send <= 0;
    end

    always @(posedge hwclk) begin
        case (state)
            IDLE: begin
                if (adc_data_ready) begin
                    uart_txbyte <= "0" + match_index;  // Send ASCII digit
                    uart_send <= 1;
                    state <= SEND;
                end
            end

            SEND: begin
                uart_send <= 0;  // One-cycle pulse
                state <= WAIT;
            end

            WAIT: begin
                if (uart_txed) begin
                    state <= IDLE;
                end
            end

            default: state <= IDLE;
        endcase
    end

endmodule
