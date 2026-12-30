<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Cam2lcd Changelog

All notable changes to the four Cam2lcd demos for the Sipeed Tang Primer 20K
(`GW2A-LV18PG256C8/I7`). Dates are in YYYY-MM-DD.

The upstream baseline of this directory is repository commit
`e469df4c0c9c41824f405a8515decf24ef1e8e6f`. At baseline:
- The four projects (`OV5640_LCD480_DDR3`, `OV5640_LCD480_FIFO`,
  `OV5640_LCD800_DDR3`, `OV5640_LCD800_FIFO`) used Gowin
  V1.9.8.07 Education IP wrappers (18 `.ipc` wrappers: 10 rPLL, 4 FIFO_HS,
  2 VFB, 2 DDR3MI 3.0 with the old `app_burst_number` interface).
- Four raw `*.fs` prebuilts built with Gowin V1.9.8.01 (2022) were tracked:
  - `OV5640_LCD480_DDR3.fs`, 7,261,943 bytes, SHA-256
    `a9d61034a3c6a9ebfcd61e06ea8dead5176854ff0d9755cc59972f2272e9021c`,
    CheckSum/UserCode `0xB2F5`/`0x0000B2F5`, Created Tue Sep 20 14:56:31 2022.
  - `ov5640_480272.fs`, 7,261,943 bytes, SHA-256
    `51891781d72e667ec83f1545f3ac2de20954fcd20e0ead6c1e356024c4c50ccf`,
    CheckSum/UserCode `0xADE7`/`0x0000ADE7`, Created Tue Aug 30 19:57:55 2022.
  - `OV5640_LCD800_DDR3.fs`, 7,261,943 bytes, SHA-256
    `ddd164000839c8416004dd2754332f20b436fb4d0873830a115c1265ee83ee43`,
    CheckSum/UserCode `0x81A4`/`0x000081A4`, Created Tue Sep 20 14:58:16 2022.
  - `ov5640_800480.fs`, 7,261,943 bytes, SHA-256
    `725b159eed9f0e469178d7d855b9f5fa23e4e6fdccdb87b93b6f5165c4c0ab78`,
    CheckSum/UserCode `0x12C0`/`0x000012C0`, Created Tue Aug 30 19:59:42 2022.
- No `Cam2lcd/README.md`, `Development notes.md` or `CHANGELOG.md` existed.
- 8 stale tracked `*.vo` post-PnR models, 1 tracked `top.gprj.user`, and
  10 `.mod` files with local Windows user paths were tracked; 8 wrappers had
  local Windows tool source-index paths. No tracked `temp/` directories.
- Process configs: `OUTPUT_BASE_NAME=top` for all, FIFO projects had empty
  `TopModule`, and none had VCC/VCCAUX/VCCX keys. SDC files were minimal and
  missed generated clocks/async groups. `OV5640_LCD800_DDR3/src/top.v`
  instantiated `syn_gen` with 800x600 timing parameters even though the LCD is
  800x480.
- All four LUTs had `0x3031=0x08` (regulator bypass), `0x302c=0x02` (1x
  OV5640 drive), `0x3035=0x11` and `0x3036=0x8C` (60 fps); the `e469df4`
  change had replaced the original index-255 end marker with the `0x302c`
  write, leaving no end marker.

## [2026-12-30] - Unified 30Hz/60Hz top mode parameter, 1x/3x drive and LED semantics

### Added

- Unified top-level mode parameter `CAMERA_60FPS` in all four projects
  binding OV5640 frame rate, OV5640 output drive and LCD refresh rate:
  - `0` (default, 30Hz bundle): OV5640 30 fps (`0x3036=0x46`), 1x drive
    (`0x302c=0x02`), LCD ~30 Hz (`V_TOTAL` 572 for 480 = 29.97 Hz; 1010 for
    800 = 30.00 Hz).
  - `1` (60Hz bundle): OV5640 60 fps (`0x3036=0x8C`), 3x drive
    (`0x302c=0x82`), LCD ~60 Hz (`V_TOTAL` 286 for 480 = 59.94 Hz; 505 for
    800 = 60.01 Hz). 3x drive may increase sensor heating.
