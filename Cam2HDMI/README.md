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
| -- README.md                              --> this document
| -- CHANGELOG.md                           --> change history and verification record
| -- OV5640_HDMI720P_DDR3
     | -- OV5640_HDMI720P.gprj              --> Gowin project (top module: top)
     | -- OV5640_HDMI720P.fs.xz             --> prebuilt bitstream (V1.9.12.04, 30fps + 1x drive, recommended)
     | -- OV5640_HDMI720P_60fps_legacy.fs.xz --> preserved legacy V1.9.12.02_SP1 prebuilt (60fps + 4x drive, comparison only)
     | -- impl
     |    | -- OV5640_HDMI720P_process_config.json --> authoritative process configuration
     | -- src
          | -- top.v                        --> top module (camera, frame buffer, HDMI)
          | -- OV5640_HDMI720P.cst          --> pin constraints
          | -- OV5640_HDMI720P.sdc          --> timing constraints (PLL/DDR/camera clocks)
          | -- cmos_8_16bit.v               --> 8-bit DVP to 16-bit RGB565 capture
          | -- lut_ov5640_rgb565_1280_720.v --> OV5640 SCCB register table
          | -- sccb_master
          |    | -- sccb_init_top.v         --> SCCB init state machine
          |    | -- sccb_sender.v           --> SCCB bit/byte sender
          | -- misc
          |    | -- clk_init.v              --> rPLL / CLKDIV clock generation
          |    | -- cmos_reset_gen.v        --> camera reset/config delay generator
          |    | -- key_debounce.v          --> reset button debounce
          | -- vga_timing.v                 --> 1280x720 video timing generator
          | -- testpattern.v                --> optional test pattern generator (USE_TPG)
          | -- video_timing_check.v         --> unused timing measurement helper
          | -- ddr3_memory_interface
          |    | -- DDR3MI.ipc              --> IP metadata
          |    | -- DDR3MI.v                --> Gowin DDR3 Memory Interface IP (6.1)
          | -- video_frame_buffer
          |    | -- Video_Frame_Buffer_Top.ipc --> IP metadata
          |    | -- Video_Frame_Buffer_Top.v   --> Gowin Video Frame Buffer IP (2.4)
          | -- fifo_hs
          |    | -- video_fifo.ipc          --> IP metadata
          |    | -- video_fifo.v            --> Gowin FIFO HS IP (1.0)
          | -- dvi_tx
          |    | -- DVI_TX_Top.ipc          --> IP metadata
          |    | -- DVI_TX_Top.v            --> Gowin DVI TX IP (3.0)
          | -- i2c_master_gw/i2c_master
          |    | -- i2c_master_gw.ipc       --> IP metadata (alternative I2C_MODE=2)
          |    | -- i2c_master_gw.v         --> Gowin I2C Master IP (1.0)
          | -- gowin_rpll
          |    | -- cmos_pll.{ipc,mod,v}    --> 27 MHz -> 70.2/35.1 MHz rPLL (unused option)
          |    | -- mem_pll.{ipc,mod,v}     --> 27 MHz -> 302.4 MHz rPLL (DDR/camera clock)
          |    | -- TMDS_rPLL.{ipc,mod,v}   --> 27 MHz -> 371.25/37.125 MHz rPLL
          | -- i2c_master                 --> alternative open I2C master RTL (I2C_MODE=1)
