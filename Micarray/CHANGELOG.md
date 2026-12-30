<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Micarray Changelog

Notable changes to the `Micarray/SK9822_RGB_LED` demo for the Sipeed Tang
Primer 20K (`GW2A-18C` / `GW2A-LV18PG256C8/I7`). Dates are in YYYY-MM-DD.

The upstream baseline of this directory contains the original
`SK9822_RGB_LED/SK9822.gprj` project, single-file `src/top.v`, minimal
`src/top.cst`, legacy `impl/project_process_config.json`, and the tracked
upstream prebuilt `SK9822.fs.xz` (Gowin V1.9.8.07 Education, UserCode
`0x00004A05`, Created `Tue Sep 27 14:48:28 2022`). Repo cleanup commit
`f145943` converted the original raw `.fs` (4,619,265 bytes, SHA-256
`1a37d0021a65443439bbd0f50376e29b7bc34fd1f5a18a3704e38cee6558c433`) to
lossless `SK9822.fs.xz` (5,652 bytes, SHA-256 `23ebfcd3...`).

## [2026-12-30] - Refresh with Gowin V1.9.12.04, fix lint/timing and verify

### Changed

- `SK9822_RGB_LED/src/top.v`:
  - removed duplicate continuous assignment of `data_frame`;
  - sized counter increments (`24'd1`, `5'd1`, `7'd1`, `7'd0`) to remove
    all `EX3791` width-truncation warnings with unchanged logic;
  - added explicit initialization for `clk_delay`, `sk9822_ck`,
    `sk9822_da` and explicit counter widths so simulation is deterministic
    (matches FPGA default FF initialization);
  - added header/comment documentation of the actual SK9822 frame
    sequence, divider (`clk_delay[13]` -> 1647.95 Hz `clk_slow`,
    ~823.98 Hz SCLK) and inherited two-bit-per-sequence color shift.
  - Pin names/locations, module/parameters and functional logic preserved.
- `SK9822_RGB_LED/src/top.cst`: aligned to verified board IO
  banks/standards — `clk` H11 LVCMOS25 / BANK_VCCIO 2.5 (was LVCMOS33
  forcing bank 0 to 3.3 V); `sk9822_ck` P9 and `sk9822_da` T9 LVCMOS33 /
  BANK_VCCIO 3.3 / DRIVE=8 / PULL_MODE=NONE.
- Added `SK9822_RGB_LED/src/SK9822.sdc` (and added it to
  `SK9822.gprj` FileList): 27 MHz `clk` on `H11`; `clk_slow` base clock at
  606814.188 ns (`clk / 2^14`) on net `clk_delay[13]`; asynchronous clock
  groups `clk` and `clk_slow`. This removes the baseline `TA1132` missing
  clock warnings and the baseline `-0.821 ns` hold violation; final timing
  has 0 setup/hold violations.
- Replaced legacy `impl/project_process_config.json` with authoritative
  `impl/SK9822_process_config.json` (`TopModule=top`,
  `OUTPUT_BASE_NAME=SK9822`, `GowinSyn`, Verilog-2001, `VCC=1.0`,
  `VCCAUX=3.3`, `VCCX=3.3`, `SSPI=true`, `COMPRESS=false`); `device.cfg`
  verified.
- Refreshed prebuilt `SK9822_RGB_LED/SK9822.fs.xz`: 7,128 bytes, SHA-256
  `94808a11c9c00994d6c313f2e47b8ca14a0021bfcbf65d6ea1f5c82479a37907`;
  raw `.fs` 4,619,310 bytes SHA-256
  `fcccb30f9568381604ffbae09a490088b17c127241851c3ac6a4adb37211742a`,
  Tool Version V1.9.12.04 (89079), UserCode/CheckSum
  `0x00001BC3`/`0x1BC3`, Created `Wed Dec 30 21:30:06 2026`; xz
  round-trip byte-identical.
- Preserved upstream prebuilt as
  `SK9822_RGB_LED/SK9822_legacy.fs.xz` (5,652 bytes, SHA-256
  `23ebfcd3...`; raw SHA-256 `1a37d002...`, unchanged V1.9.8.07 image).

### Added

- `Micarray/README.md` (refreshed documentation with features, structure,
  getting started, pins/controls, limitations).
- `Micarray/Development notes.md` (baseline audit findings, RTL/SDC/CST/
  process-config changes, simulation, final timing/resource/hash evidence,
  SRAM program record and hardware-verification limitation).
- `Micarray/CHANGELOG.md` (this file).
- Updated top-level `README.md` conventions/refresh-status list and
  Micarray section with new prebuilt/legacy links and docs links.
- Workspace scripts `scripts/micarray/{build.tcl,run_build.sh,
  package_fs_xz.sh}` and simulation testbench
  `scripts/micarray/tb_sk9822.v` (outside the example repository).

### Verified

- Baseline audit build (`logs/micarray_baseline_audit_20261230.log`):
  PnR completed with 3 `EX3791`, 2 `TA1132` warnings and 1 hold violation
  (`-0.821 ns`).
- Simulation (`logs/micarray_sim_sk9822_20261230.txt`): **PASS**; 28
  frames = two complete start+12-data+end sequences; sequence 1 data
  frames `0xEF000001`, sequence 2 `0xEF000004` (two-bit shift);
  `RESULT: PASS (28 SK9822 frames, 0-12-1 sequence x2, rotation verified)`;
  SCLK period `1,213,661.184 ns` (`32768` clk cycles, 823.953 Hz in sim).
- Final build (`logs/micarray_build_final_20261230.log`): 0 errors,
  0 warnings (only `NOTE EX0101`), 0 setup/hold violations (102 paths /
  98 endpoints); worst setup +35.293 ns, hold +0.323 ns, min pulse
  +16.189 ns; Fmax `clk` 573.235 MHz @27 MHz, `clk_slow` 146.789 MHz;
  Logic `67/20736` (41 LUT, 26 ALU), Reg `52/16173`, I/O `3/207`
  (H11 bank0 2.5 V, P9/T9 bank3 3.3 V); `.bin` SHA-256 `d318e63a...`,
  `.vg` SHA-256 `a15ec90f...`.
- Hardware SRAM Program only (FT2CH location `13041`, GW2A-18C, rc=0):
  `logs/micarray_program_20261230_213017.log`, UserCode
  `0x00001BC3`, Status `0x00006020`; no Flash/SD writes. User confirmed
  the physical SK9822 LED chain output works correctly with the new
  V1.9.12.04 bitstream (2026-12-30); hardware functional verification
  complete.
