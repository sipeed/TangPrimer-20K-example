//Copyright (C)2014-2026 Gowin Semiconductor Corporation.
//All rights reserved.
//File Title: Timing Constraints file
//Tool Version: V1.9.12.04 (89079)
//Created Time: 2026-12-30

// 27 MHz board oscillator on H11
create_clock -name clk27 -period 37.037 -waveform {0 18.518} [get_ports {clk27}]

// rPLL: 27 MHz * 32 / 9 = 96 MHz (crg_clkout / sys2x_clk source)
create_generated_clock -name sys2x_clk -source [get_ports {clk27}] -master_clock clk27 -divide_by 9 -multiply_by 32 [get_pins {rPLL/CLKOUT}]

// CLKDIV (DIV_MODE=2): 96 MHz / 2 = 48 MHz system clock (VexRiscv/SoC)
create_generated_clock -name sys_clk -source [get_pins {rPLL/CLKOUT}] -master_clock sys2x_clk -divide_by 2 -multiply_by 1 [get_pins {CLKDIV/CLKOUT}]

// clk27 is only used for POR/reset and DDRPHY calibration-control sequencing
// (synchronized into the sys_clk/sys2x_clk domains); treat it as asynchronous
// to the PLL-derived clocks.
set_clock_groups -asynchronous -group [get_clocks {clk27}] -group [get_clocks {sys2x_clk sys_clk}]

// sys_rst (DFFP_3, clocked by sys_clk) is an asynchronous reset for the
// DDRPHY primitives; exclude its reset-distribution path from synchronous
// setup/hold/recovery/removal timing while keeping sys_clk<->sys2x_clk data
// and DDRPHY control paths timed.
set_false_path -from [get_pins {DFFP_3/Q}]
