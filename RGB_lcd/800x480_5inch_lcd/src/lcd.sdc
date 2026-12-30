//Copyright (C)2014-2026 Gowin Semiconductor Corporation.
//All rights reserved.
//File Title: Timing Constraints file
//Tool Version: V1.9.12.04 (89079)
//Created Time: 2026-12-30

// 27MHz board clock (H11)
create_clock -name clk -period 37.037 -waveform {0 18.518} [get_ports {clk}]
// PLL output: 27MHz * 11 / 9 = 33MHz video pixel clock
create_generated_clock -name lcd_clk -source [get_ports {clk}] -master_clock clk -divide_by 9 -multiply_by 11 [get_pins {video_pll_m0/rpll_inst/CLKOUT}]
