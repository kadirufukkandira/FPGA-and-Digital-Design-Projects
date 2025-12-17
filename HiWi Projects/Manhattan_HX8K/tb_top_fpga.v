module tb_top_fpga();

    // Testbench signals
    reg clk;                 
    wire rgb_r, rgb_g;  

    // Instantiate
    top_fpga uut (
        .clk(clk),
        .rgb_r(rgb_r),
        .rgb_g(rgb_g)
    );

   initial begin
        clk = 0;
        forever #10 clk = ~clk; // Toggle clock every 1 time unit
    end



 // VCD file for waveform
    initial begin
        $dumpfile("waveform.vcd");
        $dumpvars(0, tb_top_fpga);
    end

    
    initial begin
        // Initialize the simulation
        $display("Starting testbench...");
        #50000; // observe the LEDs
        $finish; 
    end

endmodule