```

The old-IDE `src/*/temp/` synthesis scratch and stale `*.vo` post-PnR model
siblings were removed; the project builds from the active wrappers listed in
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

See [`CHANGELOG.md`](./CHANGELOG.md) for the change history and verification
summary.

- All vendor IP wrappers were regenerated with the pinned **Gowin EDA
  V1.9.12.04 (89079)** runtime for `GW2A-LV18PG256C8/I7` (`gw2a18c-011`):
  - `DDR3MI`: current DDR3 6.1 wrapper via the Tcl `create_ipc` /
    `set_property` / `generate_target` flow, with baseline Cam2HDMI
    parameters (ROW13/COL10/BANK3/RANK1, DQ16/DRAM16, 1:4, CL6/CWL5/AL0,
    BL8, RTT_NOM 60, HIGH drive, tRFC 260000, tRCD/tRP 15000, tRRD/tCKE
    10000, tRC 55000, tRAS 37500, tFAW 40000, tREFI 7800000, `tCK=2500`).
    DDR3 6.1 calibrates and runs on this board with the actual `mem_pll`
    clock of **302.4 MHz** (requested 300 MHz; 27 MHz × 56 / 5); the legacy
    `DDR3_Deprecated` 4.1 fallback was not required.
  - `Video_Frame_Buffer_Top` (VFB 2.4), `DVI_TX_Top` (DVI TX 3.0),
    `video_fifo` (FIFO HS 1.0) and `I2C_MASTER_GW_Top` (I2C Master 1.0) were
    regenerated with pinned `GowinSynthesis` from the runtime
    `ipcore/*/data` templates using the baseline per-IP defines/parameters.
  - `cmos_pll`, `mem_pll` and `TMDS_rPLL` were regenerated with pinned
    `GowinModGen` from the existing `.mod` sources (same defparams: 27 MHz ->
    302.4 MHz actual for `mem_pll`, 27 MHz -> 371.25 MHz with 37.125 MHz
    CLKOUTD for `TMDS_rPLL`; `cmos_pll` remains unused/commented out in
    `clk_init.v`).
  - Generated wrapper source-index comment tables use generic
    `ipcore/...` paths instead of local build-machine install prefixes.
- Process configuration: `impl/OV5640_HDMI720P_process_config.json` is the
  single authoritative configuration (`TopModule=top`,
  `OUTPUT_BASE_NAME=OV5640_HDMI720P`, `Synthesize_tool=GowinSyn`, VCC 1.0 /
  VCCAUX 3.3 / VCCX 3.3, `SSPI=true`); the conflicting duplicate
  `impl/project_process_config.json` was removed after verifying the named
  config is used.
- Timing constraints: `OV5640_HDMI720P.sdc` was updated to express the actual
  PLL outputs and added clocks: `mem_clk` 302.4 MHz, `clk_100M` 100.8 MHz,
  `cam_xclk` 25.2 MHz, `clk_tmds_5x` 371.25 MHz, `clk_37M` 37.125 MHz,
  `clk_74_25` 74.25 MHz, `clk_x1` 75.6 MHz, plus 27 MHz `clk`, camera
  `cmos_pclk` 5.88 ns, `cmos_pclk_div2` (85.034 MHz) and `cmos_vsync`; all
  domains are declared asynchronous per the original design intent.
- RTL cleanups: explicit wire declarations removed parser undeclared-symbol
  diagnostics; the unused `timing_check` instance was removed (it was
  already swept by synthesis); `lut_data` carries a `syn_keep` attribute so
  the OV5640 LUT module is preserved instead of being folded into a pROM
  (this removes the NL0002 swept-module warning).
- OV5640 LUT / thermal / signal-integrity note:
  - `0x302c=0x02` selects **1x output drive** (bits [7:6]=00; no 2x/3x/4x
    `0x42/0x82/0xC2`). `0x3017/0x3018=0xff` are DVP pad output-enable bits,
    not drive strength.
  - `0x3031=0x08` bypasses the OV5640 internal 1.5 V DVDD regulator; the
    Tang Primer 20K Dock supplies external `+1V5` on the camera connector
    DVDD pin (via its 1.5 V LDO), so this is the intended setting and avoids
    internal-regulator heat.
  - The OV5640 register table was verified by SCCB waveform simulation:
    all 248 LUT entries are sent in order, including `0x3031=0x08` and
    `0x302c=0x02`; the end marker and 248-entry table are complete.
  - `0x3035=0x21` selects `sysdiv=2`, halving the DVP PCLK to about
    74.25 MHz for 1280x720 30 fps capture, keeping `0x3036=0x69`. At the
    original `0x3035=0x11` (60 fps, PCLK ~148.5 MHz), 1x drive produced
    garbled/noisy frames and 2x drive produced intermittent corrupt frames
    on this setup; 1x drive with 30 fps produced clean, stable frames and
    reduced sensor heating. HDMI remains 60 Hz from the frame buffer.
- Hardware verification: the final bitstream (User Code `0x00007ED8`,
  Status Code `0x00006020`) was loaded to SRAM only (no Flash/SD write)
  with the Gowin Programmer. The HDMI 1280x720 image was visually confirmed
  clean, the sensor temperature was confirmed improved, and a USB HDMI
  capture sweep recorded 29/29 clean consecutive frames with NumPy gradient
  statistics (`dx` 2.19-2.25, `dy` 2.02-2.07).
- Build verified with **Gowin EDA V1.9.12.04 (89079)** (`run all` via pinned
  `gw_sh`): 0 errors, 0 unrouted nets, 0 setup/hold violations; worst setup
  path slack +2.811 ns, worst hold path slack +0.074 ns, minimum pulse width
  slack +0.096 ns; max frequencies include `mem_clk` 302.4 MHz (Fmax
  2016.129 MHz), `clk_37M` 37.125 MHz (Fmax 178.982 MHz), `clk_74_25`
  74.25 MHz (Fmax 100.913 MHz), `clk_x1` 75.6 MHz (Fmax 98.608 MHz).
  Resources: Logic `3881/20736` (3461 LUT, 348 ALU), Register
  `3727/16173`, BSRAM `16/46` (12 SDPB + 4 SDPX9B), I/O Port `80/207`,
  IOLOGIC `126/207` (16 IODELAY). Remaining 5 warnings are expected:
  3 × CK3000 (GowinSynthesis cross-clock relationship for the asynchronous
  camera/DDR clocks) and 2 × PR1014 (camera `cmos_pclk`/`cmos_vsync` are
  routed on general clock resources because their pins are not dedicated
  clock inputs); all PnR timing endpoints are clean.
- Bitstream/build hashes and the full verification summary are recorded in
  [`CHANGELOG.md`](./CHANGELOG.md) and the workspace worklog. Raw `.fs`
  files are build outputs only (ignored); `OV5640_HDMI720P.fs.xz` is the
  tracked recommended prebuilt deliverable, and
  `OV5640_HDMI720P_60fps_legacy.fs.xz` preserves the original baseline
  prebuilt for comparison/rollback (see `CHANGELOG.md` for hashes and
  header details).

## License

Documentation in this directory (`README.md`, `CHANGELOG.md`) is provided
under CC-BY-SA-4.0 (see the SPDX header at the top of each document). The
original Cam2HDMI RTL and Sipeed Tang Primer 20K project are attributed to
their upstream authors (Sipeed / Gowin); the modified RTL, constraints and
configuration retain the upstream project terms. Gowin IP wrappers and
generated project files retain Gowin Semiconductor terms.
