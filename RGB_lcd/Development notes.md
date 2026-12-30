<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# RGB_lcd Development notes

Technical record for the four RGB_lcd demos on the Tang Primer 20K
(`GW2A-LV18PG256C8/I7`, `gw2a18c-011`) rebuilt with pinned **Gowin EDA
V1.9.12.04 (89079)**.

## Baseline audit (2026-12-30, before edits)

- Four projects, 38 tracked files; no tracked temp/`*.user`/`*.vo` files.
- Four tracked raw prebuilts built with old tools (4,619,265 bytes each):
  - `480x272_4.3inch_lcd/lcd_test.fs`: V1.9.8.07, UserCode `0x00003A58`,
    SHA-256 `215d5eb80947189682ef33829b43f4d91924e63cd913ea48ea3a98c0910766fb`,
    Created 2022-08-20 15:14:23.
  - `800x480_5inch_lcd/lcd_test.fs`: V1.9.8.07, UserCode `0x00005976`,
    SHA-256 `cae3f120aeb4b2ca3835106334e4c2fa6212d5da3a0bbfec2826fa2923424887`,
    Created 2022-08-20 15:22:22.
  - `rgb_lcd_4.3inch_colorbar/fpga_project_14.fs`: V1.9.8.09, UserCode
    `0x000053AB`, SHA-256
    `1e04b12b8b969c3de775e1c4aa0b4fecd6f84c7e690de9070062b740bb543904`,
    Created 2023-01-09 20:04:48.
  - `rgb_lcd_5inch_colorbar/rgb_lcd.fs`: V1.9.8.09, UserCode `0x000054CA`,
    SHA-256 `b9420cf957f4fb928d982a2ebe6c6ef0a8746a411703f597f36bd8de7d560058`,
    Created 2023-01-09 20:08:52.
- Four `clock_rpll` 1.0 `.ipc` wrappers (three `video_pll`, one `pll_40m`)
  targeted `gw2a18c-011`; wrapper headers were old V1.9.8.07/V1.9.8.09
  Education. All four `.mod` files contained local Windows paths
  (local Windows user/tool install paths; sanitized to `src/gowin_rpll/`).
- Process configs: `TopModule=""` for all four (Gowin auto-detected top with
  notes); `OUTPUT_BASE_NAME` already `lcd_test`, `lcd_test`,
  `fpga_project_14`, `rgb_lcd`; no VCC/VCCAUX/VCCX keys.
- No `.sdc` files and no `RGB_lcd` README/CHANGELOG/Development notes (only
  a minimal lowercase `readme.md`).
