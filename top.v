`timescale 1ns / 1ps

module brick_breaker_top (
    input  wire        clk,         // 100 MHz System Clock
    input  wire        rst,         // Active HIGH Reset (Button Center)
    input  wire        uart_rx_in,  // USB-UART RX (Keyboard)
    input       [15:0] sw,
    output wire [ 3:0] vga_r,       // VGA Red
    output wire [ 3:0] vga_g,       // VGA Green
    output wire [ 3:0] vga_b,       // VGA Blue
    output wire        vga_hsync,   // H-Sync
    output wire        vga_vsync,   // V-Sync
    output wire [ 6:0] seg,         // 7-Segment Cathodes
    output wire [ 3:0] an,          // 7-Segment Anodes
    output wire [ 7:0] led          // For UART debugging
);

  wire clk_25mhz;
  wire locked;
  clk_wiz_0 clk_100_to_25mhz (
      // Clock out ports
      .clk_out1(clk_25mhz),
      // Status and control signals
      .reset(rst),
      .locked(locked),
      .clk_in1(clk)
  );

  // --- 2. SIGNALS ---
  wire [9:0] x, y;
  wire video_on, frame_tick;
  wire [7:0] uart_data;
  wire uart_valid;

  // --- 3. MODULE INSTANTIATIONS ---
  vga_sync vga_inst (
      .clk_25mhz(clk_25mhz),
      .rst(rst),
      .hsync(vga_hsync),
      .vsync(vga_vsync),
      .pixel_x(x),
      .pixel_y(y),
      .video_on(video_on),
      .p_tick(frame_tick)
  );

  uart_rx uart_inst (
      .clk_25mhz(clk_25mhz),
      .rst      (rst),
      .rx_serial(uart_rx_in),
      .rx_done  (uart_valid),
      .rx_data  (uart_data)
  );

  wire signed [8:0] tot_out;
  input_buffer ip_buff (
      .clk_25mhz (clk_25mhz),
      .rst       (rst),
      .uart_valid(uart_valid),
      .uart_data (uart_data),
      .frame_tick(frame_tick),
      .tot_out   (tot_out)      // 9 bits to prevent overflow
  );

  wire [15:0] rand_val;

  lfsr16 rand_gen (
      .clk(clk_25mhz),
      .rst(rst),
      .load_seed(rst),
      .seed(sw),
      .rand(rand_val)
  );

  assign led = uart_data;

  // --- 4. GAME VARIABLES ---
  localparam BRICK_W = 32;
  localparam BRICK_H = 32;

  localparam ROWS = 5;
  localparam COLS = 20;

  localparam TOP_OFFSET = 32;

  reg [COLS-1:0] bricks[0:ROWS-1];
  reg [3:0] lives;
  reg [3:0] score_ones, score_tens, score_hund;
  reg [11:0] paddle_x;
  reg [9:0] ball_x, ball_y;
  reg ball_dx, ball_dy;

  wire [4:0] ball_col_idx = ball_x[9:5];
  wire [3:0] ball_row_idx = (ball_y - TOP_OFFSET) >> 5;

  wire victory;

  // --- GAME STATES ---
  localparam PLAY = 2'd0;
  localparam VICTORY = 2'd1;
  localparam LOSS = 2'd2;

  reg [1:0] game_state;

  // Detect space press
  wire space_pressed = uart_valid && (uart_data == 8'd32);

  // --- 5. LOGIC ENGINE ---
  integer i;
  always @(posedge clk_25mhz or posedge rst) begin
    if (rst) begin
      // Reset State
      game_state <= PLAY;
      lives <= 3;
      score_ones <= 0;
      score_tens <= 0;
      score_hund <= 0;
      paddle_x <= 280;
      ball_x <= 320;
      ball_y <= 400;
      ball_dx <= 1;
      ball_dy <= 0;
      for (i = 0; i < ROWS; i = i + 1) begin
        bricks[i] <= {rand_val, rand_val[3:0]} ^ (rand_val << i);
      end
    end else begin
      case (game_state)
        PLAY: begin
          if (frame_tick) begin

            // Wall collision
            if (ball_x <= 15) ball_dx <= 1;
            else if (ball_x >= 625) ball_dx <= 0;

            if (ball_y < 5) ball_dy <= 1;

            // Move ball
            if (ball_dx) ball_x <= ball_x + 3;
            else ball_x <= ball_x - 3;

            if (ball_dy) ball_y <= ball_y + 3;
            else ball_y <= ball_y - 3;

            // Paddle collision
            if (ball_y >= 440 && ball_y <= 450 && ball_x >= paddle_x && ball_x <= paddle_x + 80)
              ball_dy <= 0;

            // Brick collision
            if (ball_y >= TOP_OFFSET && ball_y < (TOP_OFFSET + ROWS * BRICK_H)) begin
              if (bricks[ball_row_idx][ball_col_idx]) begin
                bricks[ball_row_idx][ball_col_idx] <= 0;
                ball_dy <= !ball_dy;

                if (score_ones == 9) begin
                  score_ones <= 0;
                  if (score_tens == 9) begin
                    score_tens <= 0;
                    score_hund <= score_hund + 1;
                  end else score_tens <= score_tens + 1;
                end else score_ones <= score_ones + 1;
              end
            end

            // Paddle movement
            if ($signed(tot_out) + $signed(paddle_x) < 15) paddle_x <= 15;
            else if ($signed(tot_out) + $signed(paddle_x) > 545) paddle_x <= 545;
            else paddle_x <= $signed(paddle_x) + $signed(tot_out);

            // Ball fell
            if (ball_y > 475) begin
              if (lives > 1) begin
                lives <= lives - 1;
                ball_x <= 320;
                ball_y <= 400;
                ball_dy <= 0;
                paddle_x <= 280;
              end else begin
                game_state <= LOSS;
              end
            end

            // Victory condition
            if (victory) game_state <= VICTORY;

          end
        end


        VICTORY: begin
          if (space_pressed) begin
            game_state <= PLAY;

            lives <= 3;
            score_ones <= 0;
            score_tens <= 0;
            score_hund <= 0;

            ball_x <= 320;
            ball_y <= 400;
            ball_dx <= 1;
            ball_dy <= 0;
            paddle_x <= 280;

            for (i = 0; i < ROWS; i = i + 1)
            bricks[i] <= {rand_val, rand_val[3:0]} ^ (rand_val << i);
          end
        end


        LOSS: begin
          if (space_pressed) begin
            game_state <= PLAY;

            lives <= 3;
            score_ones <= 0;
            score_tens <= 0;
            score_hund <= 0;

            ball_x <= 320;
            ball_y <= 400;
            ball_dx <= 1;
            ball_dy <= 0;
            paddle_x <= 280;

            for (i = 0; i < ROWS; i = i + 1)
            bricks[i] <= {rand_val, rand_val[3:0]} ^ (rand_val << i);
          end
        end
      endcase
    end
  end

  // --- 6. RENDER ENGINE ---
  wire [ 4:0] pixel_col_idx = x[9:5];
  wire [ 3:0] pixel_row_idx = (y - TOP_OFFSET) >> 5;
  reg  [11:0] rgb;

  assign victory =
    (bricks[0] == 0) &&
    (bricks[1] == 0) &&
    (bricks[2] == 0) &&
    (bricks[3] == 0) &&
    (bricks[4] == 0);

  // Address into BRAM
  wire [14:0] img_addr;

  wire [11:0] victory_pixel;
  // Scaled coordinates (divide by 2)
  wire [ 7:0] img_x = x[9:2];  // 0-159
  wire [ 6:0] img_y = y[8:2];  // 0-119

  assign img_addr = img_y * 160 + img_x;

  blk_mem_gen_0 victory_image (
      .clka (clk_25mhz),
      .ena  (game_state == VICTORY),
      .addra(img_addr),
      .douta(victory_pixel)
  );

  wire [11:0] loss_pixel;

  blk_mem_gen_1 loss_image (
      .clka (clk_25mhz),
      .ena  (game_state == LOSS),
      .addra(img_addr),
      .douta(loss_pixel)
  );

  always @(*) begin
    rgb = 12'h003;  // **CHANGED: Default Dark Blue (Not Black)**

    if (video_on) begin
      // 1. Draw bricks
      // Victory screen has highest priority
      if (game_state == VICTORY) begin
        rgb = victory_pixel;
      end else if (game_state == LOSS) begin
        rgb = loss_pixel;
      end else begin
        // --- BORDER (highest priority during gameplay) ---
        if (x < 10 || y < 10 || x > 630) begin
          rgb = 12'hFF0;  // yellow border
        end else begin
          if (y >= TOP_OFFSET && y < (TOP_OFFSET + ROWS * BRICK_H)) begin
            if (bricks[pixel_row_idx][pixel_col_idx]) begin
              case (pixel_row_idx)
                0: rgb = 12'hF00;
                1: rgb = 12'hF80;
                2: rgb = 12'hFF0;
                3: rgb = 12'h0F0;
                4: rgb = 12'h00F;
              endcase
            end
          end

          // 2. Draw paddle
          if (y >= 440 && y <= 450 && x >= paddle_x && x <= paddle_x + 80) rgb = 12'hFFF;

          // 3. Draw ball (2nd highest priority)
          if ((x - ball_x) * (x - ball_x) + (y - ball_y) * (y - ball_y) <= 16) rgb = 12'hFFF;
        end
      end
    end
  end

  assign vga_r = rgb[11:8];
  assign vga_g = rgb[7:4];
  assign vga_b = rgb[3:0];

  // --- 7. DISPLAY CONTROLLER ---
  wire [15:0] display_val = {lives, score_hund, score_tens, score_ones};
  seven_seg_ctrl sseg_unit (
      .clk(clk),
      .displayed_number(display_val),
      .seg(seg),
      .an(an)
  );

endmodule
