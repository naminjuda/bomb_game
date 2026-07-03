module seven_seg_driver (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [3:0] digit_7, 
    input  wire [3:0] digit_6,
    input  wire [3:0] digit_5,
    input  wire [3:0] digit_4,
    input  wire [3:0] digit_3, // 분 (1의 자리)
    input  wire [3:0] digit_2, // 초 (10의 자리)
    input  wire [3:0] digit_1, // 초 (1의 자리)
    input  wire [3:0] digit_0, // 가장 오른쪽 (0.01초 단위)
    
    output reg [7:0]  seg_com, 
    output reg [7:0]  seg_data 
);

    parameter SCAN_DIV = 2500; 
    reg [15:0] scan_cnt;
    reg [2:0]  scan_idx; 

    reg [3:0] cur_digit_val;
    reg       cur_dot;

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            scan_cnt <= 0;
            scan_idx <= 0;
        end else begin
            if(scan_cnt >= SCAN_DIV) begin
                scan_cnt <= 0;
                scan_idx <= scan_idx + 1;
            end else begin
                scan_cnt <= scan_cnt + 1;
            end
        end
    end

    // ★ 수정된 부분: 앞쪽 4개(0~3) 매핑 순서 반전
    // 기존: 0->digit_0 (0.01초) ... 
    // 변경: 0->digit_3 (10초) ... 
    always @(*) begin
        seg_com = 8'hFF; // 1로 초기화 (Active Low Off)
        case(scan_idx)
            // 앞쪽 4개 (0,1,2,3) 순서를 뒤집어서 매핑
            // [10초] [1초] [0.1초] [0.01초] 순서로 나오게 설정
            3'd0: begin seg_com = ~(8'h01); cur_digit_val = digit_3; cur_dot = 0; end // seg_com[0]에 10초(digit_3)
            3'd1: begin seg_com = ~(8'h02); cur_digit_val = digit_2; cur_dot = 1; end // seg_com[1]에 1초 (점)
            3'd2: begin seg_com = ~(8'h04); cur_digit_val = digit_1; cur_dot = 0; end // seg_com[2]에 0.1초
            3'd3: begin seg_com = ~(8'h08); cur_digit_val = digit_0; cur_dot = 0; end // seg_com[3]에 0.01초
            
            // 뒤쪽 4개는 그대로 두거나 필요하면 사용 (현재는 0으로 둠)
            3'd4: begin seg_com = ~(8'h10); cur_digit_val = digit_4; cur_dot = 0; end 
            3'd5: begin seg_com = ~(8'h20); cur_digit_val = digit_5; cur_dot = 0; end
            3'd6: begin seg_com = ~(8'h40); cur_digit_val = digit_6; cur_dot = 0; end
            3'd7: begin seg_com = ~(8'h80); cur_digit_val = digit_7; cur_dot = 0; end
        endcase
    end

    reg [7:0] seg_font;
    always @(*) begin
        case(cur_digit_val)
            4'h0: seg_font = 8'b1100_0000; 
            4'h1: seg_font = 8'b1111_1001; 
            4'h2: seg_font = 8'b1010_0100; 
            4'h3: seg_font = 8'b1011_0000; 
            4'h4: seg_font = 8'b1001_1001; 
            4'h5: seg_font = 8'b1001_0010; 
            4'h6: seg_font = 8'b1000_0010; 
            4'h7: seg_font = 8'b1101_1000; 
            4'h8: seg_font = 8'b1000_0000; 
            4'h9: seg_font = 8'b1001_0000; 
            default: seg_font = 8'b1111_1111; 
        endcase
    end

    // 지난번에 맞춘 Active Low/High 설정 유지 (~ 사용)
    always @(*) begin
        seg_data = ~seg_font; 
        if(cur_dot) seg_data[7] = 1'b1; 
    end

endmodule