<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Micarray - Development notes

Date: 2026-12-30
Project: `Micarray/SK9822_RGB_LED/SK9822.gprj`
Top: `top`
Target: `GW2A-LV18PG256C8/I7` (`gw2a18c-011`), GW2A-18C rev C
Toolchain: pinned Gowin EDA **V1.9.12.04 (89079)**

## Baseline audit (read-only before edits)

- Baseline source was the upstream `MP/Micarray/SK9822_RGB_LED` project:
  - `src/top.v` single-file RTL (the upstream file is 52 lines), no vendor
    IP wrappers.
  - `src/top.cst` only had `IO_LOC` and `IO_TYPE=LVCMOS33` without bank
    VCCIO or pull/drive attributes.
  - No SDC file; the project FileList contained only `top.v` and `top.cst`.
  - Legacy `impl/project_process_config.json` with `TopModule=""`, no
    `VCC`/`VCCAUX`/`VCCX` keys, old schema.
  - Tracked prebuilt `SK9822.fs.xz` from Gowin **V1.9.8.07 Education**,
    UserCode/CheckSum `0x00004A05`/`0x4A05`, Created
    `Tue Sep 27 14:48:28 2022`; raw `.fs` 4,619,265 bytes SHA-256
    `1a37d0021a65443439bbd0f50376e29b7bc34fd1f5a18a3704e38cee6558c433`,
    xz 5,652 bytes SHA-256
    `23ebfcd3807c18d6207fa62b36f0973de2e707e01ba33da07e8eb2276a832f2d`.
    It had already been converted from tracked raw `.fs` to `.fs.xz` in
    repo cleanup commit `f145943` (lossless roundtrip verified).
- Baseline pinned V1.9.12.04 audit build
  (`logs/micarray_baseline_audit_20261230.log`, SHA-256
  `d662fec62ebaecbf159b93291935ba0d572aebeaf5af2f36aa945f0415a582f2`):
  PnR completed with 0 errors but:
  - 3 synthesis width-truncation warnings `EX3791`
    (`clk_delay + 1` 25->24 bit, `send_bit_cnt + 1` 6->5 bit,
    `send_frame_cnt + 1` 8->7 bit);
  - 2 timing warnings `TA1132` (`'clk'` and `'clk_delay[13]'` determined to
    be clocks but not created);
  - 1 **hold violation** `-0.821 ns` (`n81_s/I1 -> clk_delay_13_s0/D`,
    default 100 MHz clocks; `From Clock clk_delay[13]` vs `To Clock clk`);
  - CST forced bank 0 (`clk` on `H11`) to LVCMOS33 / BankVccio 3.3 V,
    while the verified board bank 0 is 2.5 V;
  - because `TopModule` was empty, opening/building with the pinned tool
    auto-generated an untracked `impl/SK9822_process_config.json`.
- Baseline behavior was inspected with a testbench (section below): the
  RTL has no initialization of `clk_delay`, `sk9822_ck` or `sk9822_da`, so
  a plain simulation starts with X on the slow clock/outputs until
  initialized; hardware relies on FPGA FF power-up defaults.

## Changes made

### RTL (`src/top.v`)

- Removed the duplicate continuous assignment of `data_frame` (the net had
  both a declaration assignment and an `assign` statement with the same
  value).
- Sized counter increments to remove all `EX3791` warnings without changing
  behavior:
  - `clk_delay <= clk_delay + 24'd1;`
  - `send_bit_cnt <= send_bit_cnt + 5'd1;`
  - `send_frame_cnt <= (send_frame_cnt < (SD9822_NUM + 1)) ?
    send_frame_cnt + 7'd1 : 7'd0;`
- Added explicit initial values (`clk_delay = 0`, `sk9822_ck = 0`,
  `sk9822_da = 0`, counters at explicit widths) so simulation is
  deterministic and matches the FPGA default FF initialization; no reset
  port was added.
- Added header comments documenting the actual frame format, divider,
  serial clock frequency and the inherited two-bit-per-sequence color shift
  (the original comment claimed a ~1 MHz divided clock and one-bit shift,
  which did not match the RTL; hardware timing behavior was not changed).
- Kept the upstream module/parameter names (`SD9822_NUM = 12`,
  `FRAME_LEN = 32`, `START_FRAME`, `END_FRAME`, `LED_LIGHT`), pin names
  and logic structure unchanged.

### Constraints (`src/top.cst`, `src/SK9822.sdc`)

