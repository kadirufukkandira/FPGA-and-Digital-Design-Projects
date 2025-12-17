`timescale 1ns/1ns


module top_tb_simu_001;



reg clk;
wire cs_n;
wire read_n;
wire convst_n;
wire [7:0] led;
wire [7:0] adc_data_in;
wire [2:0] channel;
wire uart_tx;
reg uart_rx = 0;
wire eoc_n;

reg [31:0] uart_rx_counter = 0;

// Instanciate Design under test (dut)
top dut_top (
         .clk( clk ),
         .in_adc_data( adc_data_in ),
         .in_eoc_n( eoc_n),
         .out_adc_cs_n( cs_n ),
         .out_adc_convst_n( convst_n ),
         .out_led( led ),
         .out_read_n( read_n ),         
         .out_adc_channel( channel ),
         .out_uart_tx( uart_tx ),
         .in_uart_rx (uart_rx)
         );

// Instanciate Design under test (dut)
ad7829_emu adsim (
         .cs_n( cs_n ),
         .read_n( read_n ),
         .convst_n( convst_n ),
         .adc_data( adc_data_in ),
         .channel( channel ),
         .eoc_n( eoc_n )
         );

// Test Code

initial begin
        forever #1000000 $display ("T=%f - LEDS: %b", $realtime/1000000000, led);
end

initial begin
        clk = 1'b0;
        forever #42 clk = ~clk;
end


parameter rx_trigger_period = 1200000;

always @(posedge clk ) begin
        if (uart_rx == 1) begin
                uart_rx <= 0;
        end

        if (uart_rx_counter < rx_trigger_period) begin
                uart_rx_counter <= uart_rx_counter + 1;
        end else begin
                uart_rx_counter <= 0;
                uart_rx <= 1;
        end
end

initial begin
        $dumpfile("top_tb_simu_001.vcd");
        $dumpvars(0, top_tb_simu_001);
        #(500000000) $finish;
end

endmodule