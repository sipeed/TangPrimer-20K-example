<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Ethernet verilog_UDP Changelog

Notable changes to the `Ethernet/verilog_UDP` UDP/ARP demo for the Sipeed
Tang Primer 20K (`GW2A-18C` / `GW2A-LV18PG256C8/I7`). Dates are in
YYYY-MM-DD.

The upstream baseline of this directory contains the original LAKKA/JA_P_S
UDP/ARP RTL (`udp_18k/src/top.sv`, `udp.sv`, `rmii.svh`, `PLL_6M/`,
`ddr_18k.cst`, `ddr_18k.sdc`), legacy
`udp_18k/impl/project_process_config.json`, fixed-IP `udp_test.py`,
`usage.md`, and Apache-2.0 `LICENSE`. Earlier repository history:
- `d24c9a3` added top-level `IP_ADR`/`MAC_ADR` parameters (defaults
  `192.168.15.14` / `06:00:AA:BB:0C:DD`) and rebuilt with Gowin V1.9.12.04
  (build PASS); original prebuilt V1.9.9 Beta-1 (UserCode `0x02E6`, raw
  `.fs` SHA-256 `195b2a89...`) preserved.
- `f145943` converted the raw prebuilt to `udp_18k.fs.xz` (xz round-trip
  identical) and removed raw `.fs` from git.

## [2026-12-30] - Restructure for readability, refresh V1.9.12.04 build and add UDP host test

### Changed

- Structure readability refactor (no logic change):
  - split `udp.sv` into `udp.sv` (UDP/ARP/RMII core),
    `udp_generator.sv`, `smi_ct.sv`, `crc_check.sv` and `tx_ct.sv`;
    retained Apache-2.0 headers/author attribution and added short module
    purpose comments.
  - moved `src/PLL_6M/` to `src/gowin_rpll/pll_6m.{v,mod,ipc}`; regenerated
    the PLL wrapper with pinned V1.9.12.04 `GowinModGen` using identical
    dividers (27 MHz -> 6 MHz `clkout` / 1 MHz `clkoutd`; generated
    defparams identical to original); updated top instantiation to
    `pll_6m pll_6m_inst`.
  - renamed `src/ddr_18k.cst`/`src/ddr_18k.sdc` to `src/udp_18k.cst` /
    `src/udp_18k.sdc`; updated `udp_18k.gprj` FileList.
  - cleaned `src/rmii.svh` (removed commented duplicate declarations,
    added port comments) and added top-level documentation comments to
    `src/top.sv`.
- Replaced legacy `impl/project_process_config.json` with authoritative
  `impl/udp_18k_process_config.json`: `TopModule=top`,
  `OUTPUT_BASE_NAME=udp_18k`, `Synthesize_tool=GowinSyn`, VCC 1.0 /
  VCCAUX 3.3 / VCCX 3.3, `SSPI/READY/DONE=true`, `COMPRESS=false`,
  `Verilog_Standard=Vlg_Std_Sysv2017`; `device.cfg` verified.
- Refreshed `src/udp_18k.cst`: aligned all pins to verified board IO
  standards/banks (H11 LVCMOS25/2.5; reset T10 LVCMOS33/3.3; LED[5:2]
  2.5 V, LED[1:0] 3.3 V; PHY RMII pins per verified rv32_tcp CST, MDIO
  pull-up/open-drain, DRIVE=8).
- Refreshed `src/udp_18k.sdc`: documented 27 MHz `clk`, 50 MHz `clk50`,
  1 MHz `clk1` (MDC/SMI from PLL CLKOUTD) clocks and bidirectional false
  paths between `clk1` and `clk50`.
- Rewrote `udp_test.py` as a documented Python 3 stdlib CLI test with
  `--board-ip` (default `192.168.15.14`), `--host-ip` (default
  `192.168.15.15`), `--bind-dev`, `--port`, `--count`, `--min-len`,
  `--max-len`, `--timeout`, `--interval`, `--seed`, `--verbose`, strict
  payload verification, broadcast mode support, and non-zero exit on
  failure. Original protocol behavior (send P -> board P+1, receive on
  P+1) preserved.
