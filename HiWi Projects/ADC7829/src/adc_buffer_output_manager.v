module AdcBufferOutputManager (
    input wire clk,
    input wire reset,
    input wire adc_result_ready,
    input wire [7:0] result_r,
    input wire [7:0] result_g,
    input wire [7:0] result_b,

    input wire rx_trigger_start,

    input wire serial_available,
    output reg add_data,
    output reg [7:0] tx_data,
    input wire serial_fifo_full,

    output reg enable_sampling


);

parameter BUFFER_SIZE = 1;  //needs to be a 2^x value

wire buff_wren;
assign buff_wren = adc_result_ready;

wire [23:0] adc_result_packed;
// assign adc_result_packed = {result_r, result_g, result_b};
assign adc_result_packed[23:16] = result_r;
assign adc_result_packed[15:8] = result_g;
assign adc_result_packed[7:0] = result_b;


reg read_buffer;
wire [23:0] buffout_data;
wire [7:0] buff_out_r;
wire [7:0] buff_out_g;
wire [7:0] buff_out_b;

assign buff_out_r = buffout_data[23:16];
assign buff_out_g = buffout_data[15:8];
assign buff_out_b = buffout_data[7:0];



wire buff_reset;
reg reset_buffer;
assign buff_reset = reset || reset_buffer;

wire buff_full;
wire buff_empty;
wire buff_new_data_added;

Fifo #(.WIDTH(3*8), .DEPTH(BUFFER_SIZE)) adc_buffer
(
    .i_clk(clk),
    .i_rst (buff_reset),
    .i_wren (buff_wren),
    .i_datain (adc_result_packed),
    .full(buff_full),
    .empty(buff_empty),
    .new_data_was_added(buff_new_data_added),
    .o_dataout(buffout_data),
    .i_rden (read_buffer)
);


parameter AFAP_BUFF_FULL_EMPTY = 1; // afap fill buffer, then first serial out all to empty buffer, repeat
parameter AFAP_SERIAL = 2; // as before, afap as serial output (FG should be <= ADC data Serial Freq /6))
parameter AFAP_BUFF_FULL_ONCE = 3; //only one time buffer full (use with start trigger)

parameter MODE = AFAP_SERIAL;


reg [31:0] counter_samples = 0;



reg [7:0] serout_r;
reg [7:0] serout_g;
reg [7:0] serout_b;

//Append synchronization bytes 0,255,42
wire [7:0] serial_data [5:0]; // = {0, 255, 42, serout_r, serout_g, serout_b};
assign serial_data[0] = 0;
assign serial_data[1] = 255;
assign serial_data[2] = 42;
assign serial_data[3] = serout_r;
assign serial_data[4] = serout_g;
assign serial_data[5] = serout_b;

reg [7:0] idx;

reg send_serial_data;


reg past_buff_wren;

// always @(posedge buff_wren ) begin
//     if(!reset) begin        
//         counter_samples <= counter_samples + 1;

        
//     end
// end



initial begin
        past_buff_wren <= 0;
        read_buffer <= 0;
        send_serial_data <= 0;
        reset_buffer <= 0;
        enable_sampling <= 0;
        counter_samples <= 0;
        idx <= 0;
        add_data <= 0;
        tx_data <= 0;

end

always @(posedge clk ) begin
    if (reset) begin
        read_buffer <= 0;
        send_serial_data <= 0;
        reset_buffer <= 0;
        enable_sampling <= 0;
        counter_samples <= 0;
        idx <= 0;
        add_data <= 0;
        tx_data <= 0;
        
    end else begin

        past_buff_wren <= buff_wren;

        

        if(enable_sampling == 1 && counter_samples < BUFFER_SIZE && !past_buff_wren && buff_wren) begin
            counter_samples <= counter_samples + 1;
        end else       
        if(enable_sampling == 1 && counter_samples == BUFFER_SIZE) begin
            if(MODE == AFAP_BUFF_FULL_EMPTY || MODE==AFAP_BUFF_FULL_ONCE) begin
                enable_sampling <= 0;
            end
        end else       // start sampling
        if(enable_sampling == 0 && (MODE==AFAP_SERIAL || (MODE==AFAP_BUFF_FULL_ONCE && !rx_trigger_start) || (MODE==AFAP_BUFF_FULL_EMPTY && buff_empty)) ) begin
            enable_sampling <= 1;
            counter_samples <= 0;

        end




        // ----- Serial output -------

        //load adc data from buffer and tell serial output that data is available to send

        if (!send_serial_data) begin
            if(!buff_empty && read_buffer == 0) begin
                read_buffer <= 1;
            end else if (read_buffer == 1) begin
                read_buffer <= 0;
                serout_r <= buff_out_r;
                serout_g <= buff_out_g;
                serout_b <= buff_out_b;
                send_serial_data <= 1;
            end
        end else
        // output serial data    
        if(send_serial_data) begin


            if ( !serial_fifo_full && serial_available && !add_data) begin
                        
                tx_data <= serial_data[idx]; // data
                idx <= idx + 1;
                add_data <= 1;
            end else if (!serial_available && add_data) begin
                add_data <= 0;

                if (idx >= 6) begin
                    idx <= 0;
                    send_serial_data <= 0;
                end
            end

        end

        // ---------------------------

    end


end

endmodule