// UART samples inputs at 9600 baud
// each byte needs 10 bits => 960 bytes/s
// an input can be repr with a byte, so
// UART is producing 960 inputs / s // 60 frames / sec
// => 16 inputs per frame at max, so add these inputs
// and get total increment to paddle position

module input_buffer (
    input  wire             clk_25mhz,
    input  wire             rst,
    input  wire             uart_valid,
    input  wire       [7:0] uart_data,
    input  wire             frame_tick,
    output reg signed [8:0] tot_out      // 9 bits to prevent overflow
);

  // 16 inputs × 15 max magnitude = 240
  // 8 bits signed (-128..127) is NOT enough
  // So we use 9 bits signed (-256..255)
  reg signed [8:0] accumulator;

  always @(posedge clk_25mhz or posedge rst) begin
    if (rst) begin
      accumulator <= 9'sd0;
      tot_out     <= 9'sd0;
    end else begin

      // At frame boundary:
      if (frame_tick) begin
        tot_out     <= accumulator;  // Output total movement
        accumulator <= 9'sd0;  // Clear for next frame
      end  // During frame: accumulate inputs
      else if (uart_valid) begin
        if (uart_data == 8'd97)  // 'a'
          accumulator <= accumulator - 9'sd15;
        else if (uart_data == 8'd100)  // 'd'
          accumulator <= accumulator + 9'sd15;
      end

    end
  end

endmodule
