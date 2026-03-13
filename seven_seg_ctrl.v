module seven_seg_ctrl (
    input  wire         clk,
    input  wire [15:0]  displayed_number,
    output reg  [6:0]   seg,
    output reg  [3:0]   an
);
    reg [16:0] refresh_counter;
    always @(posedge clk) refresh_counter <= refresh_counter + 1;
    wire [1:0] LED_activating_counter = refresh_counter[16:15];

    always @(*) begin
        case (LED_activating_counter)
            2'b00: an = 4'b0111; // Digit 3 (Leftmost - Lives)
            2'b01: an = 4'b1011; // Digit 2
            2'b10: an = 4'b1101; // Digit 1
            2'b11: an = 4'b1110; // Digit 0 (Rightmost)
        endcase
    end

    reg [3:0] LED_BCD;
    always @(*) begin
        case (LED_activating_counter)
            2'b00: LED_BCD = displayed_number[15:12];
            2'b01: LED_BCD = displayed_number[11:8];
            2'b10: LED_BCD = displayed_number[7:4];
            2'b11: LED_BCD = displayed_number[3:0];
        endcase
    end

    always @(*) begin
        case (LED_BCD)
            4'h0: seg = 7'b1000000; 4'h1: seg = 7'b1111001;
            4'h2: seg = 7'b0100100; 4'h3: seg = 7'b0110000;
            4'h4: seg = 7'b0011001; 4'h5: seg = 7'b0010010;
            4'h6: seg = 7'b0000010; 4'h7: seg = 7'b1111000;
            4'h8: seg = 7'b0000000; 4'h9: seg = 7'b0010000;
            default: seg = 7'b1111111;
        endcase
    end
endmodule
