module SerialOut
(
    input wire clk,
	input wire in_baudrate_clk,
	input wire reset,
	input wire [7:0] input_data,
	input wire in_add_data,
	input wire in_enable,
	output wire fifo_full,
	output wire out_uart_tx,
	output reg available
);

// Implementation

(*noglobal*) reg uart_send = 0;
(*noglobal*) wire uart_txed;
(*noglobal*) reg [7:0] uart_buf = 0;
(*noglobal*) wire [7:0] uart_txbyte;

(*noglobal*) wire uart_busy;

assign uart_txed = !uart_busy;


uart_tx_8n1 transmitter (
    .baud_clk   (in_baudrate_clk),
    .reset      (reset),
    .data       (uart_buf),
    .en         (uart_send),
    .busy       (uart_busy),
    .uart_tx    (out_uart_tx)
);


// Parameters for the FIFO
parameter WIDTH = 8;
parameter DEPTH = 16;

//(*noglobal*) reg fifo_rst;
(*noglobal*) wire [WIDTH-1:0] fifo_data_in;
(*noglobal*) wire [WIDTH-1:0] fifo_data_out;
// (*noglobal*) wire fifo_full;
(*noglobal*) wire fifo_empty;
(*noglobal*) reg fifo_write_en;
// (*noglobal*) wire fifo_overflow;
// (*noglobal*) wire fifo_underflow;
(*noglobal*) reg fifo_read_en = 0;



wire fifo_new_data_was_added;

Fifo #(
    .WIDTH(WIDTH),
    .DEPTH(DEPTH)
) tx_fifo (
    .i_clk    (clk),
    .i_rst    (reset),
    .i_wren   (fifo_write_en),
    .i_rden   (fifo_read_en),
    .i_datain (fifo_data_in),
    .o_dataout(fifo_data_out),
    .full     (fifo_full),
    .empty    (fifo_empty),
	.new_data_was_added (fifo_new_data_was_added)
    // .overflow (fifo_overflow),
    // .underflow(fifo_underflow)
);

// reg fifo_write_en = 0; //in_add_data;//(in_add_data && !fifo_full);
assign fifo_data_in = input_data;

//assign fifo_read_en = (!fifo_empty && uart_txed);
// assign uart_txbyte = fifo_data_out;
// assign uart_send = fifo_read_en;

// reg [2:0] tmp_wait = 1;

reg [2:0] state_wait_available = 0; // 0: wait on add, wait_on_reset_was_added 2: wait on done


initial begin
    available <= 1;
    fifo_write_en <= 0;
    state_wait_available <= 0;
    uart_buf <= 0;
    uart_send <= 0;
end


always @ (posedge clk) begin


    if (reset) begin
        available <= 1;
        fifo_write_en <= 0;
        state_wait_available <= 0;
        uart_buf <= 0;
        uart_send <= 0;
        
    end else begin
        if (state_wait_available==0) begin

            available <= 1;
            state_wait_available <= 1; 

        end else if (state_wait_available==1) begin

            if(in_add_data) begin
                available <= 0;
                state_wait_available <= 2;              
            end

        end else if (state_wait_available==2) begin

            if(fifo_write_en == 0) begin
                fifo_write_en <= 1;
            end else if (fifo_new_data_was_added == 1) begin
                fifo_write_en <= 0;
                state_wait_available <= 3;
            end

        end else if (state_wait_available==3) begin
            if (fifo_new_data_was_added == 0 && !fifo_full) begin
                available <= 1;

                if(!in_add_data) begin
                    // available <= 0;
                    state_wait_available <= 0;              
                end
            end

        end 

        // if (state_wait_available==0) begin
        //     if(in_add_data) begin
        //         available <= 0;
        //         state_wait_available <= 1;              
        //     end
        // end else if (state_wait_available==1) begin
        //     if(fifo_new_data_was_added == 0 && fifo_write_en == 0) begin
        //         fifo_write_en <= 1;

        //     end else if(fifo_new_data_was_added == 0 && fifo_write_en == 1) begin
        //         // fifo_write_en <= 1;

        //     end else if(fifo_new_data_was_added == 1 && fifo_write_en == 0) begin
        //         // fifo_write_en <= 1;

        //     end else if(fifo_new_data_was_added == 1 && fifo_write_en == 1) begin
        //         fifo_write_en <= 0;
        //         state_wait_available <= 2;
        //     end
        // end else if(state_wait_available==2) begin
        //     if (fifo_new_data_was_added == 0 && !fifo_full) begin
        //         available <= 1;
        //         if(in_add_data == 0) begin
        //             state_wait_available <= 0;              
        //         end
        //     end
        // end




        if(uart_busy) begin 
            uart_send <= 0;
            fifo_read_en <= 0;
        end else if(uart_send == 0) begin
            if (fifo_read_en == 0) begin
                fifo_read_en <= !fifo_empty;
            end else begin
                uart_buf <= fifo_data_out;
                if(fifo_read_en) begin
                    uart_send <= 1;
                end
            end
        end



    end
end
    
endmodule