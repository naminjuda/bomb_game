// game_fsm.v
// 전체 게임 흐름을 제어하는 FSM
// - IDLE에서 LFSR 계속 돌려서 시작 타이밍마다 랜덤 문제
// - SHOW: [숫자 -> 게이트(Color) -> 숫자 -> ...] 순서로 출력
// - INPUT: DIP 스위치에서 "이번에 바뀐 핀 하나"만 보고 정답 체크

module game_fsm (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        sec_tick,         // 1초 펄스
    input  wire        start_btn,        // 게임 시작 버튼
    input  wire        reset_btn,        // 전체 리셋 버튼
    input  wire [7:0]  dip_sw,           // DIP 스위치 8개 (각각 0~7에 대응)
    input  wire [7:0]  time_left,        // 남은 시간
    input  wire        time_up,          // 타임업 신호

    // 랜덤 모듈 입력 (rand_lfsr 모듈에서 연결됨)
    input  wire [2:0]  rand_num_in,
    input  wire [2:0]  rand_gate_in,

    // rand_lfsr 제어
    output reg         rand_next,        // 1이면 난수 생성기 다음 값으로 넘김

    // timer_core 제어
    output reg         timer_start,
    output reg         apply_penalty,
    output reg  [7:0]  penalty_value,

    // IO용 출력
    output reg  [2:0]  show_num,         // 표시할 숫자
    output reg  [2:0]  show_gate,        // 표시할 게이트 (Color LED)
    output reg         show_num_en,      // 숫자 LED 켜기 신호
    output reg         show_gate_en,     // 게이트 LED 켜기 신호
    output reg  [2:0]  cur_round,        // 현재 라운드
    output reg         play_snd_success,
    output reg         play_snd_fail,
    output reg         play_snd_explode,
    output reg         play_snd_tick,
    output reg         game_clear,
    output reg         game_over
);

    // 상태 인코딩
    parameter S_IDLE       = 4'd0;
    parameter S_INIT       = 4'd1;
    parameter S_SHOW       = 4'd2;
    parameter S_INPUT      = 4'd3;
    parameter S_CHECK      = 4'd4;
    parameter S_CORRECT    = 4'd5;
    parameter S_WRONG      = 4'd6;
    parameter S_PENALTY    = 4'd7;
    parameter S_NEXT_ROUND = 4'd8;
    parameter S_CLEAR      = 4'd9;
    parameter S_EXPLODE    = 4'd10;

    reg [3:0] state, next_state;

    // 라운드별 파라미터 (숫자 개수, 게이트 개수)
    wire [2:0] num_count;
    wire [2:0] gate_count;

    round_param U_PARAM (
        .round_idx (cur_round),
        .num_count (num_count),
        .gate_count(gate_count)
    );

    // 문제를 저장할 레지스터 (숫자 4개, 게이트 3개 최대)
    reg [2:0] n0, n1, n2, n3;
    reg [2:0] g0, g1, g2;

    // SHOW 단계 카운터 (몇 번째 정보를 보여주는지 0,1,2...)
    reg [3:0] show_step;

    // INIT 단계에서 난수를 순서대로 채우기 위한 시퀀스 카운터
    reg [2:0] init_seq;

    // 정답 계산 모듈
    wire [2:0] correct_result;
    logic_calc U_CALC (
        .n0(n0), .n1(n1), .n2(n2), .n3(n3),
        .g0(g0), .g1(g1), .g2(g2),
        .num_count(num_count),
        .result(correct_result)
    );

    // 플레이어가 선택한 "답 번호"(0~7)
    reg [2:0] player_value;

    // 직전 DIP 상태(8비트) 저장용
    reg [7:0] prev_dip;

    // 이번 사이클에서 바뀐 비트들 (1이면 해당 스위치가 ON<->OFF 토글됨)
    wire [7:0] dip_diff = dip_sw ^ prev_dip;

    // dip_diff에서 1이 된 비트 위치 → 이번에 바뀐 스위치 인덱스(0~7)
    reg [2:0] changed_idx;

    // dip_diff → changed_idx 디코딩
    always @(*) begin
        case (dip_diff)
            8'b0000_0001: changed_idx = 3'd0; // 1번 스위치 변화 → 값 0
            8'b0000_0010: changed_idx = 3'd1;
            8'b0000_0100: changed_idx = 3'd2;
            8'b0000_1000: changed_idx = 3'd3;
            8'b0001_0000: changed_idx = 3'd4;
            8'b0010_0000: changed_idx = 3'd5;
            8'b0100_0000: changed_idx = 3'd6;
            8'b1000_0000: changed_idx = 3'd7; // 8번 스위치 변화 → 값 7
            default:      changed_idx = 3'd0; // (0 또는 여러 개 바뀐 경우는 0으로)
        endcase
    end

    // -------------------------------------------------
    // 순차 회로 (State Update & Registers)
    // -------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= S_IDLE;
            cur_round    <= 3'd1;
            show_step    <= 4'd0;
            init_seq     <= 3'd0;
            n0 <= 3'd0; n1 <= 3'd0; n2 <= 3'd0; n3 <= 3'd0;
            g0 <= 3'd0; g1 <= 3'd0; g2 <= 3'd0;
            player_value <= 3'd0;
            prev_dip     <= 8'd0;
        end else begin
            if (reset_btn) begin
                state     <= S_IDLE;
                cur_round <= 3'd1;
                show_step <= 4'd0;
                init_seq  <= 3'd0;
                // 리셋 시점 DIP 상태를 기준으로 잡음
                prev_dip  <= dip_sw;
            end else begin
                state <= next_state;

                // 상태별 레지스터 동작 정의
                case (state)
                    S_INIT: begin
                        // 난수를 매 클럭마다 하나씩 레지스터에 로드
                        init_seq <= init_seq + 1'b1;
                        case (init_seq)
                            3'd0: begin n0 <= rand_num_in; g0 <= rand_gate_in; end
                            3'd1: begin n1 <= rand_num_in; g1 <= rand_gate_in; end
                            3'd2: begin n2 <= rand_num_in; g2 <= rand_gate_in; end
                            3'd3: begin n3 <= rand_num_in; end 
                            default: ;
                        endcase
                        show_step <= 4'd0;
                    end

                    S_SHOW: begin
                        init_seq <= 3'd0; // 초기화
                        // 1초마다 다음 단계(숫자 or 게이트) 보여주기
                        if (sec_tick) begin
                            show_step <= show_step + 1'b1;
                        end
                    end
                    
                    S_INPUT: begin
                        // DIP 값이 바뀐 경우에만, 그 핀의 인덱스를 player_value에 저장
                        if (dip_diff != 8'b0) begin
                            player_value <= changed_idx;
                        end
                        // 항상 현재 DIP 상태를 prev_dip에 업데이트 (변화 감지 기준점)
                        prev_dip <= dip_sw;
                    end

                    S_NEXT_ROUND: begin
                        show_step <= 4'd0;
                        init_seq  <= 3'd0;
                        // 라운드 증가 (최대 5라운드)
                        if (cur_round < 3'd5)
                            cur_round <= cur_round + 1'b1;
                        // 새 라운드 진입 시점의 DIP 상태를 기준으로 초기화
                        prev_dip <= dip_sw;
                    end
                    
                    S_PENALTY: begin
                        // 패널티 주고 다시 SHOW로 갈 때
                        // 문제를 처음부터 다시 보여주기 위해 show_step 리셋
                        show_step <= 4'd0;
                    end
                    
                    default: begin
                        init_seq <= 3'd0;
                    end
                endcase
            end
        end
    end

    // -------------------------------------------------
    // 조합 회로 (Next State Logic & Output Logic)
    // -------------------------------------------------
    always @(*) begin
        // 기본값 초기화
        next_state        = state;
        rand_next         = 1'b0;
        timer_start       = 1'b0;
        apply_penalty     = 1'b0;
        penalty_value     = 8'd0;
        show_num          = 3'd0;
        show_gate         = 3'd0;
        show_num_en       = 1'b0;
        show_gate_en      = 1'b0;
        play_snd_success  = 1'b0;
        play_snd_fail     = 1'b0;
        play_snd_explode  = 1'b0;
        play_snd_tick     = 1'b0;
        game_clear        = 1'b0;
        game_over         = 1'b0;

        // 10초 이하 틱틱 경고음
        if (time_left <= 8'd10 && time_left != 8'd0)
            play_snd_tick = 1'b1;

        // ★ [수정 1] 시간 초과 시 소리 즉시 출력 (상태 넘어가기 전이라도)
        // IDLE이나 CLEAR 상태가 아닐 때 시간이 0이면 폭발음 켜기
        if (time_up && (state != S_IDLE) && (state != S_CLEAR)) begin
            play_snd_explode = 1'b1;
        end

        case (state)
            S_IDLE: begin
                rand_next = 1'b1; 
                if (start_btn) next_state = S_INIT;
            end

            S_INIT: begin
                timer_start = 1'b1; 
                rand_next   = 1'b1; 
                if (init_seq >= 3'd4) next_state = S_SHOW;
            end

            S_SHOW: begin
                if (show_step[0] == 1'b0) begin 
                    show_num_en = 1'b1;
                    case (show_step[3:1]) 
                        3'd0: show_num = n0;
                        3'd1: show_num = n1;
                        3'd2: show_num = n2;
                        3'd3: show_num = n3;
                        default: show_num = 3'd0;
                    endcase
                end else begin
                    show_gate_en = 1'b1;
                    case (show_step[3:1]) 
                        3'd0: show_gate = g0;
                        3'd1: show_gate = g1;
                        3'd2: show_gate = g2;
                        default: show_gate = 3'd0;
                    endcase
                end
                
                if (show_step >= (num_count + gate_count))
                    next_state = S_INPUT;
            end

            S_INPUT: begin
                if (dip_diff != 8'b0) next_state = S_CHECK;
                else next_state = S_INPUT;
            end

            S_CHECK: begin
                if (player_value == correct_result) next_state = S_CORRECT;
                else next_state = S_WRONG;
            end

            S_CORRECT: begin
                play_snd_success = 1'b1;
                if (cur_round == 3'd5) next_state = S_CLEAR;
                else next_state = S_NEXT_ROUND;
            end

            S_WRONG: begin
                play_snd_fail = 1'b1;
                next_state    = S_PENALTY;
            end

            S_PENALTY: begin
                apply_penalty = 1'b1;
                if (cur_round <= 2)      penalty_value = 8'd5;
                else if (cur_round <= 4) penalty_value = 8'd7;
                else                     penalty_value = 8'd10;

                // 여기는 원래 코드가 있어서 time_up 체크가 되던 부분
                if (time_up) next_state = S_EXPLODE;
                else next_state = S_SHOW; 
            end

            S_NEXT_ROUND: begin
                next_state = S_INIT; 
            end

            S_CLEAR: begin
                game_clear = 1'b1;
                if (reset_btn) next_state = S_IDLE;
            end

            S_EXPLODE: begin
                game_over        = 1'b1;
                play_snd_explode = 1'b1;
                if (reset_btn) next_state = S_IDLE;
            end

            default: next_state = S_IDLE;
        endcase

        // ★ [수정 2] 강제 상태 전이 (Override)
        // 위 case문에서 next_state가 무엇으로 결정되었든 간에,
        // 시간이 다 됐으면(time_up) 무조건 폭발(S_EXPLODE)로 보냄
        if (time_up && (state != S_IDLE) && (state != S_CLEAR) && (state != S_EXPLODE)) begin
            next_state = S_EXPLODE;
        end
    end
endmodule
