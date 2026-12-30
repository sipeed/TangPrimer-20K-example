<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Cam2lcd Development notes

Detailed technical notes for the four Cam2lcd demos. See
[README.md](./README.md) for concise usage/pins and
[CHANGELOG.md](./CHANGELOG.md) for the dated change record and build hashes.

## Toolchain and baseline

- Pinned vendor toolchain: **Gowin EDA V1.9.12.04 (89079)**
  (GowinSynthesis, GowinModGen, Gowin Place & Route / Programmer via `gw_sh`).
- Target: `GW2A-LV18PG256C8/I7` (GW2A-18C, PBGA256, `gw2a18c-011`).
- Baseline directory came from repository commit `e469df4` with all four
  projects using Gowin V1.9.8.07 Education IP wrappers and V1.9.8.01
  prebuilt bitstreams (2022).
- Cleanup performed after verifying the rebuilt projects need none of these:
  - removed 8 stale tracked `*.vo` post-PnR model siblings (not in `.gprj`);
  - removed tracked `OV5640_LCD800_DDR3/top.gprj.user` user file;
  - removed 4 tracked raw `*.fs` files; recommended deliverables are the
    four new `*.fs.xz` archives, and the original V1.9.8.01 raw `.fs` images
    were preserved byte-for-byte as `*_legacy.fs.xz` (see `CHANGELOG.md`);
  - kept the two disabled `top.rao` GAO configuration files (not enabled in
    any `.gprj`).

## Vendor IP regeneration (V1.9.12.04)

All 18 `.ipc` wrappers across the four projects were regenerated with the
pinned toolchain from the runtime templates; `.ipc` target/parameter metadata
was retained (`.ipc` schema versions stay as the baseline 3.0/1.0/1.0).

### rPLL (10 wrappers, GowinModGen)

Regenerated from scratch copies of each project's `.mod` (same dividers and
requested frequencies); committed `.mod` `-path` lines were sanitised to the
generic relative path `src/gowin_rpll/` (removing baseline local Windows
user paths). Generated headers report Tool Version `V1.9.12.04`, IP Version
`1.0`, same port lists and defparams:

| Project | PLL | Input -> actual output |
| --- | --- | --- |
| `OV5640_LCD480_DDR3` | `cmos_pll` / `sys_pll` / `mem_pll` | 27 -> 24 MHz (`cmos_clk`/`cmos_xclk`); 24 -> 9 MHz (`video_clk`); 24 -> 400 MHz (`memory_clk`) |
| `OV5640_LCD480_FIFO` | `sys_pll` / `cmos_pll` | 27 -> 9 MHz (`video_clk`); 9 -> 24 MHz (`cmos_clk`/`cmos_xclk`) |
| `OV5640_LCD800_DDR3` | `cmos_pll` / `sys_pll` / `mem_pll` | 27 -> 24 MHz; 24 -> 32 MHz (`video_clk`); 24 -> 400 MHz (`memory_clk`) |
| `OV5640_LCD800_FIFO` | `cmos_pll` / `sys_pll` | 27 -> 24 MHz; 24 -> 32 MHz (`video_clk`) |

### DDR3MI (2 wrappers, `DDR3_Deprecated` 4.1)

- Regenerated the wrappers in `OV5640_LCD480_DDR3` and
  `OV5640_LCD800_DDR3` with pinned `GowinSynthesis` from the runtime
  `ipcore/DDR3_Deprecated/data/ddr3_1_4` templates, the same approach
  verified on this board for DDR-test.
- Preserved baseline parameters: DDR3 2 Gbit x16, 1:4 clock ratio, DQ16 /
  DRAM16, ROW14 / COL10 / BANK3 / RANK1, 400 MHz `memory_clk`, CL5 / CWL5 /
  AL0, BURST 8 / SEQ, RTT_NOM 40, RTT_WR OFF, OUTPUT_DRV LOW,
  USER_REFRESH OFF, ADDR_CMD_MODE 1T, tRCD/tRP 12500, tRRD/tRTP/tWTR 7500,
  tRC 55000, tRAS 37500, tFAW 40000, tCKE 75000, tREFI 7800000, tRFC
  160000, tDLLK 512, debug parameters `101/6/40/40`.