- Active-low normal-state LED semantics (on/blinking = normal, off =
  fault/reset/stopped):
  - DDR3: `state_led[0]=~init_calib_complete`, `state_led[1]=~rst_n`,
    `state_led[2]=~cam_running[5]` (`cmos_vsync` heartbeat),
    `state_led[3]=~lcd_running[5]` (`lcd_vs` heartbeat).
  - FIFO: `sys_run`/`cam_run` heartbeat blink (unchanged counters),
    `rst_led=~rst_n`.
- DDR3 SDC `lcd_vs` generated-clock constraint (and async group) for the
  LCD heartbeat counter: divide 300300 (480) / 1066560 (800) at default
  30Hz mode.

### Changed

- All four LUT files: index 255 `0x302c` now conditional
  `(cam_60fps ? 8'h82 : 8'h02)` (30Hz=1x, 60Hz=3x); `0x3036` remains
  conditional `(cam_60fps ? 8'h8C : 8'h46)`. LUT simulation updated.
- Both DDR3 `top.v`: added `LCD_V_TOTAL` localparam selecting 286/572 (480)
  or 505/1010 (800) from `CAMERA_60FPS`; 480 60Hz timing changed from
  baseline 284 to 286 to unify with FIFO timing.
- Both FIFO `top.v`: `rst_led` changed from `rst_n` to `~rst_n`
  (active-low LED on in normal state); FIFO LCD timing was already bound
  to `CAMERA_60FPS` via `video_timing_data`/`color_bar`.
- Refreshed all four prebuilt archives (default 30Hz bundle, unified mode):
  - `OV5640_LCD480_DDR3/OV5640_LCD480_DDR3.fs.xz`: 133,808 bytes, SHA-256
    `98fa051b56dce5a97bf712c16ee0368cb04de99590c3dc03f4b730a44bf39407`;
    raw `.fs` SHA-256
    `4c6d0c9528dc034236cfed0e95caff69d8e0ea56a3d5330c2869e7df3ad973eb`,
    UserCode/CheckSum `0x0000FE09`/`0xFE09`, Created Wed Dec 30 15:16:58
    2026.
  - `OV5640_LCD480_FIFO/ov5640_480272.fs.xz`: 46,548 bytes, SHA-256
    `118f373754ddb87594bbc61a0f65b5892803509a205c157088c361c3f86e0b52`;
    raw `.fs` SHA-256
    `f21d794853b3b2dc3f9b24026c141c836bdf8b6c2fa495dc2b8967816089f18c`,
    UserCode/CheckSum `0x0000664C`/`0x664C`, Created Wed Dec 30 15:17:15
    2026.
  - `OV5640_LCD800_DDR3/OV5640_LCD800_DDR3.fs.xz`: 133,180 bytes, SHA-256
    `5e5a34c89085ec2ee47c5a3a57f63655badbe6bdcd03ad2f6523cd38e3ea13c2`;
    raw `.fs` SHA-256
    `6ca08cf25d0a9d64f59224323359f1485442287c9162547339186451ace797a3`,
    UserCode/CheckSum `0x0000FB12`/`0xFB12`, Created Wed Dec 30 15:17:37
    2026.
  - `OV5640_LCD800_FIFO/ov5640_800480.fs.xz`: 44,364 bytes, SHA-256
    `add34da2c5414fb63dcbbdb7dbabebbcb61b67cbf6d30da5e7e440367666a8c0`;
    raw `.fs` SHA-256
    `9382d2b76db269264ae582078752aca3fd2d110e9fab3634a1bd9297e6c3a2a6`,
    UserCode/CheckSum `0x000063A4`/`0x63A4`, Created Wed Dec 30 15:17:55
    2026.
- DDR3 projects no longer use `state_led[3:2]=2'b11` tie-off; LEDs now
  show normal active-low status/heartbeat.

### Fixed

- LED semantics corrected for active-low board LEDs: normal state shows
  steady on (status) or blinking (heartbeats); off indicates fault/reset.

### Verified

