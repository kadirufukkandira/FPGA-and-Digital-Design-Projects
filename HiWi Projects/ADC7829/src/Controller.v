module Controller
(
	input wire in_fifo_full,
	input wire in_clk,
	output reg out_reset,
	output reg out_enable
);



(*noglobal*) reg [32:0] delay_counter_a = 0;

// Implementation
initial begin
	out_reset <= 1;
	out_enable <= 1;
	delay_counter_a <= 0;
end

always @(posedge in_clk) begin
	if(out_reset == 1) begin
		delay_counter_a = delay_counter_a + 1;

		if ( delay_counter_a > 30000) begin
			delay_counter_a = 0;
			out_reset = 0;
		end
	end

end


endmodule