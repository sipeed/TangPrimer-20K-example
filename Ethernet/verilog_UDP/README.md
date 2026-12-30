<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Ethernet verilog_UDP - UDP/ARP echo demo for Sipeed Tang Primer 20K

An RTL-only UDP/ARP Ethernet demo for the Sipeed Tang Primer 20K
(`GW2A-18C` / `GW2A-LV18PG256C8/I7`) using the Dock RTL8201F RMII PHY. The
original project is from LAKKA/JA_P_S; the FPGA IP/MAC addresses are
top-level parameters and the project has been restructured and refreshed with
pinned **Gowin EDA V1.9.12.04 (89079)**.

Target board: Tang Primer 20K core board with Dock/carrier board (RTL8201F
RMII PHY and Ethernet connector), 27 MHz board clock `H11`, and a host
Ethernet connection.

## Main features

- Top-level parameters in `udp_18k/src/top.sv`:
  - `IP_ADR` default `192.168.15.14` (`{192,168,15,14}`)
  - `MAC_ADR` default `06:00:AA:BB:0C:DD`
- Application behavior: every received IPv4 UDP datagram is echoed back to
  the sender IP at `source_port + 1` with the same payload. The reply uses
  UDP source port 11451 (`top.sv`).
- IPv4/UDP and ARP implementation in SystemVerilog:
  - ARP request response, ARP table with two entries, ARP cache refresh and
    timeout, MAC destination filtering (own MAC or broadcast), Ethernet
    CRC32 check/generation, UDP checksum check/generation.
  - IPv4 only; UDP only; no IP fragmentation; ARP/UDP transmit uses internal
    2 KiB RX/TX FIFOs and a 2 KiB buffer per direction.
  - RMII 100 Mbps interface with RTL8201F SMI initialization at ~1 MHz MDC;
    the 50 MHz RMII clock is supplied by the PHY (`netrmii_clk50m`, `A9`).
  - `pll_6m` rPLL (27 MHz input): 6 MHz `clkout` (unused) and 1 MHz
    `clkoutd` for the SMI/MDC clock.
  - Six active-low LEDs (`led[5:0]`) show a one-hot chaser rotating every
    2^24 27 MHz clocks (~0.62 s).
- Source layout refactored for readability (no logic change):
  `udp.sv` (UDP/ARP/RMII core), `udp_generator.sv`, `smi_ct.sv`,
  `crc_check.sv`, `tx_ct.sv`, `top.sv`, `rmii.svh`;
  `pll_6m` wrapper regenerated with pinned V1.9.12.04; constraints renamed
  from the old `ddr_18k.*` names to `udp_18k.cst` / `udp_18k.sdc`.
- Host test script `udp_test.py`: Python 3 standard-library CLI tester with
  configurable board/host IP, port, count, random payload length range,
  timeout, interval, seed, and Linux `--bind-dev`; exits non-zero on any
  timeout or payload mismatch.
- Recommended prebuilt: `udp_18k/udp_18k.fs.xz` built with pinned
  **Gowin EDA V1.9.12.04 (89079)**, UserCode/CheckSum `0x7491`, zero
  errors, zero timing violations; verified on hardware with 500/500 UDP echo
  replies in a run and 100/100 in a fresh-program repeat (see
  [Development notes.md](./Development%20notes.md)).
- Original prebuilt preserved unchanged as
  `udp_18k/udp_18k_legacy.fs.xz` (Gowin V1.9.9 Beta-1, UserCode
  `0x000002E6`; raw `.fs` SHA-256 `195b2a89...`).

## Directory structure

```
| -- README.md, Development notes.md, CHANGELOG.md, usage.md
| -- udp_test.py                    --> repeatable UDP loopback host test
| -- LICENSE                        --> Apache License 2.0 (original code)
| -- udp_18k
     | -- udp_18k.gprj              --> Gowin project (top: top)
     | -- udp_18k.fs.xz             --> recommended prebuilt (V1.9.12.04)
     | -- udp_18k_legacy.fs.xz      --> preserved original prebuilt (V1.9.9 Beta-1)
     | -- impl
     |    | -- udp_18k_process_config.json --> authoritative process configuration
     | -- src
          | -- top.sv               --> top: parameters, LED chaser, RX->TX echo FSM
          | -- udp.sv               --> UDP/ARP/RMII/SMI core
          | -- udp_generator.sv     --> UDP/IPv4 header generator + TX buffer
          | -- smi_ct.sv            --> SMI/MDIO transaction engine
          | -- crc_check.sv         --> RX Ethernet CRC32 checker/buffer
          | -- tx_ct.sv             --> TX Ethernet CRC/preamble/SFD serializer
          | -- rmii.svh             --> RMII PHY interface definition
          | -- udp_18k.cst          --> pin and IO-standard constraints
          | -- udp_18k.sdc          --> clock and false-path constraints
          | -- gowin_rpll
               | -- pll_6m.v, .mod, .ipc --> Gowin rPLL 1.0 (6 MHz / 1 MHz)
```

Workspace build/packaging scripts (outside the example repository) are in
`scripts/ethernet_udp/`: `build.tcl`, `run_build.sh`, `package_fs_xz.sh`.
Hardware logs are kept in the workspace `logs/` directory.

## Getting started

