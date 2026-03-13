module uart_rx (
    input clk_25mhz,
    input rst,
    input rx_serial,
    output reg rx_done,
    output reg [7:0] rx_data
);
  parameter CLKS_PER_BIT = 2605;
  reg [ 2:0] state;
  reg [13:0] clk_count;
  reg [ 2:0] bit_index;

  always @(posedge clk_25mhz or posedge rst) begin
    if (rst) begin
      rx_done   <= 0;
      clk_count <= 0;
      bit_index <= 0;
      state     <= 3'd0;
    end else begin
      case (state)
        0: begin  // Idle
          rx_done   <= 0;
          clk_count <= 0;
          bit_index <= 0;
          if (rx_serial == 0) state <= 1;  // Start bit detected
        end
        1: begin  // Center of Start Bit
          if (clk_count == (CLKS_PER_BIT - 1) / 2) begin
            if (rx_serial == 0) begin
              clk_count <= 0;
              state <= 2;
            end else state <= 0;
          end else clk_count <= clk_count + 1;
        end
        2: begin  // Sample Data
          if (clk_count < CLKS_PER_BIT - 1) clk_count <= clk_count + 1;
          else begin
            clk_count <= 0;
            rx_data[bit_index] <= rx_serial;
            if (bit_index < 7) bit_index <= bit_index + 1;
            else begin
              bit_index <= 0;
              state <= 3;
            end
          end
        end
        3: begin  // Stop Bit
          if (clk_count < CLKS_PER_BIT - 1) clk_count <= clk_count + 1;
          else begin
            rx_done <= 1;
            clk_count <= 0;
            state <= 0;
          end
        end
      endcase
    end
  end
endmodule
