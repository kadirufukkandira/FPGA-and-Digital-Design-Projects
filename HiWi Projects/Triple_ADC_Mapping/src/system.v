module system #(parameter INDEX_WIDTH = 3) 
(
    input clk,              // Clock signal
    input [7:0] x, y, z,    // 8-bit inputs
    output [INDEX_WIDTH-1:0] result // Parametric output width (now wire)
);
    localparam NUM_ENTRIES = (1 << INDEX_WIDTH); // Number of table entries

    wire [7:0] lookup_x [0:NUM_ENTRIES-1];
    wire [7:0] lookup_y [0:NUM_ENTRIES-1];
    wire [7:0] lookup_z [0:NUM_ENTRIES-1];
    wire [15:0] distance [0:NUM_ENTRIES-1]; // Parallel computation of distances

    reg [15:0] min_distance;
    reg [INDEX_WIDTH-1:0] min_index;
    reg tie_detected;
    
    integer i;

    // Generate lookup table and Manhattan distance computation
    genvar j;
    generate
        for (j = 0; j < NUM_ENTRIES; j = j + 1) begin : gen_block
            lookup_table #(.INDEX_WIDTH(INDEX_WIDTH)) lookup_inst (
                .index(j[INDEX_WIDTH-1:0]),
                .x(lookup_x[j]),
                .y(lookup_y[j]),
                .z(lookup_z[j])
            );

            manhattan_distance dist_inst (
                .clk(clk),      
                .x1(x), 
                .y1(y), 
                .z1(z), 
                .x2(lookup_x[j]), 
                .y2(lookup_y[j]), 
                .z2(lookup_z[j]),   
                .distance(distance[j])
            );
        end
    endgenerate

    // Assign combinational logic to find min distance
    always @(*) begin
        min_distance = 16'hFFFF; // Start with a large number
        min_index = {INDEX_WIDTH{1'b0}};
        tie_detected = 1'b0;

        for (i = 0; i < NUM_ENTRIES; i = i + 1) begin
            if (distance[i] < min_distance) begin
                min_distance = distance[i];
                min_index = i[INDEX_WIDTH-1:0];
                tie_detected = 1'b0;
            end else if (distance[i] == min_distance) begin
                tie_detected = 1'b1;
            end
        end
    end

    // Output the result as a combinational assignment
    assign result = tie_detected ? {INDEX_WIDTH{1'b0}} : min_index;
endmodule