- User hardware confirmation 2026-12-30: DDR3-fixed 4.3" bit
  (UserCode `0x0000D724`) image is good; 4.3" FIFO 30Hz image is good.
- Simulation:
  - `logs/cam2lcd_unified_sim_part1_20261230.txt`: all four LUTs PASS with
    index 209 `0x3036=0x46/0x8C` and index 255 `0x302c=0x02/0x82`.
  - `logs/cam2lcd_unified_sim_part2_20261230.txt`: `syn_gen` PASS
    480@60Hz 150150/130560, 480@30Hz 300300/130560, 800@60Hz 533280/384000,
    800@30Hz 1066560/384000; `color_bar` 800@60Hz PASS; timing PASS.
- Pinned Gowin EDA V1.9.12.04 builds
  (`logs/cam2lcd_build_<project>_unified_20261230.log`): all four 0 errors,
  0 unrouted nets, 0 setup/hold violations.
  - 480 DDR3: setup +0.418 ns, hold +0.079 ns, removal +2.714 ns, min pulse
    +1.679 ns; Logic 3579/20736 (2957 LUT, 196 ALU), Reg 2146/16173,
    BSRAM 16/46; UserCode `0xFE09`.
  - 480 FIFO: setup +1.286 ns, hold +0.074 ns, removal +0.446 ns, min pulse
    +1.893 ns; Logic 1085/20736 (1041 LUT, 44 ALU), Reg 285/16173,
    BSRAM 16/46; UserCode `0x664C`.
  - 800 DDR3: setup +0.346 ns, hold +0.079 ns, removal +2.714 ns, min pulse
    +1.679 ns; Logic 3582/20736 (2960 LUT, 196 ALU), Reg 2147/16173,
    BSRAM 16/46; UserCode `0xFB12`.
  - 800 FIFO: setup +0.082 ns, hold +0.074 ns, removal +0.327 ns, min pulse
    +1.893 ns; Logic 1018/20736 (974 LUT, 44 ALU), Reg 264/16173,
    BSRAM 16/46; UserCode `0x63A4`.
- Evidence summary `logs/cam2lcd_unified_evidence_20261230.txt`; packaging
  `logs/package_fs_xz_cam2lcd_unified_20261230.log` (xz round-trip OK).
- 4.3" DDR3 unified default bit (UserCode `0x0000FE09`) SRAM-loaded
  2026-12-30 15:18, rc=0, Status `0x00006020`; log
  `logs/cam2lcd_ddr480_unified_sram_program_20261230_151825.log` (SHA-256
  `c5cefe3f84d8c3dbe5c8dc400dbc5831cf01d505e95983e4690df30d750caf5a`);
  5" DDR3 unified default bit (UserCode `0x0000FB12`) SRAM-loaded later
  (`logs/cam2lcd_ddr800_unified_sram_retry3_program_20261230_152516.log`,
  SHA-256 `6e978df75397e310e70f775ff1d608606fe824657c61c1547b9b4e34b9bee0bb`).
  User confirmed both 4.3" and 5" DDR3 unified 30Hz displays and LED
  behavior are correct. 4.3"/5" FIFO unified prebuilts and 60Hz-mode
  rebuilds remain to be hardware-tested if desired.
- README high-temperature warning reviewed: `Cam2lcd/README.md`
  "Mode switching and heating warning" and top README both explicitly warn
  that 60Hz mode's 3x OV5640 drive can cause significant sensor heating/high
  temperature; default 30Hz/1x recommended. Sensitive-path scan of changed
  text and decompressed `.fs.xz` archives clean.

## [2026-12-30] - DDR3 VFB output alignment and active-low LED fix

### Fixed

- User hardware report on the 4.3" DDR3 bit: horizontal image misalignment
  and `state_led[2]`/`state_led[3]` continuously on.