- `src/top.cst` aligned to verified board standards/banks:
  - `clk` H11: `IO_TYPE=LVCMOS25`, `BANK_VCCIO=2.5`, `PULL_MODE=NONE`.
  - `sk9822_ck` P9: `IO_TYPE=LVCMOS33`, `BANK_VCCIO=3.3`,
    `DRIVE=8`, `PULL_MODE=NONE`.
  - `sk9822_da` T9: `IO_TYPE=LVCMOS33`, `BANK_VCCIO=3.3`,
    `DRIVE=8`, `PULL_MODE=NONE`.
  - Pin locations P9/T9/H11 preserved from the upstream demo.
- Added `src/SK9822.sdc` and added it to `SK9822.gprj` FileList:
  - `clk` 27 MHz (`37.037 ns`, waveform `{0 18.518}`) on port `clk`.
  - `clk_slow` at `clk / 2^14` = `606814.188 ns` (~1647.95 Hz) on net
    `clk_delay[13]`.
  - `set_clock_groups -asynchronous -group {clk} -group {clk_slow}`.
  - Rationale: a `create_generated_clock -source clk -divide_by 16384`
    experiment parsed and removed the hold violation, but Gowin V1.9.12.04
    STA emitted `WARN (TA1117): Can't calculate clocks' relationship
    between "clk_slow" and "clk"` because the ripple-clock net is also
    counter data. Declaring the divided clock as a base clock at its exact
    period and grouping the two domains as asynchronous gives 0 warnings
    and 0 violations; there are no data transfers between the 27 MHz
    counter domain and the slow FSM domain (the bit-13 counter feedback is
    timed in the 27 MHz `clk` domain). The experimental generated-clock and
    warning-observation logs are workspace-local
    (`logs/micarray_build_candidate_20261230.log`); the final build uses
    the base-clock + asynchronous-group form.

### Process configuration and project

- Removed legacy `impl/project_process_config.json`; finalized the
  V1.9.12.04-format authoritative `impl/SK9822_process_config.json`:
  - `TopModule=top`, `OUTPUT_BASE_NAME=SK9822`,
    `Synthesize_tool=GowinSyn`, `Verilog_Standard=Vlg_Std_2001`,
    `COMPRESS=false`.
  - `VCC=1.0`, `VCCAUX=3.3`, `VCCX=3.3`.
  - `SSPI=true` (matches generated `device.cfg`); `READY=false`,
    `DONE=false` (only the three demo pins are used).
  - `impl/pnr/device.cfg` confirms `vcc=1.0`, `vccx=3.3`,
    `compress=false`, `SSPI regular_io=true`, `CRC_check=true`,
    `security_bit_enable=true`, `format=binary`.
- `SK9822.gprj` FileList now lists `src/top.v`, `src/top.cst`,
  `src/SK9822.sdc`; device remains `GW2A-LV18PG256C8/I7` (`gw2a18c-011`).

## Simulation verification

- Testbench: workspace `scripts/micarray/tb_sk9822.v` (Icarus Verilog
  `-g2012`), driving a 27 MHz clock and sampling `sk9822_da` on rising
  edges of `sk9822_ck` after the initial idle clock edge. Log:
  `logs/micarray_sim_sk9822_20261230.txt` (SHA-256
  `1defead08181df1ad3cb09669730c69fd14c9df3aa83520c60f0f27610963d58`).
