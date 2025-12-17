module manhattan_distance (
    input clk,                // Clock signal
    input [7:0] x1, y1, z1,   // First 8-bit input coordinates
    input [7:0] x2, y2, z2,   // Second 8-bit input coordinates
    output reg [15:0] distance // Manhattan distance
);
    always @(posedge clk) begin
        distance <= ((x1 > x2) ? (x1 - x2) : (x2 - x1)) +
                    ((y1 > y2) ? (y1 - y2) : (y2 - y1)) +
                    ((z1 > z2) ? (z1 - z2) : (z2 - z1));
    end
endmodule
