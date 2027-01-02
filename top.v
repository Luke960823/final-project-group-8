module top (
    // 1. 系統時脈與實體按鍵
    input  wire        MAX10_CLK1_50,  // DE10-Lite 板載 50MHz 時脈
    input  wire [1:0]  KEY,            // KEY[0]: Reset, KEY[1]: Fire (Active Low)
    output wire [9:0]  LEDR,           // 除錯用 LED

    // 2. 加速度計 (SPI 介面 - 給模組一)
    output wire        GSENSOR_CS_N,
    output wire        GSENSOR_SCLK,
    inout  wire        GSENSOR_SDI,    // MOSI
    inout  wire        GSENSOR_SDO,    // MISO

    // 3. VGA 顯示輸出 (給模組二)
    output wire [3:0]  VGA_R,
    output wire [3:0]  VGA_G,
    output wire [3:0]  VGA_B,
    output wire        VGA_HS,
    output wire        VGA_VS,

    // 4. 七段顯示器 (給模組四，Active Low)
    output wire [6:0]  HEX0,           // 目前分數：個位
    output wire [6:0]  HEX1,           // 目前分數：十位
    output wire [6:0]  HEX2,           // 目前分數：百位
    output wire [6:0]  HEX3,           // 最高分：個位
    output wire [6:0]  HEX4,           // 最高分：十位
    output wire [6:0]  HEX5            // 最高分：百位
);

    // =========================================================
    // 內部連線宣告 
    // =========================================================
    
    // [模組一 -> 模組三] 玩家控制訊號
    wire        reset_n;
    wire        fire_pulse;
    wire [9:0]  ship_x;
    wire [8:0]  ship_y;

    // [模組三 -> 模組二] 遊戲物件座標與狀態 
    wire [9:0]  bullet_x;
    wire [8:0]  bullet_y;
    wire        bullet_active;
    wire [69:0] meteor_x_flat; // 7 × 10 bits
	 wire [62:0] meteor_y_flat; // 7 × 9 bits
	 wire [6:0] meteor_active;
	 wire [1:0] lives;
    wire        game_over;

    // [模組三 -> 模組四] 計分觸發訊號
    wire        score_inc;


    // --- 模組一：輸入控制與加速度計 ---
    input_ctrl u_mod1_input (
        .clk_50m      (MAX10_CLK1_50),
        .key_raw      (KEY),
        .gsensor_cs_n (GSENSOR_CS_N),
        .gsensor_sclk (GSENSOR_SCLK),
        .gsensor_sdi  (GSENSOR_SDI),
        .gsensor_sdo  (GSENSOR_SDO),
        .reset_n      (reset_n),
        .fire_pulse   (fire_pulse),
        .ship_x       (ship_x),
        .ship_y       (ship_y)
    );

    // --- 模組二：VGA 顯示控制器 ---
    vga_display u_mod2_vga (
        .clk_50m       (MAX10_CLK1_50),
        .reset_n       (reset_n),
        .ship_x        (ship_x),
        .ship_y        (ship_y),
        .bullet_x      (bullet_x),
        .bullet_y      (bullet_y),
        .bullet_active (bullet_active),
        .meteor_x_flat (meteor_x_flat),
		  .meteor_y_flat (meteor_y_flat),
		  .meteor_active (meteor_active),
		  .lives         (lives),
        .game_over     (game_over),
        .vga_r         (VGA_R),
        .vga_g         (VGA_G),
        .vga_b         (VGA_B),
        .vga_hs        (VGA_HS),
        .vga_vs        (VGA_VS)
    );

    // --- 模組三：遊戲核心邏輯 ---
    game_core u_mod3_core (
        .clk_50m       (MAX10_CLK1_50),
        .reset_n       (reset_n),
        .ship_x        (ship_x),
        .ship_y        (ship_y),
        .fire_pulse    (fire_pulse),
        .bullet_x      (bullet_x),
        .bullet_y      (bullet_y),
        .bullet_active (bullet_active),
        .meteor_x_flat (meteor_x_flat),
		  .meteor_y_flat (meteor_y_flat),
		  .meteor_active (meteor_active),
		  .lives         (lives),
        .game_over     (game_over),
        .score_inc     (score_inc)
    );

    // --- 模組四：計分與七段顯示器 ---
    score_hex u_mod4_score (
        .clk_50m   (MAX10_CLK1_50),
        .reset_n   (reset_n),
        .score_inc (score_inc),
		  .game_over (game_over),
        .hex0      (HEX0),
        .hex1      (HEX1),
        .hex2      (HEX2),
        .hex3      (HEX3),
        .hex4      (HEX4),
        .hex5      (HEX5)
    );

    // =========================================================
    // 除錯用 LED 
    // =========================================================
    assign LEDR[0]   = reset_n;
    assign LEDR[1]   = fire_pulse;
    assign LEDR[2]   = score_inc;
    assign LEDR[3]   = game_over;
    assign LEDR[9:4] = 6'b0;

endmodule