<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Ethernet verilog_UDP - Development notes

Date: 2026-12-30
Project: `Ethernet/verilog_UDP/udp_18k/udp_18k.gprj`
Top: `top`
Target: `GW2A-LV18PG256C8/I7` (`gw2a18c-011`), GW2A-18C rev C
Toolchain: pinned Gowin EDA **V1.9.12.04 (89079)**

## Baseline audit and provenance

- Upstream demo: UDP/ARP RTL project from LAKKA/JA_P_S (Apache License 2.0,
  `LICENSE`), history in this repo: commits `d24c9a3` (parameterize
  `IP_ADR`/`MAC_ADR`), `1e8f852`, `2d50953`.
- Baseline structure before this refresh:
  - `udp_18k/src/top.sv` (top, IP/MAC top-level parameters), `udp.sv`
    (1638 lines containing the `udp`, `SMI_ct`, `CRC_check`, `tx_ct`,
    `udp_generator` modules), `rmii.svh`, `PLL_6M/PLL_6M.v` + `.ipc`
    (V1.9.8.07 wrapper, 27 MHz -> 6 MHz `clkout` / 1 MHz `clkoutd`),
    `ddr_18k.cst` and `ddr_18k.sdc` (misleading copied names; no DDR in
    this project).
  - `udp_18k/impl/project_process_config.json` (legacy schema,
    `TopModule=""`, no `VCC`), `udp_test.py` (fixed IPs, simple loop, no
    options/exit-code structure), `usage.md` only (no README/Development
    notes/CHANGELOG).
  - Tracked prebuilt before refresh:
    `udp_18k.fs.xz` from the original V1.9.9 Beta-1 build (raw `.fs`
    preserved in cleanup commit `f145943`), raw 7,261,994 bytes SHA-256
    `195b2a89db45dcba2ab34d0bdf66b21157a1d8c2f1267ae8e0d9a5d5198afaa9`,
    xz 112,624 bytes SHA-256
    `63b4a5aa43c5723ff352add3de6aa5352c75853e3696cec7292632eb1258a407`,
    UserCode/CheckSum `0x02E6`/`0x02E6`, Created
    `Mon Jun 26 14:34:15 2023`.
- Baseline pinned V1.9.12.04 audit build
  (`logs/ethernet_udp_baseline_audit_20261230.log`): 0 errors, only
  `NOTE (EX0101)` top module report, 0 setup/hold violations; `.bin` SHA-256
  `7d33e51a834d47cc637a8dd19486983bac589da1a06496dc7badbba0b78b44be`.
  Baseline constraints used LVCMOS33 for the 2.5 V clock/LED banks and
  legacy 24 mA drive on several pins; old PLL wrapper was V1.9.8.07;
  generated clocks were not fully annotated in the old SDC.

## Structural refactor and configuration consolidation

Readability refactor (no logic change intended):
- Split `src/udp.sv` by module responsibility:
  - `src/udp.sv`: `udp` core (RX/TX FSM, ARP handling, FIFOs, RAM).
  - `src/udp_generator.sv`: `udp_generator` IPv4/UDP header generator and
    TX buffer.
  - `src/smi_ct.sv`: `SMI_ct` MDIO transaction engine.
  - `src/crc_check.sv`: `CRC_check` RX Ethernet CRC32 checker.
  - `src/tx_ct.sv`: `tx_ct` TX Ethernet serializer.
  Each split file keeps the original Apache-2.0 license header/author
  attribution and a short module-purpose comment.
- Moved/renamed PLL wrapper: `src/PLL_6M/PLL_6M.{v,ipc}` ->
  `src/gowin_rpll/pll_6m.{v,mod,ipc}`; module renamed `pll_6m`; top
  instantiation updated to `pll_6m pll_6m_inst`.
  - Wrapper regenerated with pinned V1.9.12.04 `GowinModGen` from a `.mod`
    created with the original divider settings: `fclkin=27`,
    `idiv_sel=9`, `fbdiv_sel=2`, `odiv_sel=96`, `dyn_sdiv_sel=6`,
    `en_clkoutd=true`. Generated `.v` defparams are identical to the
    original wrapper (`IDIV_SEL=8`, `FBDIV_SEL=1`, `ODIV_SEL=96`,
    `DYN_SDIV_SEL=6`, `FCLKIN="27"`, `DEVICE="GW2A-18C"`); output ports
    remain `clkout` (6 MHz) and `clkoutd` (1 MHz).
