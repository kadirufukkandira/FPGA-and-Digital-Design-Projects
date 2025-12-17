module top (

input hwclk,
input adc_rdy,
input adc_int_i,
input [7:0] adc_db,

output adc_rd,
output adc_cs,
output ftdi_tx

);

    /* 9600 Hz clock generation (from 12 MHz) */
    reg clk_9600 = 0;
    reg [31:0] cntr_9600 = 32'b0;
    parameter period_9600 = 625;

    // UART Internal Signals
    reg [7:0] uart_txbyte;
    reg uart_send;
    wire uart_txed;

    // ADC Internal Signals
    wire [7:0] adc_data_out;
    wire adc_data_ready; 

     // STATE Internal Signals
    reg [1:0] state;


    // State encoding
    localparam IDLE  = 1'b0,
               SEND  = 1'b1;

    /* UART transmitter module designed for
       8 bits, no parity, 1 stop bit. 
    */
    uart_tx_8n1 transmitter (
        .clk (clk_9600),            // 9600 baud rate clock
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
        .db(adc_db),                     // 8-bit data from ADC
        .data_out(adc_data_out),         // Data output from ADC
        .data_ready(adc_data_ready)      // Data ready signal
    );

    

     /* generate 9600 Hz clock */
    always @ (posedge hwclk) begin
        cntr_9600 <= cntr_9600 + 1;
        if (cntr_9600 == period_9600) begin
            clk_9600 <= ~clk_9600;
            cntr_9600 <= 32'b0;
        end
    end

    initial begin
            state = IDLE;
            uart_txbyte <= 8'b0;                    // Clear data
            uart_send <= 0;                 // Clear transmission start signal
     end

     // Next state logic and UART control
    always @(posedge hwclk) begin
        // Default assignments
  
          case (state)
            IDLE: begin
    
                if (adc_data_ready) begin
                    uart_txbyte <= adc_data_out; 
                    uart_send <= 1;           
                    state <= SEND;  
                end
                else begin
                    state <= IDLE; 
                end   
                
            end

            SEND: begin
                if (uart_txed) begin
                    uart_send <= 0; 
                    state <= IDLE;      // After transmission, return to IDLE
                end 
                else begin
                    state <= SEND;      // Stay in SEND state until tx_done
                end
            end

            default: begin
                state <= IDLE;          // Default state
            end
        endcase
    end

endmodule