//Copyright (C)2014-2026 GOWIN Semiconductor Corporation.
//All rights reserved.
//File Title: Timing Constraints file
//Tool Version: V1.9.12.04 (89079)
//Created Time: 2026-12-29

//SYS CLK 27MHz
create_clock -name clk -period 37.037 -waveform {0 18.518} [get_ports {clk}]

// cmos_pll: 27MHz * 8 / 9 = 24MHz cmos_clk (cmos_xclk)
create_generated_clock -name cmos_clk -source [get_ports {clk}] -master_clock clk -divide_by 9 -multiply_by 8 [get_pins {cmos_pll_m0/rpll_inst/CLKOUT}]
// sys_pll: 24MHz * 4 / 3 = 32MHz video_clk (800x480@ ~60Hz with 1056x505)
create_generated_clock -name video_clk -source [get_pins {cmos_pll_m0/rpll_inst/CLKOUT}] -master_clock cmos_clk -divide_by 3 -multiply_by 4 [get_pins {sys_pll_m0/rpll_inst/CLKOUT}]
// mem_pll: 24MHz * 50 / 3 = 400MHz memory_clk
create_generated_clock -name mem_clk -source [get_pins {cmos_pll_m0/rpll_inst/CLKOUT}] -master_clock cmos_clk -divide_by 3 -multiply_by 50 [get_pins {mem_pll_m0/rpll_inst/CLKOUT}]
// DDR3 PHY fclkdiv: mem_clk / 4 = 100MHz dma_clk (DDR3 clk_out)
create_generated_clock -name dma_clk -source [get_pins {mem_pll_m0/rpll_inst/CLKOUT}] -master_clock mem_clk -divide_by 4 -multiply_by 1 [get_pins {DDR3_Memory_Interface_Top_inst/gw3_top/i4/fclkdiv/CLKOUT}]

// camera pclk / vsync
create_clock -name cmos_pclk -period 10.000 -waveform {0 5.000} [get_ports {cmos_pclk}]
// cmos_8_16bit de_o = cmos_pclk / 2 used as VFB write clock
create_generated_clock -name cmos_16bit_clk -source [get_ports {cmos_pclk}] -master_clock cmos_pclk -divide_by 2 -multiply_by 1 [get_nets {cmos_16bit_clk}]
create_clock -name cmos_vsync -period 1000.000 -waveform {0 500.000} [get_ports {cmos_vsync}]

// clocks are asynchronous / crossing through FIFOs and frame buffer
set_clock_groups -asynchronous -group [get_clocks {clk}]
                               -group [get_clocks {cmos_clk}]
                               -group [get_clocks {video_clk}]
                               -group [get_clocks {mem_clk}]
                               -group [get_clocks {dma_clk}]
                               -group [get_clocks {cmos_pclk}]
                               -group [get_clocks {cmos_16bit_clk}]
                               -group [get_clocks {cmos_vsync}]