- `top.v` (both `OV5640_LCD480_DDR3` and `OV5640_LCD800_DDR3`):
  - The baseline `Pout_*_dn` delay was `N=7`/tap `[4]` (4 cycles), matching
    the old V1.9.8.07 VFB IP. Regenerated VFB 2.4 has 1-cycle output latency
    (the working Cam2HDMI VFB 2.4 reference uses tap `[1]`), so tap `[4]`
    shifted `lcd_hs`/`lcd_vs`/`lcd_de` by 3 pixel clocks relative to
    `O_vout0_den`/`O_vout0_data`. Changed to `N=2` and tap `[1]`.
  - Changed unused `state_led[3:2]` tie-off from `2'b00` to `2'b11`
    (board LEDs are active-low; `0` lit LEDs 2 and 3).

### Changed

- Refreshed DDR3 prebuilt archives (replacing the initial V1.9.12.04 DDR3
  builds):
  - `OV5640_LCD480_DDR3/OV5640_LCD480_DDR3.fs.xz`: 134,600 bytes, SHA-256
    `b37a64a3bb2eb3e86136803bb2a9a3126fc7698679a1f31b815e9fd291dba3bd`;
    raw `.fs` SHA-256
    `90126196dc75e01bb1dde31d6406fcd334dd79f5b16132a959be382797ef1820`,
    UserCode/CheckSum `0x0000D724`/`0xD724`, Created Wed Dec 30 15:11:30
    2026.
  - `OV5640_LCD800_DDR3/OV5640_LCD800_DDR3.fs.xz`: 134,620 bytes, SHA-256
    `5182b0a0c4a60294b3f5ff6b30a68baa2c83703b7bebcfba327ca0360bb4dd65`;
    raw `.fs` SHA-256
    `fe4a340fcd2c4cc437f2630c5d877179a873539625edc8a42abfa588f0c218a3`,
    UserCode/CheckSum `0x00002463`/`0x2463`, Created Wed Dec 30 15:11:52
    2026.
  - Superseded DDR3 archives: 480 `OV5640_LCD480_DDR3.fs.xz` 134,776 bytes
    SHA-256 `689820b1...` (raw `0b304649...`, UserCode `0x0000B6BC`); 800
    `OV5640_LCD800_DDR3.fs.xz` 132,436 bytes SHA-256 `778b405c...` (raw
    `4b6f259e...`, UserCode `0x0000F690`).
- FIFO projects were unaffected by this fix.

### Verified

- Pinned Gowin EDA V1.9.12.04 builds
  (`logs/cam2lcd_build_OV5640_LCD480_DDR3_ddrfix_20261230.log`,
  `logs/cam2lcd_build_OV5640_LCD800_DDR3_ddrfix_20261230.log`): 0 errors,
  0 unrouted nets, 0 setup/hold violations.
  - 480 DDR3: setup +0.568 ns, hold +0.077 ns, recovery +2.850 ns, removal
    +1.047 ns, min pulse +1.679 ns; Logic 3536/20736 (2926 LUT, 184 ALU),
    Reg 2134/16173, BSRAM 16/46.
  - 800 DDR3: setup +0.801 ns, hold +0.077 ns, recovery +2.850 ns, removal
    +1.047 ns, min pulse +1.679 ns; Logic 3547/20736 (2937 LUT, 184 ALU),
    Reg 2135/16173, BSRAM 16/46.
- Evidence summary `logs/cam2lcd_ddrfix_evidence_20261230.txt`; packaging
  log `logs/package_fs_xz_cam2lcd_ddrfix_20261230.log` (round-trip OK).
- Fixed 4.3" DDR3 bit (UserCode `0x0000D724`) SRAM-loaded 2026-12-30 15:12
  (log `logs/cam2lcd_ddr480_fix_sram_program_20261230_151206.log`, SHA-256
  `a430d569c9afce7003d43989ca4d8ac5acb0ce2c38543d1245f69ac22a514a0d`);
  user visual confirmation pending. 5" DDR3 pending SRAM verification.

## [2026-12-29] - FIFO projects 30 Hz LCD timing follow-up (no frame buffer)

### Added

- `scripts/cam2lcd/sim_fifo_30hz_tb.v` (workspace): `color_bar` 30/60 Hz
  timing simulation for 480x272 and 800x480 (frame cycles, active pixels,
  periodic vsync).

### Changed

