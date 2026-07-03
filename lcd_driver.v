module lcd_driver (
    input  wire       clk,          // 시스템 클럭
    input  wire       rst_n,

    input  wire [7:0] time_left,    // (현재는 7세그먼트가 시간을 보여주므로 LCD엔 표시 안 함)
    input  wire [2:0] cur_round,    // 현재 라운드
    input  wire       game_clear,   // 성공 신호
    input  wire       game_over,    // 폭발 신호

    output reg        lcd_rs,       // 0:명령, 1:데이터
    output wire       lcd_rw,       // 항상 0 (쓰기 전용)
    output reg        lcd_e,        // Enable 신호
    output reg  [7:0] lcd_data      // 데이터 버스
);

    // --------------------------------------------------------
    // 1. 타이밍 설정 (LCD는 느려서 속도를 맞춰줘야 함)
    // --------------------------------------------------------
    // 25MHz 기준, 약 2ms마다 한 글자씩 처리 (매우 넉넉하게 잡음)
    parameter CNT_MAX = 50_000; 
    reg [19:0] clk_cnt;
    reg        tick; // LCD 동작 트리거

    assign lcd_rw = 1'b0; // 쓰기 모드로 고정

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            clk_cnt <= 0;
            tick <= 0;
        end else begin
            if(clk_cnt >= CNT_MAX) begin
                clk_cnt <= 0;
                tick <= 1;
            end else begin
                clk_cnt <= clk_cnt + 1;
                tick <= 0;
            end
        end
    end

    // --------------------------------------------------------
    // 2. 화면에 띄울 글자 결정 (Combinational Logic)
    // --------------------------------------------------------
    reg [5:0]  state;
    reg [4:0]  char_idx; // 0~31 (윗줄 16자 + 아랫줄 16자)
    reg [7:0]  send_data;

    always @(*) begin
        // 기본값: 공백
        send_data = 8'h20; 

        if (game_over) begin
            // [폭발 상태] WARNING! / BOOM!!
            case(char_idx)
                // 윗줄 (0~15)
                0:send_data=" "; 1:send_data=" "; 2:send_data=" "; 3:send_data="W";
                4:send_data="A"; 5:send_data="R"; 6:send_data="N"; 7:send_data="I";
                8:send_data="N"; 9:send_data="G"; 10:send_data="!"; 11:send_data=" ";
                12:send_data=" "; 13:send_data=" "; 14:send_data=" "; 15:send_data=" ";
                // 아랫줄 (16~31)
                16:send_data=" "; 17:send_data=" "; 18:send_data=" "; 19:send_data=" ";
                20:send_data="B"; 21:send_data="O"; 22:send_data="O"; 23:send_data="M";
                24:send_data="!"; 25:send_data="!"; 26:send_data=" "; 27:send_data=" ";
                28:send_data=" "; 29:send_data=" "; 30:send_data=" "; 31:send_data=" ";
                default: send_data=" ";
            endcase
        end 
        else if (game_clear) begin
            // [성공 상태] MISSION / SUCCESS!!
            case(char_idx)
                // 윗줄
                0:send_data=" "; 1:send_data=" "; 2:send_data=" "; 3:send_data="M";
                4:send_data="I"; 5:send_data="S"; 6:send_data="S"; 7:send_data="I";
                8:send_data="O"; 9:send_data="N"; 10:send_data=" "; 11:send_data=" ";
                12:send_data=" "; 13:send_data=" "; 14:send_data=" "; 15:send_data=" ";
                // 아랫줄
                16:send_data=" "; 17:send_data=" "; 18:send_data=" "; 19:send_data="S";
                20:send_data="U"; 21:send_data="C"; 22:send_data="C"; 23:send_data="E";
                24:send_data="S"; 25:send_data="S"; 26:send_data="!"; 27:send_data="!";
                28:send_data=" "; 29:send_data=" "; 30:send_data=" "; 31:send_data=" ";
                default: send_data=" ";
            endcase
        end 
        else begin
            // [게임 중] BOMB GAME / ROUND: X
            case(char_idx)
                // 윗줄
                0:send_data=" "; 1:send_data=" "; 2:send_data="B"; 3:send_data="O";
                4:send_data="M"; 5:send_data="B"; 6:send_data=" "; 7:send_data="G";
                8:send_data="A"; 9:send_data="M"; 10:send_data="E"; 11:send_data=" ";
                12:send_data=" "; 13:send_data=" "; 14:send_data=" "; 15:send_data=" ";
                // 아랫줄
                16:send_data=" "; 17:send_data=" "; 18:send_data=" "; 19:send_data="R";
                20:send_data="O"; 21:send_data="U"; 22:send_data="N"; 23:send_data="D";
                24:send_data=":"; 25:send_data=" "; 
                // ★ 현재 라운드 숫자 (ASCII 변환: '0' + 숫자)
                26:send_data= 8'h30 + cur_round;
                27:send_data=" "; 28:send_data=" "; 29:send_data=" "; 30:send_data=" "; 31:send_data=" ";
                default: send_data=" ";
            endcase
        end
    end

    // --------------------------------------------------------
    // 3. LCD 제어 상태머신 (초기화 -> 쓰기 반복)
    // --------------------------------------------------------
    // 상태 상수 정의
    localparam S_PWR_DELAY  = 6'd0;
    localparam S_INIT_1     = 6'd1;  // Function Set
    localparam S_INIT_2     = 6'd2;  // Display On
    localparam S_INIT_3     = 6'd3;  // Entry Mode
    localparam S_INIT_4     = 6'd4;  // Clear Display
    
    localparam S_LINE1_CMD  = 6'd10; // 1번째 줄 커서 이동
    localparam S_LINE1_DATA = 6'd11; // 1번째 줄 데이터 쓰기
    localparam S_LINE2_CMD  = 6'd20; // 2번째 줄 커서 이동
    localparam S_LINE2_DATA = 6'd21; // 2번째 줄 데이터 쓰기
    localparam S_IDLE       = 6'd30; // 대기

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            state    <= S_PWR_DELAY;
            lcd_e    <= 0;
            lcd_rs   <= 0;
            lcd_data <= 0;
            char_idx <= 0;
        end else if(tick) begin
            // 2ms마다 한 번씩 실행됨 (LCD 속도에 맞춤)
            lcd_e <= 0; // 평소엔 Low

            case(state)
                // --- 초기화 단계 ---
                S_PWR_DELAY: begin state <= S_INIT_1; end
                S_INIT_1: begin lcd_rs<=0; lcd_data<=8'h38; lcd_e<=1; state <= S_INIT_2; end
                S_INIT_2: begin lcd_rs<=0; lcd_data<=8'h0C; lcd_e<=1; state <= S_INIT_3; end
                S_INIT_3: begin lcd_rs<=0; lcd_data<=8'h06; lcd_e<=1; state <= S_INIT_4; end
                S_INIT_4: begin lcd_rs<=0; lcd_data<=8'h01; lcd_e<=1; state <= S_LINE1_CMD; end
                
                // --- 첫 번째 줄 쓰기 ---
                S_LINE1_CMD: begin 
                    lcd_rs<=0; lcd_data<=8'h80; lcd_e<=1; // 커서 맨 앞으로
                    char_idx <= 0;
                    state <= S_LINE1_DATA; 
                end
                S_LINE1_DATA: begin
                    lcd_rs<=1; lcd_data<=send_data; lcd_e<=1; // 글자 출력
                    if(char_idx >= 15) begin
                        state <= S_LINE2_CMD; // 줄 바꿈
                        char_idx <= 16;       // 인덱스 점프
                    end else begin
                        char_idx <= char_idx + 1;
                        // state 유지
                    end
                end

                // --- 두 번째 줄 쓰기 ---
                S_LINE2_CMD: begin 
                    lcd_rs<=0; lcd_data<=8'hC0; lcd_e<=1; // 커서 두 번째 줄로
                    state <= S_LINE2_DATA; 
                    char_idx <= 16;
                end
                S_LINE2_DATA: begin
                    lcd_rs<=1; lcd_data<=send_data; lcd_e<=1;
                    if(char_idx >= 31) begin
                        state <= S_IDLE; // 다 썼으면 대기
                    end else begin
                        char_idx <= char_idx + 1;
                        // state 유지
                    end
                end

                // --- 반복 (Refresh) ---
                S_IDLE: begin
                    // 계속 갱신하여 상태 변화(Game Over 등)를 반영
                    state <= S_LINE1_CMD; 
                end
                
                default: state <= S_PWR_DELAY;
            endcase
        end else begin
            // tick이 아닐 때는 Enable 신호를 내림 (Pulse 생성)
            lcd_e <= 0;
        end
    end

endmodule