- The baseline `.ipc` used the old `app_burst_number` interface; the
  regenerated 4.1 wrapper keeps `app_burst_number[5:0]` and 28-bit `addr`,
  matching `top.v` and VFB. The current DDR3 6.1 IP was not used because
  DDR-test showed it fails `init_calib_complete` at 400 MHz on this GW2A
  board while DDR3_Deprecated 4.1 runs DDR3-800.
- Wrapper source-index comment tables were sanitised to generic
  `ipcore/DDR3_Deprecated/...` paths.

### Video Frame Buffer (2 wrappers, VFB 2.4)

- Regenerated the VFB wrapper in both DDR3 projects with pinned
  `GowinSynthesis` from the runtime `ipcore/VFB/data` templates with the
  baseline defines (`MEM_DDR3`, `DEF_ADDR_WIDTH 28`, `SRAM_DATA_WIDTH_128`,
  burst 64/64, 16-bit video, `DEF_IMAGE_SIZE 32'h00800000`,
  `USE_THREE_FRAME_BUFFER`, FIFO depth 2048, `Disable_IO_Insertion=true`)
  plus `BURST_NUMBER_ENABLE` to expose `O_app_burst_number[5:0]` for the
  DDR3_Deprecated 4.1 interface.
- Generated header reports Tool Version `V1.9.12.04`, IP Version `2.4`;
  `O_addr[27:0]` and all ports match `top.v`. In VFB 2.4 the wrapper maps the
  single VFB burst-number bit to all `O_app_burst_number[5:0]` bits (same
  effective connectivity as the baseline synthesized netlist).
- Source-index paths sanitised to generic `ipcore/VFB/...`.

### FIFO_HS (4 wrappers, FIFO HS 1.0)

- DDR3 projects: depth 4096, 16-bit, with `Count_R` (`ReadDataNum=true`),
  `Rnum[12:0]`; used inside/tracked for the VFB/DDR3 path.
- FIFO projects: depth 16384, 16-bit, without `Count_R`
  (`ReadDataNum=false`); used as the direct camera-to-LCD async FIFO.
- Common defines: `En_Output_Reg`, `Ctrl_By_RdEn`, `EBR_BASED`, `En_Reset`,
  `Reset_Synchronization`.
- Generated with pinned `GowinSynthesis` from `ipcore/FIFO_HS/data`
  templates; headers Tool Version `V1.9.12.04`, IP Version `1.0`; source
  paths sanitised to generic `ipcore/FIFO_HS/...`.
- Note: synthesis of the regenerated 16384 FIFO projects emits AG0100/AG0101
  warnings for internal full-flag signals (`wfull_val1_s10` / `Full_s8`)
  inside the encrypted FIFO IP; PnR, timing, and bitstream generation complete
  without errors. See warning section below.

## RTL / configuration / constraint changes

### 800x480 DDR3 display timing fix

The baseline `OV5640_LCD800_DDR3/src/top.v` instantiated `syn_gen` with
800x600 timing parameters (`I_v_total=628`, `I_v_res=600`,
`I_rd_vres=600`), even though the LCD is 800x480 and the 800_FIFO project
uses 800x480 `color_bar` timings. This was corrected to match the 800x480
timing reference:

- `I_h_total=1056`, `I_h_sync=128`, `I_h_bporch=88`, `I_h_res=800`
- `I_v_total=505` (480 active + 3 sync + 21 back porch + 1 front porch),
  `I_v_sync=3`, `I_v_bporch=21`, `I_v_res=480`
- `I_rd_hres=800`, `I_rd_vres=480`

At `video_clk` = 32 MHz this gives 32 MHz / (1056 x 505) = ~59.99 Hz LCD
refresh and reads 480 lines from the 480-line camera buffer. Simulation
confirms 800x480 active/de/rden counts over 533280 clocks
(`logs/cam2lcd_sim_checks_20261229.txt`).

### Unified top mode parameter (30Hz/60Hz bundle) + LED semantics