- `OV5640_LCD480_FIFO/src/color_bar.v`: `V_FP` 2 -> 288 (`V_TOTAL` 572;
  9 MHz / (525 x 572) = 29.970 Hz) to match the default 30 fps camera
  without a frame buffer.
- `OV5640_LCD800_FIFO/src/color_bar.v`: `V_FP` 1 -> 506 (`V_TOTAL` 1010;
  32 MHz / (1056 x 1010) = 30.003 Hz).
- Active timing, sync widths, and porches unchanged; only vertical front
  porch/frame length grows.
- `video_timing_data.v`/`top.v` (both FIFO projects): pass `CAMERA_60FPS`
  as a parameter override; `CAMERA_60FPS = 1` restores the legacy 60 Hz
  FIFO LCD timing (`V_FP` 2/1, `V_TOTAL` 286/505) with the 60 fps camera LUT.
- FIFO `lcd.sdc`: `lcd_vs` generated-clock divide 150150 -> 300300 (480)
  and 533280 -> 1066560 (800); comments updated.
- Refreshed FIFO prebuilt archives, replacing the earlier V1.9.12.04 60 Hz
  FIFO builds:
  - `OV5640_LCD480_FIFO/ov5640_480272.fs.xz`: 45,996 bytes, SHA-256
    `a3ad4b58ab719dbe63b86d68bdf008d271df901c0bbef09f068ed220035b9e34`;
    raw `.fs` SHA-256
    `cd6f976f5282c6f432943372db3f63faac33f5c14f2d6204dd66606dee7f9073`,
    UserCode/CheckSum `0x0000E10D`/`0xE10D`, Created Tue Dec 29 22:11:34
    2026.
  - `OV5640_LCD800_FIFO/ov5640_800480.fs.xz`: 44,400 bytes, SHA-256
    `2f98e3e1d0d8e08ad1b81ff8c02997b55593dd6675927fb632057178cc9e2753`;
    raw `.fs` SHA-256
    `76a2836f7e15e13da59a6980af709669bdc0439671d572eb0b6be520cf3d3895`,
    UserCode/CheckSum `0x0000B41C`/`0xB41C`, Created Tue Dec 29 22:11:44
    2026.
  - Superseded FIFO archives: 480 `ov5640_480272.fs.xz` 45,556 bytes SHA-256
    `61c6d1333a00ea6c0af678dd5d9bdd5407d876fdd48ace21597b2076b6fe7098`
    (raw `ebe58320f088a5ca20450e91879d240264be73d7d743c97647ce92d6066e7387`);
    800 `ov5640_800480.fs.xz` 44,976 bytes SHA-256
    `14a747ef5a8b7f3baf1ac81d68212b9596df7468493a1275ab18b29e90e6bce7`
    (raw `4961ec64db225d75c410b3070f7262162b3df5471c113b76514250f79623fca5`).
- DDR3 projects, vendor IP wrappers, process configs, pins and the four
  original legacy V1.9.8.01 archives are unchanged.

### Fixed

- `color_bar.v` (both FIFO projects): frame-wrap vsync compare changed from
  `v_cnt == V_ACTIVE + V_FP + V_SYNC + V_BP` (equals `V_TOTAL`, never
  reached by 0..`V_TOTAL-1`) to `v_cnt == V_TOTAL - 1`; vsync now repeats
  every frame.

### Verified

- `logs/cam2lcd_fifo30hz_sim_20261229.txt`: `color_bar` PASS for 480/800
  in 30 Hz default and 60 Hz override modes (480: 300300/150150 frame
  cycles, 130560 active pixels; 800: 1066560/533280 cycles, 384000 active);
  periodic vsync verified; `video_timing_data` parameter map PASS
  (`CAMERA_60FPS=0`: 288/572 and 506/1010; `=1`: 2/286 and 1/505);
  existing `syn_gen`/`color_bar` timing simulation rerun PASS.
