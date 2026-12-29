<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# DDR-test Changelog

All notable changes to the DDR-test demo for the Sipeed Tang Primer 20K
(`GW2A-LV18PG256C8/I7`). Dates are in YYYY-MM-DD.

The upstream baseline of this directory is repository commit
`e469df4c0c9c41824f405a8515decf24ef1e8e6f` (original example contributed by
ZiyangYE, using the older Gowin V1.9.8.05-generated DDR3 IP).

## [2026-12-29] - Documentation restructure

### Changed

- Moved detailed technical/verification notes from `README.md` into
  `Development notes.md`; README kept as a concise usage/pin reference and
  links to both `Development notes.md` and `CHANGELOG.md`.

## [2026-12-29] - Gowin V1.9.12.04 refresh, warning fixes, prebuilt bitstream

### Added

- Gowin EDA **V1.9.12.04 (89079)** project process configuration
  (`LicheeTang20K_DDR_Test/impl/ddr3_ref_design_process_config.json`).
- Prebuilt bitstream `LicheeTang20K_DDR_Test/ddr3_ref_design.fs.xz`
  (xz-compressed; `xz -d` before programming), verified on hardware via SRAM
  load.
- Expanded `README.md` with features, directory layout, getting started,
  UART usage and expected output, pin/control table, development notes and
  Gowin toolchain version; corrected the top-level repo README link to
  `DDR-test/README.md` and documented this refreshed demo there.
- This changelog.

### Changed

- Regenerated DDR3 IP wrapper with pinned Gowin EDA V1.9.12.04 using the
  official `DDR3_Deprecated` 4.1 templates
  (`ipcore/DDR3_Deprecated/data/ddr3_1_4`): 400 MHz / DDR3-800, 1:4 clock
  ratio, DQ16/DRAM16, ROW14/COL10/BANK3/RANK1, preserving the original
  `app_burst_number` interface. (The newer DDR3 6.1 IP was evaluated and
  failed `init_calib_complete` at 400 MHz on this GW2A board.)
- Regenerated `gowin_rpll.v` with pinned GowinModGen (27 MHz input -> 400 MHz
  requested, actual 398.25 MHz; same PLL divider settings).
- Removed stale old-IDE post-PnR model sibling
  `src/ddr3_memory_interface/ddr3_memory_interface.vo` (was not in the
  project file list).
- Updated repo `.gitignore` for Gowin `impl/` outputs, `.gowin_mcp/`, raw
  `*.fs` and editor/OS artifacts; prebuilt deliverables use `*.fs.xz`.

### Fixed

- `src/ddr3_syn_top.v`: connected DDR3 IP `O_ddr_cs_n` to `ddr_cs` and
  removed the tied-0 driver and undeclared `ddr_cs1` implicit net.
- `src/uart_tx_V2.v`: replaced unsized `tx_clkcnt + 1` with sized
  `tx_clkcnt + 10'd1`, removing synthesis warning EX3791 (11-bit expression
  truncated to 10-bit target); counter behavior unchanged.
- `src/print.v`: assigned `print_length <= 7'd0` in the `int_print` STR
  branch, removing synthesis warning EX1998 (undriven `print_length[6]` in
  STR-only call sites); HEX behavior preserved.
- Sanitized the generated DDR3 IP wrapper header comment to use generic
  `ipcore/DDR3_Deprecated/...` source paths instead of a local
  build-machine install prefix (comment-only, no logic change).

### Verified

- Build: Gowin EDA V1.9.12.04 (89079), `gw_sh` `run all`
  (GowinSynthesis + Gowin Place & Route) — 0 errors, 0 synthesis warnings,
  0 setup/hold violations.
- Timing: WNS `+0.352 ns` on `clk_x1` (Fmax 103.653 MHz @100 MHz), `clk_x4`
  Fmax 2016.129 MHz, `clk` Fmax 86.172 MHz @27 MHz.
- Resources: Logic 3066/20736 (2297 LUT, 343 ALU), Registers 2243/16173,
  BSRAM 13/46, IODELAY 40.
- Bitstream: UserCode/CheckSum `0x0000E5F9`/`0xE5F9`; raw `.fs` SHA-256
  `0541448ce4b46597fe37186664b73612744202d456160e19d919babb988b0418`;
  `.fs.xz` (120,936 bytes) SHA-256
  `0cd06c3a157d06e64480f5516e043a275810b4b2edcd49f3a368256e0d685e76`;
  `.bin` SHA-256
  `fb33931c6820b6377b514018eeb431411e66911163328a9543099d058c79e499`
  (byte-identical across the warning-fix and header-sanitization rebuilds).
- Hardware (SRAM load only, no Flash/SD writes): full UART cycle at 115200
  8N1 on `uart_txp` (`M11`) from `Perform Reset` through
  `Check Stage 2 Finished without Mismatch` and `Test Finished`
  (`DDR Size: 1G`); program result UserCode `0x0000E5F9`, Status
  `0x00006020`.