- All four projects now use one top-level parameter
  `parameter CAMERA_60FPS = 0` in `top.v` as the single mode selector,
  binding OV5640 frame rate, OV5640 output drive and LCD refresh rate:
  - `CAMERA_60FPS = 0` (default, 30Hz bundle): OV5640 30 fps
    (`0x3036=0x46`), 1x output drive (`0x302c=0x02`), LCD ~30 Hz.
  - `CAMERA_60FPS = 1` (60Hz bundle): OV5640 60 fps (`0x3036=0x8C`),
    3x output drive (`0x302c=0x82`), LCD ~60 Hz. 3x drive follows the
    user-requested mode binding and may increase sensor heating; 60 fps
    OV5640 PCLK is ~112 MHz (timing caveat below).
- OV5640 LUT registers (all four LUT files):
  - `0x3035 = 0x11` unchanged.
  - `0x3036 = (cam_60fps ? 8'h8C : 8'h46)` (30 fps PLL multiplier 70 /
    60 fps multiplier 140; 24 MHz XVCLK/`0x3037` preserved; approximate
    DVP PCLK ~56 MHz at 30 fps, ~112 MHz at 60 fps).
  - `0x302c = (cam_60fps ? 8'h82 : 8'h02)` (30Hz -> 1x, 60Hz -> 3x;
    drive encoding comment `0x02=1x, 0x42=2x, 0x82=3x, 0xC2=4x`).
  - `0x3031 = 0x08` (bypass internal 1.5V regulator; Dock supplies external
    +1V5 DVDD), `0x3017/0x3018 = 0xFF` pad output enables.
  - Explicit LUT index 256 end marker `{8'hff, 24'hffffff}` preserves the
    `i2c_config` done condition after the 256 register writes (baseline
    `e469df4` had replaced the old index-255 marker with the 0x302c write).
- Unified LCD timing binding (applies to FIFO `color_bar` and DDR3
  `syn_gen`):
  - 480x272 @ `video_clk` 9 MHz: 60Hz mode `V_TOTAL=286` (525x286 =
    150150 cycles = 59.94 Hz); 30Hz mode `V_TOTAL=572` (525x572 = 300300
    cycles = 29.97 Hz).
  - 800x480 @ `video_clk` 32 MHz: 60Hz mode `V_TOTAL=505` (1056x505 =
    533280 cycles = 60.01 Hz); 30Hz mode `V_TOTAL=1010` (1056x1010 =
    1066560 cycles = 30.00 Hz).
  - FIFO: `color_bar` `V_FP` defaults 288/506 (30Hz); `video_timing_data`
    passes `CAMERA_60FPS` to override `V_FP` 2/1 in 60Hz mode. Frame-wrap
    vsync compare fixed from `v_cnt == V_ACTIVE+V_FP+V_SYNC+V_BP` (never
    reached) to `v_cnt == V_TOTAL - 1`.
  - DDR3: `top.v` localparam `LCD_V_TOTAL` selects 286/572 (480) or
    505/1010 (800) by `CAMERA_60FPS`; 480 60Hz changed from baseline 284 to
    286 to unify with FIFO timing.
- LED semantics (all LEDs active-low; normal = steady on or blinking; off =
  fault/reset/stopped):
  - DDR3 (`state_led[3:0]`): `[0] = ~init_calib_complete` (on when DDR3
    calibration complete), `[1] = ~rst_n` (on when out of reset),
    `[2] = ~cam_running[5]` (blink on `cmos_vsync`, camera heartbeat),
    `[3] = ~lcd_running[5]` (blink on `lcd_vs`, LCD heartbeat).
  - FIFO: `sys_run`/`cam_run` remain heartbeat blink counters on
    `lcd_vs`/`cmos_vsync`; `rst_led = ~rst_n` (on when out of reset).
  - Because frame rates halve in 30Hz mode, LED heartbeat cadence is half
    of 60Hz mode (~0.47 Hz full cycle vs ~0.94 Hz with bit[5] taps).
  - This supersedes the earlier interim tie-off `state_led[3:2]=2'b00`
    (which lit active-low LEDs 2/3) and `state_led[3:2]=2'b11` (off).

### FIFO projects: 30 Hz LCD timing (no frame buffer)

- Direct async FIFO projects have no frame buffer; LCD timing `color_bar`
  reads pixels directly from the 16384x16 FIFO. Default 30 fps camera at
  60 Hz LCD would underflow, so user selected option 3 (30 Hz LCD timing,
  no frame buffer, no DDR3) on 2026-12-29; the unified top parameter above
  now binds LCD rate to mode for all four projects.
