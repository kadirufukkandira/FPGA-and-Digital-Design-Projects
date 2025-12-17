module adc_interface (
    input wire slow_clk,              // System clock
    input wire rdy,                   // Ready status input from ADC (active low)
    input wire adc_int,               // Interrupt signal from ADC (active low)
    input wire [7:0] db,              // 8-bit output from ADC (DB0 to DB7)
    
    output reg cs,                    // Chip select (active low)
    output reg rd,                    // Read (active low)
    output reg [7:0] data_out,        // 8-bit data output from ADC
    output reg data_ready             // Signal to indicate data is ready for UART
);

    // State encoding
    localparam IDLE     = 2'b00,
               WAIT_RDY = 2'b01,
               READ     = 2'b10,
               DELAY    = 2'b11;

    // Internal registers
    reg [2:0] state;                 // Current state
    reg [3:0] delay_counter;         // Delay counter for timing
    reg delay_done;                  // Flag for delay completion

    // Initialize registers
    initial begin
        state = IDLE;                // Set initial state to IDLE
        cs = 1;                       // Set CS high initially (inactive)
        rd = 1;                       // Set RD high initially (inactive)
        data_out = 8'b0;              // Initialize data_out to 0
        data_ready = 0;               // Initialize data_ready to 0
        delay_counter = 0;            // Initialize delay counter
    end

    // State machine and delay counter in a single always block
    always @(posedge slow_clk) begin
        case (state)
            IDLE: begin
                cs <= 0;                     // CS low to select ADC
                delay_counter <= 0;          // Reset delay counter for SET_CS state
                state = WAIT_RDY;           // Transition to WAIT_INT
            end

            WAIT_RDY: begin
                if (!rdy) begin             
                rd <= 0;
                state = READ;
                end
                else begin
                state = WAIT_RDY;
                end          
            end
            

            READ: begin
                if (!adc_int) begin 
                data_out <= db;
                data_ready <= 1;
                state = DELAY;
                end
                else begin
                state <= READ;
                end                              
            end

            DELAY: begin
                cs <= 1;                     
                rd <= 1;
                data_ready <= 0;  
                // Delay counter to wait for 8 cycles
                if (delay_counter < 4'd7) begin
                    delay_counter <= delay_counter + 1;
                end else begin
                    state <= IDLE;           // Return to IDLE after delay
                    delay_counter <= 0;      // Reset delay counter after DELAY state
                end
            end

            default: begin
                state <= IDLE;              
                delay_counter <= 0;
                data_ready <= 0;        
            end
        endcase
    end


endmodule