- Pinned Gowin EDA V1.9.12.04 (89079) FIFO builds (`logs/cam2lcd_build_OV5640_LCD480_FIFO_fifo30hz_20261229.log`,
  `logs/cam2lcd_build_OV5640_LCD800_FIFO_fifo30hz_20261229.log`): 0 errors,
  0 unrouted nets, 0 setup/hold violations.
  - 480 FIFO: setup +0.018 ns, hold +0.074 ns, recovery +2.628 ns, removal
    +0.454 ns, min pulse +1.893 ns; Logic 1084/20736 (1040 LUT, 44 ALU),
    Reg 285/16173, BSRAM 16/46; `cmos_pclk` Fmax 100.371 MHz @100.
  - 800 FIFO: setup +0.065 ns, hold +0.074 ns, recovery +2.687 ns, removal
    +0.328 ns, min pulse +1.893 ns; Logic 1017/20736 (973 LUT, 44 ALU),
    Reg 264/16173, BSRAM 16/46; `cmos_pclk` Fmax 101.315 MHz @100.
- Evidence summary: `logs/cam2lcd_fifo30hz_evidence_20261229.txt`;
  packaging log `logs/package_fs_xz_cam2lcd_fifo30hz_20261229.log`
  (xz round-trip byte-identical).
- Hardware verification: 2026-12-30 user SRAM-tested the new 4.3" FIFO
  480x272 30Hz bit (UserCode `0x0000E10D`) and confirmed the display image
  is good; the original legacy V1.9.8.01 4.3" FIFO bit (UserCode
  `0x0000ADE7`) was also SRAM-loaded for comparison. LED toggle cadence is
  half the legacy rate (~0.47Hz vs ~0.94Hz) because frame rates are halved;
  LED RTL/pins are unchanged and the difference was accepted. No Flash/SD
  writes. 5" FIFO and DDR3 projects remain pending user SRAM verification.
  Fallback if a panel rejects ~30Hz: rebuild FIFO with `CAMERA_60FPS = 1`
  (re-check ~112 MHz PCLK timing) or use the DDR3 project.

## [2026-12-29] - Gowin V1.9.12.04 refresh, 30 fps default, 800x480 timing fix, prebuilt `.fs.xz`

### Added

- `Cam2lcd/README.md`, `Cam2lcd/Development notes.md` and this
  `Cam2lcd/CHANGELOG.md` with SPDX documentation headers
  (`CC-BY-SA-4.0`).
- Recommended V1.9.12.04 prebuilt archives (xz-compressed, verified with
  `xz -dc` byte-identical to the raw `.fs`):
  - `OV5640_LCD480_DDR3/OV5640_LCD480_DDR3.fs.xz` (134,776 bytes, SHA-256
    `689820b1640b3a853095c8a3cf3f92d915c7b1251b921a57fea272fc56af60d6`)
  - `OV5640_LCD480_FIFO/ov5640_480272.fs.xz` (45,556 bytes, SHA-256
    `61c6d1333a00ea6c0af678dd5d9bdd5407d876fdd48ace21597b2076b6fe7098`)
  - `OV5640_LCD800_DDR3/OV5640_LCD800_DDR3.fs.xz` (132,436 bytes, SHA-256
    `778b405c7aabdbcbd1192964915897e57723497d6e9fc7f3bece4dd5b7dd81a6`)
  - `OV5640_LCD800_FIFO/ov5640_800480.fs.xz` (44,976 bytes, SHA-256
    `14a747ef5a8b7f3baf1ac81d68212b9596df7468493a1275ab18b29e90e6bce7`)
- Preserved original V1.9.8.01 baseline prebuilts byte-for-byte as separate
  legacy comparison/rollback archives (`*_legacy.fs.xz`; details below).
- Top-level `CAMERA_60FPS` parameter in each `top.v` (`0` = 30 fps default,
  `1` = legacy 60 fps) driving the LUT `cam_60fps` input.
- End marker at LUT index 256 (`{8'hff, 24'hffffff}`) restored in all four
  OV5640 LUTs after the baseline `e469df4` index-255 replacement.
- Workspace build/regeneration/package scripts (`scripts/cam2lcd/`) and
  logs documented in `Development notes.md`.

### Changed

