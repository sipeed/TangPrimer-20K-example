<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Micarray - SK9822 RGB LED demo

A small RTL-only demo for the Sipeed Tang Primer 20K
(`GW2A-18C` / `GW2A-LV18PG256C8/I7`) that drives a daisy-chained SK9822
(APA102-compatible) RGB LED strip. The directory name `Micarray` is kept
from the original repository; the actual Gowin project is
`SK9822_RGB_LED/SK9822.gprj` with top module `top`. The project was
refreshed and verified with pinned **Gowin EDA V1.9.12.04 (89079)**.

Target board: Tang Primer 20K core board with Dock/carrier board (Mic Array
connector / LED clock-data pins), 27 MHz board clock on `H11`, and a 3.3 V
SK9822 LED chain connected to `sk9822_ck` (`P9`) and `sk9822_da` (`T9`).

## Main features

- Single-file SystemVerilog/Verilog-2001 RTL implementation
  (`SK9822_RGB_LED/src/top.v`, top module `top`); no vendor IP cores.
- Generates the SK9822 32-bit frame format
  `{3'b111, LED_LIGHT[4:0], RGB[23:0]}`:
  - start frame `0x00000000` (one frame),
  - `SD9822_NUM` data frames (default 12 LEDs; default brightness
    `LED_LIGHT = 5'b01111` = 15/31; default color `24'h000001` gives data
    frame `0xEF000001`),
  - end frame `0xFFFFFFFF` (one frame).
- All LEDs in the chain display the same color. The 24-bit color advances
  two left bit shifts after each complete start/data/end sequence
  (inherited upstream behavior; verified by simulation) starting from
  `24'h000001`, cycling through 12 bit-spaced colors (~6.52 s per cycle).
- Serial timing derived from the 27 MHz board clock:
  `clk_slow = clk_delay[13]` = 27 MHz / 2^14 = 1647.95 Hz; `sk9822_ck`
  toggles once per `clk_slow` rising edge, giving SK9822 SCLK ≈ 823.98 Hz
  (bit period ≈ 1.214 ms, 32-bit frame ≈ 38.84 ms, 14-frame sequence for
  12 LEDs ≈ 0.544 s). `sk9822_da` changes on the falling edge of
  `sk9822_ck`, MSB-first.
- Deterministic startup: output registers, divider and counters are
  initialized to 0; there is no reset input, button, UART or FPGA LED
  output on this demo.
- Clean V1.9.12.04 build: 0 errors, 0 warnings, 0 setup/hold violations;
  recommended prebuilt
  [`SK9822.fs.xz`](./SK9822_RGB_LED/SK9822.fs.xz) (UserCode/CheckSum
  `0x00001BC3`/`0x1BC3`); original prebuilt preserved as
  [`SK9822_legacy.fs.xz`](./SK9822_RGB_LED/SK9822_legacy.fs.xz)
  (upstream V1.9.8.07 Education, UserCode `0x00004A05`).

## Directory structure

```
| -- README.md, Development notes.md, CHANGELOG.md
| -- SK9822_RGB_LED
     | -- SK9822.gprj              --> Gowin project (top: top)
     | -- SK9822.fs.xz             --> recommended prebuilt (V1.9.12.04)
     | -- SK9822_legacy.fs.xz      --> preserved upstream prebuilt (V1.9.8.07)
     | -- impl
     |    | -- SK9822_process_config.json --> authoritative process configuration
     | -- src
          | -- top.v               --> SK9822 frame/clock/color state machine
          | -- top.cst             --> pin and IO-standard constraints
          | -- SK9822.sdc          --> clock constraints (clk, clk_slow)
```

Workspace build/packaging scripts (outside the example repository) are in
`scripts/micarray/`: `build.tcl`, `run_build.sh`, `package_fs_xz.sh`.
Hardware/build logs are kept in the workspace `logs/` directory.

## Getting started

- Vendor build toolchain: **Gowin EDA V1.9.12.04 (89079)** —
  GowinSynthesis, Place & Route and Gowin Programmer; the project was built
  with the pinned `gw_sh` CLI flow.
- Open `SK9822_RGB_LED/SK9822.gprj` in Gowin EDA V1.9.12.04, build the
  project (top `top`), and download the resulting bitstream to **SRAM**.
- Alternatively decompress the recommended prebuilt and load it to SRAM:
  `xz -dc SK9822.fs.xz > SK9822.fs` (or `SK9822_legacy.fs.xz` for the
  preserved original image). Do not write Flash/SD unless intended.
- Connect the SK9822 chain clock input to `sk9822_ck` (`P9`) and data input
  to `sk9822_da` (`T9`), 3.3 V serial logic / chain power as required, and
  a common ground. No UART or host software is needed; the color sequence
  starts immediately after FPGA configuration.

## Pins and controls

| Signal | Pin | IO standard / bank | Description |
| ------ | --- | ------------------ | ----------- |
| `clk` | `H11` | LVCMOS25, bank 0 at 2.5 V | 27 MHz board oscillator |
| `sk9822_ck` | `P9` | LVCMOS33, bank 3 at 3.3 V, DRIVE=8 | SK9822 clock output |
| `sk9822_da` | `T9` | LVCMOS33, bank 3 at 3.3 V, DRIVE=8 | SK9822 serial data output |

Full pin definitions are in `SK9822_RGB_LED/src/top.cst`; clock constraints
are in `SK9822_RGB_LED/src/SK9822.sdc`.

## Notes and limitations

- The upstream RTL behavior is preserved: the serial clock is very slow
  (~824 Hz SCLK, from `clk_delay[13]`) and the 24-bit color shifts by two
  bits per complete sequence (not one). The fixed upstream comment that the
  divider is "about 1 MHz" was inaccurate and has been corrected in the
  refreshed source comments.
- `SD9822_NUM` (default 12) and `LED_LIGHT` (default brightness 15/31) and
  the initial color can be changed in `SK9822_RGB_LED/src/top.v` and the
  project rebuilt.
- Hardware verification completed for SRAM configuration program only
  (FT2CH, GW2A-18C, UserCode `0x00001BC3`, Status `0x00006020`, no
  Flash/SD writes) plus simulation of the SK9822 frame stream; visual
  confirmation on a physical SK9822/mic-array chain remains a user bench
  check (no SK9822 chain was observed on the bench).
- Documentation (`README.md`, `Development notes.md`, `CHANGELOG.md`) is
  CC-BY-SA-4.0; original RTL and project files retain their upstream terms.
