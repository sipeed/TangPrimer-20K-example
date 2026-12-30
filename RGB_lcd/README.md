<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# RGB_lcd - RGB LCD demos for Sipeed Tang Primer 20K

Four standalone RGB LCD pattern demos for the Sipeed Tang Primer 20K
(`GW2A-18C` / `GW2A-LV18PG256C8/I7`), driving the 480x272 (4.3 inch) or
800x480 (5 inch) RGB LCD panels from the on-board 27 MHz clock through a
single rPLL. No camera or DDR3 is required.

## Projects

| Project | LCD panel | Top module | Pattern | rPLL actual output | Recommended prebuilt | Preserved legacy prebuilt |
| --- | --- | --- | --- | --- | --- | --- |
| `480x272_4.3inch_lcd` | 480x272 (4.3") | `top` | Cross color stripes | 9.0 MHz (27 / 3) | `lcd_test.fs.xz` | `lcd_test_legacy.fs.xz` |
| `800x480_5inch_lcd` | 800x480 (5") | `top` | Cross color stripes | 33.0 MHz (27 x 11 / 9) | `lcd_test.fs.xz` | `lcd_test_legacy.fs.xz` |
| `rgb_lcd_4.3inch_colorbar` | 480x272 (4.3") | `lcd480p_top` | 16 vertical color bars | 9.0 MHz (27 / 3) | `fpga_project_14.fs.xz` | `fpga_project_14_legacy.fs.xz` |
| `rgb_lcd_5inch_colorbar` | 800x480 (5") | `top` | 8 horizontal color bands | 40.5 MHz actual (pll_40m ipc 40 MHz ±3%) | `rgb_lcd.fs.xz` | `rgb_lcd_legacy.fs.xz` |

All four projects are rebuilt with **Gowin EDA V1.9.12.04 (89079)**:
rPLL wrappers regenerated with pinned `GowinModGen`, process configs fixed,
explicit `src/lcd.sdc` clock constraints added, and `*.fs.xz` prebuilts
refreshed. Original V1.9.8.07/V1.9.8.09 baseline prebuilts are preserved as
`*_legacy.fs.xz` for comparison/rollback only.

## Main features

- Pure RTL pattern generators (`vga_timing.v` for the two 480x272 and
  800x480 stripe demos and the 4.3" colorbar; `lcd_ctrl.v` + `lcd_data.v`
  for the 5" colorbar).
- One `clock_rpll` 1.0 wrapper per project (`video_pll` x3, `pll_40m` x1),
  regenerated with Gowin V1.9.12.04 while preserving every divider setting.
- Explicit device clocks: 27 MHz board clock on `H11` and PLL-generated
  `lcd_clk` (9 / 33 / 40.5 MHz) in `src/lcd.sdc`.
- 5" colorbar fixes: `rst_n` constrained to the board reset pin `T10`
  (LVCMOS33), all LCD pins set to LVCMOS33, and `lcd_data` moved into the
  PLL `clk_out` domain.
- 5" colorbar timing preserved from baseline: `lcd_ctrl` uses H_TOTAL=1066,
  V_TOTAL=520 at the actual 40.5 MHz PLL output, i.e. ~73.06 Hz refresh.
  800x480 stripe demo: 33 MHz / (1056 x 505) = ~61.87 Hz; 480x272 demos:
  9 MHz / (525 x 286) = ~59.94 Hz.

## Directory structure

```
| -- README.md / CHANGELOG.md / Development notes.md
| -- 480x272_4.3inch_lcd/
|    | -- lcd_test.gprj, lcd_test.fs.xz, lcd_test_legacy.fs.xz
|    | -- impl/project_process_config.json
|    | -- src/{top.v, vga_timing.v, lcd.cst, lcd.sdc, gowin_rpll/video_pll.{ipc,mod,v}}
| -- 800x480_5inch_lcd/
|    | -- lcd_test.gprj, lcd_test.fs.xz, lcd_test_legacy.fs.xz
|    | -- impl/project_process_config.json
|    | -- src/{top.v, vga_timing.v, lcd.cst, lcd.sdc, gowin_rpll/video_pll.{ipc,mod,v}}
| -- rgb_lcd_4.3inch_colorbar/
|    | -- rgb_lcd_4.3inch_colorbar.gprj, fpga_project_14.fs.xz, fpga_project_14_legacy.fs.xz
|    | -- impl/project_process_config.json
|    | -- src/{top.v, vga_timing.v, lcd.cst, lcd.sdc, gowin_rpll/video_pll.{ipc,mod,v}}
| -- rgb_lcd_5inch_colorbar/
|    | -- rgb_lcd.gprj, rgb_lcd.fs.xz, rgb_lcd_legacy.fs.xz
|    | -- impl/project_process_config.json
|    | -- src/{top.v, lcd_ctrl.v, lcd_data.v, rgb_lcd.cst, lcd.sdc, gowin_rpll/pll_40m.{ipc,mod,v}}
```

## Getting started

- Vendor toolchain: **Gowin EDA V1.9.12.04 (89079)** (GowinSynthesis,
  Place & Route and Programmer; pinned `gw_sh` flow).
- Hardware: Tang Primer 20K core board + Dock/carrier board and the matching
  480x272 (4.3") or 800x480 (5") RGB LCD panel.
- No camera, DDR3 or external memory setup is needed.

## How to use

- Build a project in Gowin EDA V1.9.12.04, or load the recommended `.fs.xz`:
  `xz -d <name>.fs.xz`, then download the resulting `.fs` to **SRAM** with
  the Gowin Programmer. Do not write Flash/SD unless intended.
- Connect the matching LCD panel to the board's RGB LCD connector; the
  patterns start automatically after configuration. On the 5" colorbar demo
  `lcd_bl` (`E10`) is driven high and the board reset `S0` (`T10`) resets the
  pattern/timing logic.
- For 5" colorbar, the actual PLL output is 40.5 MHz (not exactly 40.0 MHz)
  with 1066x520 timing (~73 Hz refresh); this preserves the original demo
  behavior.
- All four new `.fs.xz` prebuilts were SRAM-tested on the board on
  2026-12-30 and confirmed displaying the expected patterns (5" colorbar
  ~73.06 Hz, 5" stripe ~61.87 Hz, 4.3" stripe/colorbar ~59.94 Hz), including
  the 5" colorbar `T10` reset.
- `*_legacy.fs.xz` archives are the original V1.9.8.07/V1.9.8.09 prebuilts
  preserved byte-for-byte for comparison/rollback only; they are not the
  recommended build.

## Pins & controls

| Signal / function | Pin / value | Description |
| --- | --- | --- |
| `clk` | `H11` | 27 MHz board oscillator, LVCMOS33 |
| `rst_n` (5" colorbar only) | `T10` | Active-low board reset `S0`, LVCMOS33 |
| `lcd_dclk` (or `lcd_clk`) | `R9` | LCD pixel clock |
| `lcd_hs` / `lcd_hsync` | `A15` | LCD horizontal sync |
| `lcd_vs` / `lcd_vsync` | `D14` | LCD vertical sync |
| `lcd_de` | `E15` | LCD data enable |
| `lcd_r[4:0]`, `lcd_g[5:0]`, `lcd_b[4:0]` | see each `src/*.cst` | RGB565 LCD data, LVCMOS33 |
| `lcd_bl` (5" colorbar only) | `E10` | LCD backlight enable, driven high |
| No LED pins | - | These demos have no status LED outputs |

## Documentation

- [`Development notes.md`](./Development%20notes.md): baseline audit, rPLL
  regeneration, process config/constraint fixes, simulation checks, build
  evidence, prebuilt/legacy hashes and verification status.
- [`CHANGELOG.md`](./CHANGELOG.md): baseline summary, changes, hashes and
  verification record.

## License

Documentation in this directory (`README.md`, `Development notes.md`,
`CHANGELOG.md`) is licensed under CC-BY-SA-4.0 (SPDX headers at the top of
each document). Original RGB_lcd RTL/project is attributed to its upstream
Sipeed/Tang Primer 20K authors; modified RTL/constraints/configuration retain
upstream project terms; Gowin-generated IP retains Gowin's terms.
