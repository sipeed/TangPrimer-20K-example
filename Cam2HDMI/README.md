<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Cam2HDMI - OV5640 1280x720 HDMI camera demo for Sipeed Tang Primer 20K

This project captures video from an OV5640 camera module, buffers frames in
the onboard DDR3 SDRAM using a three-frame buffer, and outputs 1280x720 HDMI
(TMDS) video on the Sipeed Tang Primer 20K (`GW2A-18C` /
`GW2A-LV18PG256C8/I7`). The OV5640 is configured through SCCB by an on-FPGA
register table; the HDMI output is driven by the Gowin DVI_TX IP and TMDS
serializer.

Target board: Sipeed Tang Primer 20K core board, **GW2A-LV18PG256C8/I7**
(GW2A-18C, PBGA256), 27 MHz clock on `H11`, 1 Gbit DDR3 SDRAM on the core
board, OV5640 camera and HDMI connector on the Dock/carrier board.

## Main features

- OV5640 8-bit DVP camera capture converted to 16-bit RGB565 (`cmos_8_16bit`).
- OV5640 register initialization through the `sccb_master` RTL (SCCB init
  table in `lut_ov5640_rgb565_1280_720.v`), with `I2C_MODE=3` default.
- DDR3 triple frame buffer using the Gowin DDR3 Memory Interface IP
  (DDR3 6.1 wrapper, 1:4 clock ratio, DQ 16, ROW 13 / COL 10 / BANK 3 / RANK 1)
  and the Gowin Video Frame Buffer IP (128-bit data, 27-bit address).
- 1280x720p HDMI/TMDS output at 74.25 MHz pixel clock via DVI_TX IP and
  `TMDS_rPLL` (371.25 MHz serial clock, 37.125 MHz SCCB/control clock).
- Reset button `S0` (`rst_n`, `T10`) debounced to internal reset; `hdmi_hpd`
  (`J11`) gates camera reset/configuration and frame buffer output in the
  original design.
- Six active-low status LEDs (`state_led[5:0]`) showing HDMI HPD, SCCB init
  done, camera vsync activity, TMDS PLL lock, DDR PLL lock and DDR3
  calibration complete.
- Prebuilt bitstream `OV5640_HDMI720P.fs.xz` (xz-compressed) plus complete
  Gowin EDA V1.9.12.04 project sources. The original 60 fps/4x-drive
  baseline prebuilt is also preserved separately as
  `OV5640_HDMI720P_60fps_legacy.fs.xz` for comparison/rollback; see below.

## Directory structure

```
| -- README.md, Development notes.md, CHANGELOG.md
| -- OV5640_HDMI720P_DDR3
     | -- OV5640_HDMI720P.gprj              --> Gowin project (top module: top)
     | -- OV5640_HDMI720P.fs.xz             --> recommended prebuilt (V1.9.12.04, 30fps + 1x drive)
     | -- OV5640_HDMI720P_60fps_legacy.fs.xz --> preserved legacy V1.9.12.02_SP1 prebuilt (comparison only)
     | -- impl/OV5640_HDMI720P_process_config.json --> authoritative process configuration
     | -- src
          | -- top.v, cmos_8_16bit.v, vga_timing.v, testpattern.v, video_timing_check.v
          | -- OV5640_HDMI720P.cst, OV5640_HDMI720P.sdc
          | -- lut_ov5640_rgb565_1280_720.v  --> OV5640 SCCB register table
          | -- sccb_master/, misc/, i2c_master/
          | -- ddr3_memory_interface/, video_frame_buffer/, fifo_hs/, dvi_tx/, i2c_master_gw/, gowin_rpll/
```

Old-IDE `src/*/temp/` scratch and stale `*.vo` model siblings were removed;
the project builds from the active wrappers listed in
`OV5640_HDMI720P.gprj`.

## Getting started

Please confirm the following conditions:

- Vendor build toolchain: **Gowin EDA V1.9.12.04 (89079)** — GowinSynthesis
  (synthesis), Gowin Place & Route / bitstream generation, and Gowin
  Programmer; the project was built with the pinned `gw_sh` CLI flow.
- Sipeed Tang Primer 20K core board with Dock/carrier board, an OV5640 camera
  module (DVP 8-bit) and an HDMI display connected.
- USB-JTAG connection for the Gowin Programmer.

## How to use