- Result: **PASS**; 28 SK9822 frames (two complete sequences) decoded:
  - sequence 1: frame 0 = `0x00000000`, frames 1..12 =
    `0xEF000001` (3'b111 + brightness `01111` + RGB `0x000001`), frame 13
    = `0xFFFFFFFF`;
  - sequence 2: frame 14 = `0x00000000`, frames 15..26 =
    `0xEF000004` (RGB shifted left two bits), frame 27 = `0xFFFFFFFF`.
- Measured SCLK bit period in sim: `1,213,661.184 ns` =
  `32768 × 37.038 ns` (simulated clock rounding), corresponding to
  `823.953 Hz`; no X/Z on `sk9822_da` after startup; startup outputs
  `sk9822_ck=0`, `sk9822_da=0`.
- Note for documentation: because the upstream rotation condition is true
  on both `clk_slow` edges while `send_frame_cnt == SD9822_NUM + 1` and
  `send_bit_cnt == 0`, the RGB value shifts left **twice** per full
  sequence. This is preserved from the upstream RTL and is documented in
  README/CHANGELOG rather than changed.

## Final build evidence (pinned V1.9.12.04)

- Build log: `logs/micarray_build_final_20261230.log` (SHA-256
  `e194509c09cd2aec1ad0199b7efa09450cc1c824813c166d363558bd411af2f6`);
  0 errors, 0 warnings, only `NOTE (EX0101)` current top module `top`;
  0 PnR warnings/errors.
- Timing (`impl/pnr/SK9822.tr`): 102 paths / 98 endpoints analyzed;
  **0 setup, 0 hold violated**; worst setup slack `+35.293 ns` (`clk`
  counter chain), worst hold slack `+0.323 ns` (`sk9822_ck_s2/Q ->
  send_bit_cnt_0_s0/CE`), worst min pulse width `+16.189 ns`; no recovery/
  removal paths reported.
  Clocks: `clk` 27.000 MHz, Fmax 573.235 MHz; `clk_slow` 0.00164795 MHz
  (606814.188 ns), Fmax 146.789 MHz; TNS 0.000 for both.
- Resources (`impl/pnr/SK9822.rpt.txt`): Logic `67/20736` (41 LUT, 26 ALU,
  0 ROM16), Register `52/16173` (51 logic FF + 1 I/O FF, 0 latches),
  CLS `52/10368`, I/O Port `3/207` (bank 0: 1, bank 3: 2), 1 input buf +
  2 output bufs; BSRAM 0, DSP 0; clock resources PRIMARY 2/8,
  GCLK_PIN 1/8. `clk` and `clk_delay[13]` route as global clocks.
- Pinout verified: `clk` H11/0 LVCMOS25 BankVccio 2.5; `sk9822_ck` P9/3
  LVCMOS33 3.3 DRIVE=8; `sk9822_da` T9/3 LVCMOS33 3.3 DRIVE=8; all three
  constrained pins (`Constraint=Y`), no auto-placed ports.
- Artifacts:
  - synthesized netlist `impl/gwsynthesis/SK9822.vg` SHA-256
    `a15ec90f43c8a75a2edc4e36431cc36a6f6c82125a51ada83cd0007808b6da65`;
  - `.bin` SHA-256
    `d318e63a05d312ac484af3dbf0bb7c8b3929da76806a1a77e42f726bf713b76c`;
  - raw `.fs` 4,619,310 bytes SHA-256
    `fcccb30f9568381604ffbae09a490088b17c127241851c3ac6a4adb37211742a`;
    Tool Version V1.9.12.04 (89079), Device GW2A-18 rev C, CheckSum
    `0x1BC3`, UserCode `0x00001BC3`, Created Time
    `Wed Dec 30 21:30:06 2026`.
- Prebuilts (`logs/package_fs_xz_micarray_20261230.log`, SHA-256
  `560163a097b40dcd022657feed46bc173a93d260986b1ee2406ff2277c524fd6`):
  - recommended `SK9822.fs.xz`: 7,128 bytes, SHA-256
    `94808a11c9c00994d6c313f2e47b8ca14a0021bfcbf65d6ea1f5c82479a37907`;
    `xz -dc` round-trip SHA-256 matches raw `.fs` `fcccb30f...`
    byte-for-byte.
  - preserved legacy `SK9822_legacy.fs.xz`: 5,652 bytes, SHA-256
    `23ebfcd3807c18d6207fa62b36f0973de2e707e01ba33da07e8eb2276a832f2d`;
    round-trip raw `.fs` 4,619,265 bytes SHA-256
    `1a37d0021a65443439bbd0f50376e29b7bc34fd1f5a18a3704e38cee6558c433`
    matches upstream V1.9.8.07 Education prebuilt; no raw `.fs` tracked.

## Hardware verification (SRAM Program only; no Flash/SD)

- Pinned FT2CH `programmer_cli` resolved GW2A-18C
  (`0x0000081B`) at location `13041`; operation `SRAM Program` only.
- Program log: `logs/micarray_program_20261230_213017.log` (SHA-256
  `8b6ee7b5256b7e3c3f0a17c7ce188797631c7ce49ed918df5e3a4ee5eb986506`);
  rc=0, `User Code is: 0x00001BC3`, `Status Code is: 0x00006020`.
- Physical SK9822 LED-chain visual/electrical confirmation was not
  possible in this bench session (no SK9822/mic-array chain was observed
  and no logic analyzer capture was available); functional verification is
  the RTL simulation above plus the successful SRAM configuration. Benchmark
  visual confirmation on a connected SK9822 chain remains a user check.

## Hygiene notes

- Documentation headers use SPDX `CC-BY-SA-4.0`; no local absolute paths,
  hostnames/usernames or lab network identifiers appear in the committed
  docs. `git diff --check` clean; markdown relative-link check shows no new
  broken links (only pre-existing `Lite-bottom_test_project/README.md`
  asset links remain broken outside this directory scope).
- Workspace scripts `scripts/micarray/{build.tcl,run_build.sh,
  package_fs_xz.sh}` and simulation testbench/logs stay outside the demo
  repo.
