<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Ethernet rv32_tcp - RV32 VexRiscv + lwIP TCP/IP + DDR3 demo

A standalone bare-metal Ethernet demo for the Sipeed Tang Primer 20K
(`GW2A-18C` / `GW2A-LV18PG256C8/I7`) that combines a **VexRiscv RV32IM** CPU,
**lwIP 2.2.1** TCP/IP stack, a new **RMII 100M MAC**, and the onboard
**DDR3 SDRAM** through the Gowin DDR3 6.1 IP. It provides **DHCP with
AutoIP/APIPA fallback (`169.254.x.x`)**, ICMP echo, TCP echo (port 7),
a small HTTP status page (port 80), and UDP echo (port 12345).

The original `Ethernet/verilog_UDP/udp_18k` project is preserved separately;
see [../README.md](../README.md) for the directory overview and the original
UDP demo documentation.

Target board: Tang Primer 20K core board + Dock/carrier board with the
RTL8201F Ethernet PHY, an Ethernet cable to a LAN with a DHCP server (or a
direct host link), and USB-JTAG/Programmer access.

## Main features

- **CPU**: VexRiscv RV32IM with instruction/data caches and Wishbone buses,
  50 MHz clock from the RTL8201F RMII `netrmii_clk50m` (`A9`); MIT-licensed
  generated soft-core RTL in `src/vexriscv/VexRiscv.v`, instantiated in
  `top.v` (not hardcoded in the top module), with a small local
  synthesis-lint patch (see [Development notes.md](./Development%20notes.md)
  and [Build and firmware guide.md](./Build%20and%20firmware%20guide.md)).
- **Memory**:
  - 48 KiB code ROM in two power-of-two BSRAM arrays (`rom0` 32 KiB +
    `rom1` 16 KiB), initialized from the firmware image with `$readmemh`;
    the firmware image is embedded in the bitstream.
  - 8 KiB on-chip BSRAM RAM (`2048 x 32`) used for the stack
    (`_stack_top`, configured stack region `0x1F00` bytes).
  - 32 MiB linker region in DDR3 at `0x40000000` (cached) with an uncached
    alias at `0xC0000000` (CPU address bit 31 = 1); lwIP `.data`, `.bss`,
    pools, and the 48 KiB heap live in DDR3.
- **DDR3**: Gowin DDR3 6.1 IP (`DDR3MI`, 302.4 MHz memory clock, 1:4 ratio,
  x16) with a small Wishbone-to-DDR3 native-application bridge mapping
  32-bit accesses to 128-bit BL8 beats; the same verified DDR3 parameters
  as the Cam2HDMI project. Generated with pinned **Gowin EDA V1.9.12.04
  (89079)**.
- **MAC**: `src/eth/rmii_mac.v`, 100M RMII, RTL8201F SMI initialization at
  ~1 MHz MDC, destination MAC/broadcast RX filter, TX/RX CRC32, 2 KiB TX
  and 2 KiB RX packet FIFOs, 7-byte preamble + SFD, 32-bit CRC FCS, IFG,
  link polling, and a simple MMIO register/FIFO interface.
- **Firmware**: lwIP 2.2.1 `NO_SYS=1` with IPv4, ARP, ICMP, UDP, TCP, DHCP,
  AutoIP/ACD, cooperative DHCP/AutoIP (`LWIP_DHCP_AUTOIP_COOP=1`,
  `LWIP_DHCP_AUTOIP_COOP_TRIES=3`), 48 KiB heap, 16 x 1536-byte pbuf pool,
  4 TCP PCBs and 24 TCP segments. Built freestanding with
  `riscv64-elf-gcc` (`-march=rv32im -mabi=ilp32 -Oz -flto -nostdlib`) and a
  minimal built-in C runtime; no host libc/libgcc dependency.
- **Network services**:
  - DHCP client; if no DHCP lease is obtained, lwIP AutoIP assigns a
    link-local `169.254.0.0/16` address (verified with a forced-AutoIP
    diagnostic build on hardware).
  - ICMP echo (ping).
  - TCP echo on port **7**.
  - HTTP/1.1 status page on port **80** (`200 OK`, `text/plain`,
    `Connection: close`), reporting MAC, IP/mask/gateway, address mode,
    uptime, frame counters, request counters and available services.
  - UDP echo on port **12345**.
- **Debug/status**: UART TX on `M11` at 115200 8N1 (boot/DHCP/AutoIP log),
  6 active-low Dock LEDs (`led[5:0]`), and a 1 ms software counter.