- Vendor build toolchain: **Gowin EDA V1.9.12.04 (89079)** —
  GowinSynthesis, Place & Route and Gowin Programmer; the project was built
  with the pinned `gw_sh` CLI flow.
- Hardware: Tang Primer 20K core board + Dock/carrier board with RTL8201F
  Ethernet PHY and Ethernet cable to a host/switch; USB-JTAG connection for
  programming.
- Open `Ethernet/verilog_UDP/udp_18k/udp_18k.gprj` in Gowin EDA
  V1.9.12.04, build the project (`top` top module), and download the
  resulting bitstream to **SRAM**.
- Alternatively decompress the recommended prebuilt and load it to SRAM:
  `xz -dc udp_18k.fs.xz > udp_18k.fs` (Gowin Programmer, SRAM Program).
  Do not write Flash/SD unless intended.
- Allow a few seconds after configuration for the RTL8201F reset/SMI init
  and link auto-negotiation before sending test traffic.

## How to use

Default network settings are board IP `192.168.15.14`, MAC
`06:00:AA:BB:0C:DD`, echo reply to host `source_port + 1`, and test ports
`host:5000 -> board:5001` with the reply received on `host:5001`.

1. Configure a host wired interface in the same subnet (`192.168.15.15/24`)
   for the default board IP, or use the firmware-accepted IPv4 broadcast
   mode (`--board-ip 255.255.255.255`) when the host interface is on another
   subnet.
2. Make sure the host firewall allows inbound UDP port 5001 (and temporarily
   allow it if necessary; remove the rule after testing).
3. Run the repeatable host test:

```bash
# Default firmware IPs on a host interface with 192.168.15.15/24:
python3 udp_test.py --board-ip 192.168.15.14 --host-ip 192.168.15.15 \
  --bind-dev eth0 --count 500

# Broadcast fallback when the host wired interface is on another subnet:
python3 udp_test.py --board-ip 255.255.255.255 --host-ip <host-ip> \
  --bind-dev <iface> --count 100
```

`udp_test.py --help` lists all options; defaults are the firmware values
above, `count=500`, random payload lengths `0..1400` bytes and a 10 ms
interval between iterations. A passing run prints `RESULT: PASS (...)` and
exits 0.

The original upstream quick-start instructions are kept in
[`usage.md`](./usage.md).

## Pins and controls

| Signal | Pin | IO standard / bank | Description |
| ------ | --- | ------------------ | ----------- |
| `clk` | `H11` | LVCMOS25, bank 0 at 2.5 V | 27 MHz board oscillator |
| `rst` | `T10` | LVCMOS33, bank 3 at 3.3 V | Reset button S0 (active-low; SSPI=true for `SI/D2`) |
| `phyrst` | `F10` | LVCMOS33, bank 7 at 3.3 V | RTL8201F PHY reset |
| `netrmii_clk50m` | `A9` | LVCMOS33, bank 7 at 3.3 V | 50 MHz RMII reference clock from PHY |
| `netrmii_rxd[0]` | `F15` | LVCMOS25, bank 0 at 2.5 V | RMII RX data 0 |
| `netrmii_rxd[1]` | `C9` | LVCMOS33, bank 7 at 3.3 V | RMII RX data 1 |
| `netrmii_rx_crs` | `M6` | LVCMOS33, bank 3 at 3.3 V | RMII carrier sense / RX DV |
| `netrmii_txd[0]` | `D16` | LVCMOS25, bank 0 at 2.5 V | RMII TX data 0 |
| `netrmii_txd[1]` | `E14` | LVCMOS25, bank 0 at 2.5 V | RMII TX data 1 |
| `netrmii_txen` | `E16` | LVCMOS25, bank 0 at 2.5 V | RMII TX enable |
| `netrmii_mdc` | `F14` | LVCMOS25, bank 0 at 2.5 V | SMI management clock (1 MHz from `pll_6m`) |
| `netrmii_mdio` | `F16` | LVCMOS25, bank 0 at 2.5 V, pull-up, open-drain | SMI management data |
| `led[5:2]` | `L16`, `L14`, `N14`, `N16` | LVCMOS25, bank 1 at 2.5 V | Dock orange LEDs (active-low) |
| `led[1:0]` | `A13`, `C13` | LVCMOS33, bank 3 at 3.3 V | LEDs on READY/DONE pins (`READY=true`, `DONE=true`) |

Full pin definitions are in `udp_18k/src/udp_18k.cst`; clock constraints are
in `udp_18k/src/udp_18k.sdc`.

## Notes and limitations

- IPv4 and UDP only; no IP fragmentation, TCP, DHCP, or ICMP handling.
- `udp_test.py` uses UDP ports 5000/5001 by default; the board echoes to
  `source_port + 1` regardless of destination port.
- The prepared prebuilt is `udp_18k/udp_18k.fs.xz` (V1.9.12.04, UserCode
  `0x7491`); `udp_18k/udp_18k_legacy.fs.xz` preserves the original
  V1.9.9 Beta-1 prebuilt for comparison/rollback.
- Hardware verification used SRAM programming only; no Flash/SD writes.
- Documentation (`README.md`, `Development notes.md`, `CHANGELOG.md`,
  `usage.md`) is CC-BY-SA-4.0; the original RTL/project is under the Apache
  License 2.0 in [`LICENSE`](./LICENSE), with original author attribution
  retained in source headers and `udp_test.py`/docs.