- FIFO color_bar 30Hz timing: 480 `V_FP` 2 -> 288 (`V_TOTAL` 572, 29.97 Hz
  @9 MHz); 800 `V_FP` 1 -> 506 (`V_TOTAL` 1010, 30.003 Hz @32 MHz).
  Active timing/sync widths/porches unchanged; only front porch/frame length
  grows. 60Hz mode (`CAMERA_60FPS=1`) restores `V_FP` 2/1, `V_TOTAL`
  286/505.
- Why not a BSRAM frame buffer: GW2A-18 has 46 BSRAM blocks (828 Kbit raw;
  47,104 16-bit words = 92 KiB usable in `1K x 16` mode). A 480x272 RGB565
  frame needs 130,560 pixels = 128 blocks (2.78x the device); triple = 383
  blocks (8.3x). 800x480 needs 375 blocks (8.15x); triple = 1,125 blocks
  (24.5x). The 16-BSRAM FIFO holds only 34.1 lines (480) or 20.5 lines
  (800); all 46 BSRAMs would still hold only 36% / 12% of one frame.
  Gowin VFB IP is DDR2/DDR3-backed (`Memory_Type=DDR3`), not BSRAM. See
  `DOC/DS102-2.7.8` Table 1-1 and `DOC/UG285-1.5` Table 2-1 and workspace
  `WORKLOG-20261229.md`.
- Timing note for 60Hz mode: SDC keeps the baseline `cmos_pclk` 10 ns
  (100 MHz) constraint. 30 fps actual PCLK (~56 MHz) has ample margin;
  60 fps (~112 MHz) reduces margin and should be re-verified (tighten
  `cmos_pclk` constraint to ~8.93 ns) if 60Hz mode is built for hardware.

### DDR3 VFB 2.4 output alignment fix (2026-12-30)

- User SRAM test of the initial 4.3" DDR3 build reported horizontal image
  misalignment (image itself now confirmed good after the fix below).
- Root cause: baseline DDR3 `top.v` delayed `lcd_hs`/`lcd_vs`/`lcd_de` with
  `localparam N=7` tap `[4]` (4-cycle delay), matching the old V1.9.8.07 VFB
  IP. Regenerated VFB 2.4 has 1-cycle output latency (the working Cam2HDMI
  VFB 2.4 reference uses `Pout_*_dn[1]`), so tap `[4]` shifted LCD sync/DE
  by 3 pixel clocks relative to `O_vout0_den`/`O_vout0_data`.
- Fix (both DDR3 `top.v`): `localparam N = 2`,
  `Pout_hs_dn[1]`/`Pout_vs_dn[1]`/`Pout_de_dn[1]`; LED tie-off was then
  superseded by the unified active-low LED semantics above.

### Other RTL/cleanup changes

- `top.v` (all four): added `/*synthesis syn_keep=1*/` on `lut_data` so the
  OV5640 LUT module is preserved (removes NL0002 swept-module warning);
  added `cam_60fps_sel` wire from `CAMERA_60FPS`; DDR3 LEDs were later
  changed from undriven/tie-off to active-low normal-on/blinking status
  (`state_led[0]` init complete, `[1]` reset released, `[2]` camera
  heartbeat, `[3]` LCD heartbeat; see unified mode section above).
- `i2c_master/i2c_config.v` (all four): `i2c_read_req` tied to `1'b0`
  (write-only register configuration path; removes EX1998 undriven net).
- `cmos_8_16bit.v`, `syn_gen.v`, `testpattern.v`, opencores I2C RTL: kept
  per-project baseline behavior; no rewrite of the I2C core (its
  synthesis-only EX2629/EX3827/EX3791 warnings are upstream opencores
  simulation constructs). FIFO `color_bar.v`/`video_timing_data.v` were
  changed in the 30 Hz follow-up above.

### Process configuration