- **Recommended prebuilt**: `rv32_tcp.fs.xz` (Gowin EDA V1.9.12.04 (89079),
  UserCode `0x0000C874`); built with zero errors, zero setup/hold
  violations, and zero VexRiscv synthesis warnings. Two expected
  synthesis-only `CK3000` warnings remain for the intentional asynchronous
  clock-domain crossing between the 50 MHz CPU/MAC clock and the 75.6 MHz
  DDR3 user clock; PnR timing is clean.

## Directory structure

```
| -- README.md, Development notes.md, CHANGELOG.md, Build and firmware guide.md
| -- host_test.py                               --> repeatable host test (stdlib Python 3)
| -- rv32_tcp.gprj                              --> Gowin project (top: rv32_tcp_top)
| -- rv32_tcp.fs.xz                             --> prebuilt bitstream (V1.9.12.04)
| -- impl/rv32_tcp_process_config.json          --> process configuration
| -- src
     | -- top.v                                 --> top: PLL/DDR3, VexRiscv, ROM/RAM, MAC, UART, MMIO
     | -- ddr3_wb_bridge.v                      --> 50 MHz Wishbone -> 75.6 MHz DDR3 native bridge
     | -- eth/rmii_mac.v                        --> RMII MAC + RTL8201F SMI + FIFOs
     | -- eth/uart_tx.v                         --> 115200 8N1 debug UART TX (50 MHz)
     | -- rv32_tcp.cst                          --> pins and IO standards
     | -- rv32_tcp.sdc                          --> clocks and asynchronous clock groups
     | -- rv32_tcp_rom0.init                    --> 32 KiB ROM init (generated from firmware)
     | -- rv32_tcp_rom1.init                    --> 16 KiB ROM init (generated from firmware)
     | -- vexriscv/VexRiscv.v, LICENSE          --> VexRiscv RV32IM core (MIT) + local lint patch
     | -- ddr3_memory_interface/DDR3MI.v, .ipc  --> Gowin DDR3 6.1 wrapper
     | -- gowin_rpll/mem_pll.v, .mod, .ipc      --> Gowin rPLL 1.0 (27 -> 302.4 MHz)
| -- fw
     | -- main.c                                --> lwIP application servers + LED/link handling
     | -- net.c, net.h                          --> netif driver, MAC MMIO, sys_now/lwip_rand
     | -- boot.c, start.S                       --> early boot, DDR3 init wait, .data/.bss init
     | -- console.c, console.h, minilibc.c      --> UART output and freestanding C helpers
     | -- lwipopts.h, link.ld, arch/cc.h        --> lwIP config, linker layout, compiler support
     | -- third_party/lwip/                     --> vendored lwIP 2.2.1 subset (BSD-3-Clause, COPYING)
```

Workspace build/regeneration scripts (outside the example repository) are
in `scripts/ethernet/`: `regen_ddr3.sh`, `regen_rpll.sh`,
`sanitize_ip_paths.py`, `build_fw.sh`, `elf2rom.py`, `build.tcl`,
`run_build.sh`, `package_fs_xz.sh`, and `tb/rmii_mac_tb.v`.

## CPU and firmware integration

- The RV32 core is a separate soft-core RTL file
  (`src/vexriscv/VexRiscv.v`) instantiated by `src/top.v`; it is not
  hardcoded in the top module.
- Firmware source in `fw/` is compiled to `firmware.bin`, converted by
  `elf2rom.py` into `src/rv32_tcp_rom0.init` (32 KiB) and
  `src/rv32_tcp_rom1.init` (16 KiB), then loaded into BSRAM ROM by
  `initial $readmemh(...)` in `top.v`. The resulting BSRAM initialization is
  embedded in the bitstream (`rv32_tcp.fs.xz`), so changing firmware requires
  rebuilding the bitstream.
- There is currently no runtime firmware loader/bootloader in Flash/SD/
  Ethernet; see [Build and firmware guide.md](./Build%20and%20firmware%20guide.md)
  for the full flow, memory layout, and Linux/Windows/macOS build environments.

## Getting started

Please confirm the following conditions:

- Vendor build toolchain: **Gowin EDA V1.9.12.04 (89079)** —
  GowinSynthesis, Gowin Place & Route / bitstream generation, and Gowin
  Programmer; the project was built with the pinned `gw_sh` CLI flow.
