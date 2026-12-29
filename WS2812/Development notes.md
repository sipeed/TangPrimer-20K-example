<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# WS2812 Development notes

Detailed technical and verification notes for the WS2812 demo. See
[README.md](./README.md) for concise usage and [CHANGELOG.md](./CHANGELOG.md)
for the dated change and verification record.

- The baseline demo used an abrupt one-bit rotation of a 24-bit word and
  approximate real-arithmetic delay parameters. The refreshed RTL replaces
  that with `hsv2rgb.v` (fixed-point HSV wheel) and `ws2812.v` (fixed integer
  cycle serializer); the old single-file state machine was removed.
- `hsv2rgb.v` computes
  `delta = floor(Value * Saturation / 256)`, `V_min = Value - delta`, and
  `ramp = round(delta * f / 60)` for `f = 0..59` in each 60-degree sector.
  With S=200 and V=30, the max channel is 30 and the min channel is 7;
  adjacent hue steps change each channel by at most 1 LSB and wrap 359->0
  continuously.
- `ws2812.v` drives a fixed 100 ms frame period at 27 MHz and latches the
  color only at frame boundaries; the reset gap is part of the fixed frame
  period (no state-dependent gap). `frame_done` advances the hue counter.
- Simulation checks (Icarus Verilog, workspace `scripts/ws2812/` and
  `logs/ws2812_*`): all 360 hue outputs match the fixed-point reference;
  measured WS2812 bit high phases are 22/10 clocks, GRB MSB-first order and
  frame period/reset gap match the RTL constants; top-level integration
  confirms hue 0/1/2 color progression across frames.
- Build verified with **Gowin EDA V1.9.12.04 (89079)** (`run all` via pinned
  `gw_sh`): 0 errors, 0 synthesis warnings, 0 setup/hold violations; WNS
  `+13.118 ns` on `clk_27` (Fmax `41.807 MHz` @27 MHz constraint); resources
  `338/20736` Logic (320 LUT, 18 ALU), `118/16173` registers, `2` MULT9X9;
  pins report `clk` H11 LVCMOS33 and `WS2812` T9 LVCMOS33.
- Hardware verification: the built bitstream was loaded to SRAM (no
  Flash/SD write) with the Gowin Programmer and reported User Code
  `0x00007E3B` / Status Code `0x00006020`; the smooth HSV hue rotation on
  the onboard WS2812 LED was visually confirmed on the board.
- Bitstream/build hashes and the full verification summary are recorded in
  [`CHANGELOG.md`](./CHANGELOG.md) and the workspace worklog. Raw `.fs`
  files are build outputs only (ignored); `WS2812.fs.xz` is the tracked
  prebuilt deliverable.
