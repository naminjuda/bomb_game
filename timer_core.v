module timer_core (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       start,          
    input  wire       apply_penalty,  
    input  wire [7:0] penalty_value,  
    input  wire       game_clear,
    
    output wire [7:0] time_left_sec,  
    output wire       time_up,
    output wire       warning_10s,

    output reg [3:0]  sec_10,  
    output reg [3:0]  sec_1,   
    output reg [3:0]  cs_10,   
    output reg [3:0]  cs_1     
);

    parameter CNT_MAX_CS = 250_000; 
    reg [31:0] clk_cnt;
    wire       tick_cs; 

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) clk_cnt <= 0;
        else begin
            if(clk_cnt >= CNT_MAX_CS - 1) clk_cnt <= 0;
            else clk_cnt <= clk_cnt + 1;
        end
    end
    assign tick_cs = (clk_cnt == 0);

    reg is_running;

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            // ★ 수정됨: 90.00초로 시작
            sec_10 <= 9; 
            sec_1  <= 0;
            cs_10  <= 0; 
            cs_1   <= 0;
            is_running <= 0;
        end else begin
            // ★ [수정] 우선순위 처리: 클리어되면 즉시 정지
            if (game_clear) begin
                is_running <= 0;
            end
            else if(start) begin
                is_running <= 1;
            end

            if(apply_penalty && is_running) begin
                // 페널티 로직 (5초 감소 예시)
                if(sec_1 >= 5) sec_1 <= sec_1 - 5;
                else begin
                    if(sec_10 > 0) begin
                        sec_10 <= sec_10 - 1;
                        sec_1 <= sec_1 + 10 - 5; 
                    end else begin
                        sec_10 <= 0; sec_1 <= 0; cs_10 <= 0; cs_1 <= 0;
                    end
                end
            end
            
            else if(is_running && tick_cs) begin
                if(cs_1 > 0) cs_1 <= cs_1 - 1;
                else begin
                    cs_1 <= 9;
                    if(cs_10 > 0) cs_10 <= cs_10 - 1;
                    else begin
                        cs_10 <= 9;
                        if(sec_1 > 0) sec_1 <= sec_1 - 1;
                        else begin
                            sec_1 <= 9;
                            if(sec_10 > 0) sec_10 <= sec_10 - 1;
                            else begin
                                sec_10 <= 0; sec_1 <= 0; 
                                cs_10 <= 0; cs_1 <= 0;
                                is_running <= 0;
                            end
                        end
                    end
                end
            end
        end
    end

    assign time_left_sec = (sec_10 * 10) + sec_1; 
    assign time_up       = (sec_10 == 0 && sec_1 == 0 && cs_10 == 0 && cs_1 == 0);
    assign warning_10s   = (sec_10 == 0); 

endmodule