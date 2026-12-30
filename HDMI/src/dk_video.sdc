//Copyright (C)2014-2026 Gowin Semiconductor Corporation.
//All rights reserved.
//File Title: Timing Constraints file
//Tool Version: V1.9.12.04 (89079)
//Created Time: 2026-12-30

// 27 MHz oscillator clock on H11
create_clock -name I_clk -period 37.037 -waveform {0 18.518} [get_ports {I_clk}]

// TMDS_rPLL: 27 MHz * 55 / 4 = 371.25 MHz serial clock
create_generated_clock -name clk_tmds_5x -source [get_ports {I_clk}] -master_clock I_clk -divide_by 4 -multiply_by 55 [get_pins {u_tmds_rpll/rpll_inst/CLKOUT}]

// CLKDIV (DIV_MODE=5): 371.25 MHz / 5 = 74.25 MHz pixel clock
create_generated_clock -name pix_clk -source [get_pins {u_tmds_rpll/rpll_inst/CLKOUT}] -master_clock clk_tmds_5x -divide_by 5 -multiply_by 1 [get_pins {u_clkdiv/CLKOUT}]
