<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Cam2lcd - OV5640 camera to RGB LCD demos for Sipeed Tang Primer 20K

OV5640 camera capture demos for the Sipeed Tang Primer 20K
(`GW2A-18C` / `GW2A-LV18PG256C8/I7`), driving 480x272 (4.3 inch) or 800x480
(5 inch) RGB LCD panels. The four projects use either a DDR3 triple frame
buffer or a direct asynchronous FIFO. All four use one top-level mode
parameter, `CAMERA_60FPS`, which binds OV5640 frame rate, OV5640 output
drive strength, and LCD refresh rate together:
- `CAMERA_60FPS = 0` (default, 30Hz bundle): OV5640 30 fps (`0x3036=0x46`),
  1x drive (`0x302c=0x02`), LCD ~30 Hz (480: `V_TOTAL` 572 = 29.97 Hz;
  800: `V_TOTAL` 1010 = 30.00 Hz).
- `CAMERA_60FPS = 1` (60Hz bundle): OV5640 60 fps (`0x3036=0x8C`),
  3x drive (`0x302c=0x82`), LCD ~60 Hz (480: `V_TOTAL` 286 = 59.94 Hz;
  800: `V_TOTAL` 505 = 60.01 Hz). **Warning: the 60Hz bundle uses 3x OV5640
  output drive, which can significantly increase sensor heating/temperature.**
  Use the default 30Hz bundle (30 fps + 1x drive) for lower sensor heat; if
  running 60Hz mode for long periods, monitor the OV5640 temperature and
  provide airflow/heatsinking.

Target board: Tang Primer 20K core board with Dock/carrier board, OV5640
camera module and the matching RGB LCD panel.

## Projects

| Project | LCD resolution | Frame storage | Recommended prebuilt | Preserved legacy prebuilt |
| --- | --- | --- | --- | --- |
| `OV5640_LCD480_DDR3` | 480x272 | DDR3 triple frame buffer | `OV5640_LCD480_DDR3.fs.xz` | `OV5640_LCD480_DDR3_legacy.fs.xz` |
| `OV5640_LCD480_FIFO` | 480x272 | Direct async FIFO (30/60 Hz LCD) | `ov5640_480272.fs.xz` | `ov5640_480272_legacy.fs.xz` |
| `OV5640_LCD800_DDR3` | 800x480 | DDR3 triple frame buffer | `OV5640_LCD800_DDR3.fs.xz` | `OV5640_LCD800_DDR3_legacy.fs.xz` |
| `OV5640_LCD800_FIFO` | 800x480 | Direct async FIFO (30/60 Hz LCD) | `ov5640_800480.fs.xz` | `ov5640_800480_legacy.fs.xz` |

All four projects are refreshed with **Gowin EDA V1.9.12.04 (89079)**.
Recommended prebuilts use the default 30Hz bundle (`CAMERA_60FPS = 0`:
30 fps OV5640, 1x drive, ~30 Hz LCD) for lower sensor heating; compatible
prebuilt legacy archives from the original V1.9.8.01 baseline are preserved
for comparison/rollback only. The 60Hz bundle (`CAMERA_60FPS = 1`) selects
60 fps camera, 3x drive and ~60 Hz LCD together; rebuilding is required to
change mode. DDR3 projects use the triple frame buffer at the selected
LCD rate.

## Main features

- OV5640 8-bit DVP capture converted to 16-bit RGB565 (`cmos_8_16bit.v`).
- OV5640 register initialization from an on-FPGA LUT (`lut_ov5640_*.v`);
  unified `CAMERA_60FPS` selects 30fps+1x drive or 60fps+3x drive; external
  DVDD regulator bypass (`0x3031=0x08`) preserved.
- DDR3 projects: DDR3_Deprecated 4.1 controller at 400 MHz (1:4, x16) +
  Video Frame Buffer 2.4 triple buffering for 480x272 or 800x480 RGB LCD.
- FIFO projects: direct asynchronous FIFO (16384x16) to RGB LCD timing
  generator, no DDR3 required; `color_bar` LCD timing is ~29.97/30.00 Hz in
  30Hz mode and ~59.94/60.01 Hz in 60Hz mode, with the frame-wrap vsync
  condition fixed.
