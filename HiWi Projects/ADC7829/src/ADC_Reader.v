// Module for reading out ADC AD7829

module ADC_Reader #(
	parameter NUM_CHANNELS = 3
)
(
	input wire in_clk,
	input wire in_reset,
	input wire in_enable,
	input wire in_eoc_n,
	input wire [7:0] in_adc_data,
	input wire [$clog2(NUM_CHANNELS)-1:0] select_channel,
	output reg [7:0] out_data,
	output reg adc_ready,
	output reg out_adc_convst_n,
	output reg out_cs_n,
	output reg out_read_n,
	output reg [2:0] out_adc_channel
);

// Implementation

//clk period = ca 83ns
localparam T13_DELAY_VAL = 3; // ca 200ns => 200ns / 83ns = 2,4
localparam T9_DELAY_VAL = 1; // >20ns


localparam [1:0] START_IDLE = 2'b00,  //Waiting state
START_CONV = 2'b01,  //Start ADC conversion 
READ_DATA_1 = 2'b10,  //Read ADC Data 
READ_DATA_2 = 2'b11;  //Read ADC Data 
// DONE = 3'b100,  //Finish ADC Read 
// IDLE_NEXT_SELECT_CHANNEL = 3'b110;

reg [ 1:0] state = START_IDLE;

reg [7:0] tmp_wait = 0;


always @(posedge in_clk) begin

	if (in_reset) begin
		out_adc_convst_n <= 1;
		out_cs_n <= 1;
		out_data <= 0;
		out_read_n <= 1;

		state = START_IDLE;
		out_adc_channel <= 0;
		adc_ready <= 1;
	end else begin
		

		if (tmp_wait > 0)    begin
			tmp_wait = tmp_wait - 1;
		end else begin
			
			case (state)
      			START_IDLE: begin

					if(out_adc_channel != select_channel) begin
						out_adc_channel <= select_channel;
						tmp_wait <= T13_DELAY_VAL;						
					end
					if (in_enable) begin
						adc_ready <= 0;
						state <= START_CONV;
					end
				end

				START_CONV: begin

					if (out_adc_convst_n == 1 && in_eoc_n == 1) begin
						out_adc_convst_n <= 0;
					// end else if (out_adc_convst_n == 0 && in_eoc_n == 1) begin
						// out_adc_convst_n <= 0;
					end else if (out_adc_convst_n == 0 && in_eoc_n == 0) begin
						out_adc_convst_n <= 1;
						state <= READ_DATA_1;
					end 
				end

				READ_DATA_1: begin

					if (out_cs_n == 1 && out_read_n == 1) begin
						out_cs_n <= 0;					
					end else if (out_cs_n == 0 && out_read_n == 1) begin
						out_read_n <= 0;
					end else if(out_cs_n == 0 && out_read_n == 0) begin
						tmp_wait <= T9_DELAY_VAL;
						state <= READ_DATA_2;
					end
				end

				READ_DATA_2: begin

					if (out_cs_n == 0 && out_read_n == 0) begin

						out_data <= in_adc_data;
						out_read_n <= 1;
						adc_ready <= 1;
										
					end else if (out_cs_n == 0 && out_read_n == 1) begin
						out_cs_n<= 1;
					end else if(out_cs_n == 1 && out_read_n == 1) begin
						tmp_wait <= T9_DELAY_VAL;
						state <= START_IDLE;
					end

				end

			endcase


		end
		
	end
end


endmodule