- Kept the existing `impl/project_process_config.json` per project as the
  sole config (no duplicate file); fixed fields:
  - `TopModule` = `top` for all four (FIFO projects previously had empty
    `TopModule`; during the baseline audit `gw_sh` had generated an untracked
    `impl/top_process_config.json` for those two projects; after fixing the
    config the generated file was removed and does not reappear).
  - `OUTPUT_BASE_NAME`: `OV5640_LCD480_DDR3`, `ov5640_480272`,
    `OV5640_LCD800_DDR3`, `ov5640_800480` (matching the prebuilt basenames;
    previously all were `top`).
  - Added `VCC="1.0"`, `VCCAUX=3.3`, `VCCX="3.3"` (verified effective
    `device.cfg`: `vcc=1.0`, `vccx=3.3`, `compress=false`, `SSPI=true`);
    kept `Synthesize_tool="GowinSyn"`, `COMPRESS=false` and existing
    DONE/READY settings per project.

### Timing constraints (`lcd.sdc`)

All four SDCs now declare actual input clocks, PLL-generated clocks and
asynchronous clock groups:

- Common: `clk` 27 MHz (37.037 ns), `cmos_pclk` 10 ns, `cmos_vsync`
  1000 ns.
- DDR3 projects:
  - `cmos_clk` = `clk` x 8 / 9 = 24 MHz (`cmos_pll_m0/rpll_inst/CLKOUT`)
  - `video_clk` = `cmos_clk` x 3 / 8 = 9 MHz (480) or x 4 / 3 = 32 MHz
    (800) (`sys_pll_m0/rpll_inst/CLKOUT`)
  - `mem_clk` = `cmos_clk` x 50 / 3 = 400 MHz
    (`mem_pll_m0/rpll_inst/CLKOUT`)
  - `dma_clk` = `mem_clk` / 4 = 100 MHz at
    `DDR3_Memory_Interface_Top_inst/gw3_top/i4/fclkdiv/CLKOUT`
  - `cmos_16bit_clk` = `cmos_pclk` / 2 at `[get_nets {cmos_16bit_clk}]`
    (`cmos_8_16bit_m0` `de_o` used as VFB write clock)
  - `lcd_vs` generated from `video_clk` for the LCD heartbeat counter
    (default 30Hz mode: 480 `525x572=300300` cycles; 800
    `1056x1010=1066560` cycles; a 60Hz-mode rebuild should update the
    divide to 150150/533280) on `[get_nets {lcd_vs_d}]`.
  - separate asynchronous groups for `clk`, `cmos_clk`, `video_clk`,
    `lcd_vs`, `mem_clk`, `dma_clk`, `cmos_pclk`, `cmos_16bit_clk`,
    `cmos_vsync`.
- FIFO projects:
  - 480: `video_clk` = `clk` / 3 = 9 MHz (`sys_pll_m0`), `cmos_clk` =
    `video_clk` x 8 / 3 = 24 MHz (`cmos_pll_m0`); 800: `cmos_clk` =
    `clk` x 8 / 9 = 24 MHz (`cmos_pll_m0`), `video_clk` = `cmos_clk` x 4 / 3
    = 32 MHz (`sys_pll_m0`).
  - `lcd_vs` generated from `video_clk` with one frame period (480:
    525 x 572 = 300300 cycles; 800: 1056 x 1010 = 1066560 cycles, matching
    the default 30 fps/30 Hz FIFO timing; `CAMERA_60FPS = 1` builds use the
    60 Hz frame counts 150150/533280 and should update the SDC accordingly)
    on `[get_nets {lcd_vs_d}]`.
  - `lcd_dclk` generated inverted from `video_clk` (`-invert`,
    divide_by 1) on `[get_nets {n4_6_3}]`; this constrains the inverted
    video clock used for `lcd_dclk` and the FIFO negative-edge reset logic
    and eliminates the auto-generated 100 MHz default clock/removal
    violations.
  - asynchronous groups for `clk`, `{video_clk lcd_dclk}`, `cmos_clk`,
    `lcd_vs`, `cmos_pclk`, `cmos_vsync`.
- `lcd_vs` has a ~33.33 ms period (~29.97/30.00 Hz) in all default 30Hz
  builds (DDR3 and FIFO) and ~16.67 ms in 60Hz mode; the timing report
  prints 0.000 MHz due to MHz rounding but checks the domain cleanly.

## Simulation and static checks

- LUT checks for all four LUT files, both `cam_60fps=0` and `=1`
  (`logs/cam2lcd_unified_sim_part1_20261230.txt`): index 208
  `0x3035=0x11`; index 209 `0x3036=0x46` (30Hz) / `0x8C` (60Hz); index
  254 `0x3031=0x08`; index 255 `0x302c=0x02` (30Hz 1x) / `0x82` (60Hz 3x);
  index 256 end marker `0xFF_FFFF_FF`; earlier entries spot-checked.