- DDR3 projects: `syn_gen` LCD timing follows the same mode binding
  (`V_TOTAL` 572/1010 at 30Hz, 286/505 at 60Hz).
- LEDs are active-low; in normal operation status LEDs are steady on or
  blinking, and off indicates fault/reset/stopped:
  - DDR3 `state_led[0]` on when `init_calib_complete`, `state_led[1]` on when
    out of reset, `state_led[2]` camera heartbeat blink, `state_led[3]` LCD
    heartbeat blink.
  - FIFO `sys_run`/`cam_run` heartbeat blink, `rst_led` on when out of reset.
- 27 MHz board clock on `H11`, reset button `S0`/`rst_n` on `T10`; full pin
  assignments are in each project's `src/top.cst`.

## Directory structure

Each project directory (`OV5640_LCD480_DDR3`, `OV5640_LCD480_FIFO`,
`OV5640_LCD800_DDR3`, `OV5640_LCD800_FIFO`) contains:

```
| -- README.md / CHANGELOG.md / Development notes.md (Cam2lcd root)
| -- <project>
     | -- top.gprj                       --> Gowin project (top module: top)
     | -- <prebuilt>.fs.xz               --> recommended V1.9.12.04 bitstream
     | -- <prebuilt>_legacy.fs.xz        --> preserved original V1.9.8.01 bitstream
     | -- impl
     |    | -- project_process_config.json --> process configuration
     | -- src
          | -- top.v                     --> top module
          | -- top.cst                   --> pin constraints
          | -- lcd.sdc                   --> timing constraints
          | -- cmos_8_16bit.v            --> 8-bit DVP to 16-bit RGB565 capture
          | -- lut_ov5640_rgb565_*.v     --> OV5640 register table (unified 30/60Hz mode)
          | -- i2c_master/               --> opencores I2C master RTL
          | -- gowin_rpll/               --> rPLL configs/wrappers (cmos/sys/mem)
          | -- fifo_hs/                  --> FIFO HS IP wrapper
          | -- video_frame_buffer/       --> Video Frame Buffer IP (DDR3 projects)
          | -- ddr3_memory_interface/    --> DDR3_Deprecated 4.1 IP wrapper (DDR3 projects)
          | -- color_bar.v, video_timing_data.v (FIFO projects)
          | -- syn_gen.v, testpattern.v         (DDR3 projects)
```

## Getting started

- Vendor toolchain: **Gowin EDA V1.9.12.04 (89079)** (GowinSynthesis +
  Place & Route + Programmer; built via the pinned `gw_sh` flow).
- Hardware: Tang Primer 20K core board + Dock/carrier board, OV5640 camera
  module and the matching 480x272 (4.3 inch) or 800x480 (5 inch) RGB LCD.
- USB-JTAG programmer connection; SRAM download is sufficient for testing.

## How to use

- Open a project's `top.gprj` in Gowin EDA V1.9.12.04, build, and download
  the resulting bitstream to SRAM.
- Or use the recommended prebuilt `.fs.xz` in the project directory:
  `xz -d <name>.fs.xz` and load the resulting `.fs` to SRAM with the Gowin
  Programmer. Do not write Flash/SD unless intended.
- Press the board reset button `S0` if needed after configuration. Live
  camera video should appear on the connected RGB LCD.
- Default mode is the 30Hz bundle (`CAMERA_60FPS = 0`, `0x3036=0x46`,
  1x drive, LCD ~30 Hz). To select the 60Hz bundle, set
  `parameter CAMERA_60FPS = 1` in the project `top.v` (`0x3036=0x8C`, 3x
  drive `0x302c=0x82`, LCD ~60 Hz) and rebuild. 60 fps uses ~112 MHz OV5640
  PCLK and 3x drive may increase sensor heating; re-verify timing/temperature
  if that mode is used. If a panel does not accept ~30 Hz, use the 60Hz
  bundle (see Development notes).
- Legacy prebuilts (`*_legacy.fs.xz`) are the original V1.9.8.01 baseline
  images preserved byte-for-byte for comparison/rollback only; they are not
  the recommended build. See `CHANGELOG.md` for hashes/details.

## Mode switching and heating warning