- Renamed constraints files:
  - `src/ddr_18k.cst` -> `src/udp_18k.cst`
  - `src/ddr_18k.sdc` -> `src/udp_18k.sdc`
- Cleaned `src/rmii.svh` (removed commented duplicate declarations, added
  short port comments) and added top-level comments in `src/top.sv`
  describing parameters, clocking, and RX->TX echo FSM.
- Replaced legacy `impl/project_process_config.json` with authoritative
  `impl/udp_18k_process_config.json`:
  - `TopModule=top`, `OUTPUT_BASE_NAME=udp_18k`,
    `Synthesize_tool=GowinSyn`, `Verilog_Standard=Vlg_Std_Sysv2017`
    (required for SystemVerilog interface/struct usage), `COMPRESS=false`.
  - `VCC=1.0`, `VCCAUX=3.3`, `VCCX=3.3`, `SSPI=true` (`rst` on T10),
    `READY=true` (`led[1]` on A13), `DONE=true` (`led[0]` on C13).
  - Final `impl/pnr/device.cfg` confirms `SSPI/READY/DONE regular_io=true`,
    `vcc=1.0`, `vccx=3.3`, `format=binary`, `compress=false`.
- Rewrote `udp_test.py` as a documented Python 3 CLI host test (standard
  library only):
  - options: `--board-ip`, `--host-ip`, `--bind-dev`,
    `--port` (default 5000; board port is +1), `--count` (default 500),
    `--min-len`/`--max-len` (default 0..1400), `--timeout`, `--interval`
    (default 10 ms), `--seed`, `--verbose`/`--progress`.
  - validates every echoed payload byte-for-byte, handles IPv4 broadcast
    mode (`255.255.255.255` enables `SO_BROADCAST`), ignores the host's own
    local broadcast copy, supports Linux `SO_BINDTODEVICE`, and exits
    non-zero on timeout/mismatch/setup errors.
  - preserves the protocol behavior: send from host port `P` to board port
    `P+1`, receive echo on host port `P+1` (firmware replies to
    `source_port + 1` from UDP source port 11451).
- `python3 -m py_compile udp_test.py` PASS.

Refactor equivalence evidence:
- Built after the structural refactor but with the original constraint
  values and legacy node config removed
  (`logs/ethernet_udp_struct_refactor_20261230.log`): 0 errors, 0 warnings
  except `NOTE (EX0101)`, 0 setup/hold violations. Resulting `.bin` SHA-256
  `7d33e51a834d47cc637a8dd19486983bac589da1a06496dc7badbba0b78b44be`
  is **byte-identical** to the baseline audit `.bin`
  (`7d33e51a...`), proving the module split, file moves/renames and PLL
  wrapper regeneration did not change logic/placement result.
  (`.fs` differs only in embedded source-path header/comment metadata;
  final `.bin` changes below are due to the IO-constraint refresh.)

## Constraint refresh

### CST (`src/udp_18k.cst`)

Aligned to the verified board pin plan (same values as the refreshed
`Ethernet/rv32_tcp` and other V1.9.12.04 demos):
- `clk` (`H11`) LVCMOS25, BANK_VCCIO=2.5, PULL_MODE=NONE (bank 0 is 2.5 V).
- `rst` (`T10`, Dock S0 / `SI/D2`) LVCMOS33, BANK_VCCIO=3.3,
  PULL_MODE=NONE; dual-purpose enabled via `SSPI=true`.
- LEDs: `led[5:2]` (`L16`, `L14`, `N14`, `N16`) LVCMOS25,
  BANK_VCCIO=2.5, DRIVE=8; `led[1:0]` (`A13`, `C13` READY/DONE) LVCMOS33,
  BANK_VCCIO=3.3, DRIVE=8.
- RTL8201F RMII/SMI pins:
  - `phyrst` (`F10`) LVCMOS33, 3.3 V, DRIVE=8;
  - `netrmii_clk50m` (`A9`) LVCMOS33, 3.3 V;
  - `netrmii_rxd[0]` (`F15`) LVCMOS25, 2.5 V;
    `netrmii_rxd[1]` (`C9`) and `netrmii_rx_crs` (`M6`) LVCMOS33, 3.3 V;
  - `netrmii_txd[0]` (`D16`), `netrmii_txd[1]` (`E14`),
    `netrmii_txen` (`E16`), `netrmii_mdc` (`F14`) LVCMOS25, 2.5 V,
    DRIVE=8;
  - `netrmii_mdio` (`F16`) LVCMOS25, 2.5 V, PULL_MODE=UP, DRIVE=8,
    OPEN_DRAIN=ON.