- Open `OV5640_HDMI720P_DDR3/OV5640_HDMI720P.gprj` in Gowin EDA
  V1.9.12.04 (89079), build the project (`top` module), and download the
  resulting bitstream to SRAM.
- Alternatively, use the prebuilt `OV5640_HDMI720P.fs.xz` (recommended,
  Gowin V1.9.12.04, 30 fps capture + 1x drive): decompress it with
  `xz -d OV5640_HDMI720P.fs.xz` and load the resulting `.fs` to SRAM with
  the Gowin Programmer. SRAM load is sufficient for testing; do not write
  Flash/SD unless intended.
- Legacy comparison prebuilt: `OV5640_HDMI720P_60fps_legacy.fs.xz` is the
  original baseline prebuilt preserved byte-for-byte (Gowin
  V1.9.12.02_SP1, UserCode `0x00002D3B`, 60 fps OV5640 capture with 4x pad
  drive `0x302c=0xC2`). It produces a clean 1280x720 HDMI 60 Hz image and is
  kept for comparison or rollback to the old behavior, but the 4x drive +
  60 fps camera configuration causes significantly higher OV5640 sensor
  heating and is **not recommended for extended use**. The recommended
  prebuilt remains `OV5640_HDMI720P.fs.xz` (30 fps capture + 1x drive,
  HDMI still 1280x720 60 Hz from the frame buffer).
- Connect the OV5640 camera module and an HDMI display, then press `S0`
  (reset) if needed. The original design gates camera reset/configuration and
  frame buffer reset with **`hdmi_hpd`** (`J11`), so the display must assert
  HPD for the camera SCCB init and HDMI output to start.
- The OV5640 is configured for **1280x720 at 30 fps capture** with **1x pad
  drive** (`0x302c=0x02`, `0x3035=0x21`). The frame buffer outputs 1280x720
  HDMI at 60 Hz, repeating buffered frames as needed. The 30 fps setting
  halves the DVP pixel clock to about 74.25 MHz so that the low-heat 1x pad
  drive is reliable and sensor heating is reduced; the original 60 fps
  setting at 1x/2x drive showed DVP data errors on this setup.

## Status LEDs and controls

The Dock "Orange LED" LEDs are **active-low** (`state_led=0` lights the LED).
In the default configuration:

| LED / signal | Internal status | Meaning |
| ------------ | --------------- | ------- |
| `state_led[0]` | `~init_calib_complete` | ON = DDR3 calibration complete |
| `state_led[1]` | `~DDR_pll_lock` | ON = `mem_pll` locked (302.4 MHz) |
| `state_led[2]` | `~TMDS_pll_lock` | ON = `TMDS_rPLL` locked (371.25 MHz) |
| `state_led[3]` | `~cmos_vs_cnt[4]` | toggles/blinks with camera `cmos_vsync` frames |
| `state_led[4]` | `~i2c_done` | ON = SCCB register init sequence completed |
| `state_led[5]` | `~hdmi_hpd` | ON = HDMI hot-plug detected |
| `S0` | `rst_n` (`T10`) | Board reset button |

Full pin assignments are in `src/OV5640_HDMI720P.cst` and the Tang Primer
20K Dock pin tables in the top-level repository `README.md`. Key pins include
`clk` (`H11`, 27 MHz), `rst_n` (`T10`), `hdmi_hpd` (`J11`), camera
`cmos_scl`/`cmos_sda` (`F14`/`F16`), `cmos_vsync`/`cmos_href`/`cmos_pclk`/
`cmos_xclk` (`G15`/`G14`/`F13`/`G12`), `cmos_db[7:0]`, TMDS differential
pairs and DDR3 SSTL15 pins.

## Development notes

See [`Development notes.md`](./Development%20notes.md) for detailed IP
regeneration, RTL/constraint/config rationale, simulation and build evidence,
and hardware verification notes. See [`CHANGELOG.md`](./CHANGELOG.md) for the
dated change record.

## License

Documentation in this directory (`README.md`, `CHANGELOG.md`) is provided
under CC-BY-SA-4.0 (see the SPDX header at the top of each document). The
original Cam2HDMI RTL and Sipeed Tang Primer 20K project are attributed to
their upstream authors (Sipeed / Gowin); the modified RTL, constraints and
configuration retain the upstream project terms. Gowin IP wrappers and
generated project files retain Gowin Semiconductor terms.