- Firmware toolchain: a RISC-V cross compiler providing
  `riscv64-elf-gcc` (host build used GCC 15.3.0; firmware is compiled for
  `rv32im`/`ilp32` with a freestanding `-nostdlib` flow).
- Tang Primer 20K core board with Dock/carrier board and the RTL8201F
  Ethernet PHY; an Ethernet cable connected to a LAN with DHCP (or directly
  to a host for link-local/AutoIP testing), and USB-JTAG for programming.
- Optional debug UART: FPGA `uart_tx` on `M11` (115200 8N1), available on
  the Dock/BL702 USB-UART or an external USB-UART adapter.

## How to use

- Open `Ethernet/rv32_tcp/rv32_tcp.gprj` in Gowin EDA V1.9.12.04 (89079),
  build the project (`rv32_tcp_top` top module), and download the resulting
  bitstream to **SRAM**.
- Firmware can be rebuilt on the host with `scripts/ethernet/build_fw.sh`
  (run from the workspace root), which compiles the lwIP/firmware sources
  and regenerates `src/rv32_tcp_rom0.init` and `src/rv32_tcp_rom1.init`.
  Then rebuild with `scripts/ethernet/run_build.sh` and package with
  `scripts/ethernet/package_fs_xz.sh`.
- Alternatively decompress the recommended prebuilt with
  `xz -d rv32_tcp.fs.xz` and load the resulting `.fs` to **SRAM** with the
  Gowin Programmer. SRAM load is sufficient for testing; do not write
  Flash/SD unless intended.
- Connect the Ethernet cable. The debug UART prints a boot banner, DDR3
  calibration/PLL status, lwIP startup, the bound service ports, and the
  DHCP or AutoIP address. Example boot/DHCP output:

```
rv32_tcp boot
DDR calib=1 pll_lock=1
boot init ms=21

rv32_tcp lwIP 2.2.1 DHCP/AutoIP demo
servers: tcp-echo:7 http:80 udp-echo:12345
NET ip=0.0.0.0 mask=0.0.0.0 gw=0.0.0.0 mode=none
LINK down
IP ip=0.0.0.0 mask=0.0.0.0 gw=0.0.0.0 mode=none
LINK up, starting DHCP (AutoIP fallback 169.254/16)
IP ip=<board-ip> mask=255.255.255.0 gw=<gateway> mode=DHCP
```

- Test from a host on the same network (use the `ip=` address assigned by
  DHCP or the `169.254.x.x` AutoIP address). The repeatable test script in
  this directory exercises ICMP, HTTP, TCP echo and UDP echo (including a
  100 x 1000-byte UDP burst):