- Final pin report confirms all 18 pins above with the expected IO
  standards/banks; no auto-placed ports.

### SDC (`src/udp_18k.sdc`)

- `clk` base clock 27.000 MHz (37.037 ns, waveform 0/18.518) on port `clk`
  (`H11`).
- `clk50` base clock 50.000 MHz (20.000 ns, waveform 0/10.000) on port
  `netrmii_clk50m` (`A9`, RMII clock from RTL8201F).
- `clk1` base clock 1.000 MHz (1000.000 ns, waveform 0/500.000) on net
  `netrmii_mdc_d` (rPLL `CLKOUTD`, MDC/SMI clock).
- `set_false_path` in both directions between `clk1` and `clk50` (1 MHz
  SMI/MDC control domain and 50 MHz RMII datapath are asynchronous; the
  design synchronizes PHY ready through its reset/enable structure).
- Tool reports generated clocks for the PLL outputs
  (`pll_6m_inst/rpll_inst/CLKOUT*`); no functional timing paths use those
  generated clock endpoints.
- Final timing (`impl/pnr/udp_18k.tr`): 5,258 paths / 3,993 endpoints
  analyzed; **0 setup, 0 hold violated**; worst setup slack `+7.771 ns`
  (`clk50`), worst hold slack `+0.074 ns` (`clk50`), worst recovery
  `+997.596 ns` (`clk1`), worst removal `+0.454 ns` (`clk1`), worst min
  pulse width `+7.315 ns` (`clk50`); TNS 0.000 for all clocks.
- Fmax: `clk` 326.137 MHz @ 27.000 MHz; `clk50` 81.771 MHz @ 50.000 MHz;
  `clk1` 217.878 MHz @ 1.000 MHz.

## Final build evidence (pinned V1.9.12.04)

- Build log: `logs/ethernet_udp_build_final_20261230.log` (SHA-256
  `34a3966aca02188d59ee850b1d7fd2a4438695ffbf00783c0af88eb0d7aad62c`);
  0 errors, 0 warnings (only `NOTE (EX0101)` top module report), 0 PnR
  warnings/errors, 0 setup/hold violations.
- Resources (`impl/pnr/udp_18k.rpt.txt`):
  - Logic `3840/20736` (19%): `3840` LUT/ALU/ROM16 (`2647` LUT, `1193`
    ALU, `0` ROM16), 0 SSRAM.
  - Register `1461/16173` (10%): 1454 logic FF + 7 I/O FF, 0 latches.
  - CLS `2423/10368` (24%); I/O Port `18/207` (9%);
    I/O Buf 18 (6 input, 11 output, 1 inout).
  - BSRAM `13/46` (29%): 13 SDPB.
  - Clock resources: PRIMARY 3/8, LW 4/8, GCLK_PIN 2/8, rPLL 1/4.
- Artifacts:
  - Synthesized netlist `impl/gwsynthesis/udp_18k.vg`: SHA-256
    `1ac48ef40e0c756d45b8faf51980b5a759e9a734a7cea07867f813bc40dae3c2`.
  - `.bin` SHA-256
    `fcbdc9519c3327e0c8f7060af092762f986fba8c3e958534ca998143814bd086`.
  - Raw `.fs`: 7,261,998 bytes, SHA-256
    `12d6d756cc9d929e86600a4f90bb069fe301a7882fbc4f6b6200ec847bd55d93`;
    Tool Version V1.9.12.04 (89079), Device GW2A-18 rev C, CheckSum
    `0x7491`, UserCode `0x00007491`, Created Time
    `Wed Dec 30 21:07:43 2026`.
- Prebuilts (`logs/package_fs_xz_ethernet_udp_20261230.log`):
  - Recommended `udp_18k/udp_18k.fs.xz`: 114,280 bytes, SHA-256
    `17e49a594ccf944b0e97ea4417c66252866ae41f74207c39397028a576f39599`;
    `xz -dc` round-trip SHA-256 matches raw `.fs` `12d6d756...`
    byte-for-byte.
  - Legacy `udp_18k/udp_18k_legacy.fs.xz`: 112,624 bytes, SHA-256
    `63b4a5aa43c5723ff352add3de6aa5352c75853e3696cec7292632eb1258a407`;
    round-trip raw SHA-256
    `195b2a89db45dcba2ab34d0bdf66b21157a1d8c2f1267ae8e0d9a5d5198afaa9`
    matches the original V1.9.9 Beta-1 prebuilt byte-for-byte. No raw `.fs`
    is tracked in this directory.

