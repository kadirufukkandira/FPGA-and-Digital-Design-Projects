module spi_interface (
    input clk,              // 12 MHz FPGA clock
    input clr,              // Clear signal (externally driven)
    input [9:0] data,       // 10-bit valid data
    input [3:0] address,    // Address bits

    output reg MOSI,
    output reg CS,
    output reg SCK,
    output reg send         // Optional
);

    reg [2:0] state;
    reg [5:0] count;
    reg [15:0] dac_out;

    always @(posedge clk) begin
        
            case (state)
                0: begin
                    CS <= 1;
                    count <= 16; 
                    SCK <= 0;
                    MOSI <= 0;
                    send <= 0;
                    state <= state + 1;
                end

                1: begin
                    dac_out <= {address, data, 2'b00};
                    state <= state + 1;
                end

                2: begin
                CS <= 0;
                SCK <= 1;
                MOSI <= dac_out[count - 1]; // Access the correct bit
                
                // Only decrement if greater than 0
                if (count > 0) begin
                    count <= count - 1;
                end
                
                state <= state + 1;
                end

                3: begin
                SCK <= 0;
                
                // If we still have bits to send (including the current one)
                if (count > 0) begin
                    state <= 2;
                end else begin
                    state <= state + 1; // Move to next state when done
                end
                end

                4: begin
                    SCK <= 0;
                    state <= state + 1;
                end

                5: begin
                    CS <= 1;
                    state <= state + 1;
                end

                6: begin
                    send <= 1;
                    state <= state + 1;
                end

                7: begin
                    send <= 0;
                    state <= 1;
                    count <= 16; 
                end

                default: begin
                    CS <= 1;   
                    MOSI <= 0;
                    SCK <= 0;
                    send <= 0;
                    state <= 0;
                    count <= 16;          
                end
            endcase
        end
    

endmodule