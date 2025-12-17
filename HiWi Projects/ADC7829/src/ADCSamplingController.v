//Parameter
// Gesamtmessung Frequenz (fg): alle "fg hz" (1/fg sek.) wird die folgende Gesamtmessung gestartet
//      Anzahl Messungen (n), mit frequenz (fm)
//      AVG aus diesen Messungen
//      -> in buffer geschrieben




`include "util/array_pack_unpack.v"

module ADCSamplingController #(
	parameter [7:0] MEASUREMENTS_N = 1, // power of 2
    parameter [31:0] CLK_FG_PERIOD = 11714, // Higher (Half) Period -> Lower frequency in Hz // 3500 Hz => 12000000/3500 = ~3428 => /2 = 1714
    parameter [31:0] CLK_FM_PERIOD = 100 // Lower (Half) Period -> Higher frequency in Hz // 100 => 60000 Hz

)
(   input clk,


    input wire reset,
    output reg dbg_fg_timing_error,
    output reg dbg_fm_timing_error,
    output reg dbg_adc_timing_error,

    output reg [7:0] result_r,
    output reg [7:0] result_g,
    output reg [7:0] result_b,

    output reg result_ready,

    


    // ADC CTRL Interface
    output reg adc_ctrl_start,
    input wire [23:0] in_pack_8_3_channelvalues,
    input wire adc_ctrl_done


);

    wire clk_fg;
    wire clk_fm;

    reg [31:0] counter_fg;
    reg [31:0] counter_fm;
    reg [31:0] counter_N;


    reg [31:0] sum_r, sum_g, sum_b;
    // wire [7:0] avg_r = 0;
    // wire [7:0] avg_g = 0; 
    // wire [7:0] avg_b = 0;
    // assign avg_r = sum_r >> $clog2(MEASUREMENTS_N);
    // assign avg_g = sum_g >> $clog2(MEASUREMENTS_N);
    // assign avg_b = sum_b >> $clog2(MEASUREMENTS_N);



    // reg dbg_fg_timing_error = 0;
    // reg dbg_fm_timing_error = 0;
    // reg dbg_adc_timing_error = 0;
    //assign debug_timing_error = dbg_fg_timing_error || dbg_fm_timing_error || dbg_adc_timing_error;

    reg fg_ready;



reg[2:0] adc_state; // 0 idle, 1 started/sampling

wire [7:0] adc_out_values [0:2];
`UNPACK_ARRAY(8,3,adc_out_values, in_pack_8_3_channelvalues)





reg [7:0] channel_values[0:2];


reg do_fm_reset;
wire clk_fm_reset;

assign clk_fm_reset = reset || do_fm_reset;




ClockDivider #(.PERIOD_DIV_CLK(CLK_FG_PERIOD)) clk_fg_generator
(
    .in_reset(reset),
    .in_clk(clk),
    .out_div_clk(clk_fg)

);

ClockDivider #(.PERIOD_DIV_CLK(CLK_FM_PERIOD)) clk_fm_generator

(
    .in_reset(clk_fm_reset),
    .in_clk(clk),
    .out_div_clk(clk_fm)

);


reg start_meas;

reg meas_ready;


reg save_results;

// reg result_ready;// = fg_ready && meas_ready;

reg past_fg;
reg past_fm;




initial begin
    counter_fg <= 0;
    counter_fm <= 0;
    counter_N <= 0;
    adc_state <= 0;
    start_meas <= 0;
    fg_ready <= 1;
    result_ready <= 0;
    sum_r <= 0;
    sum_g <= 0;
    sum_b <= 0;

    result_r <= 0;
    result_g <= 0;
    result_b <= 0;

    meas_ready <= 0;
    do_fm_reset <= 1;
    save_results <= 0;

    dbg_fg_timing_error <= 0;
    dbg_fm_timing_error <= 0;
    dbg_adc_timing_error <= 0;
end

always @(posedge clk) begin

    if(reset) begin
        counter_fg <= 0;
        counter_fm <= 0;
        counter_N <= 0;
        adc_state <= 0;
        start_meas <= 0;
        fg_ready <= 1;
        result_ready <= 0;
        sum_r <= 0;
        sum_g <= 0;
        sum_b <= 0;

        result_r <= 0;
        result_g <= 0;
        result_b <= 0;

        meas_ready <= 0;

        do_fm_reset <= 1;
        save_results <= 0;


        dbg_fg_timing_error <= 0;
        dbg_fm_timing_error <= 0;
        dbg_adc_timing_error <= 0;
    end else begin

        past_fg <= clk_fg;
        past_fm <= clk_fm;


        if(!past_fg && fg_ready && clk_fg) begin
            start_meas <= 1;
            fg_ready <= 0;
            result_ready <= 0;
            do_fm_reset <= 0;
        end else if(start_meas && !past_fm && clk_fm) begin
            if (counter_N == MEASUREMENTS_N) begin
                counter_N <= start_meas; //0 if reset, 1 if running
                fg_ready <= 1;
                start_meas <= 0;

                save_results <= 1;
                do_fm_reset <= 1;

            end else begin
                counter_N <= counter_N + 1;
            end
            // ADC ready? start next adc measurement
            if(adc_ctrl_done && adc_state == 0) begin

                meas_ready <= 0;
                adc_ctrl_start <= 1;
            end else begin
                dbg_adc_timing_error <= 1; // We had to wait on ADC
            end

            
        end else
        if (adc_ctrl_start && !adc_ctrl_done && adc_state == 0) begin
            adc_ctrl_start <= 0;
            adc_state <= 1;
        end else if(!save_results && adc_ctrl_done && adc_state==1) begin // If adc data available, save to buffer and enable new adc reading
            adc_state <= 0;
            // channel_values[0] <= adc_out_values[0];
            // channel_values[1] <= adc_out_values[1];
            // channel_values[2] <= adc_out_values[2];

            sum_r <= sum_r + adc_out_values[0];
            sum_g <= sum_g + adc_out_values[1];
            sum_b <= sum_b + adc_out_values[2];
            


            meas_ready <= 1;

        end else if (save_results) begin
                
                if(MEASUREMENTS_N > 1) begin
                    result_r <= sum_r >> $clog2(MEASUREMENTS_N);
                    result_g <= sum_g >> $clog2(MEASUREMENTS_N);
                    result_b <= sum_b >> $clog2(MEASUREMENTS_N);
                end else begin
                    result_r <= sum_r[7:0];
                    result_g <= sum_g[7:0];
                    result_b <= sum_b[7:0];
                end
                sum_r <= 0;
                sum_g <= 0;
                sum_b <= 0;

                result_ready <= 1;

                save_results <= 0;
        end


    end
end


endmodule