<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Cam2HDMI Development notes

Detailed technical and verification notes for the Cam2HDMI demo. See
[README.md](./README.md) for concise usage and [CHANGELOG.md](./CHANGELOG.md)
for the dated change and verification record.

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