## Hardware verification (SRAM Program only; no Flash/SD)

- Programmer: pinned FT2CH `programmer_cli` dynamically resolved to
  GW2A-18C ID `0x0000081B` at location `13041`; operation `SRAM Program`
  only, no Flash/SD writes.
  - Final build program log run 1:
    `logs/ethernet_udp_final_sram_program_20261230_210748.log`
    (SHA-256 `179239fe0b7b29963b8a19b4c4a06a5967ea874c6fe42bec01a5932cd4cdc495`),
    rc=0, User Code `0x00007491`, Status Code `0x00006020`.
  - Fresh-program repeat log run 2:
    `logs/ethernet_udp_hosttest_final_program_20261230_211549.log`
    (SHA-256 `332af48731496dc39abb563267418f92aa0c89da07da567c1fb4b8d807ede05c`),
    rc=0, User Code `0x00007491`, Status Code `0x00006020`.
- Host test conditions:
  - Firmware defaults: board IP `192.168.15.14`, MAC
    `06:00:aa:bb:0c:dd`, UDP reply source port 11451 to host source port+1.
  - Lab host wired interface was on a different subnet from the firmware
    default, so verification used the firmware's accepted IPv4 broadcast
    destination (`--board-ip 255.255.255.255`) with the wired host address
    (`--host-ip <host-ip> --bind-dev <iface>`; local details kept only in
    workspace logs). The firmware parsed the broadcast packet, resolved the
    sender IP via ARP, and replied from `192.168.15.14:11451` to
    `host:5001`.
  - Host firewall temporarily allowed inbound UDP port 5001 for the test
    (the reply is an unsolicited inbound UDP flow relative to the same
    socket tuple); rule was removed after testing.
  - Allow several seconds after SRAM configuration for RTL8201F reset/SMI
    initialization and link auto-negotiation before sending test traffic.
- Run 1 (`logs/ethernet_udp_host_test_20261230.log`):
  - Command (arguments): `--board-ip 255.255.255.255 --host-ip <host-ip>
    --bind-dev <iface> --count 500 --interval 0.01 --timeout 1.0
    --seed 20261230 --verbose --progress 50`.
  - Result: `RESULT: PASS (500 UDP echo replies matched; ...)`; elapsed
    ~5.47 s; payload lengths varied 0..1385 bytes; every reply matched
    byte-for-byte and arrived from board UDP port 11451. Log SHA-256
    `0f32edab931a7ebc9bd52c296a9a3d1813d34b8f7e327c67e06cd3d0e716d5b4`.
- Run 2 (fresh SRAM load + 15 s settle;
  `logs/ethernet_udp_host_test_run2_20261230.log`):
  - Command (arguments): `--count 100 --interval 0.01 --timeout 1.0
    --seed 22 --verbose --progress 25` with the same broadcast/host/interface
    arguments.
  - Result: `RESULT: PASS (100 UDP echo replies matched; ...)`, all payload
    bytes matched, exit code 0. Log SHA-256
    `bfbb05e720b194b43d5d1336ae941e9b5753b46e8d2a28860ed813783260358b`.
- Host script checks: `python3 -m py_compile udp_test.py` PASS;
  `udp_test.py --help` lists the CLI options; any timeout/mismatch returns
  non-zero.

## Notes and limitations

- Upstream RTL/project is preserved as an Apache-2.0 demo from LAKKA/JA_P_S.
  The application still implements only UDP echo/ARP; no TCP/ICMP/DHCP; UDP
  destination port is not filtered (always echoes to `source_port + 1`).
- The original upstream `usage.md` warned that the simple UDP loop may need
  to be rerun if a packet is lost; the refreshed `udp_test.py` adds
  deterministic payload checking, timeouts, and clear pass/fail exit codes.
  If a board fails to respond after an interrupted run, reload the
  bitstream to SRAM and wait for PHY/link initialization before retrying.
- Sensitive-path / hygiene check: docs and new source files contain no
  local absolute paths, host usernames, or lab LAN IP/interface identifiers
  (placeholders used); decompressed `.fs.xz` strings clean; `git diff
  --check` clean; no raw `.fs` tracked.