- Regenerated all 18 vendor IP wrappers with pinned **Gowin EDA
  V1.9.12.04 (89079)** for `GW2A-LV18PG256C8/I7` (`gw2a18c-011`):
  - 10 rPLL wrappers via `GowinModGen` from existing `.mod` dividers
    (same frequency plan); `.mod` paths sanitized to `src/gowin_rpll/`.
  - 2 DDR3MI wrappers via pinned `DDR3_Deprecated` 4.1 templates
    (`ipcore/DDR3_Deprecated/data/ddr3_1_4`), preserving 400 MHz, 1:4,
    DQ16/DRAM16, ROW14/COL10/BANK3/RANK1, CL5/CWL5, RTT_NOM40, LOW drive,
    tRFC 160000, `app_burst_number[5:0]` interface.
  - 2 VFB wrappers via VFB 2.4 templates with `DEF_ADDR_WIDTH 28`,
    `BURST_NUMBER_ENABLE`, 3-frame buffer, 2048 FIFOs, burst 64,
    `Image_Size=0x00800000`.
  - 4 FIFO_HS 1.0 wrappers via templates: depth 4096 with `Count_R` for
    DDR3 projects, depth 16384 without `Count_R` for FIFO projects.
  - Regenerated wrapper source-index comments sanitized to generic
    `ipcore/...` paths.
- OV5640 default camera mode changed from 60 fps to **30 fps**
  (`0x3036=0x46`, index 209 conditional; `0x3036=0x8C` when
  `CAMERA_60FPS=1`), keeping `0x3035=0x11`, `0x302c=0x02` (1x drive) and
  `0x3031=0x08`.
- `OV5640_LCD800_DDR3/src/top.v` `syn_gen` corrected from 800x600 to
  **800x480** timing: H 1056/128/88/800, V total 505 / sync 3 / back porch
  21 / res 480, read res 800x480 (~59.99 Hz at 32 MHz).
- Process configs (`impl/project_process_config.json`, sole configs kept):
  fixed `TopModule=top` in both FIFO projects, set per-project
  `OUTPUT_BASE_NAME` to the prebuilt basenames, added `VCC=1.0`,
  `VCCAUX=3.3`, `VCCX=3.3`.
- SDC (`src/lcd.sdc`) updated for all four projects with actual PLL-generated
  clocks (`cmos_clk`, `video_clk`, `mem_clk`, `dma_clk`, `cmos_16bit_clk`),
  `lcd_vs`, inverted `lcd_dclk` (FIFO projects) and asynchronous clock
  groups; `cmos_pclk` retains the baseline 10 ns constraint.
- `top.v`: `lut_data` marked `syn_keep` (preserves LUT module, removes NL0002
  warning); `state_led[3:2]` driven `2'b00` in DDR3 projects (removes EX0211
  warnings).
- Top-level repository `README.md` Cam2lcd section links updated to this
  README, Development notes, CHANGELOG, all four recommended `.fs.xz` and
  legacy archives; outdated `.fs` burning wording replaced by SRAM-load
  instructions.

### Fixed

- Corrected the `OV5640_LCD800_DDR3` 800x600-vs-800x480 display timing
  mismatch.
- Fixed FIFO project process configs missing `TopModule`; removed the
  untracked `impl/top_process_config.json` generated during baseline audit
  and verified it does not reappear.
- Restored OV5640 LUT end marker after 256 writes so `i2c_config` reaches
  `done` instead of continuing with address-0x00 writes.
- Fixed `i2c_read_req` undriven warning in `i2c_config.v` (tied low on the
  write-only configuration path; removes EX1998).
- Removed 8 stale tracked `*.vo` files, tracked
  `OV5640_LCD800_DDR3/top.gprj.user`, and the 4 tracked raw `*.fs` files
  after `.fs.xz` conversion and build verification.
- Sanitized `.mod` and wrapper local Windows path comments to generic
  relative/`ipcore/...` paths.

### Verified

- Simulation/static checks (`logs/cam2lcd_sim_checks_20261229.txt`): all four
  LUTs PASS for `cam_60fps=0/1` (`0x3036=0x46/0x8C`, end marker at 256,
  `0x3031=0x08`, `0x302c=0x02`); `syn_gen` 800x480 timing PASS
  (533280 cycles, 384000 active pixels) and 480x272 PASS (149100 cycles,
  130560 active pixels); 800_FIFO `color_bar` PASS.
