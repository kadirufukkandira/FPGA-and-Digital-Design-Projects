`timescale 1ns/1ps

module top_tb;

    // Testbench signals
    reg hwclk;                    // Hardware clock input
    reg adc_rdy;                  // ADC ready signal
    reg adc_int_i;                // ADC interrupt input
    reg [7:0] adc_db;             // 8-bit data from ADC
    wire adc_rd;                  // ADC read signal output
    wire adc_cs;                  // ADC chip select output
    wire ftdi_tx;                 // UART TX output

    // Instantiate the top module
    top uut (
        .hwclk(hwclk),
        .adc_rdy(adc_rdy),
        .adc_int_i(adc_int_i),
        .adc_db(adc_db),
        .adc_rd(adc_rd),
        .adc_cs(adc_cs),
        .ftdi_tx(ftdi_tx)
    );

    // Clock generation (12 MHz)
    initial begin
        hwclk = 0;
        forever #41.67 hwclk = ~hwclk;  // 12 MHz clock, period = 83.33 ns
    end

    // Test stimulus for ADC input
    initial begin
        // Initialize signals
        adc_rdy = 0;
        adc_int_i = 1;
        adc_db = 8'h00;

        // Start simulation
        #100;  // Wait for initial setup

        // Simulate ADC ready and data interrupt
        adc_rdy = 1;               // ADC is ready
        adc_int_i = 0;             // ADC interrupt active
        adc_db = 8'h55;            // ADC data to send
        #100;  // Wait for one clock cycle

        // Simulate ADC interrupt complete and data ready
        adc_int_i = 1;             // ADC interrupt cleared
        adc_rdy = 0;               // ADC not ready (simulate wait for next data)
        #100;  // Wait for one clock cycle

        // Continue to test further stimulus
        adc_rdy = 1;               // ADC is ready
        adc_int_i = 0;             // ADC interrupt active
        adc_db = 8'hAA;            // ADC data to send
        #100;  // Wait for one clock cycle

        adc_int_i = 1;             // ADC interrupt cleared
        adc_rdy = 0;               // ADC not ready
        #105000; // Wait for one clock cycle
     #105000;
     #105000;
     #105000;
  #105000;
     #105000;
     #105000;
  #105000;
     #105000;
     #105000;
  #105000;
     #105000;
     #105000;
  #105000;
     #105000;
     #105000;
  #105000;
     #105000;
     #105000;
  #105000;
     #105000;
     #105000;
  #105000;
     #105000;
     #105000;
  #105000;
     #105000;
     #105000;
  #105000;
     #105000;
     #105000;
  #105000;
     #105000;
     #105000;


        // Finish simulation
        $finish;
    end

 // Monitor state and outputs using hierarchical references
    initial begin
        $monitor("Time: %0dns | State: %b | uart_send: %b | adc_data_ready: %b | adc_data_out: %h | ftdi_tx: %b",
                 $time, uut.state, uut.uart_send, uut.adc_data_ready, uut.adc_data_out, ftdi_tx);
    end

    // Generate VCD file for GTKWave
    initial begin
        $dumpfile("top_tb.vcd");  // VCD file name
        $dumpvars(0, top_tb);     // Dump all variables in the testbench
    end

endmodule
