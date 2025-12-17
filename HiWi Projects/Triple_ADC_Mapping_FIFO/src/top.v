`timescale 1ns/1ps

module top (
    input  wire        hwclk,
    input  wire        adc_rdy,
    input  wire        adc_int_i,
    input  wire [7:0]  adc_db1, adc_db2, adc_db3,
    output wire        adc_rd,
    output wire        adc_cs,
    output wire        ftdi_tx
);
    // FIFO interface from adc_pipe
    wire [7:0] fifo_data_out; // ASCII '0'..'7'
    wire       fifo_empty;
    reg        fifo_read;     // 1-cycle pulse

    // UART
    reg  [7:0] uart_txbyte;
    reg        uart_send;     // 1-cycle pulse
    wire       uart_txed;

    // ADC → system → FIFO pipeline
    adc_pipe pipe_inst (
        .hwclk        (hwclk),
        .adc_rdy      (adc_rdy),
        .adc_int_i    (adc_int_i),
        .adc_db1      (adc_db1),
        .adc_db2      (adc_db2),
        .adc_db3      (adc_db3),
        .adc_cs       (adc_cs),
        .adc_rd       (adc_rd),
        .fifo_data_out(fifo_data_out),
        .fifo_empty   (fifo_empty),
        .fifo_read    (fifo_read)
    );

    // UART transmitter (12 MHz → 9600 baud inside module)
    uart_tx_8n1 transmitter (
        .clk         (hwclk),
        .tx_byte     (uart_txbyte),
        .tx_senddata (uart_send),
        .tx_done     (uart_txed),
        .tx          (ftdi_tx)
    );

    // FSM: IDLE → POP → LOAD → SEND → WAIT (FIFO is registered)
    reg [2:0] state;
    localparam IDLE = 3'd0,
               POP  = 3'd1,
               LOAD = 3'd2,
               SEND = 3'd3,
               WAIT = 3'd4;

    initial begin
        state       = IDLE;
        uart_txbyte = 8'h00;
        uart_send   = 1'b0;
        fifo_read   = 1'b0;
    end

    always @(posedge hwclk) begin
        // default pulses low
        uart_send <= 1'b0;
        fifo_read <= 1'b0;

        case (state)
            IDLE: if (!fifo_empty) begin
                      fifo_read <= 1'b1;     // pop one byte
                      state     <= POP;
                  end
            POP:  state <= LOAD;             // data valid this cycle
            LOAD: begin
                      uart_txbyte <= fifo_data_out;
                      state       <= SEND;
                  end
            SEND: begin
                      uart_send <= 1'b1;     // 1-cycle send pulse
                      state     <= WAIT;
                  end
            WAIT: if (uart_txed) state <= IDLE;
            default: state <= IDLE;
        endcase
    end

endmodule