```bash
python3 host_test.py <board-ip> --bind-ip <host-ip> --bind-dev <wired-iface>
# example on a dual-homed Linux host:
python3 host_test.py <board-ip> --bind-ip <host-ip> --bind-dev <iface>
```

  See [Host testing and network setup](#host-testing-and-network-setup)
  below for requirements, options, expected output and DHCP/AutoIP network
  configuration examples.

- If no DHCP server answers, lwIP's cooperative DHCP/AutoIP assigns an
  address in `169.254.0.0/16`; the UART reports
  `mode=AutoIP(169.254)` and `led[2]` turns on. For a hardware diagnostic
  that forces AutoIP immediately instead of starting DHCP, build firmware
  with `FW_EXTRA_CFLAGS=-DFORCE_AUTOIP scripts/ethernet/build_fw.sh` (this
  is a test-only option; the normal build does not set it).
- To rebuild the Gowin bitstream after firmware changes, run
  `scripts/ethernet/run_build.sh` (or `scripts/ethernet/run_build.sh <log>`)
  and then `scripts/ethernet/package_fs_xz.sh`.

## Host testing and network setup

### Repeatable host test script

`host_test.py` requires Python 3 (standard library only) and the host OS
`ping` command. Run it from this directory or pass the full path:

```bash
python3 host_test.py <board-ip> \
  [--bind-ip <host-ip>] [--bind-dev <iface>] \
  [--ping-count 4] [--timeout 3] \
  [--tcp-sizes 14,1024,1000] [--udp-sizes 13,1000] \
  [--udp-burst 100] [--udp-burst-size 1000] \
  [--show-http] [--allow-loss] \
  [--http-port 80] [--tcp-port 7] [--udp-port 12345] \
  [--skip-ping] [--skip-http] [--skip-tcp] [--skip-udp]
```

- `--bind-ip` binds the host source IPv4 address used by ping/HTTP/TCP/UDP.
- `--bind-dev` (Linux/macOS) binds the sockets to a specific network
  interface as well (`SO_BINDTODEVICE` on Linux, `IP_BOUND_IF` on macOS,
  and the `ping -I`/`-b` interface option). Use it when the host has both
  Wi-Fi and Ethernet on the same subnet so traffic really uses the wired
  link; `--bind-ip` alone may still follow the host's preferred route.
- Defaults run 4 pings, GET `/`, TCP echo at 14/1024/1000 bytes, UDP echo
  at 13/1000 bytes and a 100 x 1000-byte UDP burst. Any failure exits
  non-zero; `--allow-loss` only relaxes the optional UDP burst check.
- `--show-http` prints the full HTTP response headers/body; `--udp-burst 0`
  disables the burst; `--skip-*` skips individual test groups.

Expected output (wired test; counters and byte lengths vary per run):

```text
board=<board-ip> bind_ip=<host-ip> bind_dev=<iface>
[PASS] icmp ping: 4/4 received, 0% loss
[PASS] HTTP port 80: 200 OK, text/plain, 294 bytes
[PASS] TCP echo :7 len 14: match
[PASS] TCP echo :7 len 1024: match
[PASS] TCP echo :7 len 1000: match
[PASS] UDP echo :12345 len 13: match from <board-ip>:12345
[PASS] UDP echo :12345 len 1000: match from <board-ip>:12345
[PASS] UDP burst :12345: 100x1000B: fails 0, min/avg/max ms 1.66/1.81/2.04

RESULT: PASS (8 checks)
```

### Expected HTTP response example

`GET http://<board-ip>/` returns `HTTP/1.1 200 OK` with
`Content-Type: text/plain`, `Connection: close` and a `Content-Length`
header (the length follows the decimal counter widths). Example captured
from hardware:

```text
HTTP/1.1 200 OK
Content-Type: text/plain
Connection: close
Content-Length: 296

rv32_tcp (GW2A-18C VexRiscv + lwIP 2.2.1)
MAC: 06:00:aa:bb:0c:dd
IP: <board-ip>  mask: 255.255.255.0  gw: <gateway>
mode: DHCP
uptime_ms: 2833685
rx_frames: 2759
tx_frames: 664
tcp_conns: 16
http_reqs: 10
udp_reqs: 530
services: tcp-echo:7 http:80 udp-echo:12345 icmp:enabled
```

`mode:` is `DHCP` for a DHCP lease, `AutoIP/link-local` for a
`169.254.x.x` address, or `no-address` before an address is assigned.
Manual one-off checks remain available: `curl http://<board-ip>/`,
`ping -c 4 <board-ip>` and a TCP connect to port 7.

### Network segment setup

| Scenario | Board address | Host address | Notes |
| --- | --- | --- | --- |
| DHCP LAN (default) | Lease from LAN DHCP (address in the LAN `/24`) | An address in the same `/24` | Check UART for `IP ip=... mask=... gw=... mode=DHCP`; no host network changes needed. |
| Direct link, no DHCP | AutoIP fallback `169.254.x.x/16` after cooperative DHCP/AutoIP tries (`mode=AutoIP(169.254)` on UART) | Temporarily add a `169.254.0.0/16` address (e.g. `169.254.10.2/16`) on the wired interface | Admin/root commands; remove the temporary address afterward. |

Find the host wired address:

- **Linux**: `ip -br addr` (e.g. `<iface> <host-ip>/24`); pass
  `--bind-ip <host-ip> --bind-dev <iface>` when Wi-Fi is also present.
- **Windows**: `ipconfig`; use `py -3 host_test.py <board-ip> --bind-ip
  <host-ip>` (or run from a Python 3 shell). `--bind-dev` is Linux/macOS
  only; temporarily disable Wi-Fi if the route is ambiguous.
- **macOS**: `ifconfig` (e.g. `en0`); pass `--bind-ip <host-ip> --bind-dev
  en0`.

Temporary link-local address for direct-link AutoIP testing (optional,
requires admin/root; restore afterward):

```bash
# Linux
sudo ip addr add 169.254.10.2/16 dev <iface>
python3 host_test.py 169.254.x.x --bind-ip 169.254.10.2 --bind-dev <iface>
sudo ip addr del 169.254.10.2/16 dev <iface>

# macOS
sudo ifconfig en0 alias 169.254.10.2 netmask 255.255.0.0
python3 host_test.py 169.254.x.x --bind-ip 169.254.10.2 --bind-dev en0
sudo ifconfig en0 -alias 169.254.10.2

# Windows (elevated PowerShell; substitute the adapter name)
netsh interface ipv4 add address "Ethernet" 169.254.10.2 255.255.0.0
py -3 host_test.py 169.254.x.x --bind-ip 169.254.10.2
netsh interface ipv4 delete address "Ethernet" 169.254.10.2
```

These commands are examples only; use the actual interface name and board
address shown by the UART log.

## Pins and controls

Pin constraints and IO standards are in `src/rv32_tcp.cst`. Main board pins:

| Signal / Function | Pin / Value | Description |
| ----------------- | ----------- | ----------- |
| `clk` | `H11` | 27 MHz board oscillator, LVCMOS25 / bank 2.5 V |
| `rst_n` | `T10` | Reset button `S0` (active-low), LVCMOS33 / 3.3 V |
| `netrmii_clk50m` | `A9` | 50 MHz RMII clock from RTL8201F (CPU/MAC clock) |
| RMII / SMI | `D16`, `E14`, `E16` (TX); `F15`, `C9`, `M6` (RX/CRS); `F14`/`F16` (MDC/MDIO); `F10` (`phyrst`) | Dock Ethernet PHY pins |
| `uart_tx` | `M11` | Debug UART TX, 115200 8N1, LVCMOS33 |
| `led[5:0]` | `L16`, `L14`, `N14`, `N16`, `A13`, `C13` | Active-low Dock LEDs |
| DDR3 pins | see `src/rv32_tcp.cst` | SSTL15/SSTL15D, 1.5 V bank |

LED status (active-low, `0` = lit; the firmware writes the active-low mask):

| LED | Meaning |
| --- | --- |
| `led[0]` | On when Ethernet link is up (`link_up` from PHY BMSR bit 2) |
| `led[1]` | On when a non-link-local IP address is assigned (DHCP or static) |
| `led[2]` | On when a link-local `169.254.x.x` AutoIP address is assigned |
| `led[3]`, `led[5]` | Heartbeat, on when heartbeat phase is 1 |
| `led[4]` | Heartbeat, on when heartbeat phase is 0 (opposite phase of `led[3]`/`led[5]`) |

The heartbeat toggles every 500 ms.

## Notes and limitations

- BSRAM usage is **46/46 (100%)** in the final build (two ROM arrays, 8 KiB
  RAM, VexRiscv caches, MAC FIFOs, DDR3 controller buffers). Adding features
  requires reducing another BSRAM consumer or reusing DDR3 memory.
- The two remaining synthesis warnings are `CK3000` clock-relationship
  messages for the intentional asynchronous crossing between the 50 MHz
  RMII/CPU clock and the 75.6 MHz DDR3 user clock. The SDC declares the
  clock groups asynchronous and PnR reports zero setup/hold violations.
- The forced-AutoIP build verified the AutoIP address assignment path on
  hardware (`169.254.222.12/16`). The normal firmware starts DHCP and uses
  lwIP's cooperative AutoIP fallback after `LWIP_DHCP_AUTOIP_COOP_TRIES=3`
  DHCP tries; the LAN used for the default test provided DHCP.
- No Flash/SD writes were used for hardware verification; only SRAM
  programming was performed.

## License and attribution

- **VexRiscv**: MIT license, copyright Spinal HDL contributors; license
  text in `src/vexriscv/LICENSE` (local synthesis-lint patch documented in
  Development notes).
- **lwIP 2.2.1 subset**: BSD-3-Clause, copyright (c) 2001, 2002 Swedish
  Institute of Computer Science, all rights reserved; additional copyright
  notices in individual upstream files are retained where present. Full
  BSD-3-Clause conditions and disclaimer are in
  `fw/third_party/lwip/COPYING`; source/version details are in
  `fw/third_party/lwip/README.md`. Local lwIP port/configuration glue
  (`fw/lwipopts.h`, `fw/arch/cc.h`, `fw/net.c`, `fw/net.h`) is project
  code built against the BSD-licensed lwIP stack.
- **RMII MAC approach**: derived from the Apache-2.0 `Ethernet/verilog_UDP`
  example by LAKKA/JA_P_S (see `Ethernet/verilog_UDP/LICENSE`). The
  original `Ethernet/verilog_UDP` project is unchanged apart from adding
  top-level `IP_ADR`/`MAC_ADR` parameters.
- **Project documentation** (`README.md`, `Development notes.md`,
  `CHANGELOG.md`, `Build and firmware guide.md`): CC-BY-SA-4.0.
