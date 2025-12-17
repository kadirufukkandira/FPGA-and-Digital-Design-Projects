module fifo #(
	parameter WIDTH = 8,
	parameter DEPTH = 16
) (
	input wire i_clk,
	input wire i_rst,
	input wire i_wren,
	input wire i_rden,
	input wire [WIDTH-1:0] i_datain,
	output reg [WIDTH-1:0] o_dataout,
	output reg full,
	output reg empty,
	// output reg overflow,
	// output reg underflow,
	output reg new_data_was_added
);


    // Internal FIFO memory
    reg [WIDTH-1:0] mem[0:DEPTH-1];
    reg [$clog2(DEPTH)-1:0] wraddr;
    reg [$clog2(DEPTH)-1:0] rdaddr;
    //   wire nxtaddr;

    wire [$clog2(DEPTH)-1:0] nxtwraddress;
    assign nxtwraddress = wraddr + 1;


    reg is_writing = 0;
    reg is_reading = 0;

 

    initial begin
        // empty <=1; 
        // full <=0;
        
            wraddr <= 0;
            rdaddr <= 0;
            mem[0] <= 0;
            is_writing <= 0;
            is_reading <= 0;
            new_data_was_added <= 0;
            o_dataout <= 0;
    end
    always @(posedge i_clk) begin
        
    end

    always @(negedge i_clk) begin
        empty <= rdaddr == wraddr; 
        full <= nxtwraddress == rdaddr;
    end

    //write
    always @(posedge i_clk) begin
        if (i_rst) begin
            // empty <=1; 
            // full <=0;
            wraddr <= 0;
            // rdaddr <= 0;
            mem[0] <= 0;
            is_writing <= 0;
            // is_reading <= 0;
            new_data_was_added <= 0;
        end else begin
            if (i_wren && (!full) ) begin
                
                if(!is_writing) begin
                    is_writing <= 1;
	                mem[wraddr] <= i_datain;
                    wraddr   <= wraddr + 1'b1;
		            new_data_was_added <= 1;
                end

            end else if (full) begin
                //is_writing <= i_wren;
            end else begin
                is_writing <= 0;
                new_data_was_added <= 0;
            end

        end        
    end

    //read
    always @(posedge i_clk) begin
        if (i_rst) begin
            // empty <=1; 
            // full <=0;
            // wraddr <= 0;
            rdaddr <= 0;
            // mem[0] <= 0;
            // is_writing <= 0;
            is_reading <= 0;
            // new_data_was_added <= 0;
        end else begin
            if (i_rden && (!empty) ) begin
                
                if(!is_reading) begin
                    is_reading <= 1;
		            // new_data_was_added = 1;

		            o_dataout <= mem[rdaddr];
                    rdaddr   <= rdaddr + 1'b1;
	                // mem[wraddr] <= i_datain;
                end

            end else if(!i_rden) begin
                is_reading <= 0;
            end

        end        
    end


endmodule
