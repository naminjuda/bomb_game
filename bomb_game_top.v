// bomb_game_top.v
// - Full Color LED: 4개를 개별 제어 (fc_r/g/b 4비트)
// - DIP 8개를 그대로 FSM으로 전달, FSM 안에서 "변경된 스위치"만 보고 정답 체크

module bomb_game_top (
    input  wire        clk,
    input  wire        btn_start,
    input  wire        btn_reset,
    input  wire [7:0]  dip_sw,
    output wire [2:0]  led_num,
    
    // Full Color LED: 4개를 개별 제어하기 위해 4비트로 선언
    output wire [3:0]  fc_r,   // Red LED 0~3
    output wire [3:0]  fc_g,   // Green LED 0~3
    output wire [3:0]  fc_b,   // Blue LED 0~3
    
    output wire [7:0] seg_com,  // 추가: 보드 핀에 연결
    output wire [7:0] seg_data,  // 추가: 보드 핀에 연결

    output wire        piezo_out,
    output wire        lcd_rs,
    output wire        lcd_rw,
    output wire        lcd_e,
    output wire [7:0]  lcd_data
);

    wire rst_n   = ~btn_reset;
    wire sec_tick;

    //-------------------------------------------------
    // 1Hz 생성기
    //-------------------------------------------------
    clk_div_1hz U_DIV (
        .clk(clk),
        .rst_n(rst_n),
        .sec_tick(sec_tick)
    );
    
    

    //-------------------------------------------------
    // Timer (High Resolution)
    //-------------------------------------------------
    wire [7:0] time_left; // FSM으로 가는 '초' 정보
    wire [3:0] sec_10, sec_1, cs_10, cs_1; // 디스플레이용

    timer_core U_TIMER (
        .clk(clk), .rst_n(rst_n), 
        .start(timer_start),
        .apply_penalty(apply_penalty), .penalty_value(penalty_value),
        .game_clear(game_clear),
        
        .time_left_sec(time_left), // FSM 연결
        .time_up(time_up),         // FSM 연결
        .warning_10s(warning_10s), // FSM 연결 (틱틱 소리용)

        // 디스플레이 연결용 출력
        .sec_10(sec_10), .sec_1(sec_1),
        .cs_10(cs_10),   .cs_1(cs_1)
    );

    //-------------------------------------------------
    // 7-Segment Driver
    //-------------------------------------------------
    seven_seg_driver U_SEG (
        .clk(clk), .rst_n(rst_n),
        // 왼쪽 4자리는 0으로 채우거나 라운드 수 표시 가능
        .digit_7(4'd0), .digit_6(4'd0), .digit_5(4'd0), .digit_4(4'd0), 
        
        // 오른쪽 4자리에 타이머 연결 (분:초 대신 초.00 형태로 표시)
        // 예: 59.99 (초 10단위, 초 1단위 . 0.1초, 0.01초)
        .digit_3(sec_10), 
        .digit_2(sec_1), 
        .digit_1(cs_10), 
        .digit_0(cs_1),
        
        .seg_com(seg_com),
        .seg_data(seg_data)
    );

    //-------------------------------------------------
    // LFSR (랜덤 생성)
    //-------------------------------------------------
    wire       rand_next;
    wire [2:0] rand_num;
    wire [2:0] rand_gate;

    rand_lfsr U_LFSR (
        .clk(clk), .rst_n(rst_n),
        .next(rand_next),
        .rand_num(rand_num),
        .gate_type(rand_gate)
    );

    //-------------------------------------------------
    // FSM
    //-------------------------------------------------
    wire [2:0] show_num;
    wire [2:0] show_gate;
    wire       show_num_en, show_gate_en;
    wire [2:0] cur_round;
    wire       play_snd_success, play_snd_fail, play_snd_explode, play_snd_tick;
    wire       game_clear, game_over;

    game_fsm U_FSM (
        .clk(clk), .rst_n(rst_n), .sec_tick(sec_tick),
        .start_btn(btn_start), .reset_btn(btn_reset),

        // ★ DIP 8비트를 그대로 FSM에 전달
        .dip_sw(dip_sw),

        .time_left(time_left), .time_up(time_up),
        
        // LFSR -> FSM 연결
        .rand_num_in(rand_num),
        .rand_gate_in(rand_gate),
        .rand_next(rand_next),

        .timer_start(timer_start),
        .apply_penalty(apply_penalty), .penalty_value(penalty_value),
        .show_num(show_num), .show_gate(show_gate),
        .show_num_en(show_num_en), .show_gate_en(show_gate_en),
        .cur_round(cur_round),
        .play_snd_success(play_snd_success),
        .play_snd_fail(play_snd_fail),
        .play_snd_explode(play_snd_explode),
        .play_snd_tick(play_snd_tick),
        .game_clear(game_clear), .game_over(game_over)
    );

    //-------------------------------------------------
    // 숫자 출력용 LED (3비트)
    //-------------------------------------------------
    assign led_num = (show_num_en) ? show_num : 3'b000;

    //-------------------------------------------------
    // Full Color LED 제어 로직 (색 ↔ 논리 연산 매칭)
    //-------------------------------------------------
    reg r_reg, g_reg, b_reg;

    always @(*) begin
        r_reg = 1'b0;
        g_reg = 1'b0;
        b_reg = 1'b0;

        if (show_gate_en) begin
            case (show_gate)
                3'd0: r_reg = 1'b1;                         // AND: Red
                3'd1: b_reg = 1'b1;                         // OR: Blue
                3'd2: g_reg = 1'b1;                         // XOR: Green
                3'd3: begin r_reg = 1'b1; g_reg = 1'b1; end // NAND: Yellow (R+G)
                3'd4: begin r_reg = 1'b1; g_reg = 1'b1; b_reg = 1'b1; end // NOR: White (R+G+B)
                default: begin end
            endcase
        end
    end

    // 4개의 Full Color LED가 모두 같은 색으로 켜지도록 신호 복제
    assign fc_r = {4{r_reg}};
    assign fc_g = {4{g_reg}};
    assign fc_b = {4{b_reg}};

    // -----------------------------------------------------------
    // ★ 틱틱 소리 리듬 만들기 (점점 빨라지게!)
    // -----------------------------------------------------------
    wire fast_tick_pulse;
    
    // 설명: 
    // 1. warning_10s가 켜져 있을 때만 작동
    // 2. 남은 시간이 5초보다 많으면(6~9초): 0.5초마다 (cs_10이 0 또는 5일 때)
    // 3. 남은 시간이 5초 이하라면(0~5초): 0.2초마다 (cs_10이 짝수일 때 0,2,4,6,8) -> 엄청 급박함!
    
    assign fast_tick_pulse = warning_10s && (
        (time_left > 5) ? (cs_10 == 0 || cs_10 == 5) : (cs_10[0] == 1'b0)
    );
    
    //-------------------------------------------------
    // 사운드 / LCD 드라이버
    //-------------------------------------------------
    piezo_driver U_PIEZO (
        .clk(clk), .rst_n(rst_n),
        .snd_success(play_snd_success),
        .snd_game_clear(game_clear),
        .snd_fail(play_snd_fail),
        .snd_explode(play_snd_explode),
        .snd_tick(fast_tick_pulse),
        .piezo_out(piezo_out)
    );


    lcd_driver U_LCD (
        .clk(clk), .rst_n(rst_n),
        .time_left(time_left), .cur_round(cur_round),
        .game_clear(game_clear), .game_over(game_over),
        .lcd_rs(lcd_rs), .lcd_rw(lcd_rw), .lcd_e(lcd_e), .lcd_data(lcd_data)
    );

endmodule
