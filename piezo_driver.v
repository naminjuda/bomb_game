module piezo_driver (
    input  wire clk,
    input  wire rst_n,
    input  wire snd_success,    // 라운드 클리어 (도-미-솔)
    input  wire snd_game_clear, // ★ 5라운드 올 클리어 (빠바바밤-빠밤!)
    input  wire snd_fail,       // 실패
    input  wire snd_explode,    // 폭발 (삐삐삐!)
    input  wire snd_tick,       // 타이머 틱틱
    output reg  piezo_out
);
    // -----------------------------------------
    // ★ 보드 클럭
    // -----------------------------------------
    parameter CLK_FREQ   = 25_000_000; 

    // -----------------------------------------
    // 주파수 설정
    // -----------------------------------------
    parameter NOTE_DO      = 523;   // 5옥타브 도 (중간음)
    parameter NOTE_MI      = 659;   // 5옥타브 미
    parameter NOTE_SOL     = 784;   // 5옥타브 솔
    parameter NOTE_HIGH_DO = 1046;  // 6옥타브 도 (높은음)

    parameter ALARM_FREQ   = 3000;  // 폭발음 (3kHz)
    parameter FAIL_FREQ    = 200;   // 실패음
    parameter TICK_TONE    = 1000;  // 틱 소리

    // -----------------------------------------
    // 분주비 계산
    // -----------------------------------------
    localparam integer DO_DIV      = CLK_FREQ / (NOTE_DO  * 2);
    localparam integer MI_DIV      = CLK_FREQ / (NOTE_MI  * 2);
    localparam integer SOL_DIV     = CLK_FREQ / (NOTE_SOL * 2);
    localparam integer HIGH_DO_DIV = CLK_FREQ / (NOTE_HIGH_DO * 2);
    
    localparam integer ALARM_DIV   = CLK_FREQ / (ALARM_FREQ * 2);
    localparam integer FAIL_DIV    = CLK_FREQ / (FAIL_FREQ * 2);
    localparam integer TICK_DIV    = CLK_FREQ / (TICK_TONE * 2);

    // -----------------------------------------
    // 지속 시간 설정
    // -----------------------------------------
    localparam integer SUCCESS_DUR = CLK_FREQ * 6 / 10; // 0.6초 (라운드 성공)
    localparam integer CLEAR_DUR   = CLK_FREQ * 15 / 10; // 1.5초 (게임 클리어 팡파레)
    localparam integer FAIL_DUR    = CLK_FREQ / 2;      
    localparam integer TICK_DUR    = CLK_FREQ / 20;     
    localparam integer ALARM_BEAT_DUR = CLK_FREQ / 10;  // 폭발 비트 속도

    // -----------------------------------------
    // 상태 정의
    // -----------------------------------------
    localparam S_IDLE       = 3'd0;
    localparam S_SUCCESS    = 3'd1; // 라운드 성공
    localparam S_FAIL       = 3'd2;
    localparam S_EXPLODE    = 3'd3;
    localparam S_GAME_CLEAR = 3'd4; // ★ 게임 전체 클리어

    reg [2:0] state;
    reg [31:0] cnt;
    reg [31:0] dur_cnt;
    reg [31:0] target_div; 

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            piezo_out <= 1'b0;
            state     <= S_IDLE;
            cnt       <= 32'd0;
            dur_cnt   <= 32'd0;
        end else begin
            case (state)
                S_IDLE: begin
                    // 우선순위: 폭발 > 게임클리어 > 라운드성공 > 실패 > 틱
                    if (snd_explode) begin
                        state <= S_EXPLODE;
                        cnt <= 0; dur_cnt <= 0;
                    end
                    else if (snd_game_clear) begin // ★ 게임 클리어 신호 감지
                        state <= S_GAME_CLEAR;
                        cnt <= 0; dur_cnt <= 0;
                    end
                    else if (snd_success) begin
                        state <= S_SUCCESS;
                        cnt <= 0; dur_cnt <= 0;
                    end
                    else if (snd_fail) begin
                        state <= S_FAIL;
                        cnt <= 0; dur_cnt <= 0;
                    end
                    else if (snd_tick) begin
                        if (dur_cnt < TICK_DUR) begin
                            dur_cnt <= dur_cnt + 1;
                            if (cnt >= TICK_DIV) begin
                                cnt <= 32'd0;
                                piezo_out <= ~piezo_out;
                            end else cnt <= cnt + 1;
                        end else piezo_out <= 1'b0;
                    end 
                    else begin
                        dur_cnt <= 0; piezo_out <= 1'b0; cnt <= 32'd0;
                    end
                end

                // 1. 라운드 성공 (기존 유지): 도-미-솔
                S_SUCCESS: begin
                    if (dur_cnt >= SUCCESS_DUR) begin
                        state <= S_IDLE;
                        dur_cnt <= 0;
                        piezo_out <= 0;
                    end else begin
                        dur_cnt <= dur_cnt + 1;
                        if (dur_cnt < SUCCESS_DUR / 3)      target_div = DO_DIV;
                        else if (dur_cnt < (SUCCESS_DUR / 3) * 2) target_div = MI_DIV;
                        else                                target_div = SOL_DIV;

                        if (cnt >= target_div) begin
                            cnt <= 32'd0;
                            piezo_out <= ~piezo_out;
                        end else cnt <= cnt + 1;
                    end
                    if (snd_explode) state <= S_EXPLODE; 
                end

                // 2. ★ 게임 전체 클리어 (빠바바밤-빠-밤!)
                S_GAME_CLEAR: begin
                    if (dur_cnt >= CLEAR_DUR) begin
                        state <= S_IDLE;
                        dur_cnt <= 0;
                        piezo_out <= 0;
                    end else begin
                        dur_cnt <= dur_cnt + 1;
                        
                        // 시간대별 음계 설정 (전체 1.5초 기준)
                        // 빠(솔)-바(솔)-바(솔)-밤(도) -- 빠(솔)-밤(높은도)
                        if (dur_cnt < CLK_FREQ/10)           target_div = SOL_DIV; // 0.0~0.1: 솔
                        else if (dur_cnt < CLK_FREQ*2/10)    target_div = SOL_DIV; // 0.1~0.2: 솔
                        else if (dur_cnt < CLK_FREQ*3/10)    target_div = SOL_DIV; // 0.2~0.3: 솔
                        else if (dur_cnt < CLK_FREQ*7/10)    target_div = DO_DIV;  // 0.3~0.7: 도 (길게)
                        else if (dur_cnt < CLK_FREQ*9/10)    target_div = SOL_DIV; // 0.7~0.9: 솔 (짧게)
                        else                                 target_div = HIGH_DO_DIV; // 0.9~1.5: 높은도 (길게)

                        // 음 재생 (짧은 스타카토 느낌을 주기 위해 각 구간 끝자락에 살짝 끊어줌)
                        // 여기서는 간단하게 연속 재생으로 구현
                        if (cnt >= target_div) begin
                            cnt <= 32'd0;
                            piezo_out <= ~piezo_out;
                        end else cnt <= cnt + 1;
                    end
                    if (snd_explode) state <= S_EXPLODE;
                end

                // 3. 실패 (낮은 웅~)
                S_FAIL: begin
                    if (dur_cnt >= FAIL_DUR) state <= S_IDLE;
                    else begin
                        dur_cnt <= dur_cnt + 1;
                        if (cnt >= FAIL_DIV) begin
                            cnt <= 32'd0;
                            piezo_out <= ~piezo_out;
                        end else cnt <= cnt + 1;
                    end
                    if (snd_explode) state <= S_EXPLODE;
                end

                // 4. 폭발 (높은음 삐삐삐!)
                S_EXPLODE: begin
                    dur_cnt <= dur_cnt + 1;
                    if ((dur_cnt % ALARM_BEAT_DUR) < (ALARM_BEAT_DUR / 2)) begin
                        if (cnt >= ALARM_DIV) begin
                            cnt <= 32'd0;
                            piezo_out <= ~piezo_out;
                        end else cnt <= cnt + 1;
                    end else begin
                        piezo_out <= 1'b0;
                        cnt <= 0;
                    end
                    if (!snd_explode) begin 
                        state <= S_IDLE;
                        dur_cnt <= 0;
                    end
                end
            endcase
        end
    end
endmodule