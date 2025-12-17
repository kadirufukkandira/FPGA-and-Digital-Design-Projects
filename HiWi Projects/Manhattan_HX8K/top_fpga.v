module top_fpga (
    input clk,               // 12MHz system clock
    output reg rgb_r,        // LED (fail)
    output reg rgb_g         // LED (pass)
);

    reg [7:0] x, y, z;          // Test input coordinates
    reg [2:0] expected_result;  // Expected output
    wire [2:0] result_wire;     // Output from system module

    
    reg [2:0] test_case = 0;    // Test case selector (0 to 7)
    reg test_passed = 0;        // Pass/fail flag


    reg [23:0] blink_counter = 0; // Counter for LED blinking
    reg blink_state = 0;        // Toggle state for blinking
    reg [2:0] wait_counter = 3'd4; // Wait time for system response

    // Instantiate the system module
    system #(.INDEX_WIDTH(3)) uut (
        .clk(clk),
        .x(x),
        .y(y),
        .z(z),
        .result(result_wire)
    );

    // Blink mechanism
    always @(posedge clk) begin
        blink_counter <= blink_counter + 1;
        if (blink_counter[22]) begin  // Adjust blinking rate
            blink_state <= ~blink_state;
            blink_counter <= 0;
        end
    end

    always @(posedge clk) begin
        if (wait_counter == 0) begin // Wait counter mechanisim ensures test_passed register changes in correct time
            // Check result after delay
            test_passed <= (result_wire === expected_result);
            
            // Move to next test case
            test_case <= test_case + 1;
            wait_counter <= 3'd4; // Reset wait time
        end else begin
            wait_counter <= wait_counter - 1;
        end

        // Predefined test cases
        case (test_case)
            3'd0:  begin x = 8'h00; y = 8'h00; z = 8'h00; expected_result = 3'b000; end
            3'd1:  begin x = 8'h02; y = 8'h02; z = 8'h02; expected_result = 3'b001; end
            3'd2:  begin x = 8'h04; y = 8'h04; z = 8'h04; expected_result = 3'b010; end
            3'd3:  begin x = 8'h08; y = 8'h08; z = 8'h08; expected_result = 3'b011; end
            3'd4:  begin x = 8'h0C; y = 8'h0C; z = 8'h0C; expected_result = 3'b100; end
            3'd5:  begin x = 8'h0F; y = 8'h0F; z = 8'h0F; expected_result = 3'b101; end
            3'd6:  begin x = 8'h10; y = 8'h10; z = 8'h10; expected_result = 3'b110; end
            3'd7:  begin x = 8'h20; y = 8'h20; z = 8'h20; expected_result = 3'b111; end
        endcase
    end

    // Adapted blinking led system rgb_r >fail rgb_g > passed
    always @(posedge clk) begin
        if (test_passed) begin
            rgb_g <= blink_state;  // Green LED blinks if test passes
            rgb_r <= 1'b1;         // Red LED stays ON
        end else begin
            rgb_r <= 1'b1;          // Red LED stays ON
            rgb_g <= 1'b1;         // Green LED stays ON
        end
    end

endmodule
