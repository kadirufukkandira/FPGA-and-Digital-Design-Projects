`timescale 1ns / 1ps

module spi_interface_tb;

    // Inputs
    reg clk;                // Clock signal (12 MHz)
    reg clr;                // Clear signal
    reg [9:0] data;         // 10-bit valid data
    reg [3:0] address;      // Address bits

    // Outputs
    wire MOSI;              // SPI Master Out Slave In
    wire CS;                // Chip Select
    wire SCK;               // Serial Clock
    wire send;              // Send signal

    // Instantiate the Unit Under Test (UUT)
    spi_interface uut (
        .clk(clk),
        .clr(clr),
        .data(data),
        .address(address),
        .MOSI(MOSI),
        .CS(CS),
        .SCK(SCK),
        .send(send)
    );

    // Clock generation for 12 MHz
    initial begin
        clk = 0;  // Initialize clock to 0
        forever #41.67 clk = ~clk;  // Toggle clock every 41.67 ns (12 MHz)
    end

    // Testbench stimulus
    initial begin
        // Initialize inputs
        clr = 0;          // Assert reset
        data = 10'b0001111010;     // Initialize data to 0
        address = 4'b0001;   // Initialize address to 0

        // Apply test cases
        #5000;;
        data = 10'b1010101010;  // Set data to 1010101010
        address = 4'b0001;      // Set address to 0001

        // Wait for the state machine to complete
        #5000;  // Wait for 5000 ns (adjust as needed)

        // Change inputs for another test case
        data = 10'b1111000011;  // Set data to 1111000011
        address = 4'b0001;      // Set address to 0010

        // Wait for the state machine to complete
        #5000;  // Wait for 5000 ns (adjust as needed)

        // End simulation
        $finish;
    end

    // Dump waveform for GTKWave
    initial begin
        $dumpfile("spi_interface_tb.vcd");  // Specify the VCD file name
        $dumpvars(0, spi_interface_tb);     // Dump all signals in the testbench
    end

endmodule