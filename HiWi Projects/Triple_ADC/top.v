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

   
    uart_tx_8n1 transmitter (
        .clk (hwclk),            // 9600 baud rate clock
        .tx_byte (uart_txbyte),     // byte to be transmitted
        .tx_senddata (uart_send),   // trigger a UART transmit on baud clock
        .tx_done (uart_txed),       // input: tx is finished
        .tx (ftdi_tx)               // output UART tx pin
    );

    adc_interface adc_inst (
        .slow_clk(hwclk),
        .cs(adc_cs),                     // Chip select output
        .rd(adc_rd),                     // Read output
        .rdy(adc_rdy),                   // Ready signal from ADC
        .adc_int(adc_int_i),           // Interrupt signal from ADC
        .db(adc_db1),                     // 8-bit data from ADC
        .data_out(adc_data_out),         // Data output from ADC
        .data_ready(adc_data_ready)      // Data ready signal
    );

    adc_interface adc_inst2 (
        .slow_clk(hwclk),
        .rdy(adc_rdy),                   // Ready signal from ADC
        .adc_int(adc_int_i),           // Interrupt signal from ADC
        .db(adc_db2),                     // 8-bit data from ADC
        .data_out(adc_data_out2)         // Data output from ADC

    );

    adc_interface adc_inst3 (
        .slow_clk(hwclk),
        .rdy(adc_rdy),                   // Ready signal from ADC
        .adc_int(adc_int_i),           // Interrupt signal from ADC
        .db(adc_db3),                     // 8-bit data from ADC
        .data_out(adc_data_out3)         // Data output from ADC

    );

    // STATE Internal Signals
    reg [1:0] state;


    // State encoding
    localparam IDLE  = 2'b00,
               SEND1  = 2'b01,
               SEND2  = 2'b10,
               SEND3  = 2'b11;
    

    initial begin
        state = IDLE;
        uart_txbyte <= 8'b0;                    // Clear data
        uart_send <= 0;                 // Clear transmission start signal
    end

    // **FSM: SEND 3 ADC BYTES DIRECTLY TO UART**
    always @(posedge hwclk) begin
        case (state)
            IDLE: begin
                if (adc_data_ready) begin
                    uart_txbyte <= adc_data_out; // 
                    uart_send <= 1;
                    state <= SEND1;
                end
            end

            SEND1: begin
                if (uart_txed) begin
                    uart_txbyte <= adc_data_out2; // 
                    uart_send <= 1;
                    state <= SEND2;
                end
            end

            SEND2: begin
                if (uart_txed) begin
                    uart_txbyte <= adc_data_out3; //
                    uart_send <= 1;
                    state <= SEND3;
                end
            end

            SEND3: begin
                if (uart_txed) begin
                    uart_send <= 0; // 
                    state <= IDLE;  // 
                end
            end

            default: state <= IDLE;
        endcase
    end

    
endmodule