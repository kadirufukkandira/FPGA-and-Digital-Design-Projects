`timescale 1ns/1ps

module fifo_tb;

    parameter WIDTH = 8;
    parameter DEPTH = 16;

    reg i_clk = 0;
    reg i_rst;
    reg i_wren;
    reg i_rden;
    reg [WIDTH-1:0] i_datain;

    wire [WIDTH-1:0] o_dataout;
    wire full;
    wire empty;
    wire new_data_was_added;

    // Instantiate FIFO
    fifo #(
        .WIDTH(WIDTH),
        .DEPTH(DEPTH)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_wren(i_wren),
        .i_rden(i_rden),
        .i_datain(i_datain),
        .o_dataout(o_dataout),
        .full(full),
        .empty(empty),
        .new_data_was_added(new_data_was_added)
    );

    // Clock generation
    always #5 i_clk = ~i_clk; // 100MHz clock (period = 10ns)

    integer i;

    initial begin
        $dumpfile("fifo_tb.vcd"); // GTKWAVE VCD file
        $dumpvars(0, fifo_tb);    // Top-level signals

        // Dump internal FIFO memory contents
        for (i = 0; i < DEPTH; i = i + 1) begin
            $dumpvars(0, dut.mem[i]);
        end

        // Initialize
        i_rst = 1;
        i_wren = 0;
        i_rden = 0;
        i_datain = 0;

        #20;
        i_rst = 0;

        // Write data into FIFO
        for (i = 0; i < 10; i = i + 1) begin
            @(negedge i_clk);
            i_datain = i;
            i_wren = 1;
            @(negedge i_clk);
            i_wren = 0;
        end

        #50;

        // Read data from FIFO
        for (i = 0; i < 10; i = i + 1) begin
            @(negedge i_clk);
            i_rden = 1;
            @(negedge i_clk);
            i_rden = 0;
        end

        #50;

        // Wrap-around test (buffer dolsun ve başa dönsün)
        for (i = 100; i < 100 + DEPTH; i = i + 1) begin
            @(negedge i_clk);
            i_datain = i;
            i_wren = 1;
            @(negedge i_clk);
            i_wren = 0;
        end

        #50;

        for (i = 0; i < DEPTH; i = i + 1) begin
            @(negedge i_clk);
            i_rden = 1;
            @(negedge i_clk);
            i_rden = 0;
        end

        #50;
        $finish;
    end

endmodule
