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

### OV5640 LUT: 30 fps default + top parameter for 60 fps, 1x drive

- All four LUT files (`lut_ov5640_rgb565_480_272.v`,
  `lut_ov5640_rgb565_800_480.v`) now take a `cam_60fps` input driven from
  the top-level parameter `PARAMETER CAMERA_60FPS = 0` in each `top.v`
  (`0` = 30 fps default, `1` = legacy 60 fps). The top file is the single
  place to change mode; no LUT source edit is needed.
- LUT registers:
  - `0x3035 = 0x11` (unchanged).
  - `0x3036 = 0x46` at default 30 fps (PLL multiplier 70), `0x8C` at
    60 fps (multiplier 140); keeps the original 24 MHz XVCLK/`0x3037`
    settings. Approximate OV5640 DVP PCLK: ~56 MHz at 30 fps, ~112 MHz at
    60 fps.
  - `0x302c = 0x02` (1x output drive; never raised to 2x/3x/4x),
    `0x3031 = 0x08` (bypass internal 1.5V regulator; Dock supplies external
    +1V5 DVDD), `0x3017/0x3018 = 0xFF` pad output enables.
  - Added an explicit end marker at LUT index 256
    (`{8'hff, 24'hffffff}`) so `i2c_config` enters its `done` state after the
    256 register writes. The baseline `e469df4` change had replaced the old
    index-255 end marker with the `0x302c=0x02` write and left no sentinel;
    the new index 256 avoids repeated address-0x00 I2C writes.
- Direct FIFO caveat: FIFO projects have no frame buffer and their LCD
  timing generator free-runs at the video clock (~60 Hz), while the camera
  writes pixels at the captured frame's pixel rate. With the 30 fps default
  the camera pixel rate is roughly half the 60 Hz LCD read rate, so FIFO
  projects may show underflow/unstable output at 30 fps; if that occurs,
  rebuild the FIFO project with `CAMERA_60FPS = 1` (legacy 60 fps mode).
  The DDR3 projects are decoupled by the triple frame buffer and display
  30 fps camera frames at the LCD's ~60 Hz rate.
- Timing note for `CAMERA_60FPS=1`: the SDC keeps the baseline
  `cmos_pclk` 10 ns (100 MHz) constraint. FIFO builds report cmos_pclk Fmax
  ~100-104 MHz (worst setup slack +0.009 ns on 480_FIFO and +0.148 ns on
  800_FIFO at 100 MHz); the 30 fps actual PCLK (~56 MHz) has ample margin,
  but enabling 60 fps (~112 MHz) reduces margin and should be re-verified
  (and `cmos_pclk` constraint updated to ~8.93 ns) if static timing closure
  for 60 fps is required.

### Other RTL/cleanup changes

- `top.v` (all four): added `/*synthesis syn_keep=1*/` on `lut_data` so the
  OV5640 LUT module is preserved (removes NL0002 swept-module warning);
  added `cam_60fps_sel` wire from `CAMERA_60FPS`; DDR3 projects drive unused
  `state_led[3:2]` to `2'b00` (removes EX0211 undriven-output warnings).
- `i2c_master/i2c_config.v` (all four): `i2c_read_req` tied to `1'b0`
  (write-only register configuration path; removes EX1998 undriven net).
- `cmos_8_16bit.v`, `color_bar.v`, `video_timing_data.v`, `syn_gen.v`,
  `testpattern.v`, opencores I2C RTL: kept per-project baseline behavior;
  no rewrite of the I2C core (its synthesis-only EX2629/EX3827/EX3791
  warnings are upstream opencores simulation constructs).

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
  - separate asynchronous groups for `clk`, `cmos_clk`, `video_clk`,
    `mem_clk`, `dma_clk`, `cmos_pclk`, `cmos_16bit_clk`, `cmos_vsync`.
