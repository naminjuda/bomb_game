// clk_div_1hz.v
// 보드 기본 클럭을 1Hz 펄스로 나누는 분주기
// sec_tick: 1초에 한 번, 한 클럭 동안 1이 되는 펄스

module clk_div_1hz (
    input  wire clk,      // 보드 기본 클럭 (예: 50MHz)
    input  wire rst_n,    // active-low reset
    output reg  sec_tick  // 1Hz 펄스
);

    // 보드 클럭 주파수 (Hz)
    // 50MHz 보드면 50_000_000, 100MHz면 100_000_000으로 바꾸면 됨
    parameter CLK_FREQ = 50_000_000;
    parameter TARGET_HZ = 1;

    // 나눌 카운트 최대값 = (클럭 주파수 / 목표Hz) - 1
    localparam integer DIV_MAX = (CLK_FREQ / TARGET_HZ) - 1;

    reg [31:0] cnt;   // 충분히 큰 32비트 카운터

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt      <= 32'd0;
            sec_tick <= 1'b0;
        end else begin
            if (cnt == DIV_MAX) begin
                cnt      <= 32'd0;
                sec_tick <= 1'b1;   // 이 클럭에서만 1
            end else begin
                cnt      <= cnt + 1'b1;
                sec_tick <= 1'b0;
            end
        end
    end

endmodule
