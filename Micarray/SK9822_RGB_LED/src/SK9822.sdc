//Copyright (C)2014-2026 Gowin Semiconductor Corporation.
//All rights reserved.
//File Title: Timing Constraints file
//Tool Version: V1.9.12.04 (89079)
//Created Time: 2026-12-30

// 27 MHz board oscillator (H11)
create_clock -name clk -period 37.037 -waveform {0 18.518} [get_ports {clk}]

// Fabric-generated slow clock: clk_delay[13] is a free-running 27 MHz counter
// bit (27 MHz / 2^14 = 1647.95 Hz); the SK9822 FSM toggles sk9822_ck once per
// clk_slow rising edge (~823.98 Hz SCLK, 32-bit frame ~38.84 ms).
// Declared as a base clock with the exact divided period and grouped
// asynchronous with clk: in V1.9.12.04 STA, create_generated_clock on this
// clock-as-data net warns TA1117. No data crosses between the two domains
// (the bit-13 counter feedback is timed in the 27 MHz clk domain).
create_clock -name clk_slow -period 606814.188 -waveform {0 303407.094} [get_nets {clk_delay[13]}]
set_clock_groups -asynchronous -group [get_clocks {clk}] -group [get_clocks {clk_slow}]
