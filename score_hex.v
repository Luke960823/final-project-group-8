module score_hex (
    input  wire       clk_50m,
    input  wire       reset_n,    // 遊戲重置（Active Low）：只歸零當前分數，保留最高分
    input  wire       game_over,  // 來自模組三：0 = 開始前/進行中, 1 = Game Over
    input  wire       score_inc,  // 來自模組三：得分脈衝
    output wire [6:0] hex0,       // 個位數
    output wire [6:0] hex1,       // 十位數
    output wire [6:0] hex2,       // 百位數
    output wire [6:0] hex3,       // 沒用到就全暗
    output wire [6:0] hex4,
    output wire [6:0] hex5
);

    // =========================================================
    // 1. 上升緣偵測 (防止 score_inc 按太久導致分數瞬間暴衝)
    // =========================================================
    reg score_inc_d1;
    wire score_pulse;

    always @(posedge clk_50m or negedge reset_n) begin
        if (!reset_n)
            score_inc_d1 <= 1'b0;
        else
            score_inc_d1 <= score_inc;
    end
    assign score_pulse = score_inc & (~score_inc_d1);

    // =========================================================
    // 2. 當前分數 (BCD：個、十、百位，範圍 000 ~ 999)
    // =========================================================
    reg [3:0] curr_ones, curr_tens, curr_hund;

    always @(posedge clk_50m or negedge reset_n) begin
        if (!reset_n) begin
            curr_ones <= 4'd0;
            curr_tens <= 4'd0;
            curr_hund <= 4'd0;
        end else if (score_pulse && !game_over) begin
            if (curr_ones == 4'd9) begin
                curr_ones <= 4'd0;
                if (curr_tens == 4'd9) begin
                    curr_tens <= 4'd0;
                    if (curr_hund < 4'd9)
                        curr_hund <= curr_hund + 4'd1;
                end else begin
                    curr_tens <= curr_tens + 4'd1;
                end
            end else begin
                curr_ones <= curr_ones + 4'd1;
            end
        end
    end

    // =========================================================
    // 3. 歷史最高分 (不接 reset_n，按重開鍵時才會保留最高分)
    // =========================================================
    reg [3:0] high_ones = 4'd0;
    reg [3:0] high_tens = 4'd0;
    reg [3:0] high_hund = 4'd0;

    // 把三個 4-bit 拼起來直接比大小（BCD 拼起來比大小完全正確）
    always @(posedge clk_50m) begin
        if ({curr_hund, curr_tens, curr_ones} > {high_hund, high_tens, high_ones}) begin
            high_ones <= curr_ones;
            high_tens <= curr_tens;
            high_hund <= curr_hund;
        end
    end

    // =========================================================
    // 4. 顯示切換：Game Over 顯示最高分，其餘顯示當前分數
    // =========================================================
    wire [3:0] disp_ones = game_over ? high_ones : curr_ones;
    wire [3:0] disp_tens = game_over ? high_tens : curr_tens;
    wire [3:0] disp_hund = game_over ? high_hund : curr_hund;

    // =========================================================
    // 5. 七段顯示器解碼 (DE10-Lite 為 Active Low：0 亮、1 暗)
    // =========================================================
    assign hex0 = bcd_to_7seg(disp_ones);
    assign hex1 = bcd_to_7seg(disp_tens);
    assign hex2 = bcd_to_7seg(disp_hund);

    // HEX3 ~ HEX5 暫時關閉（全輸出 1 代表全暗）
    assign hex3 = 7'b111_1111;
    assign hex4 = 7'b111_1111;
    assign hex5 = 7'b111_1111;

    function [6:0] bcd_to_7seg;
        input [3:0] bcd;
        begin
            case (bcd)
                4'd0: bcd_to_7seg = 7'b100_0000; // 0
                4'd1: bcd_to_7seg = 7'b111_1001; // 1
                4'd2: bcd_to_7seg = 7'b010_0100; // 2
                4'd3: bcd_to_7seg = 7'b011_0000; // 3
                4'd4: bcd_to_7seg = 7'b001_1001; // 4
                4'd5: bcd_to_7seg = 7'b001_0010; // 5
                4'd6: bcd_to_7seg = 7'b000_0010; // 6
                4'd7: bcd_to_7seg = 7'b111_1000; // 7
                4'd8: bcd_to_7seg = 7'b000_0000; // 8
                4'd9: bcd_to_7seg = 7'b001_0000; // 9
                default: bcd_to_7seg = 7'b111_1111; // 全暗
            endcase
        end
    endfunction

endmodule