module lfsr16 (
    input wire clk,
    input wire rst,
    input wire load_seed,
    input wire [15:0] seed,
    output reg [15:0] rand
);

wire feedback;

assign feedback = rand[15] ^ rand[13] ^ rand[12] ^ rand[10];

always @(posedge clk) begin
    if (rst)
        rand <= 16'hACE1; // default seed
    else if (load_seed)
        rand <= seed;
    else
        rand <= {rand[14:0], feedback};
end

endmodule
