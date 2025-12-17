`timescale 1ns/1ps

module adc_interface_tb;

    // Testbench signals
    reg slow_clk;                  // Simulated system clock
    reg rdy;                       // Ready status input from ADC
    reg adc_int;                   // Interrupt signal from ADC
    reg [7:0] db;                  // 8-bit output from ADC
    wire cs;                       // Chip select (active low)
    wire rd;                       // Read (active low)
    wire [7:0] data_out;           // 8-bit data output from ADC
    wire data_ready;               // Signal to indicate data is ready

    // Instantiate the module under test
    adc_interface uut (
        .slow_clk(slow_clk),
        .rdy(rdy),
        .adc_int(adc_int),
        .db(db),
        .cs(cs),
        .rd(rd),
        .data_out(data_out),
        .data_ready(data_ready)
    );

    // Clock generation
    initial begin
        slow_clk = 0;
        forever #41.67 slow_clk = ~slow_clk;  // Generate a clock with a 12Mhz  
    end

    // Test stimulus
    initial begin
        // Initialize inputs (IDLE STATE)
        rdy = 1;          // ADC not ready
        adc_int = 1;      // No interrupt
        db = 8'h00;       // No data initially
        #41.67;
        #41.67;
        #41.67;
        #41.67;

        // Wait for initial state (WAIT_RDY State)
        rdy = 0; 
        #41.67;
        #41.67;
        #41.67;
        #41.67;

        adc_int = 0;
        rdy = 1;  
        db = 8'hAA;
        #41.67;
        #41.67;
        #41.67;
        #41.67;

        adc_int = 1;
        db = 8'hAB;
        #41.67;
        #41.67;
        #41.67;
        #41.67;
        #41.67;
        #41.67;

        $finish;
    end

  // Monitor outputs
    initial begin
        $monitor("Time: %0dns | cs: %b | rd: %b | data_out: %h | data_ready: %b", 
                 $time, cs, rd, data_out, data_ready);
    end

 // VCD waveform dump for GTKWave
    initial begin
        $dumpfile("adc_interface_tb.vcd");  // Specify the VCD file name
        $dumpvars(0, adc_interface_tb);     // Dump all variables in the testbench scope
    end



endmodule