- Unified mode timing simulation
  (`logs/cam2lcd_unified_sim_part2_20261230.txt`): `syn_gen` PASS for
  480x272@60Hz (150150 cycles/130560 active), 480x272@30Hz (300300/130560),
  800x480@60Hz (533280/384000), 800x480@30Hz (1066560/384000); `color_bar`
  800x480 60Hz PASS (533280/384000); `TIMING_CHECK PASS`.
- FIFO 30Hz follow-up simulation (`logs/cam2lcd_fifo30hz_sim_20261229.txt`):
  `color_bar` PASS for 480/800 in 30Hz default and 60Hz override modes
  (480: 300300/150150 cycles, 130560 active; 800: 1066560/533280 cycles,
  384000 active); periodic vsync and parameter map PASS; existing timing
  sim rerun PASS.
- Evidence logs: `logs/cam2lcd_sim_checks_20261229.txt`,
  `logs/cam2lcd_fifo30hz_sim_20261229.txt`,
  `logs/cam2lcd_unified_sim_part1_20261230.txt`,
  `logs/cam2lcd_unified_sim_part2_20261230.txt` (all PASS).

## Build evidence (pinned Gowin EDA V1.9.12.04, 89079)

Unified-mode `run all` builds (`logs/cam2lcd_build_<project>_unified_20261230.log`):
0 ERROR lines, 0 unrouted nets, 0 setup/hold violations for all four
projects. Effective `cmd.do`/`device.cfg` confirmed `-place_option 0`,
`-route_option 0`, `-correct_hold 1`, `compress=false`, `vcc=1.0`,
`vccx=3.3`; process configs report expected `TopModule`/output base.
Evidence summary: `logs/cam2lcd_unified_evidence_20261230.txt`.

| Project | Worst setup slack | Worst hold slack | Worst removal slack | Min pulse width slack | Logic (LUT/ALU) / Register | BSRAM | UserCode / CheckSum |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `OV5640_LCD480_DDR3` | +0.418 ns | +0.079 ns | +2.714 ns | +1.679 ns | 3579 (2957 LUT, 196 ALU) / 2146/16173 | 16/46 (12 SDPB + 4 SDPX9B) | `0x0000FE09` / `0xFE09` |
| `OV5640_LCD480_FIFO` | +1.286 ns | +0.074 ns | +0.446 ns | +1.893 ns | 1085 (1041 LUT, 44 ALU) / 285/16173 | 16/46 (16 SDPB) | `0x0000664C` / `0x664C` |
| `OV5640_LCD800_DDR3` | +0.346 ns | +0.079 ns | +2.714 ns | +1.679 ns | 3582 (2960 LUT, 196 ALU) / 2147/16173 | 16/46 (12 SDPB + 4 SDPX9B) | `0x0000FB12` / `0xFB12` |
| `OV5640_LCD800_FIFO` | +0.082 ns | +0.074 ns | +0.327 ns | +1.893 ns | 1018 (974 LUT, 44 ALU) / 264/16173 | 16/46 (16 SDPB) | `0x000063A4` / `0x63A4` |

Selected Fmax (constraint @ actual):

- 480_DDR3: `clk` 73.270 MHz @27, `cmos_pclk` 466.710 MHz @100,
  `cmos_vsync` 613.909 MHz @1, `video_clk` 119.962 MHz @9, `mem_clk`
  2016.129 MHz @400, `dma_clk` 104.363 MHz @100, `cmos_16bit_clk`
  198.279 MHz @50.
- 480_FIFO: `clk` 78.029 MHz @27, `cmos_pclk` 134.609 MHz @100,
  `cmos_vsync` 683.607 MHz @1, `video_clk` 198.902 MHz @9,
  `lcd_dclk` 1238.655 MHz @9.
- 800_DDR3: `clk` 77.054 MHz @27, `cmos_pclk` 466.710 MHz @100,
  `cmos_vsync` 613.909 MHz @1, `video_clk` 131.549 MHz @32, `mem_clk`
  2016.129 MHz @400, `dma_clk` 103.582 MHz @100, `cmos_16bit_clk`
  210.202 MHz @50.
