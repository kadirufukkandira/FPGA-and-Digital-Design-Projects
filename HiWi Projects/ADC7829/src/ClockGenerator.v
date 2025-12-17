module ClockGenerator
(
	input wire in_reset,
	input wire in_enable,
	input wire in_clk,
	output reg out_uart_baudrate_clock
);

// Implementation


  //9600 Hz clock generation (from 12 MHz) 
  (* noglobal *) reg [31:0] cntr_a = 32'b0;
  parameter PERIOD_9600 = 625;
  //12000000 / 9600 = 1250 Hz, but for a half time period we need to divide
  //it further by 2, so 625
  //1/9600 = 104 uS

  parameter PERIOD_115200 = 52;

  parameter PERIOD_230400 = 26;

  parameter PERIOD_460800 = 13;

  parameter PERIOD_921600 = 6;


initial begin
    out_uart_baudrate_clock <= 1'b0;
	cntr_a <= 0;
end



//Low speed clock generation 
always @(posedge in_clk) begin

	//generate 9600 Hz clock 
	cntr_a <= cntr_a + 1;
	if (cntr_a == PERIOD_230400) begin
		out_uart_baudrate_clock <= ~out_uart_baudrate_clock;
		cntr_a   <= 32'b0;
	end
end

endmodule