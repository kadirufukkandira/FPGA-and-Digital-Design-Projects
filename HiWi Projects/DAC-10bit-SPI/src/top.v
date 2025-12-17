module top (
    input clk,              // 12 MHz FPGA clock (connected to clock pin)
    
    output clr,
    output MOSI,            // Master Out Slave In (connected to SPI device)
    output CS,              // Chip Select (connected to SPI device)
    output SCK             // Serial Clock (connected to SPI device)
);


    reg [9:0] data = 10'b1111001101;   // Example 10-bit data value
    reg [3:0] address = 4'b0001;       // Example 4-bit address value
    reg clr = 1; 

    // Instantiate the SPI interface module
    spi_interface spi_inst (
        .clk(clk),
        .clr(clr),
        .data(data),
        .address(address),
        .MOSI(MOSI),
        .CS(CS),
        .SCK(SCK),
        .send()
    );

endmodule