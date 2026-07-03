// round_param.v
// round(1~5)에 따라 숫자/게이트 개수 결정

module round_param (
    input  wire [2:0] round_idx,   // 1~5
    output reg  [2:0] num_count,   // 2,3,4
    output reg  [2:0] gate_count   // 1,2,3
);
    always @(*) begin
        case (round_idx)
            3'd1,
            3'd2: begin
                num_count  = 3'd2;
                gate_count = 3'd1;
            end
            3'd3,
            3'd4: begin
                num_count  = 3'd3;
                gate_count = 3'd2;
            end
            3'd5: begin
                num_count  = 3'd4;
                gate_count = 3'd3;
            end
            default: begin
                num_count  = 3'd2;
                gate_count = 3'd1;
            end
        endcase
    end
endmodule