All four projects select their bundle with the single top-level parameter
`parameter CAMERA_60FPS` in `src/top.v` (default `0`):

- `CAMERA_60FPS = 0`: 30Hz bundle = OV5640 30 fps (`0x3036=0x46`) + 1x
  drive (`0x302c=0x02`) + LCD ~30 Hz. Recommended prebuilt mode; lower heat.
- `CAMERA_60FPS = 1`: 60Hz bundle = OV5640 60 fps (`0x3036=0x8C`) + **3x
  drive** (`0x302c=0x82`) + LCD ~60 Hz. Edit `top.v`, rebuild, and regenerate
  the bitstream to switch; 60Hz mode is not provided as a separate default
  prebuilt. If accurate LED timing constraints are needed, also update the
  `lcd_vs` divide in `src/lcd.sdc` (60Hz: 480 = 150150, 800 = 533280;
  default 30Hz: 480 = 300300, 800 = 1066560).
- **High-temperature consequence:** 3x OV5640 output drive in 60Hz mode can
  cause severe sensor heating (earlier board experiments with higher drive
  showed a clean but hot sensor; 2x/60fps was unstable on this module).
  Continuous 60Hz/3x operation should be monitored for temperature; default
  30Hz/1x is strongly recommended for thermal safety. 60 fps also uses
  ~112 MHz OV5640 PCLK, reducing timing margin; re-verify timing if the 60Hz
  bundle is built.
- LED note: all board LEDs are active-low and indicate normal operation by
  steady on (status) or blinking (camera/LCD heartbeat); off means
  fault/reset/stopped. DDR3 LED0/1 are status-on and LED2/3 heartbeat;
  FIFO `rst_led` is status-on and `sys_run`/`cam_run` heartbeat.

## Pins & controls

| Signal / function | Pin / value | Description |
| --- | --- | --- |
| `clk` | `H11` | 27 MHz board oscillator, LVCMOS33 |
| `rst_n` / `S0` | `T10` | Active-low reset button |
| `cmos_scl`, `cmos_sda` | `F14`, `F16` | OV5640 SCCB/I2C |
| `cmos_vsync`, `cmos_href`, `cmos_pclk` | `G15`, `G14`, `F13` | OV5640 DVP timing |
| `cmos_xclk` | `G12` | 24 MHz camera clock output |
| `cmos_db[7:0]` | `T12`..`J14` | OV5640 8-bit DVP data |
| `lcd_dclk`, `lcd_hs`, `lcd_vs`, `lcd_de` | `R9`, `A15`, `D14`, `E15` | RGB LCD control |
| `lcd_r[4:0]`, `lcd_g[5:0]`, `lcd_b[4:0]` | see `src/top.cst` | RGB565 LCD data |
| `state_led[0]` / `state_led[1]` (DDR3) | `L16` / `L14` | active-low: on when DDR3 calibration complete / on when out of reset (normal) |
| `state_led[2]` / `state_led[3]` (DDR3) | `N14` / `N16` | active-low heartbeat blink: camera vsync / LCD vsync |
| `sys_run`, `cam_run`, `rst_led` (FIFO) | `L16`/`L14`/`N14` (480); `C13`/`A13`/`N14` (800) | active-low: LCD heartbeat / camera heartbeat / on when out of reset (normal) |
| DDR3 interface (DDR3 projects) | see `src/top.cst` | SSTL15, BANK_VCCIO = 1.5 V |

## Documentation

- [`Development notes.md`](./Development%20notes.md): IP regeneration,
  clocking/timing constraints, 800x480 DDR3 timing fix, FIFO 30 Hz timing
  and BSRAM feasibility, OV5640 LUT/30 fps/60 fps details, cleanup,
  build/simulation evidence and warning rationale.
- [`CHANGELOG.md`](./CHANGELOG.md): baseline summary, changes, build hashes,
  legacy prebuilt details and verification status.

## License

Documentation in this directory (`README.md`, `Development notes.md`,
`CHANGELOG.md`) is licensed under CC-BY-SA-4.0 (SPDX headers at the top of
each document). Original Cam2lcd RTL/project is attributed to its upstream
Sipeed/Tang Primer 20K authors; modified RTL/constraints/configuration retain
upstream project terms; Gowin-generated IP retains Gowin's terms.
