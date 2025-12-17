module ClockDivider#(
	parameter [31:0] PERIOD_DIV_CLK = 3
)
(
	input wire in_reset,
	input wire in_clk,
	output reg out_div_clk
);

// Implementation
(* noglobal *) reg [31:0] cntr_a = 32'b0;


initial begin
    out_div_clk <= 0;
	cntr_a <= 0;
end



//Low speed clock generation 
always @(posedge in_clk) begin
    if(in_reset) begin
        cntr_a <= 0;
        out_div_clk <= 0;
    end else begin

        //generate clock 
        cntr_a <= cntr_a + 1;
        if (cntr_a == PERIOD_DIV_CLK) begin
            out_div_clk <= ~out_div_clk;
            cntr_a   <= 32'b0;
        end
    end
end

endmodule