module color_dominance (
    input wire clk,          // Clock signal
    input wire [5:0] adc_input,  // 6-bit ADC input
    output reg [1:0] color_output // 2-bit output for color
);

    // Internal signals to hold strength values
    reg [1:0] red_strength;
    reg [1:0] green_strength;
    reg [1:0] blue_strength;

    always @(clk or adc_input) begin
        // Level-sensitive logic

        if (clk) begin
            // Extract color strengths from ADC input
            red_strength = adc_input[5:4];
            green_strength = adc_input[3:2];
            blue_strength = adc_input[1:0];

            // Determine the color dominance
            if ((red_strength > green_strength) && (red_strength > blue_strength)) begin
                color_output = 2'b01; // Red is dominant
            end
            else if ((green_strength > red_strength) && (green_strength > blue_strength)) begin
                color_output = 2'b10; // Green is dominant
            end
            else if ((blue_strength > red_strength) && (blue_strength > green_strength)) begin
                color_output = 2'b11; // Blue is dominant
            end
            else begin
                color_output = 2'b00; // Tie case
            end
        end
    end
endmodule

