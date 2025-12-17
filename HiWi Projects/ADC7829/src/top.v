`include "util/array_pack_unpack.v"

module top
(
	input wire clk,
    input wire [7:0] in_adc_data,
	input wire in_eoc_n,
	output wire out_adc_cs_n,
	output wire out_adc_convst_n,
	output reg [7:0] out_led,
	output wire out_read_n,
	output wire [2:0] out_adc_channel,
	output wire out_uart_tx,
    input wire in_uart_rx,
    output wire debug_signal1,
    output wire debug_signal_tx
    //output wire out_uart_tx_dbg
);

// Implementation


wire [7:0] tx_data;
wire add_data;
wire serial_available;

wire reset;
wire baudrate_clk;
wire enable;
wire serial_fifo_full;



assign debug_signal_tx = out_uart_tx;
assign debug_signal1 = serial_available;


wire adc_enable;
wire adc_ready;
wire [7:0] adc_data_sampled;
wire [$clog2(3)-1:0] select_channel;

SerialOut SerialOut_impl (

    // Input Ports
    .clk (clk),
    .input_data(tx_data),
    .reset(reset),
    .in_add_data(add_data),
    .in_baudrate_clk(baudrate_clk),
    .in_enable(enable),
    // Output Ports
    .out_uart_tx(out_uart_tx),
    .fifo_full(serial_fifo_full),
    .available(serial_available)
);
ADC_Reader ADC_Reader_impl (

    // Input Ports
    .in_clk(clk),
    .in_adc_data(in_adc_data),
    .in_reset(reset),
    .in_enable(adc_enable),
    .in_eoc_n(in_eoc_n),
    .select_channel(select_channel),
    // Output Ports
    .out_read_n(out_read_n),
    .out_cs_n(out_adc_cs_n),
    .adc_ready(adc_ready),
    .out_adc_channel(out_adc_channel),
    .out_adc_convst_n(out_adc_convst_n),
    .out_data(adc_data_sampled)
);

Controller Controller_impl (

    // Input Ports
    .in_clk(clk),
    .in_fifo_full(serial_fifo_full),
    // Output Ports
    .out_reset(reset),
    .out_enable(enable));

ClockGenerator ClockGenerator_impl (

    // Input Ports
    .in_reset(reset),
    .in_clk(clk),
    .in_enable(enable),
    // Output Ports
    .out_uart_baudrate_clock(baudrate_clk)
    );


// (*noglobal*) reg [7:0] counter;

// reg[2:0] adc_state; // 0 idle, 1 started/sampling
// reg[2:0] serial_state; // 0 idle, 1 send sync, 2 wait adc data available, 3 send adc data
// reg[2:0] seq_state; // sync sequence state/index 0: 0 , 1: 255, 2: 42
// reg [7:0] SYNC_SEQUENCE [0:2];
// reg [7:0] channel_values[0:2];

wire [23:0] pack_8_3_channelvalues;


wire [7:0] adc_out_values [0:2];
`UNPACK_ARRAY(8,3,adc_out_values, pack_8_3_channelvalues)


wire adc_ctrl_done;
wire adc_ctrl_start;

wire adc_avg_result_ready;

ADC_MultiChannel_Reader adc_multi_channel_reader (
    .clk(clk),
    .pack_8_3_out_channelvalues(pack_8_3_channelvalues),
    .done(adc_ctrl_done),
    .start(adc_ctrl_start),
    .reset(reset),
    .adc_ready(adc_ready),
    .select_channel(select_channel),
    .adc_data(adc_data_sampled),
    .adc_enable(adc_enable)
);

wire [7:0] result_r;
wire [7:0] result_g;
wire [7:0] result_b;

wire enable_sampling;

wire fg_timing_error;
wire adc_timing_error;

ADCSamplingController adc_sampling_ctrl (
    .clk (clk),
    .reset(!enable_sampling),
    .result_r(result_r),
    .result_g(result_g),
    .result_b(result_b),
    .adc_ctrl_start(adc_ctrl_start),
    .result_ready(adc_avg_result_ready),
    .in_pack_8_3_channelvalues(pack_8_3_channelvalues),
    .adc_ctrl_done (adc_ctrl_done),
    .dbg_fg_timing_error (fg_timing_error),
    .dbg_adc_timing_error (adc_timing_error)
);

AdcBufferOutputManager adcManager (
    .clk(clk),
    .reset(reset),
    .adc_result_ready(adc_avg_result_ready),
    .result_r(result_r),
    .result_g(result_g),
    .result_b(result_b),
    .serial_available(serial_available),
    .add_data(add_data),
    .tx_data(tx_data),
    .serial_fifo_full(serial_fifo_full),
    .enable_sampling(enable_sampling),
    .rx_trigger_start (in_uart_rx)
);

// assign out_led = 8'b0;
initial begin
        // counter <= 0;
        // tx_data <= 0;
        // add_data <= 0;
        out_led <= 0;
        // adc_state <= 0;

        // seq_state <= 0;

        // SYNC_SEQUENCE[0] <= 0;
        // SYNC_SEQUENCE[1] <= 255;
        // SYNC_SEQUENCE[2] <= 42;


end


always @(posedge clk) begin

    if(reset) begin
        
        out_led <= 0;

    end else begin
        out_led[7] <= fg_timing_error;
        out_led[6] <= adc_timing_error;
    end
end



endmodule