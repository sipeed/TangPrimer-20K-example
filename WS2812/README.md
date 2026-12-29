<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# WS2812 - a smooth HSV hue rotation demo for Sipeed Tang Primer 20K

This project drives the onboard WS2812 LED on the Sipeed Tang Primer 20K
(`GW2A-18C` / `GW2A-LV18PG256C8/I7`) with a smooth, continuous HSV hue
rotation. It uses the 27 MHz board clock directly on pin `H11` and the WS2812
data pin `T9` (LVCMOS33), with no external reset input and no PLL.

The implementation follows the Sipeed
[TangMega-138K-example/ws2812](https://github.com/sipeed/TangMega-138K-example/tree/main/ws2812)
reference parameters:
- Hue `0..359` degrees, advancing one degree per completed WS2812 frame.
- Saturation `200/255`, Value `30/255` (moderate brightness to avoid glare).
- Frame rate `FPS = 10` (100 ms frame period) -> about 36 s for a full hue
  revolution.
- WS2812 bit timing at 27 MHz: 32 clocks per bit (1.185 us), with
  `'0' = 10 high / 22 low` clocks and `'1' = 22 high / 10 low` clocks;
  GRB order, MSB-first.
- Fixed low reset gap after the 24-bit word: `2,699,232` clocks
  (~99.97 ms), well above the WS2812 >50 us reset requirement.

## Main features

- Fixed-point HSV-to-RGB conversion in integer logic (`hsv2rgb.v`), one
  registered RGB output per clock.
- Deterministic WS2812 serializer (`ws2812.v`) with explicit integer cycle
  counters and a frame-boundary color latch.
- Internal power-on reset (first 128 clocks) so the two-pin demo (`clk`,
  `WS2812`) keeps the original Tang Primer 20K pinout.
- Parameterized `USED_LED` support in the serializer (default 1 onboard LED,
  same color for chained LEDs).
- Prebuilt bitstream `WS2812.fs.xz` (xz-compressed) plus complete Gowin
  V1.9.12.04 project sources.

Target board: Sipeed Tang Primer 20K core board, **GW2A-LV18PG256C8/I7**
(GW2A-18C, PBGA256), 27 MHz clock on `H11`.

## Directory structure

```
| -- README.md                  --> this document
| -- CHANGELOG.md               --> change history and verification record
| -- WS2812.gprj                --> Gowin project
| -- WS2812.fs.xz               --> prebuilt bitstream (xz compressed)
| -- impl
|    | -- project_process_config.json --> upstream baseline process configuration
|    | -- WS2812_process_config.json  --> Gowin V1.9.12.04 build configuration
| -- src
     | -- top.v                 --> top module: hue counter + HSV/WS2812 instances
     | -- hsv2rgb.v             --> fixed-point HSV -> RGB converter
     | -- ws2812.v              --> deterministic WS2812 serial transmitter
     | -- top.cst               --> pin constraints (clk H11, WS2812 T9)
     | -- WS2812.sdc            --> timing constraint (27 MHz clock)
```

## Getting started

Please confirm the following conditions:

- Vendor build toolchain: **Gowin EDA V1.9.12.04 (89079)** — GowinSynthesis
  (synthesis), Gowin Place & Route / bitstream generation, and Gowin
  Programmer; the project was built with the pinned `gw_sh` CLI flow.
- Sipeed Tang Primer 20K core board with its dock/carrier board or an
  external USB-JTAG programmer connected to the JTAG pins.
- USB data cable to connect the programmer to the PC.

## How to use

- Open `WS2812.gprj` in Gowin EDA V1.9.12.04 (89079), build the project, and
  download the resulting bitstream to SRAM.
- Alternatively, use the prebuilt `WS2812.fs.xz`: decompress it with
  `xz -d WS2812.fs.xz` and load the resulting `.fs` to SRAM with the Gowin
  Programmer. SRAM load is sufficient for the demo; do not write Flash unless
  intended.
- After configuration, the onboard WS2812 LED briefly stays off during the
  initial reset/first frame, then cycles smoothly through the hue wheel
  (red -> yellow -> green -> cyan -> blue -> magenta -> red) at about 10
  frames/s. The full cycle takes about 36 seconds and repeats continuously.
- No buttons, LEDs, or UART are used by this demo; only the `clk` input and
  the single `WS2812` output are active.

## Pins & controls

| Signal / Function | Pin / Value | Description |
| ----------------- | ----------- | ----------- |
| `clk` | `H11` | 27 MHz board oscillator, LVCMOS33 |
| `WS2812` | `T9` | WS2812 serial data output, LVCMOS33 |
| Reset | internal | Power-on counter holds logic in reset for first 128 clocks |
| Clocking | 27 MHz direct | No PLL; `WS2812.sdc` defines 27 MHz `clk_27` |
| FPS | 10 | 100 ms frame period; ~36 s full hue revolution |

## Development notes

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

## License

Documentation in this directory (`README.md`, `CHANGELOG.md`) is provided
under CC-BY-SA-4.0 (see the SPDX header at the top of each document). The
refreshed RTL is adapted for the Tang Primer 20K from the Sipeed
TangMega-138K-example `ws2812` reference, which is distributed under the
Apache License 2.0 (Copyright (c) 2024 Shenzhen Sipeed Technology Co., Ltd.);
the source files carry `SPDX-License-Identifier: Apache-2.0` headers. The
original Tang Primer 20K WS2812 demo and Gowin-generated project files retain
their upstream and Gowin terms respectively.