- FIFO projects:
  - 480: `video_clk` = `clk` / 3 = 9 MHz (`sys_pll_m0`), `cmos_clk` =
    `video_clk` x 8 / 3 = 24 MHz (`cmos_pll_m0`); 800: `cmos_clk` =
    `clk` x 8 / 9 = 24 MHz (`cmos_pll_m0`), `video_clk` = `cmos_clk` x 4 / 3
    = 32 MHz (`sys_pll_m0`).
  - `lcd_vs` generated from `video_clk` with one frame period (480:
    525 x 286 = 150150 cycles; 800: 1056 x 505 = 533280 cycles) on
    `[get_nets {lcd_vs_d}]`.
  - `lcd_dclk` generated inverted from `video_clk` (`-invert`,
    divide_by 1) on `[get_nets {n4_6_3}]`; this constrains the inverted
    video clock used for `lcd_dclk` and the FIFO negative-edge reset logic
    and eliminates the auto-generated 100 MHz default clock/removal
    violations.
  - asynchronous groups for `clk`, `{video_clk lcd_dclk}`, `cmos_clk`,
    `lcd_vs`, `cmos_pclk`, `cmos_vsync`.
- `lcd_vs` has a ~16.67 ms period (about 60 Hz); the timing report prints
  0.000 MHz due to MHz rounding but checks the domain cleanly.

## Simulation and static checks

- LUT checks for all four LUT files, both `cam_60fps=0` and `=1`:
  index 208 `0x3035=0x11`; index 209 `0x3036=0x46` (30 fps) / `0x8C`
  (60 fps); index 254 `0x3031=0x08`; index 255 `0x302c=0x02`; index 256 end
  marker `0xFF_FFFF_FF`; spot checks of earlier entries unchanged.
- `syn_gen` timing check: 480x272 total 149100 cycles (525x284), active
  `de`/`rden` 130560 pixels; 800x480 total 533280 cycles (1056x505), active
  `de`/`rden` 384000 pixels; 800_FIFO `color_bar` 800x480 active count
  384000 over 533280 cycles.
- Evidence log: `logs/cam2lcd_sim_checks_20261229.txt` (all PASS).

## Build evidence (pinned Gowin EDA V1.9.12.04, 89079)

Final `run all` builds (`logs/cam2lcd_build_<project>_final_20261229.log`):
0 ERROR lines, 0 unrouted nets, 0 setup/hold violations for all four
projects. Effective `cmd.do`/`device.cfg` confirmed `-place_option 0`,
`-route_option 0`, `-correct_hold 1`, `compress=false`, `vcc=1.0`,
`vccx=3.3`; process configs report the expected `TopModule`/output base.

| Project | Worst setup slack | Worst hold slack | Worst removal slack | Min pulse width slack | Logic (LUT/ALU) / Register | BSRAM | UserCode / CheckSum |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `OV5640_LCD480_DDR3` | +0.568 ns (`dma_clk`) | +0.077 ns | +1.047 ns | +1.679 ns | 3536 (2926 LUT, 184 ALU) / 2143/16173 | 16/46 (12 SDPB + 4 SDPX9B) | `0x0000B6BC` / `0xB6BC` |
| `OV5640_LCD480_FIFO` | +0.009 ns (`cmos_pclk`) | +0.074 ns | +0.456 ns | +1.893 ns | 1056 (1012 LUT, 44 ALU) / 285/16173 | 16/46 (16 SDPB) | `0x0000D5C5` / `0xD5C5` |
| `OV5640_LCD800_DDR3` | +0.201 ns (`dma_clk`) | +0.077 ns | +1.223 ns | +1.679 ns | 3547 (2937 LUT, 184 ALU) / 2144/16173 | 16/46 (12 SDPB + 4 SDPX9B) | `0x0000F690` / `0xF690` |
| `OV5640_LCD800_FIFO` | +0.148 ns (`cmos_pclk`) | +0.074 ns | +0.324 ns | +1.893 ns | 1010 (966 LUT, 44 ALU) / 264/16173 | 16/46 (16 SDPB) | `0x00004268` / `0x4268` |

Selected Fmax (constraint @ actual):

- 480_DDR3: `clk` 72.753 MHz @27, `cmos_pclk` 303.747 MHz @100,
  `video_clk` 142.269 MHz @9, `mem_clk` 2016.129 MHz @400, `dma_clk`
  106.022 MHz @100, `cmos_16bit_clk` 191.391 MHz @50.
- 480_FIFO: `clk` 76.413 MHz @27, `cmos_pclk` 100.190 MHz @100,
  `cmos_vsync` 683.607 MHz @1, `video_clk` 199.840 MHz @9,
  `lcd_dclk` 1238.655 MHz @9.
- 800_DDR3: `clk` 89.546 MHz @27, `cmos_pclk` 342.015 MHz @100,
  `video_clk` 120.384 MHz @32, `mem_clk` 2016.129 MHz @400, `dma_clk`
  102.052 MHz @100, `cmos_16bit_clk` 175.332 MHz @50.
