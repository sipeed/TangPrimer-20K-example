//Copyright (C)2014-2026 Gowin Semiconductor Corporation.
//All rights reserved.
//File Title: Timing Constraints file
//Tool Version: V1.9.12.04 (89079)
//Created Time: 2026-12-30

// 27MHz board clock (H11)
create_clock -name clk -period 37.037 -waveform {0 18.518} [get_ports {clk}]
// PLL output: 27MHz * 3 / 2 = 40.5MHz LCD clock (pll_40m ipc 40MHz +/-3%)
create_generated_clock -name lcd_clk -source [get_ports {clk}] -master_clock clk -divide_by 2 -multiply_by 3 [get_pins {pll_40m_inst/rpll_inst/CLKOUT}]
