<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# WS2812 Changelog

All notable changes to the WS2812 demo for the Sipeed Tang Primer 20K
(`GW2A-LV18PG256C8/I7`). Dates are in YYYY-MM-DD.

The upstream baseline of this directory is repository commit
`e469df4c0c9c41824f405a8515decf24ef1e8e6f`. At baseline, `WS2812/src/top.v`
was a 98-line single-file state machine with approximate real-arithmetic
delay parameters and a 24-bit word rotated one bit at each 0.1 s frame; the
tracked raw `WS2812/WS2812.fs` (4,619,266 bytes, SHA-256
`6f6e11aa4a3a067d60d78ad82583abad7f07e2924d62bd98d92381a03e809163`) had
GOWIN Version `V1.9.8.09 Education`, CheckSum/UserCode `0xC232`, and Created
Time `Tue Feb 28 21:15:58 2023`. There was no WS2812 README/CHANGELOG.

## [2026-12-29] - Documentation restructure

### Changed

- Moved detailed technical/verification notes from `README.md` into
  `Development notes.md`; README kept as a concise usage/pin reference and
  links to both `Development notes.md` and `CHANGELOG.md`.

## [2026-12-29] - Smooth HSV hue rotation, deterministic WS2812 timing, V1.9.12.04 refresh

### Added

- `src/hsv2rgb.v`: fixed-point HSV-to-RGB converter (integer arithmetic,
  registered RGB output, hue 0..359, saturation/value 8-bit).
- `src/ws2812.v`: deterministic WS2812 serial transmitter with fixed integer
  cycle timing, frame-boundary color latch, GRB MSB-first output, and
  `frame_done` pulse for hue stepping.
- `impl/WS2812_process_config.json`: Gowin EDA V1.9.12.04 (89079) project
  process configuration (`TopModule=top`, `OUTPUT_BASE_NAME=WS2812`,
  `Synthesize_tool=GowinSyn`).
- Prebuilt deliverable `WS2812.fs.xz` (xz-compressed, 15,724 bytes) replacing
  the tracked raw `WS2812.fs`.
- `README.md` and this `CHANGELOG.md`, with SPDX documentation license
  headers (`CC-BY-SA-4.0`); refreshed RTL files carry
  `SPDX-License-Identifier: Apache-2.0` headers.

### Changed

- `src/top.v`: replaced the abrupt 24-bit rotation with a smooth HSV hue
  wheel following the Sipeed TangMega-138K-example `ws2812` reference:
  hue `0..359` +1 per frame, `Saturation=200`, `Value=30`, `FPS=10`
  (~36 s full hue cycle). Uses only `clk` on `H11` (27 MHz) and `WS2812` on
  `T9` (LVCMOS33); an internal 8-bit power-on counter provides the reset
  (first 128 clocks) with no new external pin.
- `src/ws2812.v` timing at 27 MHz: 32-clock bit window (1.185 us), high
  phase 22 clocks for `'1'` and 10 clocks for `'0'`, GRB MSB-first; fixed
  100 ms frame period with a ~99.97 ms low reset gap after the 24-bit word.
- `WS2812.gprj`: added `src/hsv2rgb.v` and `src/ws2812.v` to FileList and
  normalized the file names while keeping the target device
  `GW2A-LV18PG256C8/I7` (`gw2a18c-011`).
- Top-level repository `README.md`: WS2812 entry now links to this README,
  CHANGELOG and prebuilt `.fs.xz` and describes the refreshed demo/toolchain.
- Removed tracked raw `WS2812/WS2812.fs` (raw `.fs` files are ignored and
  never tracked; deliverable is `WS2812.fs.xz`).

### Fixed

- Replaced the baseline bit-rotation color pattern with a structured GRB
  HSV hue gradient and approximately uniform hue steps (max adjacent channel
  step is 1 LSB in the 360-degree sweep).
- Replaced real-arithmetic parameter delays with explicit integer clock
  counts for WS2812 bit timing and a state-independent reset gap.
- Added a deterministic internal power-on reset for the two-pin demo.

### Verified

- Simulation (Icarus Verilog; workspace `scripts/ws2812/`):
  - `logs/ws2812_hsv_sim_20261229.txt` + `logs/ws2812_hsv_check_20261229.txt`:
    all 360 hue values match the fixed-point reference; max channel 30, min
    channel 7, max adjacent channel step 1, 359->0 wrap continuous.
  - `logs/ws2812_wave_sim_20261229.txt`: bit high runs 22/10 clocks, decoded
    GRB `341256` matches expected `{G,R,B}`, `frame_done` period equals
    `FRAME_CYCLES`, low gap `26254` clocks at FPS=1000 (scales to
    `2,699,232` clocks at FPS=10).
  - `logs/ws2812_top_sim_20261229.txt`: top integration hue progression
    frame 0 black, hue1 `0x071e07`, hue2 `0x081e07`, frame period equals
    `FRAME_CYCLES` (27,000 cycles at FPS=1000; 2,700,000 at FPS=10).
- Build (pinned Gowin EDA V1.9.12.04 (89079), `gw_sh` `run all`):
  `logs/build_ws2812_all_20261229.log` — 0 errors, 0 synthesis warnings,
  0 setup/hold violations; WNS `+13.118 ns` on `clk_27` (Fmax
  `41.807 MHz` @27 MHz constraint); resources Logic `338/20736` (320 LUT,
  18 ALU), Register `118/16173`, DSP `2/24` MULT9X9; pins `clk` H11 and
  `WS2812` T9 LVCMOS33.
- Bitstream: UserCode/CheckSum `0x00007E3B`/`0x7E3B`; raw `.fs` SHA-256
  `c305a535d04d4f7a765bd594beedab8298199581554763d65bfabe0e31cb02eb`
  (4,619,310 bytes); `.bin` SHA-256
  `8c9d70ddf2ef8027e5d1deaa17b908cfb06f6a3a79c0f5413b6ef9be6c2aa413`;
  netlist SHA-256
  `1956677a3a4459923193ed1acb8549d8b77ce4d290b293c24ba7a3ae548527f0`;
  `.fs.xz` SHA-256
  `3a2ca4fc60540a08933994781c29a0ca19c8c1fd65a4d7ca4e4f84d4042203e9`
  (15,724 bytes, `xz -dc` round-trip byte-identical).
- Hardware verification (SRAM load only, no Flash/SD write): the built
  bitstream was loaded to SRAM with the Gowin Programmer, reporting User Code
  `0x00007E3B` and Status Code `0x00006020`; the smooth HSV hue rotation on
  the onboard WS2812 LED was visually confirmed on the Tang Primer 20K.
