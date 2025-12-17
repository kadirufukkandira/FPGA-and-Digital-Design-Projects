`include "util/array_pack_unpack.v"

module ADC_MultiChannel_Reader #(
	parameter NUM_CHANNELS = 3
)
(
    input clk,
    output wire [23:0] pack_8_3_out_channelvalues,
    output reg done,
    input wire start,
    input wire reset,

    //Interface to ADC
    input wire adc_ready,
    output reg [$clog2(NUM_CHANNELS)-1:0] select_channel,
    input wire [7:0] adc_data,
    output reg adc_enable

);


reg [7:0] out_values[0:2];
`PACK_ARRAY(8,3,out_values,pack_8_3_out_channelvalues)



localparam [1:0] START_IDLE = 2'b00,  //Waiting state
START_CONV = 2'b01,  //Start ADC conversion 
WAIT_CONV_STARTED = 2'b10,  //Read ADC Data 
WAIT_CONV = 2'b11;  //Read ADC Data 


reg [ 1:0] state = START_IDLE;

reg [$clog2(NUM_CHANNELS)-1:0] next_channel;


    initial begin
        done <= 1;
        select_channel <= 0;
        next_channel <= 0;
        adc_enable <= 0;

        out_values[0] <= 0;
        out_values[1] <= 0;
        out_values[2] <= 0;


        
    end

    always @(posedge clk ) begin
        if (reset) begin
            done <= 1;
            select_channel <= 0;
            next_channel <= 0;
            adc_enable <= 0;

            out_values[0] <= 0;
            out_values[1] <= 0;
            out_values[2] <= 0;

            
        end else begin            
                
            case (state)
                START_IDLE: begin
                    if (start) begin
                        done <= 0;
                        state <= START_CONV;
                        next_channel <= 0;
                    end
                end

                START_CONV: begin
                    if (adc_ready) begin
                        select_channel <= next_channel;
                        adc_enable <= 1;
                        if(next_channel >= NUM_CHANNELS-1) begin
                            next_channel <= 0;
                        end else begin
                            next_channel <= next_channel + 1;
                        end

                        state <= WAIT_CONV_STARTED;
                    end
                end

                WAIT_CONV_STARTED: begin
                    if(!adc_ready) begin
                        adc_enable <= 0;
                        state <= WAIT_CONV;
                    end                    
                end

                WAIT_CONV: begin
                    // conversion finished
                    if(adc_ready) begin
                        adc_enable <= 0;
                        out_values[select_channel] <= adc_data;

                        if(next_channel == 0) begin
                            state <= START_IDLE;
                            done <= 1;
                        end
                        else begin 
                            state <= START_CONV;
                        end
                    end
                    
                end


            endcase
        end


    end
        

endmodule