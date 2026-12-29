<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Cam2HDMI Changelog

All notable changes to the Cam2HDMI demo (`OV5640_HDMI720P_DDR3`) for the
Sipeed Tang Primer 20K (`GW2A-LV18PG256C8/I7`). Dates are in YYYY-MM-DD.

The upstream baseline of this directory is repository commit
`e469df4c0c9c41824f405a8515decf24ef1e8e6f`. At baseline:
- `Cam2HDMI/README.MD` was a 25-byte one-liner ("S0 is the reset_n button.");
  there was no `CHANGELOG.md` and the top-level README had no Cam2HDMI entry.
- All 8 vendor IP wrappers were generated with Gowin EDA V1.9.12.02_SP1
  (DDR3MI 6.0, Video_Frame_Buffer_Top 2.4, DVI_TX_Top 3.0, video_fifo 1.0,
  I2C_MASTER 1.0, cmos_pll/mem_pll/TMDS_rPLL 1.0).
- The tracked prebuilt `OV5640_HDMI720P.fs.xz` was 150,028 bytes, SHA-256
  `ae73ab264af5efd0f1402f3af29b335069c453f5686587b204a01b5c3108e531`,
  with header Tool Version `V1.9.12.02_SP1(64-bit) (84852)`, CheckSum/UserCode
  `0x2D3B`/`0x00002D3B`, Created Time `Thu Apr 9 11:42:33 2026`. It was built
  before the `0x302c` drive-strength fix and used 4x pad drive.
- 30 tracked old-IDE scratch files under `src/*/temp/**` (part of 23
  tracked Cam2HDMI files containing absolute Windows tool/project paths,
  together with generated wrappers and `.mod` sources) contained scratch
  logs/project files; 5 stale `*.vo` post-PnR models (V1.9.12.02_SP1, not
  listed in the `.gprj`) were tracked; two conflicting process configs
  existed (`OV5640_HDMI720P_process_config.json` and
  `project_process_config.json`).

## [2026-12-29] - Documentation restructure

### Changed

- Moved detailed technical/verification notes from `README.md` into
  `Development notes.md`; README kept as a concise usage/pin reference and
  links to both `Development notes.md` and `CHANGELOG.md`.

## [2026-12-29] - Preserve legacy 60fps prebuilt bitstream

### Added

- `OV5640_HDMI720P_60fps_legacy.fs.xz`: the original baseline prebuilt
  preserved byte-for-byte as a separate legacy comparison/rollback image:
  150,028 bytes, SHA-256
  `ae73ab264af5efd0f1402f3af29b335069c453f5686587b204a01b5c3108e531`;
  header Tool Version `V1.9.12.02_SP1(64-bit) (84852)`, CheckSum/UserCode
  `0x2D3B`/`0x00002D3B`, Created Time `Thu Apr 9 11:42:33 2026`.
  Configuration: 60 fps camera capture (`0x3035=0x11`), 4x OV5640 pad
  drive (`0x302c=0xC2`), HDMI 1280x720 60 Hz output.

### Changed

- `OV5640_HDMI720P.fs.xz` remains the recommended V1.9.12.04 prebuilt
  (30 fps camera capture + 1x pad drive, HDMI 1280x720 60 Hz output from
  the frame buffer). The legacy prebuilt is kept only as a separate file
  for comparison or rollback and does not replace the recommended image.

### Notes

- The legacy 60 fps/4x-drive prebuilt produces a clean HDMI image (verified
  by USB HDMI capture during this maintenance round) but causes
  significantly higher OV5640 sensor heating; it is not recommended for
  extended operation. Use `OV5640_HDMI720P.fs.xz` for normal use.

## [2026-12-29] - Gowin V1.9.12.04 refresh, clean OV5640 1280x720 image, thermal fix

### Added

- `README.md` and this `CHANGELOG.md`, with SPDX documentation license header
  `CC-BY-SA-4.0`.