- 800_FIFO: `clk` 71.306 MHz @27, `cmos_pclk` 103.053 MHz @100,
  `cmos_vsync` 683.607 MHz @1, `video_clk` 180.532 MHz @32,
  `lcd_dclk` 1238.655 MHz @32.

I/O: 87 constrained `IO_LOC` entries in each DDR3 project
(`state_led[3:2]` driven 0; SSTL15/1.5 V DDR3 + LVCMOS33 LCD/camera), 41 in
each FIFO project (camera/LCD/status LEDs); PnR pin reports match CST intent
(I/O port counts 90 (DDR3, incl. diff-pair accounting) and 41 (FIFO)).

Expected/known warnings:

- `PR1014` (1 per DDR3 project, 2 per FIFO project): `cmos_pclk` (and FIFO
  `cmos_vsync`) routed on general clock resources because the board camera
  pins are not dedicated clock inputs; existing pinout preserved.
- `AG0100`/`AG0101` (FIFO projects only): internal full-flag logical loop
  warning inside the regenerated encrypted FIFO_HS 16384 wrapper; build/PnR
  complete with 0 errors and 0 timing violations (not present in the unused
  DDR3 4096 wrapper).
- `EX2629` (194 per project), `EX3827` (2), `EX3791` (1 DDR3, 2/4 FIFO),
  `EX3073` (1 FIFO): upstream opencores I2C `#1` delay/full_case/width
  constructs and FIFO unconnected `Empty` port; no functional/timing impact.
- `NL0002`/`EX0211`/`EX1998` baseline warnings are removed by the `syn_keep`
  LUT attribute, `state_led[3:2]` tie-off and `i2c_read_req` tie-off.

## Prebuilt artifacts

Recommended new archives (`xz -9`, all verified with `xz -dc` byte-identical
to the final raw `.fs`; raw `.fs` files are ignored/not tracked):

| Project | `.fs.xz` bytes | `.fs.xz` SHA-256 | Raw `.fs` SHA-256 | Created Time |
| --- | --- | --- | --- | --- |
| `OV5640_LCD480_DDR3` | 134776 | `689820b1640b3a853095c8a3cf3f92d915c7b1251b921a57fea272fc56af60d6` | `0b3046496c41c46b1e1158465d3f74abc20169d9626cb0ffb5fa8bafc18577c9` | Tue Dec 29 21:51:47 2026 |
| `OV5640_LCD480_FIFO` | 45556 | `61c6d1333a00ea6c0af678dd5d9bdd5407d876fdd48ace21597b2076b6fe7098` | `ebe58320f088a5ca20450e91879d240264be73d7d743c97647ce92d6066e7387` | Tue Dec 29 21:52:00 2026 |
| `OV5640_LCD800_DDR3` | 132436 | `778b405c7aabdbcbd1192964915897e57723497d6e9fc7f3bece4dd5b7dd81a6` | `4b6f259e2c89ff446143da17d67ebec8f154ce7e9125d1d07e0e4be05d5c451` | Tue Dec 29 21:52:20 2026 |
| `OV5640_LCD800_FIFO` | 44976 | `14a747ef5a8b7f3baf1ac81d68212b9596df7468493a1275ab18b29e90e6bce7` | `4961ec64db225d75c410b3070f7262162b3df5471c113b76514250f79623fca5` | Tue Dec 29 21:52:32 2026 |

All four raw `.fs` files are 7,261,998 bytes; Tool Version
`V1.9.12.04 (89079)`, Device GW2A-18 rev C, Part
`GW2A-LV18PG256C8/I7`, Compress OFF, LoadingRate 2.500 MHz.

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

- Not yet verified on hardware in this round. The new bitstreams are ready
  for SRAM-only verification by the user (no Flash/SD writes performed).
- Expected visual checks: live camera image on the matching 480x272 or
  800x480 RGB LCD; DDR3 projects lit/status on `state_led[0]`
  (`init_calib_complete`) and `state_led[1]` (`rst_n`); FIFO projects
  `sys_run`/`cam_run`/`rst_led` activity; 800_DDR3 full 800x480 frame;
  sensor temperature/thermal observation at 30 fps.
- If the FIFO projects show instability at default 30 fps, verify the
  60 fps mode (`CAMERA_60FPS = 1`) and update this section with results
  after user testing.
