`timescale 1ns/1ps

module top_tb;

    // DUT ports
    reg         hwclk = 0;
    reg         adc_rdy;
    reg         adc_int_i;
    reg  [7:0]  adc_db1, adc_db2, adc_db3;
    wire        adc_rd;
    wire        adc_cs;
    wire        ftdi_tx;

    // DUT
    top dut (
        .hwclk     (hwclk),
        .adc_rdy   (adc_rdy),
        .adc_int_i (adc_int_i),
        .adc_db1   (adc_db1),
        .adc_db2   (adc_db2),
        .adc_db3   (adc_db3),
        .adc_rd    (adc_rd),
        .adc_cs    (adc_cs),
        .ftdi_tx   (ftdi_tx)
    );

    // 12 MHz clock: T = 83.333 ns → T/2 = 41.666 ns
    always #41.666 hwclk = ~hwclk;

    // FIFO depth inside adc_pipe’s fifo instance (result_fifo)
    localparam integer DEPTH = 16;

    integer i;

    // One-shot sample push (active-low adc_int_i for 1 clk)
    task push_sample(input [7:0] x, input [7:0] y, input [7:0] z);
    begin
        adc_db1 <= x;
        adc_db2 <= y;
        adc_db3 <= z;

        @(posedge hwclk);
        adc_int_i <= 1'b0;
        @(posedge hwclk);
        adc_int_i <= 1'b1;

        // Wait enough cycles for adc_interface internal DELAY (~8)
        repeat (12) @(posedge hwclk);
    end
    endtask

    // Log UART transmissions
    integer tx_cnt;
    reg     tx_done_d;

    always @(posedge hwclk) begin
        tx_done_d <= dut.uart_txed;
        if (dut.uart_txed && !tx_done_d) begin
            tx_cnt <= tx_cnt + 1;
            $display("[%0t] TX%0d: 0x%02h ('%s')",
                     $time, tx_cnt, dut.uart_txbyte,
                     (dut.uart_txbyte >= 8'h20 && dut.uart_txbyte <= 8'h7E) ? {dut.uart_txbyte} : ".");
        end
    end

    initial begin
        // VCD
        $dumpfile("top_tb.vcd");
        $dumpvars(0, top_tb);

        // Dump internal FIFO memory (hierarchical path):
        // top_tb.dut.pipe_inst.result_fifo.mem[i]
        for (i = 0; i < DEPTH; i = i + 1)
            $dumpvars(0, dut.pipe_inst.result_fifo.mem[i]);

        // Initial conditions
        adc_rdy    = 1'b0;   // adc_interface waits for !rdy (active-low); hold low in TB
        adc_int_i  = 1'b1;   // inactive
        adc_db1    = 8'h00;
        adc_db2    = 8'h00;
        adc_db3    = 8'h00;
        tx_cnt     = 0;
        tx_done_d  = 0;

        repeat (20) @(posedge hwclk);

        // Drive exact LUT entries to hit indices 0..7 → expect '0'..'7'
        push_sample(8'h10, 8'h20, 8'h30); // index 0 → '0'
        push_sample(8'h40, 8'h50, 8'h60); // index 1 → '1'
        push_sample(8'h70, 8'h80, 8'h90); // index 2 → '2'
        push_sample(8'hA0, 8'hB0, 8'hC0); // index 3 → '3'
        push_sample(8'hD0, 8'hE0, 8'hF0); // index 4 → '4'
        push_sample(8'h01, 8'h81, 8'hC1); // index 5 → '5'
        push_sample(8'h3F, 8'h7F, 8'hBF); // index 6 → '6'
        push_sample(8'hFF, 8'hFF, 8'hFF); // index 7 → '7'

        // Wait long enough for 8 UART bytes at 9600 baud (≈8.3 ms). Use ~12 ms margin.
        // 12 ms @ 12 MHz ≈ 144k cycles
        repeat (150000) @(posedge hwclk);

        $display("[%0t] DONE. total TX = %0d", $time, tx_cnt);
        $finish;
    end

endmodule
