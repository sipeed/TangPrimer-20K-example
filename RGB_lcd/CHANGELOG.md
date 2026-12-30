<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# RGB_lcd Changelog

Notable changes to the four RGB_lcd demos for the Sipeed Tang Primer 20K
(`GW2A-LV18PG256C8/I7`).

## [2026-12-30] - Gowin V1.9.12.04 rPLL refresh, RTL/config fixes and `.fs.xz`

### Added

- `RGB_lcd/README.md`, `RGB_lcd/Development notes.md` and this
  `RGB_lcd/CHANGELOG.md` (SPDX `CC-BY-SA-4.0`), replacing the old minimal
  lowercase `RGB_lcd/readme.md`.
- Explicit timing constraints `src/lcd.sdc` in all four projects (and
  `.gprj` FileList): 27 MHz `clk` (H11) and generated PLL output `lcd_clk`
  (9 MHz: video_pll x2; 33 MHz: 800x480 video_pll; 40.5 MHz actual:
  pll_40m).
- Recommended V1.9.12.04 prebuilt archives (`.fs.xz`, `xz -dc`
  round-trip byte-identical to raw `.fs`; raw `.fs` removed from git):
  - `480x272_4.3inch_lcd/lcd_test.fs.xz` 7744 bytes, SHA-256
    `e8ab6225dc1799a9d56dec1541918ef88f32f601ec67b0ef691f515712e679bd`,
    UserCode `0x00009474`.
  - `800x480_5inch_lcd/lcd_test.fs.xz` 7440 bytes, SHA-256
    `4d673586abd2cd31cb21217b13f81d3db9359c40adbf22e42eb7499c0f485841`,
    UserCode `0x000016E9`.
  - `rgb_lcd_4.3inch_colorbar/fpga_project_14.fs.xz` 9268 bytes, SHA-256
    `d1cbf66016edca5dde841275e0ef90c86c3d63affcb226f90c1453f6c07ebddf`,
    UserCode `0x00000511`.
  - `rgb_lcd_5inch_colorbar/rgb_lcd.fs.xz` 8880 bytes, SHA-256
    `d5952015c5e3cfd47e3718f40686832bd492da3ea15dc1f07dacff81d3385f91`,
    UserCode `0x0000C287`.
- Preserved original prebuilts as `*_legacy.fs.xz` (byte-for-byte; see
  Development notes for hashes/UserCodes):
  `lcd_test_legacy.fs.xz` (both lcd_test dirs), `fpga_project_14_legacy.fs.xz`,
  `rgb_lcd_legacy.fs.xz`.
- Workspace scripts `scripts/rgb_lcd/{regen_rpll.sh,build.tcl,run_build.sh,
  package_fs_xz.sh,sim_timing_tb.v}` and logs under `logs/rgb_lcd_*`.

### Changed

- Regenerated all four `clock_rpll` 1.0 wrappers with pinned **Gowin EDA
  V1.9.12.04 (89079)** `GowinModGen` from existing `.mod` parameters:
  `video_pll` 27->9 MHz (x2), 27->33 MHz (800x480 stripe), `pll_40m`
  27->40.5 MHz actual (ipc 40 MHz ±3%); wrapper headers V1.9.12.04;
  `.mod` local Windows paths sanitized to `src/gowin_rpll/`.
- Process configs (`impl/project_process_config.json`): `TopModule` set
  (`top` except `lcd480p_top` for 4.3" colorbar), kept per-project
  `OUTPUT_BASE_NAME`, added `VCC=1.0`, `VCCAUX=3.3`, `VCCX=3.3`.
- `vga_timing.v` (480/800/4.3 colorbar): explicit 12-bit `active_x_full`/
  `active_y_full` + `[9:0]` slice fixes EX3791 truncation warnings; vsync
  uses `VS_POL` instead of `HS_POL`.
- `top.v` (480/800/4.3 colorbar): `.rst(1'b0)` fixes EX3670 port width.
- `rgb_lcd_5inch_colorbar/src/lcd_ctrl.v`: sized 12-bit localparams for
  lcd_xpos/lcd_ypos offsets (removes EX3791; timing 1066x520 unchanged).
- `rgb_lcd_5inch_colorbar/src/top.v`: declared `wire clk_out`; `lcd_data`
  clocked by `clk_out` (40.5 MHz domain) instead of 27 MHz `clk` (CDC fix).
- `rgb_lcd_5inch_colorbar/src/rgb_lcd.cst`: all pins explicitly
  `IO_TYPE=LVCMOS33` (previously defaulted to LVCMOS18); added `rst_n` on
  board reset `T10` LVCMOS33 (previously unconstrained auto-placed on
  N1/4 LVCMOS18); preserved existing pin locations/pull/drive settings.
- Top-level `README.md` RGB_lcd section link updated to `RGB_lcd/README.md`
  and refreshed description/prebuilt links added.

### Fixed

- 5" colorbar `rst_n` unconstrained/LVCMOS18 and bank-voltage mismatch.
- 5" colorbar `lcd_data` cross-clock domain (27 MHz vs 40.5 MHz).
- All baseline synthesis warnings (EX3791/EX3670) eliminated; final builds
  0 warnings, 0 errors, 0 setup/hold violations.

### Verified

- Simulation (`logs/rgb_lcd_sim_checks_20261230.txt`): `vga_timing` 480x272
  PASS (150150 cycles/130560 active), 800x480 PASS (533280/384000),
  4.3" colorbar timing PASS (150150/130560); `lcd_ctrl` 5" colorbar PASS
  (554320/384000, max_x=799, max_y=479).
- Builds with pinned Gowin EDA V1.9.12.04
  (`logs/rgb_lcd_build_<project>_final_20261230.log`): all four 0 errors,
  0 warnings, 0 unrouted nets, 0 setup/hold violations; evidence
  `logs/rgb_lcd_final_evidence_20261230.txt` and packaging
  `logs/package_fs_xz_rgb_lcd_20261230.log`.
- Hardware verification: all four new `.fs.xz` prebuilts were SRAM-loaded
  (Programmer `SRAM Program` only, no Flash/SD writes) and user-confirmed
  correct on 2026-12-30: 5" colorbar (UserCode `0xC287`, 8 horizontal bands
  ~73.06 Hz, T10 reset), 5" stripe (`0x16E9`, cross color stripes ~61.87 Hz),
  4.3" stripe (`0x9474`, ~59.94 Hz), 4.3" colorbar (`0x0511`, 16 vertical
  bars ~59.94 Hz). Program logs under `logs/rgb_lcd_*_sram*program_*` and
  evidence `logs/rgb_lcd_final_evidence_20261230.txt`.

### Baseline (before this change)

- Four projects using V1.9.8.07/V1.9.8.09 Education rPLL wrappers, four
  tracked raw `*.fs` prebuilts (4,619,265 bytes each; UserCodes `0x3A58`,
  `0x5976`, `0x53AB`, `0x54CA`), process configs with empty `TopModule`,
  no SDC files, old minimal lowercase `readme.md`, EX3791/EX3670 warnings,
  and 5" colorbar unconstrained `rst_n` LVCMOS18.
