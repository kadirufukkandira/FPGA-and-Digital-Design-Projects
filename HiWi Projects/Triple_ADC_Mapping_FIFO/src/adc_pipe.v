`timescale 1ns/1ps

module adc_pipe (
    input  wire        hwclk,
    // ADC channel 1 (has CS/RD)
    input  wire        adc_rdy,
    input  wire        adc_int_i,
    input  wire [7:0]  adc_db1,
    output wire        adc_cs,
    output wire        adc_rd,
    // ADC channel 2
    input  wire [7:0]  adc_db2,
    // ADC channel 3
    input  wire [7:0]  adc_db3,

    output wire [7:0]  fifo_data_out, // ASCII '0'..'7'
    output wire        fifo_empty,
    input  wire        fifo_read
);
    // ADC outputs
    wire [7:0] adc_data_out1, adc_data_out2, adc_data_out3;
    wire       adc_data_ready;

    // 3× ADC interfaces
    adc_interface adc1 (
        .slow_clk  (hwclk),
        .rdy       (adc_rdy),
        .adc_int   (adc_int_i),
        .db        (adc_db1),
        .cs        (adc_cs),
        .rd        (adc_rd),
        .data_out  (adc_data_out1),
        .data_ready(adc_data_ready)
    );

    adc_interface adc2 (
        .slow_clk  (hwclk),
        .rdy       (adc_rdy),
        .adc_int   (adc_int_i),
        .db        (adc_db2),
        .data_out  (adc_data_out2)
    );

    adc_interface adc3 (
        .slow_clk  (hwclk),
        .rdy       (adc_rdy),
        .adc_int   (adc_int_i),
        .db        (adc_db3),
        .data_out  (adc_data_out3)
    );

    // system: compute match_index
    wire [2:0] match_index;
    system #(.INDEX_WIDTH(3)) matcher (
        .clk   (hwclk),
        .x     (adc_data_out1),
        .y     (adc_data_out2),
        .z     (adc_data_out3),
        .result(match_index)
    );

    // Align FIFO write with registered distance (1 clk later)
    reg        dr_d;
    reg  [2:0] match_index_q;

    always @(posedge hwclk) begin
        dr_d <= adc_data_ready;           // delay write strobe one clock
        if (dr_d)
            match_index_q <= match_index; // capture aligned index
    end

    // FIFO (write ASCII), optional full guard
    wire fifo_full;

    fifo #(.WIDTH(8), .DEPTH(16)) result_fifo (
        .i_clk   (hwclk),
        .i_rst   (1'b0),
        .i_wren  (dr_d && !fifo_full),         // recommended guard
        .i_rden  (fifo_read),
        .i_datain("0" + match_index_q),        // ASCII '0'..'7'
        .o_dataout(fifo_data_out),
        .full    (fifo_full),
        .empty   (fifo_empty),
        .new_data_was_added()
    );

endmodule
