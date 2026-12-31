<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# PT8211 Changelog

Notable changes to the `PT8211` stereo audio demo for the Sipeed Tang
Primer 20K (`GW2A-18C` / `GW2A-LV18PG256C8/I7`). Dates are in YYYY-MM-DD.

The upstream baseline contains `pt8211.gprj` (old family id
`GW2A-18/gw2a18-002`), `src/top.v`, `src/pt8211_drive.v`,
`src/rom_wave_sine.v`, V1.9.8.07 `gowin_rpll`/`gowin_clkdiv` wrappers
(`target_device=gw2a18-002`), minimal `src/pinmap.cst`, legacy
`impl/project_process_config.json`, and tracked prebuilt `pt8211.fs.xz`
(Gowin V1.9.8.09, UserCode `0x000064B0`, Created 2023-03-30; raw `.fs`
7,261,942 bytes SHA-256
`e5e1721a0224754b49bbcd27377156805a467da2b82782506a2223f57583e37d`).
Repo cleanup commit `f145943` converted the original raw `.fs` to
lossless `pt8211.fs.xz` (11,008 bytes, SHA-256 `c06c8560...`).

## [2026-12-30] - Refresh with Gowin V1.9.12.04, migrate to GW2A-18C and verify

### Changed

- Migrated `pt8211.gprj` device from old `GW2A-18/gw2a18-002` to
  `GW2A-18C/gw2a18c-011` matching the actual `GW2A-LV18PG256C8/I7` part.
- Regenerated `Gowin_rPLL` (27 MHz -> 6 MHz) and `Gowin_CLKDIV` (/4 ->
  1.5 MHz) wrappers with pinned V1.9.12.04 `GowinModGen` from updated
  `.mod` files (`device GW2A-18C`, `device_version C`, `dev_type
  GW2A-18C`); all divider parameters/ports preserved; updated both `.ipc`
  `target_device=gw2a18c-011`; sanitized `.mod` paths to generic
  `src/gowin_rpll/` and `src/gowin_clkdiv/`.
- `src/top.v`: explicit `.addr(addr_r[7:0])` connection to
  `rom_save_sin` removes baseline `EX3670` width warning with unchanged
  serial/table behavior; corrected reset/clock comments (`T10` reset,
  1.5 MHz actual bit clock). `pt8211_drive.v`/`rom_wave_sine.v` unchanged.
- `src/pinmap.cst`: aligned verified board IO standards/banks — `clk` H11
  LVCMOS25/2.5; `rst_n` T10 LVCMOS33/3.3 (moved from wrong 1.5 V bank
  pin T3 to the Dock reset button; `SSPI=true`); `HP_BCK` N15, `HP_WS`
  P16, `HP_DIN` P15, `PA_EN` R16, `led` L16 LVCMOS25/2.5 DRIVE=8,
  PULL_MODE=NONE.
- Added `src/pt8211.sdc` (and added to `pt8211.gprj` FileList): 27 MHz
  `clk`; generated `clk_6m` (27 MHz * 2/9) on
  `pll_27m_6m/rpll_inst/CLKOUT`; generated `clk_1p5m` (clk_6m / 4) on
  `clk_div4/clkdiv_inst/CLKOUT`; `set_false_path` from `clk_1p5m` to
  `clk_6m` for the stable ROM address crossing. Removes baseline `TA1132`
  warning and 8 hold violations; final timing 0 setup/hold violations.
- Replaced legacy `impl/project_process_config.json` with authoritative
  `impl/pt8211_process_config.json` (`TopModule=top`,
  `OUTPUT_BASE_NAME=pt8211`, GowinSyn, Verilog-2001, VCC 1.0 /
  VCCAUX 3.3 / VCCX 3.3, SSPI/READY/DONE per board, COMPRESS=false).
