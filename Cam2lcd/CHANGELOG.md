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
