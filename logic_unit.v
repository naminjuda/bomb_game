// logic_unit.v
// 두 3비트 이진수와 게이트 타입을 받아서 결과 반환

module logic_unit (
    input  wire [2:0] a,
    input  wire [2:0] b,
    input  wire [2:0] gate_type,   // 0=AND,1=OR,2=XOR,3=NAND,4=NOR
    output reg  [2:0] y
);

    always @(*) begin
        case (gate_type)
            3'd0: y = a & b;            // AND
            3'd1: y = a | b;            // OR
            3'd2: y = a ^ b;            // XOR
            3'd3: y = ~(a & b);         // NAND
            3'd4: y = ~(a | b);         // NOR
            default: y = 3'b000;
        endcase
    end

endmodule
