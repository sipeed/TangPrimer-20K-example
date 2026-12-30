//Copyright (C)2014-2026 GOWIN Semiconductor Corporation.
//All rights reserved.
//File Title: Timing Constraints file
//Tool Version: V1.9.12.04 (89079)
//Created Time: 2026-12-29

//SYS CLK 27MHz
create_clock -name clk -period 37.037 -waveform {0 18.518} [get_ports {clk}]

// cmos_pll: 27MHz * 8 / 9 = 24MHz cmos_clk (cmos_xclk)
create_generated_clock -name cmos_clk -source [get_ports {clk}] -master_clock clk -divide_by 9 -multiply_by 8 [get_pins {cmos_pll_m0/rpll_inst/CLKOUT}]
// sys_pll: 24MHz * 4 / 3 = 32MHz video_clk (800x480@30Hz default with 1056x1010; CAMERA_60FPS=1 uses 1056x505 @60Hz)
create_generated_clock -name video_clk -source [get_pins {cmos_pll_m0/rpll_inst/CLKOUT}] -master_clock cmos_clk -divide_by 3 -multiply_by 4 [get_pins {sys_pll_m0/rpll_inst/CLKOUT}]
// 800x480 color_bar lcd_vs (30fps camera default): 1056 * 1010 = 1066560 video_clk per frame
create_generated_clock -name lcd_vs -source [get_pins {sys_pll_m0/rpll_inst/CLKOUT}] -master_clock video_clk -divide_by 1066560 -multiply_by 1 [get_nets {lcd_vs_d}]
// inverted video_clk used for lcd_dclk and FIFO negative-edge reset logic (net n4_6_3)
create_generated_clock -name lcd_dclk -source [get_pins {sys_pll_m0/rpll_inst/CLKOUT}] -master_clock video_clk -divide_by 1 -invert [get_nets {n4_6_3}]

// camera pclk / vsync
create_clock -name cmos_pclk -period 10.000 -waveform {0 5.000} [get_ports {cmos_pclk}]
create_clock -name cmos_vsync -period 1000.000 -waveform {0 500.000} [get_ports {cmos_vsync}]

// clocks are asynchronous / crossing through async FIFO
set_clock_groups -asynchronous -group [get_clocks {clk}]
                               -group [get_clocks {cmos_clk}]
                               -group [get_clocks {video_clk lcd_dclk}]
                               -group [get_clocks {lcd_vs}]
                               -group [get_clocks {cmos_pclk}]
                               -group [get_clocks {cmos_vsync}]
