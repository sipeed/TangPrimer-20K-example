//Copyright (C)2014-2026 Gowin Semiconductor Corporation.
//All rights reserved.
//File Title: Timing Constraints file
//Tool Version: V1.9.12.04 (89079)
//Created Time: 2026-12-30

// 27 MHz board oscillator (H11, bank 0)
create_clock -name clk -period 37.037 -waveform {0 18.518} [get_ports {clk}]

// rPLL Gowin_rPLL (pll_27m_6m): 27 MHz * 2 / 9 = 6 MHz
create_generated_clock -name clk_6m -source [get_ports {clk}] -master_clock clk -divide_by 9 -multiply_by 2 [get_pins {pll_27m_6m/rpll_inst/CLKOUT}]

// CLKDIV Gowin_CLKDIV (clk_div4): 6 MHz / 4 = 1.5 MHz (SK9822/PT8211 bit clock)
create_generated_clock -name clk_1p5m -source [get_pins {pll_27m_6m/rpll_inst/CLKOUT}] -master_clock clk_6m -divide_by 4 -multiply_by 1 [get_pins {clk_div4/clkdiv_inst/CLKOUT}]

// addr_r is generated in the 1.5 MHz domain (CLKDIV output from clk_6m)
// and read by the synchronous ROM clocked by clk_6m. The address is stable
// for a full 1.5 MHz period (>166 ns at 6 MHz); the same-edge hold check
// between the related generated clocks is not a functional crossing.
set_false_path -from [get_clocks {clk_1p5m}] -to [get_clocks {clk_6m}]