- Baseline builds (`logs/rgb_lcd_baseline_<project>_20261230.log`) with
  V1.9.12.04 all passed 0 errors, 0 setup/hold violations, and exposed:
  - `EX3791` 12->10 truncation in `vga_timing.v` active_x/active_y
    (480/800/4.3 colorbar), 32->12 truncation in `lcd_ctrl.v`
    lcd_xpos/lcd_ypos (5" colorbar).
  - `EX3670` `.rst(0)` 32-bit constant connected to 1-bit port in
    480/800/4.3 colorbar `top.v`.
  - `rgb_lcd_5inch_colorbar`: `rst_n` absent from `rgb_lcd.cst`; baseline
    auto-placed it on unconstrained pin `N1/4` LVCMOS18; all pins defaulted
    to LVCMOS18 because old CST lines lacked `IO_TYPE`.
  - `rgb_lcd_5inch_colorbar/src/top.v`: `lcd_data` clocked by 27 MHz `clk`
    while `lcd_xpos/lcd_ypos` are generated in the 40.5 MHz `clk_out`
    domain (unnecessary CDC; `lcd_ctrl` H_AHEAD=1 expects same-clock
    registered data).
  - `vga_timing.v` vsync used `HS_POL` instead of `VS_POL` (both 0, no
    functional change).
- Baseline timing had no SDC; Gowin auto-derived `clk` 27 MHz from the rPLL
  `.ipc` and PLL output clocks (9/33/40.5 MHz); 0 violations.

## Vendor IP regeneration (V1.9.12.04)

- All four rPLL wrappers regenerated with pinned `GowinModGen` from scratch
  copies of each existing `.mod` (parameters preserved exactly), then `.mod`
  `-path` sanitized to `src/gowin_rpll/`:
  - `480x272_4.3inch_lcd/video_pll`: 27 MHz / 3 = **9.0 MHz**;
    IDIV_SEL=2, FBDIV_SEL=0, ODIV_SEL=64.
  - `800x480_5inch_lcd/video_pll`: 27 MHz x 11 / 9 = **33.0 MHz**;
    IDIV_SEL=8, FBDIV_SEL=10, ODIV_SEL=16.
  - `rgb_lcd_4.3inch_colorbar/video_pll`: 27 MHz / 3 = **9.0 MHz**;
    IDIV_SEL=2, FBDIV_SEL=0, ODIV_SEL=64.
  - `rgb_lcd_5inch_colorbar/pll_40m`: 27 MHz x 3 / 2 = **40.5 MHz actual**
    (`.ipc CLKOUT_FREQ=40`, tolerance 3%); IDIV_SEL=1, FBDIV_SEL=2,
    ODIV_SEL=16.
- Wrapper headers now `Tool Version: V1.9.12.04`, `IP Version: 1.0`; netlist
  `rpll_inst` `IDIV_SEL/FBDIV_SEL/ODIV_SEL/DEVICE` match above. Encrypted
  bodies differ from old tool versions only by regeneration (logic equal).
- `scripts/rgb_lcd/regen_rpll.sh`; log
  `logs/rgb_lcd_regen_rpll_20261230.log`.

## RTL / configuration / constraint changes

- Process configs (`impl/project_process_config.json`):
  - `TopModule` fixed: `top` (480/800/5" colorbar), `lcd480p_top`
    (4.3" colorbar).
  - Kept `OUTPUT_BASE_NAME` per project; added `VCC="1.0"`, `VCCAUX=3.3`,
    `VCCX="3.3"`; verified effective `device.cfg`
    (`vcc=1.0`, `vccx=3.3`, `compress=false`, `SSPI=true`).
- `vga_timing.v` (480/800/4.3 colorbar): added
  `H_START`/`V_START` + 12-bit `active_x_full`/`active_y_full` then explicit
  `[9:0]` slice (removes EX3791; behavior unchanged); vsync now uses
  `VS_POL` instead of `HS_POL`.
- `top.v` (480/800/4.3 colorbar): `.rst(1'b0)` instead of unsized `0`
  (removes EX3670).
- `rgb_lcd_5inch_colorbar/src/lcd_ctrl.v`: sized `H_SYNC+H_BACK` etc as
  12-bit localparams `H_START`/`V_START`/`H_REQUEST_START` for xpos/ypos
  (removes EX3791; timing values 1066x520 preserved).
- `rgb_lcd_5inch_colorbar/src/top.v`: declared `wire clk_out`; connected
  `lcd_data .clk(clk_out)` so xpos/ypos/data share the PLL clock domain.
- `rgb_lcd_5inch_colorbar/src/rgb_lcd.cst`: added `rst_n` on `T10`
  (board reset, LVCMOS33) and explicit `IO_TYPE=LVCMOS33` on all 23 pins;
  preserved all original pin locations, `PULL_MODE=UP`, `DRIVE=8`.
  Pin report now shows T10 `rst_n` LVCMOS33 3.3V bank (was auto N1/4
  LVCMOS18).
- Added `src/lcd.sdc` to all four projects (and `.gprj` FileList):
  - `create_clock clk` 27 MHz (37.037 ns) on `clk`.
  - `create_generated_clock lcd_clk` on
    `video_pll_m0/rpll_inst/CLKOUT` (divide 3 -> 9 MHz; multiply 11/divide 9
    -> 33 MHz) or `pll_40m_inst/rpll_inst/CLKOUT` (multiply 3/divide 2 ->
    40.5 MHz).
  - Timing reports now show named `clk` + `lcd_clk` clocks; 0 setup/hold
    violations, all paths analyzed.
- Timing math (preserved per-demo parameters):
  - 480x272: 9 MHz / (525 x 286) = 59.94 Hz.
  - 800x480 stripe: 33 MHz / (1056 x 505) = 61.87 Hz.
  - 800x480 colorbar: 40.5 MHz / (1066 x 520) = 73.06 Hz (baseline
    `lcd_ctrl` timing unchanged; comment table's 40 MHz/60 Hz is nominal).

## Simulation and static checks

- `scripts/rgb_lcd/sim_timing_tb.v`; log
  `logs/rgb_lcd_sim_checks_20261230.txt`:
  - `vga_timing` 480x272 (both 480x272 projects): PASS, 150150 frame cycles,
    130560 active pixels, max_x=479, max_y=271.
  - `vga_timing` 800x480: PASS, 533280 frame cycles, 384000 active pixels,
    max_x=799, max_y=479.
  - `lcd_ctrl` 5" colorbar: PASS, 554320 frame cycles, 384000 active pixels,
    max_x=799, max_y=479.
- `git diff --check` clean; no local path strings in modified sources/docs.

## Build evidence (pinned Gowin EDA V1.9.12.04, 89079)

Final `run all` builds (`logs/rgb_lcd_build_<project>_final_20261230.log`):
**0 errors, 0 synthesis/PnR warnings, 0 unrouted nets, 0 setup/hold
violations** for all four projects. Effective `cmd.do`/`device.cfg` confirmed
`-place_option 0`, `-route_option 0`, `-correct_hold 1`, `compress=false`,
`vcc=1.0`, `vccx=3.3`; process configs report expected `TopModule`/base.
(5" colorbar first attempt hit transient "License verification failed
Server not responding"; immediate retry succeeded and final log is clean.)

| Project | Worst setup slack | Worst hold slack | Fmax (constraint @ actual) | Logic (LUT/ALU) / Register | I/O | UserCode / CheckSum |
| --- | --- | --- | --- | --- | --- | --- |
| `480x272_4.3inch_lcd` | +107.057 ns | +0.425 ns | `lcd_clk` 246.670 MHz @9 | 66 (31 LUT, 35 ALU) / 32/16173 | 21/207 | `0x00009474` / `0x9474` |
| `800x480_5inch_lcd` | +25.505 ns | +0.425 ns | `lcd_clk` 208.416 MHz @33 | 61 (31 LUT, 30 ALU) / 32/16173 | 21/207 | `0x000016E9` / `0x16E9` |
| `rgb_lcd_4.3inch_colorbar` | +106.873 ns | +0.425 ns | `lcd_clk` 235.974 MHz @9 | 115 (81 LUT, 34 ALU) / 37/16173 | 21/207 | `0x00000511` / `0x0511` |
| `rgb_lcd_5inch_colorbar` | +20.199 ns | +0.425 ns | `lcd_clk` 222.582 MHz @40.5 | 93 (93 LUT, 0 ALU) / 26/16173 | 23/207 | `0x0000C287` / `0xC287` |

- 5" colorbar pin report: `clk` H11 LVCMOS33, `rst_n` T10 LVCMOS33,
  `lcd_clk` R9 LVCMOS33, `lcd_bl` E10 LVCMOS33 (all bank VCCIO 3.3V).
- Evidence summary: `logs/rgb_lcd_final_evidence_20261230.txt`.

## Prebuilt artifacts

Recommended new archives (`xz -9`, verified `xz -dc` byte-identical to raw
`.fs`; raw `.fs` files are ignored/not tracked):

| Project | `.fs.xz` bytes | `.fs.xz` SHA-256 | Raw `.fs` SHA-256 | Created Time |
| --- | --- | --- | --- | --- |
| `480x272_4.3inch_lcd` | 7744 | `e8ab6225dc1799a9d56dec1541918ef88f32f601ec67b0ef691f515712e679bd` | `6ab612791d82de7351125b7c7b8b739e21f239c30daae204a3f73c7ed091150d` | Wed Dec 30 15:38:02 2026 |
| `800x480_5inch_lcd` | 7440 | `4d673586abd2cd31cb21217b13f81d3db9359c40adbf22e42eb7499c0f485841` | `ff9c4cdf7b00675c4929e5ec2103a1e03bfbf3a1e7914deacf8048e724190834` | Wed Dec 30 15:38:06 2026 |
| `rgb_lcd_4.3inch_colorbar` | 9268 | `d1cbf66016edca5dde841275e0ef90c86c3d63affcb226f90c1453f6c07ebddf` | `fe31b6f50e791cecab0f5af67adbf95aee86cba9692e56156baafe2aa89e5a9e` | Wed Dec 30 15:38:10 2026 |
| `rgb_lcd_5inch_colorbar` | 8880 | `d5952015c5e3cfd47e3718f40686832bd492da3ea15dc1f07dacff81d3385f91` | `d608f01191081e01ebf3074c64eec6be55a56cfa32c09940d5c1b34ff5ff5205` | Wed Dec 30 15:38:21 2026 |

All four new raw `.fs` files are 4,619,310 bytes; Tool Version
`V1.9.12.04 (89079)`, Device GW2A-18 rev C, Part `GW2A-LV18PG256C8/I7`,
Compress OFF. Packaging log:
`logs/package_fs_xz_rgb_lcd_20261230.log` (legacy/new xz round-trip OK).

Legacy archives preserve original prebuilts byte-for-byte (raw `.fs`
4,619,265 bytes each) for comparison/rollback only:

| Project | Legacy `.fs.xz` bytes | Legacy `.fs.xz` SHA-256 | Raw baseline SHA-256 | UserCode / Created Time |
| --- | --- | --- | --- | --- |
| `480x272_4.3inch_lcd` | 7340 | `9da04ee500b4553f9feff2be76f103c7727b00031f885a17d50252bd7faa284b` | `215d5eb80947189682ef33829b43f4d91924e63cd913ea48ea3a98c0910766fb` | `0x00003A58` / 2022-08-20 15:14:23 |
| `800x480_5inch_lcd` | 6876 | `9810292be5e935f997e374c5a61aa50ef4c2242f7f39461a03326c414353cbc2` | `cae3f120aeb4b2ca3835106334e4c2fa6212d5da3a0bbfec2826fa2923424887` | `0x00005976` / 2022-08-20 15:22:22 |
| `rgb_lcd_4.3inch_colorbar` | 8996 | `8ad92a437632a73b4e07baf613a7ee0c892a227973ae5b6b00cf0ce19f6f768a` | `1e04b12b8b969c3de775e1c4aa0b4fecd6f84c7e690de9070062b740bb543904` | `0x000053AB` / 2023-01-09 20:04:48 |
| `rgb_lcd_5inch_colorbar` | 8864 | `9bf00b94138e75951a9af8719c8b11a74dacc56e7b425b5268000d9c47866bf9` | `b9420cf957f4fb928d982a2ebe6c6ef0a8746a411703f597f36bd8de7d560058` | `0x000054CA` / 2023-01-09 20:08:52 |

## Hardware verification status

All four new V1.9.12.04 prebuilts were SRAM-loaded on the Tang Primer 20K
(`GW2A-18C`, FT2CH location 12945, Programmer `SRAM Program` only, no
Flash/SD writes) and visually confirmed by the user on 2026-12-30:

| Project | Prebuilt UserCode | SRAM program log | User result |
| --- | --- | --- | --- |
| `480x272_4.3inch_lcd` | `0x00009474` | `logs/rgb_lcd_43inch_stripe_sram_program_20261230_160014.log` | 4.3" cross color stripes normal (~59.94 Hz) |
| `800x480_5inch_lcd` | `0x000016E9` | `logs/rgb_lcd_5inch_stripe_sram_program_20261230_155310.log` | 5" cross color stripes normal (~61.87 Hz) |
| `rgb_lcd_4.3inch_colorbar` | `0x00000511` | `logs/rgb_lcd_43inch_colorbar_sram_program_20261230_160245.log` | 4.3" 16 vertical color bars normal (~59.94 Hz) |
| `rgb_lcd_5inch_colorbar` | `0x0000C287` | `logs/rgb_lcd_5inch_colorbar_sram_retry_program_20261230_155205.log` | 5" 8 horizontal color bands normal (~73.06 Hz); T10 reset checked |

- User confirmed all four RGB_lcd displays are correct ("沒有問題").
- Note: the initial 5" colorbar program attempt failed only because the
  board was absent from USB (no GW2A-18C target found); after reconnection
  at FT2CH location 12945 all four writes succeeded (UserCode/Status
  0x6020). No Flash/SD writes were performed.
