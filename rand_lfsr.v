// rand_lfsr.v
// (수정사항: 색상 확률 분포 개선, 숫자와 색상의 비트 구간 분리)

module rand_lfsr (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       next,        // 새로운 값 뽑을 때 1로 펄스
    output reg  [2:0] rand_num,    // 0~7 (숫자)
    output reg  [2:0] gate_type    // 0~4 (색상)
);

    reg [7:0] lfsr; // 8비트 LFSR

    // LFSR 갱신 (Shift Register)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            lfsr <= 8'hA5; // 초기 시드 값
        end else if (next) begin
            // Tap 위치 변경으로 랜덤성 향상
            lfsr <= {lfsr[6:0], lfsr[7] ^ lfsr[5] ^ lfsr[4] ^ lfsr[3]};
        end
    end

    // 출력 매핑
    always @(*) begin
        // 1. 숫자는 하위 3비트 사용 [2:0]
        rand_num = lfsr[2:0];

        // 2. 색상(게이트)은 상위 3비트 사용 [7:5] (숫자와 상관관계 끊기 위해)
        // 확률을 골고루 섞기 위해 매핑 변경
        case (lfsr[7:5])
            3'd0: gate_type = 3'd0; // Red
            3'd1: gate_type = 3'd1; // Blue
            3'd2: gate_type = 3'd2; // Green
            3'd3: gate_type = 3'd3; // Yellow
            3'd4: gate_type = 3'd4; // White
            
            // 남는 경우의 수(5,6,7)를 다시 앞의 색들에 분배
            3'd5: gate_type = 3'd0; // Red (한 번 더)
            3'd6: gate_type = 3'd1; // Blue (한 번 더)
            default: gate_type = 3'd2; // Green (한 번 더)
        endcase
    end

endmodule