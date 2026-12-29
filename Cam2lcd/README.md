<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Cam2lcd - OV5640 camera to RGB LCD demos for Sipeed Tang Primer 20K

OV5640 camera capture demos for the Sipeed Tang Primer 20K
(`GW2A-18C` / `GW2A-LV18PG256C8/I7`), driving 480x272 (4.3 inch) or 800x480
(5 inch) RGB LCD panels. The four projects use either a DDR3 triple frame
buffer (refreshed at the LCD timing rate) or a direct asynchronous FIFO.

Target board: Tang Primer 20K core board with Dock/carrier board, OV5640
camera module and the matching RGB LCD panel.

## Projects

| Project | LCD resolution | Frame storage | Recommended prebuilt | Preserved legacy prebuilt |
| --- | --- | --- | --- | --- |
| `OV5640_LCD480_DDR3` | 480x272 | DDR3 triple frame buffer | `OV5640_LCD480_DDR3.fs.xz` | `OV5640_LCD480_DDR3_legacy.fs.xz` |
| `OV5640_LCD480_FIFO` | 480x272 | Direct async FIFO | `ov5640_480272.fs.xz` | `ov5640_480272_legacy.fs.xz` |
| `OV5640_LCD800_DDR3` | 800x480 | DDR3 triple frame buffer | `OV5640_LCD800_DDR3.fs.xz` | `OV5640_LCD800_DDR3_legacy.fs.xz` |
| `OV5640_LCD800_FIFO` | 800x480 | Direct async FIFO | `ov5640_800480.fs.xz` | `ov5640_800480_legacy.fs.xz` |

All four projects are refreshed with **Gowin EDA V1.9.12.04 (89079)**.
Recommended prebuilts use the default **30 fps** camera setting and **1x**
OV5640 output drive (`0x302c=0x02`) for lower sensor heating; compatible
prebuilt legacy archives from the original V1.9.8.01 baseline are preserved
for comparison/rollback only.

## Main features

- OV5640 8-bit DVP capture converted to 16-bit RGB565 (`cmos_8_16bit.v`).
- OV5640 register initialization from an on-FPGA LUT (`lut_ov5640_*.v`);
  1x output drive and external-DVDD regulator bypass preserved.
- DDR3 projects: DDR3_Deprecated 4.1 controller at 400 MHz (1:4, x16) +
  Video Frame Buffer 2.4 triple buffering for 480x272 or 800x480 RGB LCD.
- FIFO projects: direct asynchronous FIFO (16384x16) to RGB LCD timing
  generator, no DDR3 required.
- 30 fps default camera mode; set `parameter CAMERA_60FPS = 1` in `top.v` to
  enable the legacy 60 fps camera mode.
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
          | -- lut_ov5640_rgb565_*.v     --> OV5640 register table (30 fps default)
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
- Default camera mode is 30 fps (`0x3036=0x46`); the top parameter
  `CAMERA_60FPS = 0` is the default. Change it to `1` (`0x3036=0x8C`, legacy
  60 fps) and rebuild if needed. FIFO projects forward the camera stream
  directly without a frame buffer; if the image is unstable at 30 fps,
  rebuild the FIFO project with `CAMERA_60FPS = 1` (see Development notes).
- Legacy prebuilts (`*_legacy.fs.xz`) are the original V1.9.8.01 baseline
  images preserved byte-for-byte for comparison/rollback only; they are not
  the recommended build. See `CHANGELOG.md` for hashes/details.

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
| `state_led[0]` / `state_led[1]` (DDR3) | `L16` / `L14` | `init_calib_complete` / `rst_n`; `state_led[3:2]` unused (0) |
| `sys_run`, `cam_run`, `rst_led` (FIFO) | `L16`/`L14`/`N14` (480); `C13`/`A13`/`N14` (800) | LCD frame activity / camera frame activity / reset LED |
| DDR3 interface (DDR3 projects) | see `src/top.cst` | SSTL15, BANK_VCCIO = 1.5 V |

## Documentation

- [`Development notes.md`](./Development%20notes.md): IP regeneration,
  clocking/timing constraints, 800x480 timing fix, OV5640 LUT/30 fps/60 fps
  details, cleanup, build/simulation evidence and warning rationale.
- [`CHANGELOG.md`](./CHANGELOG.md): baseline summary, changes, build hashes,
  legacy prebuilt details and verification status.

## License

Documentation in this directory (`README.md`, `Development notes.md`,
`CHANGELOG.md`) is licensed under CC-BY-SA-4.0 (SPDX headers at the top of
each document). Original Cam2lcd RTL/project is attributed to its upstream
Sipeed/Tang Primer 20K authors; modified RTL/constraints/configuration retain
upstream project terms; Gowin-generated IP retains Gowin's terms.