- Regenerated Cam2HDMI vendor IP wrappers for pinned **Gowin EDA V1.9.12.04
  (89079)** and target `GW2A-LV18PG256C8/I7` (`gw2a18c-011`):
  - `DDR3MI.v` / `DDR3MI.ipc`: current DDR3 6.1 wrapper generated with the
    pinned Tcl `create_ipc`/`set_property`/`generate_target` flow, preserving
    baseline Cam2HDMI parameters (ROW13/COL10/BANK3/RANK1, DQ16/DRAM16,
    1:4, CL6/CWL5/AL0, BL8, RTT_NOM 60, HIGH drive, tRFC 260000,
    tRCD/tRP 15000, tRRD/tCKE 10000, tRC 55000, tRAS 37500, tFAW 40000,
    tREFI 7800000, tCK 2500).
  - `Video_Frame_Buffer_Top.v` (VFB 2.4), `DVI_TX_Top.v` (DVI TX 3.0),
    `video_fifo.v` (FIFO HS 1.0), `I2C_MASTER_GW_Top` wrapper in
    `i2c_master_gw.v` (I2C Master 1.0): regenerated with pinned
    `GowinSynthesis` from runtime `ipcore/*/data` templates and baseline
    defines/parameters.
  - `cmos_pll.v`, `mem_pll.v`, `TMDS_rPLL.v`: regenerated with pinned
    `GowinModGen` from the existing `.mod` sources, same defparams
    (`mem_pll` actual 302.4 MHz = 27 × 56 / 5; `TMDS_rPLL` 371.25 MHz with
    37.125 MHz CLKOUTD; `cmos_pll` unchanged/unused).
- Explicit clock constraints in `OV5640_HDMI720P.sdc` for actual PLL outputs:
  `mem_clk` 302.4 MHz, `clk_100M` 100.8 MHz, `cam_xclk` 25.2 MHz,
  `clk_tmds_5x` 371.25 MHz, `clk_37M` 37.125 MHz, `clk_74_25` 74.25 MHz,
  `clk_x1` 75.6 MHz, in addition to `clk`, `cmos_pclk`,
  `cmos_pclk_div2` and `cmos_vsync`.

### Changed

- `OV5640_HDMI720P.gprj` target/FileList unchanged in structure; all enabled
  IP wrappers now come from the pinned V1.9.12.04 runtime.
- `src/top.v`: added explicit wire declarations (removed parser
  undeclared-symbol diagnostics); removed the unused `timing_check` instance
  (it was already swept during synthesis); added `syn_keep` on `lut_data`
  so the OV5640 LUT module is preserved and the NL0002 swept-module warning
  is eliminated.
- `src/OV5640_HDMI720P.sdc`: updated clock frequencies/ratios to match actual
  PLL outputs and added the missing SCCB/control (`clk_37M`) and `clk_100M`
  clocks; all clock domains remain in asynchronous groups per original intent.
- Process configuration consolidated to the named
  `impl/OV5640_HDMI720P_process_config.json` (verified as the file actually
  used: `OUTPUT_BASE_NAME=OV5640_HDMI720P`, `TopModule=top`,
  `Synthesize_tool=GowinSyn`, VCC 1.0 / VCCAUX 3.3 / VCCX 3.3,
  `SSPI=true`).
