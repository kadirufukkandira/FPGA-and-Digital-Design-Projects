module tb_color_dominance;

    // Inputs DUT
    reg clk;
    reg [5:0] adc_input;

    // Output DUT
    wire [1:0] color_output;

    // Instantiate DUT
    color_dominance dut (
        .clk(clk),
        .adc_input(adc_input),
        .color_output(color_output)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units period (100 MHz clock)
    end

    // Testbench procedure
    initial begin
        // Initialize signals
        adc_input = 6'b000000;

        // Apply test cases with intermediate results
        // Test case 1: Red is dominant
        adc_input = 6'b110000; // Red: 11, Green: 00, Blue: 00
        #10; // Wait for 1 clock period
        $display("ADC Input = %b | Color Output = %b", adc_input, color_output);

        // Test case 2: Green is dominant
        adc_input = 6'b001100; // Red: 00, Green: 11, Blue: 00
        #10; // Wait for 1 clock period
        $display("ADC Input = %b | Color Output = %b", adc_input, color_output);

        // Test case 3: Blue is dominant
        adc_input = 6'b000011; // Red: 00, Green: 00, Blue: 11
        #10; // Wait for 1 clock period
        $display("ADC Input = %b | Color Output = %b", adc_input, color_output);

        // Test case 4: Tie between Red and Green
        adc_input = 6'b110011; // Red: 11, Green: 11, Blue: 00
        #10; // Wait for 1 clock period
        $display("ADC Input = %b | Color Output = %b", adc_input, color_output);

        // Test case 5: Tie between Red and Blue
        adc_input = 6'b110011; // Red: 11, Green: 00, Blue: 11
        #10; // Wait for 1 clock period
        $display("ADC Input = %b | Color Output = %b", adc_input, color_output);

        // Test case 6: Tie between Green and Blue
        adc_input = 6'b001111; // Red: 00, Green: 11, Blue: 11
        #10; // Wait for 1 clock period
        $display("ADC Input = %b | Color Output = %b", adc_input, color_output);

        // Test case 7: Complete tie
        adc_input = 6'b111111; // Red: 11, Green: 11, Blue: 11
        #10; // Wait for 1 clock period
        $display("ADC Input = %b | Color Output = %b", adc_input, color_output);

        // End simulation
        #10 $finish;
    end

endmodule

