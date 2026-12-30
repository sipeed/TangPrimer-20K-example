//Copyright (C)2014-2026 Gowin Semiconductor Corporation.
//All rights reserved.
//File Title: Timing Constraints file
//Tool Version: V1.9.12.04 (89079)
//Created Time: 2026-12-30

// 27 MHz board oscillator
create_clock -name clk -period 37.037 -waveform {0 18.518} [get_ports {clk}]
// 50 MHz RMII clock from RTL8201F (CPU + MAC clock)
create_clock -name clk50 -period 20.000 -waveform {0 10.000} [get_ports {netrmii_clk50m}]

// mem_pll: 27 MHz * 56 / 5 = 302.4 MHz; DDR user clock = /4 = 75.6 MHz
create_generated_clock -name mem_clk -source [get_ports {clk}] -master_clock clk -divide_by 5 -multiply_by 56 [get_pins {u_mem_pll/rpll_inst/CLKOUT}]
create_generated_clock -name ddr_clk -source [get_pins {u_mem_pll/rpll_inst/CLKOUT}] -master_clock mem_clk -divide_by 4 -multiply_by 1 [get_pins {u_ddr3/gw3_top/u_ddr_phy_top/fclkdiv/CLKOUT}]

set_clock_groups -asynchronous -group [get_clocks {clk}]
                               -group [get_clocks {clk50}]
                               -group [get_clocks {mem_clk}]
                               -group [get_clocks {ddr_clk}]
