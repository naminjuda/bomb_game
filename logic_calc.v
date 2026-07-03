// logic_calc.v
// 최대 4개의 숫자와 3개의 게이트를 받아서 순차적으로 연산
// num_count에 따라 연산 깊이 결정
//
// num_count = 2: result = G0(N0, N1)
// num_count = 3: result = G1( G0(N0, N1), N2 )
// num_count = 4: result = G2( G1( G0(N0,N1), N2 ), N3 )

module logic_calc (
    input  wire [2:0] n0,
    input  wire [2:0] n1,
    input  wire [2:0] n2,
    input  wire [2:0] n3,
    input  wire [2:0] g0,
    input  wire [2:0] g1,
    input  wire [2:0] g2,
    input  wire [2:0] num_count,   // 2,3,4 중 하나 사용
    output reg  [2:0] result
);

    wire [2:0] y01;
    wire [2:0] y012;
    wire [2:0] y0123;

    // 단계별 연산
    logic_unit U0 (.a(n0), .b(n1), .gate_type(g0), .y(y01));
    logic_unit U1 (.a(y01), .b(n2), .gate_type(g1), .y(y012));
    logic_unit U2 (.a(y012), .b(n3), .gate_type(g2), .y(y0123));

    always @(*) begin
        case (num_count)
            3'd2: result = y01;
            3'd3: result = y012;
            3'd4: result = y0123;
            default: result = 3'b000;
        endcase
    end

endmodule
