module lookup_table #(parameter INDEX_WIDTH = 3) (
    input [INDEX_WIDTH-1:0] index, // Parametric index width
    output reg [7:0] x, y, z // 8-bit output coordinates
);
    always @(*) begin
        case (index)
            0: {x, y, z} = {8'h10, 8'h20, 8'h30};
            1: {x, y, z} = {8'h40, 8'h50, 8'h60};
            2: {x, y, z} = {8'h70, 8'h80, 8'h90};
            3: {x, y, z} = {8'hA0, 8'hB0, 8'hC0};
            4: {x, y, z} = {8'hD0, 8'hE0, 8'hF0};
            5: {x, y, z} = {8'h01, 8'h81, 8'hC1};
            6: {x, y, z} = {8'h3F, 8'h7F, 8'hBF};
            7: {x, y, z} = {8'hFF, 8'hFF, 8'hFF};
            default: {x, y, z} = {8'h00, 8'h00, 8'h00};
        endcase
    end
endmodule