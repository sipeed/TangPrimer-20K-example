<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# HDMI - 1280x720 HDMI test-pattern demo for Sipeed Tang Primer 20K

This standalone demo outputs a 1280x720p60 HDMI (TMDS) test pattern from the
Sipeed Tang Primer 20K (`GW2A-18C` / `GW2A-LV18PG256C8/I7`). It does not use
the OV5640 camera, DDR3 SDRAM or a frame buffer: an on-FPGA test-pattern
generator feeds the Gowin DVI_TX IP and TMDS serializer directly.

Target board: Sipeed Tang Primer 20K core board, **GW2A-LV18PG256C8/I7**
(GW2A-18C, PBGA256), 27 MHz board oscillator on `H11`, reset button `S0` on
`T10`, HDMI connector on the Dock/carrier board.

## Main features

- 1280x720p60 video timing: H total 1650, H sync 40, H back porch 220,
  H active 1280; V total 750, V sync 5, V back porch 20, V active 720;
  positive HS/VS polarity (`1650 x 750` at 74.25 MHz pixel clock).
- Four generated test patterns, selected by `cnt_vs[9:8]` and advancing every
  256 vertical frames (about 4.27 s per pattern at 60 Hz, full cycle about
  17.1 s):
  - `000`: 8 color bars (white, yellow, cyan, green, magenta, red, blue,
    black)
  - `001`: red net grid on black
  - `010`: horizontal gray gradient
  - `011`: single green (RGB `0,255,0`)
- Gowin DVI_TX 3.0 transmitter and `TMDS_rPLL` (27 MHz x 55 / 4 = 371.25 MHz
  serial clock, CLKDIV /5 = 74.25 MHz pixel clock), regenerated with pinned
  **Gowin EDA V1.9.12.04 (89079)**.
- Four Dock Orange LED outputs (`O_led[3:0]`, active-low): `O_led[0..1]`
  blink at about 1 Hz; `O_led[2..3]` are lit in normal operation and off
  while reset is asserted (`~I_rst_n`).
- Recommended prebuilt `dk_video.fs.xz` (Gowin V1.9.12.04, UserCode
  `0x0000DB22`) plus preserved legacy prebuilt `dk_video_legacy.fs.xz`
  (original 2022 image, UserCode `0x00003382`).

## Directory structure

```
| -- README.md, Development notes.md, CHANGELOG.md
| -- dk_video.gprj                              --> Gowin project (top: video_top)
| -- dk_video.fs.xz                             --> recommended prebuilt (V1.9.12.04)
| -- dk_video_legacy.fs.xz                      --> preserved original prebuilt (comparison only)
| -- impl/project_process_config.json           --> process configuration (TopModule=video_top)
| -- src
     | -- video_top.v                           --> top module: PLL, CLKDIV, DVI_TX, testpattern
     | -- testpattern.v                         --> 1280x720 pattern generator
     | -- dk_video.cst                          --> pins and IO standards
     | -- dk_video.sdc                          --> 27 MHz input + generated TMDS/pixel clocks
     | -- dvi_tx/dvi_tx.v, dvi_tx.ipc           --> Gowin DVI_TX 3.0 wrapper
     | -- gowin_rpll/TMDS_rPLL.v, .mod, .ipc    --> Gowin rPLL 1.0 (371.25 MHz)
```

The stale old-IDE `src/dvi_tx/dvi_tx.vo` post-PnR model was removed; the
project builds from the active wrappers listed in `dk_video.gprj`.

## Getting started

Please confirm the following conditions:

- Vendor build toolchain: **Gowin EDA V1.9.12.04 (89079)** — GowinSynthesis,
  Gowin Place & Route / bitstream generation, and Gowin Programmer; the
  project was built with the pinned `gw_sh` CLI flow.
- Sipeed Tang Primer 20K core board with Dock/carrier board, an HDMI display
  or HDMI capture device connected to the Dock HDMI port, and a USB-JTAG
  connection for the Gowin Programmer.

## How to use

- Open `HDMI/dk_video.gprj` in Gowin EDA V1.9.12.04 (89079), build the
  project (`video_top` top module), and download the resulting bitstream to
  SRAM.
- Alternatively decompress the recommended prebuilt with
  `xz -d dk_video.fs.xz` and load the resulting `.fs` to **SRAM** with the
  Gowin Programmer. SRAM load is sufficient for testing; do not write
  Flash/SD unless intended.
- After configuration the test pattern starts automatically and cycles
  color bars -> net grid -> gray -> single green -> color bars every ~17.1 s.
- Press the board reset button `S0` (`I_rst_n`, `T10`) to reset the pattern
  timing and serial transmitter.
- `dk_video_legacy.fs.xz` preserves the original 2022 baseline prebuilt
  byte-for-byte (UserCode `0x00003382`) for comparison/rollback only; it is
  not the recommended build.
- The recommended prebuilt was SRAM-loaded and capture-card verified on
  2026-12-30: all four 1280x720 patterns were captured in the expected
  sequence (gray, green, color bars, net grid) with clean frames; see
  `Development notes.md` for capture/log evidence.

## Status LEDs and controls

The Dock Orange LEDs are **active-low** (`O_led=0` lights the LED).

| Signal / control | Internal function | Meaning |
| --- | --- | --- |
| `O_led[0]` (`L16`) | `running` | blinks ~1 Hz with `run_cnt` |
| `O_led[1]` (`L14`) | `running` | blinks ~1 Hz with `run_cnt` |
| `O_led[2]` (`N14`) | `~I_rst_n` | ON in normal operation, OFF while reset is held |
| `O_led[3]` (`N16`) | `~I_rst_n` | ON in normal operation, OFF while reset is held |
| `S0` (`T10`) | `I_rst_n` | active-low board reset |

## Pins & controls

| Signal | Pin(s) | IO standard / notes |
| --- | --- | --- |
| `I_clk` | `H11` | 27 MHz oscillator, `LVCMOS25`, bank 0/1 at 2.5 V |
| `I_rst_n` | `T10` | board reset `S0`, active-low, `LVCMOS33`, bank 3 at 3.3 V |
| `O_led[0..3]` | `L16`, `L14`, `N14`, `N16` | active-low LEDs, `LVCMOS25`, bank 0/1 at 2.5 V |
| `O_tmds_clk_p/n` | `G16`/`H15` | TMDS clock pair, `LVDS25`, drive 3.5 |
| `O_tmds_data_p/n[0]` | `H14`/`H16` | TMDS data pair 0, `LVDS25`, drive 3.5 |
| `O_tmds_data_p/n[1]` | `J15`/`K16` | TMDS data pair 1, `LVDS25`, drive 3.5 |
| `O_tmds_data_p/n[2]` | `K14`/`K15` | TMDS data pair 2, `LVDS25`, drive 3.5 |

Full pin/constraint definitions are in `src/dk_video.cst`; clock constraints
are in `src/dk_video.sdc`.

## Documentation

- [`Development notes.md`](./Development%20notes.md): baseline audit, IP
  regeneration, process config/constraint fixes, simulation and build
  evidence, capture-card verification, hashes and legacy archive note.
- [`CHANGELOG.md`](./CHANGELOG.md): baseline summary and dated change and
  verification records.

## License

Documentation in this directory (`README.md`, `Development notes.md`,
`CHANGELOG.md`) is licensed under CC-BY-SA-4.0 (SPDX headers at the top of
each document). Original HDMI demo RTL/project is attributed to its upstream
Sipeed/Tang Primer 20K authors; modified constraints/configuration retain
upstream project terms; Gowin-generated IP retains Gowin's terms.
