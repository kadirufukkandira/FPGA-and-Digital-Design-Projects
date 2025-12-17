`timescale 1ns/1ns

//Simple AD7829 emulation
//right now:
//- no support for mode2 (power up/down time)
//- only 3 channels


module ad7829_emu (
    input wire cs_n,
    input wire read_n,
    input wire convst_n,
    // input wire [7:0] adc_data_in,
    output reg [7:0] adc_data,
    input wire [2:0] channel,
    output reg eoc_n
);


parameter ALLOW_CHANNEL_CHANGE_READING = 0;
parameter ALWAYS_SAMPLE_ALL_CHANNELS= 0;

    // realtime sim_data_ch1 = 0;
    // realtime sim_data_ch2 = 0;
    // realtime sim_data_ch3 = 0;

    reg [7:0] sim_data_ch1_sampled = 0;
    reg [7:0] sim_data_ch2_sampled = 0;
    reg [7:0] sim_data_ch3_sampled = 0;

    wire convst_n_available;
    reg channel_changed_convst_n_available = 0;
    reg rd_convst_n_available = 1;

    reg [2:0] selected_sample_channel;
    

    assign convst_n_available = channel_changed_convst_n_available && rd_convst_n_available;

    initial begin
        eoc_n <= 0;
        adc_data <= 0;
        rd_convst_n_available <= 1;
    end
  
    always @(negedge convst_n) begin
        adc_data = 8'bZ;
        
        if(convst_n_available) begin
            rd_convst_n_available = 0;
            selected_sample_channel = channel;

            #20 //Somewhere in between, data sampled:
            if (ALWAYS_SAMPLE_ALL_CHANNELS) begin
                sim_data_ch1_sampled = 128;//($sin($realtime)*128)+128;
                sim_data_ch2_sampled = ($sin($realtime)*128)+128;
                sim_data_ch3_sampled = sim_data_ch3_sampled +1 ;//128;//($sin($realtime)*128)+128;
            end else begin           
                case(channel)
                3'd0: sim_data_ch1_sampled = 128;//($sin($realtime)*128)+128;
                3'd1: sim_data_ch2_sampled = ($sin($realtime)*128)+128;
                3'd2: sim_data_ch3_sampled = sim_data_ch3_sampled +1 ;//128;//($sin($realtime)*128)+128;
                default:;
                endcase
            end


            #400 //t1 (420ns after negedge convst)
            eoc_n = 0;
        end else begin
            $display("Warning: Convst negedge (conversion requested) but not available");
        end

    end 

    always @(posedge cs_n) begin
        if (eoc_n == 0) begin
            #10
            eoc_n = 1;
        end
    end

    always @(negedge read_n) begin
        rd_convst_n_available = 0;
        if (cs_n == 0) begin
            #10
            if (!ALLOW_CHANNEL_CHANGE_READING) begin
                case(selected_sample_channel)
                3'd0: adc_data = sim_data_ch1_sampled;
                3'd1: adc_data = sim_data_ch2_sampled;
                3'd2: adc_data = sim_data_ch3_sampled;
                default:;
                endcase
            end else begin
            case(channel)
                3'd0: adc_data = sim_data_ch1_sampled;
                3'd1: adc_data = sim_data_ch2_sampled;
                3'd2: adc_data = sim_data_ch3_sampled;
                default:;
                endcase       
            end    
        end
    end

    always @(posedge read_n) begin
        #31 //t3 > 30ns
        rd_convst_n_available = 1;
    end

    always @(channel) begin
        channel_changed_convst_n_available = 0;

        if (!ALLOW_CHANNEL_CHANGE_READING) begin
            adc_data = 8'bZ;
        end

        #200;
        channel_changed_convst_n_available = 1;
    end


endmodule