- Updated current docs/links in `Ethernet/README.md`,
  `Ethernet/verilog_UDP/usage.md`, `Ethernet/verilog_UDP/README.md`,
  `Ethernet/verilog_UDP/Development notes.md`,
  `Ethernet/verilog_UDP/CHANGELOG.md`, and the top-level `README.md`
  Ethernet/verilog_UDP section.
- Refreshed prebuilt `udp_18k/udp_18k.fs.xz`: 114,280 bytes, SHA-256
  `17e49a594ccf944b0e97ea4417c66252866ae41f74207c39397028a576f39599`;
  raw `.fs` 7,261,998 bytes, SHA-256
  `12d6d756cc9d929e86600a4f90bb069fe301a7882fbc4f6b6200ec847bd55d93`,
  Tool Version V1.9.12.04 (89079), UserCode/CheckSum
  `0x00007491`/`0x7491`, Created `Wed Dec 30 21:07:43 2026`; xz round-trip
  verified.
- Preserved the previous prebuilt as `udp_18k/udp_18k_legacy.fs.xz`
  (112,624 bytes, SHA-256
  `63b4a5aa43c5723ff352add3de6aa5352c75853e3696cec7292632eb1258a407`;
  decompressed raw `.fs` SHA-256 `195b2a89...`, original V1.9.9 Beta-1,
  UserCode `0x000002E6`).

### Added

- `Ethernet/verilog_UDP/README.md` (identity, features, structure,
  getting started, usage, pins, notes, license/attribution).
- `Ethernet/verilog_UDP/Development notes.md` (baseline audit, refactor
  equivalence evidence, constraints rationale, build/timing/resource/hashes,
  hardware verification record, sensitive scan).
- Workspace scripts `scripts/ethernet_udp/{build.tcl,run_build.sh,
  package_fs_xz.sh}` (outside demo repo).
- Updated `usage.md` with quick-start steps, test command examples, and
  firewall/link-init notes.

### Verified

- Structural-refactor equivalence build
  (`logs/ethernet_udp_struct_refactor_20261230.log`): 0 errors/warnings
  (only `NOTE EX0101`), 0 timing violations; `.bin` SHA-256
  `7d33e51a...` byte-identical to baseline audit `.bin`.
- Final build (`logs/ethernet_udp_build_final_20261230.log`): 0 errors,
  0 warnings (only `NOTE EX0101`), 0 PnR warnings/errors, 0 setup/hold
  violations; worst setup +7.771 ns, hold +0.074 ns, recovery +997.596 ns,
  removal +0.454 ns, min pulse +7.315 ns; Fmax clk 326.137 MHz @27,
  clk50 81.771 MHz @50, clk1 217.878 MHz @1; Logic 3840/20736 (2647 LUT,
  1193 ALU), Reg 1461/16173, BSRAM 13/46 SDPB, I/O 18/207; `.bin` SHA-256
  `fcbdc951...`, `.vg` SHA-256 `1ac48ef4...`.
- Hardware SRAM Program only (FT2CH location 13041, GW2A-18C, UserCode
  `0x00007491`, Status `0x00006020`), logs
  `logs/ethernet_udp_final_sram_program_20261230_210748.log` and
  `logs/ethernet_udp_hosttest_final_program_20261230_211549.log`.
- `udp_test.py` hardware run 1 (`logs/ethernet_udp_host_test_20261230.log`):
  500/500 UDP echo replies matched byte-for-byte (random payloads
  0..1400 bytes; broadcast destination mode) in ~5.5 s, exit code 0.
- Repeat run after fresh SRAM load + 15 s settle
  (`logs/ethernet_udp_host_test_run2_20261230.log`): 100/100 replies
  matched, exit code 0.
- `python3 -m py_compile udp_test.py` PASS.
