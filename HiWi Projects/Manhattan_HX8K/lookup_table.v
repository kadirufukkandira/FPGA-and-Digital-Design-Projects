module lookup_table #(parameter INDEX_WIDTH = 3) (
    input [INDEX_WIDTH-1:0] index, // Parametric index width
    output reg [7:0] x, y, z // 8-bit output coordinates
);
    always @(*) begin
        case (index)
            0: {x, y, z} = {8'h00, 8'h00, 8'h00};
            1: {x, y, z} = {8'h01, 8'h02, 8'h03};
            2: {x, y, z} = {8'h04, 8'h05, 8'h06};
            3: {x, y, z} = {8'h07, 8'h08, 8'h09};
            4: {x, y, z} = {8'h0A, 8'h0B, 8'h0C};
            5: {x, y, z} = {8'h0D, 8'h0E, 8'h0F};
            6: {x, y, z} = {8'h10, 8'h11, 8'h12};
            7: {x, y, z} = {8'h13, 8'h14, 8'h15};
            default: {x, y, z} = {8'h00, 8'h00, 8'h00}; // Default case
        endcase
    end
endmodule
