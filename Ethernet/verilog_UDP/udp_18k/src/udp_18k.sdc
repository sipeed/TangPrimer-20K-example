//Copyright (C)2014-2026 Gowin Semiconductor Corporation.
//All rights reserved.
//File Title: Timing Constraints file
//Tool Version: V1.9.12.04 (89079)
//Created Time: 2026-12-30

// 27 MHz board oscillator on clk (H11)
create_clock -name clk -period 37.037 -waveform {0 18.518} [get_ports {clk}]

// 50 MHz RMII reference clock from the Dock RTL8201F PHY (A9)
create_clock -name clk50 -period 20.000 -waveform {0 10.000} [get_ports {netrmii_clk50m}]

// 1 MHz MDC/SMI clock from the rPLL CLKOUTD output (net netrmii_mdc_d)
create_clock -name clk1 -period 1000.000 -waveform {0 500.000} [get_nets {netrmii_mdc_d}]

// The 1 MHz SMI/MDC control domain and the 50 MHz RMII datapath are
// asynchronous to each other; PHY status/ready crossings are handled
// through the design's reset/enable structure.
set_false_path -from [get_clocks {clk1}] -to [get_clocks {clk50}]
set_false_path -from [get_clocks {clk50}] -to [get_clocks {clk1}]
