# --- Clock & Reset & Start Button ---
set_property IOSTANDARD LVCMOS33 [get_ports clk]
set_property PACKAGE_PIN B6 [get_ports clk]

set_property IOSTANDARD LVCMOS33 [get_ports btn_reset]
set_property PACKAGE_PIN N8 [get_ports btn_reset]

set_property IOSTANDARD LVCMOS33 [get_ports btn_start]
set_property PACKAGE_PIN K4 [get_ports btn_start]

# --- DIP Switch (8개) ---
set_property IOSTANDARD LVCMOS33 [get_ports {dip_sw[*]}]
set_property PACKAGE_PIN Y1 [get_ports {dip_sw[0]}]
set_property PACKAGE_PIN W3 [get_ports {dip_sw[1]}]
set_property PACKAGE_PIN U2 [get_ports {dip_sw[2]}]
set_property PACKAGE_PIN T1 [get_ports {dip_sw[3]}]
set_property PACKAGE_PIN W4 [get_ports {dip_sw[4]}]
set_property PACKAGE_PIN W1 [get_ports {dip_sw[5]}]
set_property PACKAGE_PIN V4 [get_ports {dip_sw[6]}]
set_property PACKAGE_PIN U4 [get_ports {dip_sw[7]}]

# --- LED (숫자 표시용 3개) ---
set_property IOSTANDARD LVCMOS33 [get_ports {led_num[*]}]
set_property PACKAGE_PIN M4 [get_ports {led_num[1]}]
set_property PACKAGE_PIN L4 [get_ports {led_num[2]}]

# --- Full Color LED (RGB) - 4개 확장 ---
# [!] 주의: 아래 <핀번호> 부분을 보드 매뉴얼을 보고 실제 핀 번호로 바꿔주세요.
# 기존에 쓰던 핀(T2, U5, U3)이 LED 0번이라고 가정하고 넣었습니다.

# RED LED 4개
set_property IOSTANDARD LVCMOS33 [get_ports {fc_r[*]}]
set_property PACKAGE_PIN T2 [get_ports {fc_r[0]}]
set_property PACKAGE_PIN U1 [get_ports {fc_r[1]}]
set_property PACKAGE_PIN P2 [get_ports {fc_r[2]}]
set_property PACKAGE_PIN R3 [get_ports {fc_r[3]}]

# GREEN LED 4개
set_property IOSTANDARD LVCMOS33 [get_ports {fc_g[*]}]
set_property PACKAGE_PIN U5 [get_ports {fc_g[0]}]
set_property PACKAGE_PIN V1 [get_ports {fc_g[1]}]
set_property PACKAGE_PIN R7 [get_ports {fc_g[2]}]
set_property PACKAGE_PIN T6 [get_ports {fc_g[3]}]

# BLUE LED 4개
set_property IOSTANDARD LVCMOS33 [get_ports {fc_b[*]}]
set_property PACKAGE_PIN U3 [get_ports {fc_b[0]}]
set_property PACKAGE_PIN W2 [get_ports {fc_b[1]}]
set_property PACKAGE_PIN R5 [get_ports {fc_b[2]}]
set_property PACKAGE_PIN T3 [get_ports {fc_b[3]}]

# --- Piezo (부저) ---
set_property IOSTANDARD LVCMOS33 [get_ports piezo_out]
set_property PACKAGE_PIN Y21 [get_ports piezo_out]

# --- Text LCD ---
set_property IOSTANDARD LVCMOS33 [get_ports lcd_rs]
set_property PACKAGE_PIN G6 [get_ports lcd_rs]

set_property IOSTANDARD LVCMOS33 [get_ports lcd_rw]
set_property PACKAGE_PIN D6 [get_ports lcd_rw]

set_property IOSTANDARD LVCMOS33 [get_ports lcd_e]
set_property PACKAGE_PIN A6 [get_ports lcd_e]

set_property IOSTANDARD LVCMOS33 [get_ports {lcd_data[*]}]
set_property PACKAGE_PIN A4 [get_ports {lcd_data[0]}]
set_property PACKAGE_PIN B2 [get_ports {lcd_data[1]}]
set_property PACKAGE_PIN C3 [get_ports {lcd_data[2]}]
set_property PACKAGE_PIN D4 [get_ports {lcd_data[3]}]
set_property PACKAGE_PIN A2 [get_ports {lcd_data[4]}]
set_property PACKAGE_PIN C5 [get_ports {lcd_data[5]}]
set_property PACKAGE_PIN C1 [get_ports {lcd_data[6]}]
set_property PACKAGE_PIN D1 [get_ports {lcd_data[7]}]

# --- Configuration Properties (Optional but Recommended) ---
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]

set_property PACKAGE_PIN F1 [get_ports {seg_data[0]}]
set_property PACKAGE_PIN F5 [get_ports {seg_data[1]}]
set_property PACKAGE_PIN E2 [get_ports {seg_data[2]}]
set_property PACKAGE_PIN E4 [get_ports {seg_data[3]}]
set_property PACKAGE_PIN J1 [get_ports {seg_data[4]}]
set_property PACKAGE_PIN J3 [get_ports {seg_data[5]}]
set_property PACKAGE_PIN J7 [get_ports {seg_data[6]}]
set_property PACKAGE_PIN H2 [get_ports {seg_data[7]}]
set_property PACKAGE_PIN H4 [get_ports {seg_com[0]}]
set_property PACKAGE_PIN H6 [get_ports {seg_com[1]}]
set_property PACKAGE_PIN G1 [get_ports {seg_com[2]}]
set_property PACKAGE_PIN G3 [get_ports {seg_com[3]}]
set_property PACKAGE_PIN L6 [get_ports {seg_com[4]}]
set_property PACKAGE_PIN K1 [get_ports {seg_com[5]}]
set_property PACKAGE_PIN K3 [get_ports {seg_com[6]}]
set_property PACKAGE_PIN K5 [get_ports {seg_com[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_com[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_com[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_com[5]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_com[4]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_com[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_com[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_com[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_com[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_data[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_data[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_data[5]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_data[4]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_data[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_data[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_data[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_data[0]}]

set_property PACKAGE_PIN M2 [get_ports {led_num[0]}]