- Builds (pinned Gowin EDA V1.9.12.04 (89079), `run all`,
  `logs/cam2lcd_build_<project>_final_20261229.log`): all four projects
  0 errors, 0 unrouted nets, 0 setup/hold violations; details/timing/resource
  summaries and warning rationale in `Development notes.md`.
  - 480_DDR3: UserCode/CheckSum `0x0000B6BC`/`0xB6BC`; raw `.fs` SHA-256
    `0b3046496c41c46b1e1158465d3f74abc20169d9626cb0ffb5fa8bafc18577c9`;
    7,261,998 bytes; Created Tue Dec 29 21:51:47 2026.
  - 480_FIFO: UserCode/CheckSum `0x0000D5C5`/`0xD5C5`; raw `.fs` SHA-256
    `ebe58320f088a5ca20450e91879d240264be73d7d743c97647ce92d6066e7387`;
    7,261,998 bytes; Created Tue Dec 29 21:52:00 2026.
  - 800_DDR3: UserCode/CheckSum `0x0000F690`/`0xF690`; raw `.fs` SHA-256
    `4b6f259e2c89ff446143da17d67ebec8f154ce7e9125d1d07e0e4be05d05c451`;
    7,261,998 bytes; Created Tue Dec 29 21:52:20 2026.
  - 800_FIFO: UserCode/CheckSum `0x00004268`/`0x4268`; raw `.fs` SHA-256
    `4961ec64db225d75c410b3070f7262162b3df5471c113b76514250f79623fca5`;
    7,261,998 bytes; Created Tue Dec 29 21:52:32 2026.
- Hardware verification: pending user SRAM-only verification; no Flash/SD
  writes were performed in this round.

### Preserved legacy prebuilts (comparison/rollback only)

Original V1.9.8.01 baseline prebuilts preserved byte-for-byte as xz
archives; not rebuilt/updated and not the recommended images:

- `OV5640_LCD480_DDR3/OV5640_LCD480_DDR3_legacy.fs.xz`: 120,848 bytes,
  SHA-256 `169a19b43934b5a6a340aa6e006e1c181b467877766bbc15d43cdfa8b15e8a04`;
  raw `.fs` SHA-256 `a9d61034a3c6a9ebfcd61e06ea8dead5176854ff0d9755cc59972f2272e9021c`;
  UserCode `0x0000B2F5`, Created Tue Sep 20 14:56:31 2022.
- `OV5640_LCD480_FIFO/ov5640_480272_legacy.fs.xz`: 43,188 bytes, SHA-256
  `8a57fb92a71fdcd29828bb70a0d7a1224e72761724837d108bdc973af0eb4a4b`;
  raw `.fs` SHA-256 `51891781d72e667ec83f1545f3ac2de20954fcd20e0ead6c1e356024c4c50ccf`;
  UserCode `0x0000ADE7`, Created Tue Aug 30 19:57:55 2022.
- `OV5640_LCD800_DDR3/OV5640_LCD800_DDR3_legacy.fs.xz`: 120,664 bytes,
  SHA-256 `930d2cb9f96b3e95a69648de60e646c3360b2012d75bbecc7b2de1a7b2dfc068`;
  raw `.fs` SHA-256 `ddd164000839c8416004dd2754332f20b436fb4d0873830a115c1265ee83ee43`;
  UserCode `0x000081A4`, Created Tue Sep 20 14:58:16 2022.
- `OV5640_LCD800_FIFO/ov5640_800480_legacy.fs.xz`: 43,324 bytes, SHA-256
  `7cf4124e6975ae6d3191a648bcc328e47816fc65355f7b799c98848b5558f145`;
  raw `.fs` SHA-256 `725b159eed9f0e469178d7d855b9f5fa23e4e6fdccdb87b93b6f5165c4c0ab78`;
  UserCode `0x000012C0`, Created Tue Aug 30 19:59:42 2022.