- OV5640 LUT (`lut_ov5640_rgb565_1280_720.v`): changed `0x3035` from `0x11`
  (60 fps, `sysdiv=1`) to `0x21` (30 fps, `sysdiv=2`), keeping
  `0x3036=0x69`, `0x302c=0x02` (1x pad drive) and `0x3031=0x08` (bypass
  internal 1.5 V DVDD regulator for the Dock's external +1V5 DVDD rail).
  30 fps halves the DVP PCLK to about 74.25 MHz so the low-heat 1x drive is
  reliable; HDMI output remains 1280x720 60 Hz from the frame buffer.
- Top-level repository `README.md`: added Cam2HDMI table-of-contents entry
  and Examples section linking this README, CHANGELOG and prebuilt
  `OV5640_HDMI720P.fs.xz`, describing the V1.9.12.04 refresh and 30 fps
  capture / 1x drive thermal tuning.
- Replaced the one-line `Cam2HDMI/README.MD` with the full `README.md`
  (case rename).

### Fixed

- Regenerated all vendor IP for pinned Gowin V1.9.12.04 instead of mixed
  V1.9.12.02_SP1 outputs.
- Removed tracked old-IDE scratch files under `src/*/temp/**` (30 files)
  and stale `.vo` post-PnR models (5 files), plus the conflicting duplicate
  `impl/project_process_config.json`. Build verified with only the named
  process config; no FileList entries referenced the removed files.
- Sanitized generated IP wrapper source-index comment tables to generic
  `ipcore/...` paths (no local build-machine prefixes).
- Fixed the image corruption seen after the V1.9.12.04 refresh: at 60 fps
  the OV5640 DVP PCLK (~148.5 MHz) is not reliable with 1x drive (garbled
  frame) or 2x drive (intermittent corrupted frames); switching to 30 fps
  (`0x3035=0x21`) with 1x drive (`0x302c=0x02`) produced clean stable
  frames and improved sensor temperature versus the old 4x-drive prebuilt.
- Preserved the OV5640 heat mitigation: no `0x302c` 2x/3x/4x drive values;
  `0x3017/0x3018=0xff` are pad output enables, not drive strength;
  `0x3031=0x08` is appropriate with the Dock's external 1.5 V DVDD supply.

### Verified

- Baseline audit before edits (pinned V1.9.12.04 baseline build): 0 errors,
  0 timing violations; 7 WARN lines (2 NL0002 swept modules, 3 CK3000,
  2 PR1014) plus 5 parser undeclared-symbol diagnostics; named process
  config confirmed in use.
- IP regeneration verification: all 8 wrappers generated with V1.9.12.04;
  port lists diff empty vs baseline for DDR3MI/VFB/DVI/FIFO/I2C; generated
  DDR3 6.1 temp parameters match baseline Cam2HDMI values; rPLL defparams
  unchanged; wrapper source paths sanitized.
- OV5640 LUT/SCCB simulation:
  - `logs/cam2hdmi_lut_drive_check_20261229.txt`: 248-entry table intact,
    `0x302c=0x02`, end marker `0xffffffff`.
  - `logs/cam2hdmi_sccb_lut_seq_check_20261229.txt`: all 248 SCCB writes
    decoded in order; write #247 `0x3031=0x08`, write #248 `0x302c=0x02`,
    `0x3017/0x3018=0xff`; 0 frame errors.
- Build (pinned Gowin EDA V1.9.12.04 (89079), `gw_sh` `run all`,
  `logs/cam2hdmi_build_final_20261229.log`): **0 errors, 0 unrouted nets,
  0 setup/hold violations**. Remaining 5 warnings are expected: 3 × CK3000
  (GowinSynthesis cross-clock relationship for asynchronous camera/DDR
  clocks) and 2 × PR1014 (camera `cmos_pclk`/`cmos_vsync` routed on general
  clock resources because they are not dedicated clock pins).
  - Timing: worst setup path slack +2.811 ns, worst hold path slack
    +0.074 ns, minimum pulse width slack +0.096 ns; Fmax: `clk` 264.107 MHz
    @27 MHz, `cmos_pclk` 468.689 MHz @170.068 MHz, `cmos_vsync` 653.061 MHz
    @0.1 MHz, `mem_clk` 2016.129 MHz @302.4 MHz, `clk_37M` 178.982 MHz
    @37.125 MHz, `clk_74_25` 100.913 MHz @74.25 MHz, `clk_x1` 98.608 MHz
    @75.6 MHz, `cmos_pclk_div2` 182.073 MHz @85.034 MHz.
  - Resources: Logic `3881/20736` (3461 LUT, 348 ALU), Register `3727/16173`,
    BSRAM `16/46` (12 SDPB + 4 SDPX9B), I/O Port `80/207`, IOLOGIC `126/207`
    (IDES8_MEM 16, OSER8 23, OSER8_MEM 20, OSER10 4, IODELAY 16).
  - Pin report: 80 constrained ports; 80 top-level pins placed per CST
    (differential clock/data pairs and DDR DQS pairs confirmed).
- Artifacts (final):
  - Netlist `.vg` SHA-256
    `7832f9916d2c3433fb02c030d8abeb48f11b3f6372e72b527689e29b3a89f78e`
  - `.bin` SHA-256
    `2a98ab4f1619e3de4036a5757b331b5cbda2f2c95ed57fdbcbd55b2a7240b970`
  - raw `.fs` 7,261,999 bytes, SHA-256
    `5b291da0e3c0e254edd53304769a33908053c71675115827cd7a4b79a8faf4a9`;
    UserCode/CheckSum `0x00007ED8`/`0x7ED8`; Tool Version
    `V1.9.12.04 (89079)`, Created Time `Tue Dec 29 21:15:16 2026`.
  - Prebuilt `OV5640_HDMI720P.fs.xz` 155,776 bytes, SHA-256
    `78ff8e3ba63a7651c402f7957999446b3c73ca9042857eb1f6e403becbd055f3`;
    `xz -dc` round-trip byte-identical to raw `.fs`.
- Hardware verification (SRAM load only, no Flash/SD writes):
  - Programmer log `logs/cam2hdmi_final_program_20261229_211523.log`
    reports User Code `0x00007ED8`, Status Code `0x00006020`, device
    GW2A-18C `0x0000081B`.
  - User visually confirmed clean 1280x720 HDMI image and improved OV5640
    temperature with the 1x-drive/30 fps configuration.
  - USB HDMI capture analysis (NumPy): 1x+30fps burst recorded 30 frames
    (first capture frame black during capture startup) with all 29 usable
    frames clean/stable (`logs/cam2hdmi_capture_20261229_1x30fps/burst_stats.txt`:
    `dx` 2.19-2.25, `dy` 2.02-2.07); previous 60 fps tests were documented
    as garbled at 1x and intermittently corrupt at 2x, old baseline 4x was
    clean but hot.