- 800_FIFO: `clk` 81.228 MHz @27, `cmos_pclk` 101.672 MHz @100,
  `cmos_vsync` 683.607 MHz @1, `video_clk` 201.301 MHz @32,
  `lcd_dclk` 1238.658 MHz @32.

Timing-report `lcd_vs` periods confirm 30Hz default SDC: 33.366632 ms
(480, 29.970 Hz) and 33.329964 ms (800, 30.003 Hz).

I/O: 87 constrained `IO_LOC` entries in each DDR3 project (SSTL15/1.5 V
DDR3 + LVCMOS33 LCD/camera + active-low status LEDs), 41 in each FIFO
project (camera/LCD/status LEDs); PnR pin reports match CST intent (I/O
port counts 90 DDR3 incl. diff-pair accounting, 41 FIFO).

Expected/known warnings:

- `PR1014` (2 per project): `cmos_pclk` and `cmos_vsync` routed on general
  clock resources because board camera pins are not dedicated clock inputs;
  existing pinout preserved (DDR3 `cam_running` heartbeat is clocked by
  `cmos_vsync`; FIFO used these clocks already).
- `AG0100`/`AG0101` (FIFO projects only): internal full-flag logical loop
  warning inside the regenerated encrypted FIFO_HS 16384 wrapper; build/PnR
  complete with 0 errors and 0 timing violations (not present in the unused
  DDR3 4096 wrapper).
- `EX2629` (194 per project), `EX3827` (2), `EX3791` (1 DDR3, 2/4 FIFO),
  `EX3073` (1 FIFO): upstream opencores I2C `#1` delay/full_case/width
  constructs and FIFO unconnected `Empty` port; no functional/timing impact.
- `NL0002`/`EX0211`/`EX1998` baseline warnings are removed by the `syn_keep`
  LUT attribute, LED assignments and `i2c_read_req` tie-off.

## Prebuilt artifacts

Recommended new archives (`xz -9`, all verified with `xz -dc` byte-identical
to the final raw `.fs`; raw `.fs` files are ignored/not tracked):

| Project | `.fs.xz` bytes | `.fs.xz` SHA-256 | Raw `.fs` SHA-256 | Created Time |
| --- | --- | --- | --- | --- |
| `OV5640_LCD480_DDR3` | 133808 | `98fa051b56dce5a97bf712c16ee0368cb04de99590c3dc03f4b730a44bf39407` | `4c6d0c9528dc034236cfed0e95caff69d8e0ea56a3d5330c2869e7df3ad973eb` | Wed Dec 30 15:16:58 2026 |
| `OV5640_LCD480_FIFO` | 46548 | `118f373754ddb87594bbc61a0f65b5892803509a205c157088c361c3f86e0b52` | `f21d794853b3b2dc3f9b24026c141c836bdf8b6c2fa495dc2b8967816089f18c` | Wed Dec 30 15:17:15 2026 |
| `OV5640_LCD800_DDR3` | 133180 | `5e5a34c89085ec2ee47c5a3a57f63655badbe6bdcd03ad2f6523cd38e3ea13c2` | `6ca08cf25d0a9d64f59224323359f1485442287c9162547339186451ace797a3` | Wed Dec 30 15:17:37 2026 |
| `OV5640_LCD800_FIFO` | 44364 | `add34da2c5414fb63dcbbdb7dbabebbcb61b67cbf6d30da5e7e440367666a8c0` | `9382d2b76db269264ae582078752aca3fd2d110e9fab3634a1bd9297e6c3a2a6` | Wed Dec 30 15:17:55 2026 |

All four raw `.fs` files are 7,261,998 bytes; Tool Version
`V1.9.12.04 (89079)`, Device GW2A-18 rev C, Part
`GW2A-LV18PG256C8/I7`, Compress OFF, LoadingRate 2.500 MHz. These unified-
mode rows supersede the earlier V1.9.12.04 snapshots (initial builds,
FIFO 30Hz follow-up, DDR3 output-alignment fix), which remain in local git
history. Prebuilt packaging log:
`logs/package_fs_xz_cam2lcd_unified_20261230.log` (xz round-trip OK);
evidence: `logs/cam2lcd_unified_evidence_20261230.txt`.