- Refreshed prebuilt `pt8211.fs.xz`: 10,452 bytes, SHA-256
  `94b74c3410c9fba229bce74f164e9d1617214fdd822ac220bb135c37aab35128`;
  raw `.fs` 7,261,998 bytes SHA-256
  `53c42d061987bad53c0322f8d79b8acc43df6d71f337c8f4eb21f577f852f848`,
  V1.9.12.04 (89079), UserCode/CheckSum `0x0000A650`/`0xA650`, Created
  `Wed Dec 30 23:58:42 2026`; xz round-trip byte-identical.
- Preserved original prebuilt as `pt8211_legacy.fs.xz` (11,008 bytes,
  SHA-256 `c06c8560...`; raw 7,261,942 bytes SHA-256 `e5e1721a...`).

### Added

- `PT8211/README.md` (identity, features, structure, getting started,
  pins/controls, volume warning, notes/license).
- `PT8211/Development notes.md` (baseline audit, device/IP/constraint/
  process-config details, SDC exception rationale, simulation, final
  timing/resource/hash evidence, SRAM program record).
- `PT8211/CHANGELOG.md` (this file).
- Updated top-level `TangPrimer-20K-example/README.md` conventions/refresh
  status list and PT8211 section with new prebuilt/legacy/docs links and
  loud-volume warning.
- Workspace scripts `scripts/pt8211/{build.tcl,run_build.sh,regen_ip.sh,
  package_fs_xz.sh,tb_pt8211.v,rom_wave_sine_ref.hex}` (outside the
  example repository).

### Verified

- Baseline audit (`logs/pt8211_baseline_audit_20261230.log`): PnR rc=0
  with `EX3670`, `TA1132`, 8 hold violations (`-2.094 ns` worst) and all
  pins defaulted to LVCMOS18/1.8 V.
- Simulation (`logs/pt8211_sim_20261230.txt`, iverilog): **PASS**;
  `HP_BCK` 1.5 MHz period 666.664 ns, 16-bit left/right WS phases, 300
  consecutive decoded words matching the 256-entry ROM sine table
  (including wrap 255 -> 0), `PA_EN=1`, reset `led=1`;
  `RESULT: PASS (PT8211 serial protocol + ROM table sequence, wrap verified)`.
- Final build (`logs/pt8211_build_final_20261230.log`): 0 errors,
  0 warnings (only `NOTE EX0101`), 0 setup/hold violations (257 paths /
  146 endpoints); worst setup +32.715 ns, hold +0.425 ns, min pulse
  +16.189 ns; Fmax `clk` 231.349 MHz @27 MHz, `clk_1p5m` 272.458 MHz;
  Logic `93/20736` (88 LUT, 5 ALU), Reg `59/16173`, BSRAM `1/46` pROM,
  I/O `7/207`, rPLL 1/4, CLKDIV 1/8; `.bin` SHA-256 `93059b25...`,
  `.vg` SHA-256 `79b5b49f...`.
- Hardware SRAM Program only (FT2CH location `13041`, GW2A-18C, rc=0):
  `logs/pt8211_program_20261230_235921.log`, UserCode `0x0000A650`,
  Status `0x00006020`; no Flash/SD writes. Audible playback confirmation
  (low volume) pending user bench check.

## [2026-12-31] - Clarify PT8211 audio format, expected tone and channel polarity

### Changed

- `PT8211/README.md` and `PT8211/Development notes.md`: corrected the sine
  ROM description to 16-bit two's-complement full scale (±32767, e.g.
  `16'd64732` = -804) rather than unsigned; documented the derived audible
  output as a continuous full-scale ~366.21 Hz pure sine (93.75 kHz word
  rate / 256 entries, period 2.7307 ms) with LED ~1 Hz blink.
- Documented PT8211 datasheet LSBJ format (two's complement, MSB-first,
  DIN latched on BCK rising edge, WS low = right / high = left);
  noted that the upstream RTL comment says low = left so actual L/R
  channels are swapped relative to that comment, but both channels carry
  the same sine with only a 1.40625 degree / one-table-step offset, so the
  audible result is effectively a centered single tone. No RTL/logic,
  build, prebuilt or hardware-program behavior changed.
- Updated top-level README PT8211 section with expected-tone/channel note.
