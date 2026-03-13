module vga_sync (
    input  wire       clk_25mhz, rst, // ~25.17MHz
    output wire       hsync, vsync,
    output wire [9:0] pixel_x, pixel_y,
    output wire       video_on, p_tick
);
    localparam HD = 640, HF = 16, HB = 48, HR = 96, HT = 800;
    localparam VD = 480, VF = 11, VB = 31, VR = 2,  VT = 524;
    reg [9:0] h_count, v_count;

    always @(posedge clk_25mhz or posedge rst) begin
        if (rst) begin h_count <= 0; v_count <= 0; end
        else begin
            if (h_count == HT - 1) begin
                h_count <= 0;
                if (v_count == VT - 1) v_count <= 0;
                else v_count <= v_count + 1;
            end else h_count <= h_count + 1;
        end
    end
    assign hsync = ~(h_count >= (HD + HF) && h_count < (HD + HF + HR));
    assign vsync = ~(v_count >= (VD + VF) && v_count < (VD + VF + VR));
    assign video_on = (h_count < HD) && (v_count < VD);
    assign pixel_x = h_count;
    assign pixel_y = v_count;
    assign p_tick = (v_count == 481) && (h_count == 0);
endmodule