Legacy archives preserve the original V1.9.8.01 baseline prebuilts
byte-for-byte (raw `.fs` 7,261,943 bytes each; header GOWIN Version
`V1.9.8.01`, checksums/UserCodes below); they are comparison/rollback only:

| Project | Legacy `.fs.xz` bytes | `.fs.xz` SHA-256 | Raw baseline `.fs` SHA-256 | UserCode / Created Time |
| --- | --- | --- | --- | --- |
| `OV5640_LCD480_DDR3` | 120848 | `169a19b43934b5a6a340aa6e006e1c181b467877766bbc15d43cdfa8b15e8a04` | `a9d61034a3c6a9ebfcd61e06ea8dead5176854ff0d9755cc59972f2272e9021c` | `0x0000B2F5` / Tue Sep 20 14:56:31 2022 |
| `OV5640_LCD480_FIFO` | 43188 | `8a57fb92a71fdcd29828bb70a0d7a1224e72761724837d108bdc973af0eb4a4b` | `51891781d72e667ec83f1545f3ac2de20954fcd20e0ead6c1e356024c4c50ccf` | `0x0000ADE7` / Tue Aug 30 19:57:55 2022 |
| `OV5640_LCD800_DDR3` | 120664 | `930d2cb9f96b3e95a69648de60e646c3360b2012d75bbecc7b2de1a7b2dfc068` | `ddd164000839c8416004dd2754332f20b436fb4d0873830a115c1265ee83ee43` | `0x000081A4` / Tue Sep 20 14:58:16 2022 |
| `OV5640_LCD800_FIFO` | 43324 | `7cf4124e6975ae6d3191a648bcc328e47816fc65355f7b799c98848b5558f145` | `725b159eed9f0e469178d7d855b9f5fa23e4e6fdccdb87b93b6f5165c4c0ab78` | `0x000012C0` / Tue Aug 30 19:59:42 2022 |

## Hardware verification status

- 2026-12-30: user SRAM-tested the new 4.3" FIFO 480x272 30Hz bit
  (`ov5640_480272.fs.xz`, UserCode `0x0000E10D`) and confirmed the display
  image is good; original legacy V1.9.8.01 4.3" FIFO bit (UserCode
  `0x0000ADE7`) was also SRAM-loaded for comparison.
- 2026-12-30: user SRAM-tested the DDR3-fixed 4.3" DDR3 bit (UserCode
  `0x0000D724`) and confirmed the display image is now good (horizontal
  misalignment resolved).
- Unified mode (30Hz/60Hz top parameter + active-low LED semantics)
  rebuilds are complete; 4.3" DDR3 default 30Hz bit (UserCode `0x0000FE09`)
  was SRAM-loaded 2026-12-30 15:18
  (`logs/cam2lcd_ddr480_unified_sram_program_20261230_151825.log`, SHA-256
  `c5cefe3f84d8c3dbe5c8dc400dbc5831cf01d505e95983e4690df30d750caf5a`),
  and 5" DDR3 unified 30Hz bit (UserCode `0x0000FB12`) SRAM-loaded
  15:23/15:25 (`logs/cam2lcd_ddr800_unified_sram_retry3_program_20261230_152516.log`,
  SHA-256 `6e978df75397e310e70f775ff1d608606fe824657c61c1547b9b4e34b9bee0bb`).
- User confirmed all tested items correct (4.3" FIFO 30Hz image; 4.3" and
  5" DDR3 unified 30Hz display and LED behavior: DDR3 LED0/1 steady on,
  LED2/3 heartbeat blinking). Remaining not hardware-tested: 4.3"/5" FIFO
  unified prebuilts (UserCodes `0x0000664C`/`0x000063A4`) and 60Hz-mode
  rebuilds (`CAMERA_60FPS=1`, 3x drive / 60Hz timing, ~112 MHz PCLK timing
  and sensor temperature caveat).
- Expected normal indicators (active-low, on/blink = normal, off = fault):
  DDR3 `state_led[0]` init complete on, `[1]` reset released on, `[2]`/`[3]`
  camera/LCD heartbeat blink; FIFO `rst_led` on, `sys_run`/`cam_run` blink.
- No raw `.fs` tracked; no Flash/SD writes performed.
