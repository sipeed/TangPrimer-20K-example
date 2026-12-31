<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Ethernet rv32_tcp Changelog

Notable changes to the RV32 VexRiscv + lwIP 2.2.1 + DDR3 Ethernet demo for
the Sipeed Tang Primer 20K (`GW2A-LV18PG256C8/I7`). Dates are in
YYYY-MM-DD.

The upstream baseline of this repository directory is commit
`e469df4c0c9c41824f405a8515decf24ef1e8e6f`. At baseline:
- `Ethernet/` contained only the original `verilog_UDP/udp_18k` example
  (SystemVerilog UDP/ARP demo by LAKKA/JA_P_S) with a tracked raw
  `udp_18k.fs` (now preserved as `udp_18k.fs.xz`) prebuilt and a
  multilingual `Ethernet/README.md`.
- There was no RV32/lwIP project (`Ethernet/rv32_tcp/` did not exist).

## [2026-12-30] - Add repeatable host test script and usage examples

### Added

- `Ethernet/rv32_tcp/host_test.py` (MIT SPDX header, Python 3 standard
  library only): repeatable ICMP ping, HTTP status-page validation, TCP
  echo (14/1024/1000 B), UDP echo (13/1000 B) and optional 100 x 1000 B
  UDP burst, with `--bind-ip` source binding and Linux/macOS `--bind-dev`
  interface binding, plus `--skip-*`, `--allow-loss`, `--show-http` and
  port/size/timeout options; non-zero exit on failure.
- `README.md` "Host testing and network setup" section with script usage,
  expected PASS output, actual HTTP 200 response example, and DHCP LAN vs
  direct-link AutoIP `169.254.0.0/16` host setup examples for Linux,
  macOS and Windows.
- `Build and firmware guide.md` section 7 "Host verification and network
  setup" covering Linux/Windows/macOS invocation, expected output, HTTP
  response, network segment table and temporary link-local commands.

### Verified

- `python3 -m py_compile host_test.py` PASS.
- Hardware run against the programmed `rv32_tcp` bitstream over a wired
  dual-homed Linux host (`host_test.py <board-ip> --bind-ip <host-ip>
  --bind-dev <iface> --show-http`,
  `logs/ethernet_rv32_tcp_host_test_script_20261230_185602.log`): all 8
  checks PASS (ping 4/4 0% loss, HTTP 200 296 B, TCP echo 14/1024/1000 B
  match, UDP echo 13/1000 B match, 100x1000 B UDP burst 0 fails).
- Negative check (`--udp-port 12346 --udp-burst 0 --timeout 1`): FAIL
  with non-zero exit code.
- No RTL/firmware/prebuilt changes; `rv32_tcp.fs.xz` SHA-256 unchanged.

## [2026-12-30] - Add RV32 VexRiscv + lwIP + DDR3 Ethernet demo

### Added

- New project `Ethernet/rv32_tcp/`:
  - `rv32_tcp.gprj` (top `rv32_tcp_top`), `impl/rv32_tcp_process_config.json`
    (`TopModule=rv32_tcp_top`, `OUTPUT_BASE_NAME=rv32_tcp`,
    VCC 1.0 / VCCAUX 3.3 / VCCX 3.3, GowinSyn, Verilog 2001).
  - `src/top.v`: VexRiscv RV32IM Wishbone CPU at 50 MHz (`netrmii_clk50m`),
    48 KiB split ROM (`rom0` 32 KiB + `rom1` 16 KiB), 8 KiB on-chip RAM
    stack, DDR3 Wishbone window, MAC/UART/GPIO/ms MMIO, active-low LEDs.
  - `src/ddr3_wb_bridge.v`: 50 MHz Wishbone to 75.6 MHz DDR3 native
    application bridge with 128-bit BL8 beats, byte masks, cached alias
    `0x40000000` and uncached alias `0xC0000000`.
  - `src/eth/rmii_mac.v`: new 100M RMII MAC with RTL8201F SMI init at
    ~1 MHz MDC, destination MAC/broadcast RX filter, TX/RX CRC32, 2 KiB
    RX + 2 KiB TX BSRAM FIFOs, link polling and register/FIFO MMIO.
  - `src/eth/uart_tx.v`: 50 MHz 115200 8N1 debug UART transmitter.
  - `src/vexriscv/VexRiscv.v` copied from
    `Litex/sipeed_tang_primer_20k/src/VexRiscv.v` (SpinalHDL v1.9.4,
    VexRiscv git hash `63430af...`, MIT) plus `src/vexriscv/LICENSE`;
    added local synthesis-lint patch for unused optional-plugin ports and
    simulation-only `$display` (see Development notes).
  - `src/rv32_tcp.cst` and `src/rv32_tcp.sdc`: board pin/IO-standard
    constraints (27 MHz `clk` `H11`, 50 MHz RMII `A9`, RMII/SMI, 6
    active-low LEDs, UART `M11`, DDR3 SSTL15) and clocks `clk` 27 MHz,
    `clk50` 50 MHz, generated `mem_clk` 302.4 MHz and `ddr_clk` 75.6 MHz
    with asynchronous clock groups.
  - `src/rv32_tcp_rom0.init` / `src/rv32_tcp_rom1.init`: generated from
    the firmware image by `scripts/ethernet/build_fw.sh` + `elf2rom.py`.
  - `fw/`: freestanding RV32 firmware:
    - `fw/main.c`: TCP echo port 7, HTTP/1.1 status page port 80, UDP
      echo port 12345, ICMP via lwIP, link/DHCP/AutoIP handling, UART
      status logs, active-low LED status/heartbeat.
    - `fw/net.c` / `fw/net.h`: lwIP netif driver, MAC MMIO access,
      `sys_now()` (1 ms MMIO counter), `lwip_rand()`.
    - `fw/boot.c` / `fw/start.S`: boot banner, DDR3 calibration wait,
      `.data` copy and `.bss` clear in DDR3, jump to `app_main()`.
    - `fw/lwipopts.h`: `NO_SYS=1`, IPv4 ARP/ICMP/UDP/TCP, DHCP +
      AutoIP/ACD cooperative (`LWIP_DHCP_AUTOIP_COOP=1`,
      `LWIP_DHCP_AUTOIP_COOP_TRIES=3`), 48 KiB heap, pbuf/TCP pools.
    - `fw/link.ld`: ROM 48 KiB / RAM 8 KiB stack / DDR3 32 MiB
      `.data`/`.bss`/heap layout.
    - `fw/minilibc.c`, `fw/console.c`, `fw/arch/cc.h`, `fw/console.h`:
      freestanding C runtime helpers and debug console output.
    - `fw/third_party/lwip/`: vendored lwIP 2.2.1 source subset
      (BSD-3-Clause; `COPYING` + `README.md` included; copyright (c) 2001,
      2002 Swedish Institute of Computer Science, all rights reserved;
      upstream per-file copyright headers retained where present).
- Docs `Ethernet/rv32_tcp/README.md`, `Development notes.md`,
  `Build and firmware guide.md` and this `CHANGELOG.md` (SPDX
  `CC-BY-SA-4.0`). The build guide documents RV32 soft-core/firmware
  integration (BSRAM ROM `.init` via `$readmemh`, embedded in bitstream, no
  runtime bootloader) and Linux/Windows/macOS build environments.
- Workspace scripts `scripts/ethernet/`: `regen_ddr3.sh`, `regen_rpll.sh`,
  `sanitize_ip_paths.py`, `build_fw.sh`, `elf2rom.py`, `build.tcl`,
  `run_build.sh`, `package_fs_xz.sh`, `tb/rmii_mac_tb.v`.
- Prebuilt deliverable `rv32_tcp.fs.xz` (Gowin EDA V1.9.12.04, UserCode
  `0x0000C874`): 329,992 bytes, SHA-256
  `7b13483b776989bfbeb1fbddcf8c912c3ad08a904f1bdbef220cb8ebf409e5de`;
  raw `.fs` 7,261,999 bytes SHA-256
  `ca2fbc37767d0652b835b2b0b4755098ac6df92777e8d0fad8a7202809a1f2f6`
  (`xz -dc` round-trip verified); Created Time
  `Wed Dec 30 18:08:11 2026`.

### Changed

- Original `Ethernet/verilog_UDP/udp_18k/src/top.sv`: added top-level
  parameters `IP_ADR` (default `192.168.15.14`) and `MAC_ADR` (default
  `06:00:AA:BB:0C:DD`) passed to `udp #(...)`. Default behavior preserved;
  rebuild with pinned Gowin EDA V1.9.12.04 PASS
  (`logs/ethernet_param_build_20261230.log`). Original raw tracked
  `udp_18k.fs` left untouched (now preserved as `udp_18k.fs.xz`).
- `Ethernet/README.md`: added directory overview linking the new
  `rv32_tcp` demo and documenting the original project parameterization;
  preserved the original multilingual UDP/ARP documentation.
- Top-level `README.md`: Ethernet section updated with both `verilog_UDP`
  and `rv32_tcp` entries and links.
- `TangPrimer-20K-example/.gitignore`: ignore `**/fw/build/` firmware
  build products.

### Fixed

- HTTP response corruption: moved HTTP `body`/`resp` buffers from stack to
  static DDR3 BSS, expanded on-chip stack to 8 KiB (`0x1F00` reserved),
  and added `__attribute__((used))` to `minilibc` memory helpers so LTO
  retains them; HTTP now returns a valid `HTTP/1.1 200 OK` status page.
- RMII MAC bring-up fixes: TX first preamble dibit aligned with `txen`;
  final FCS dibit retained before TX enable deassertion; RX frame
  finalization deferred one clock so the last byte/CRC update is checked;
  RTL8201F SMI switched to MDC falling-edge launch / rising-edge sample.
- VexRiscv Gowin synthesis warnings eliminated (17 -> 0):
  - `EX3858` simulation-only `$display` branch removed (formal assertion
    kept).
  - 14 `EX1998` undriven optional-plugin nets tied to architectural
    defaults (`fetch_isRemoved`, fence inputs, MMU bypassTranslation,
    Wishbone response `payload_last`, `mtvec_mode`).
  - 2 `EX0211` undriven `DataCache` outputs (`exclusiveOk`,
    `writesPending`) tied to 0.
  - Rebuild result has zero `EX3858/EX1998/EX0211` warnings and a
    byte-identical `.bin` (`3b40a335...`); only two expected synthesis
    `CK3000` warnings remain for the intentional 50 MHz <-> 75.6 MHz
    asynchronous CDC, with PnR timing clean.

### Verified

- Build (Gowin EDA V1.9.12.04 (89079),
  `logs/rv32_tcp_build_warnfix_20261230.log`): 0 errors, 0 setup/hold
  violations, 2 expected synthesis CK3000 warnings; worst setup
  +2.811 ns, worst hold +0.074 ns, worst recovery +11.307 ns, worst
  removal +1.212 ns, worst min pulse +4.851 ns; Fmax `clk` 245.691 MHz,
  `clk50` 60.511 MHz, `mem_clk` 2016.129 MHz, `ddr_clk` 143.470 MHz;
  Logic `6571/20736`, Reg `5502/16173`, BSRAM `46/46` (100%), DSP 4/24,
  I/O 66/207. `.bin` SHA-256 `3b40a335...`; `.vg` SHA-256
  `91e4d794...`; firmware `.bin` 45,848 bytes SHA-256 `56a63033...`.
- MAC self-loopback simulation PASS (`TX_CLKS=304`, `TX_BYTES=76`,
  `RX_LEN=64`, `RX_MISMATCH=0`).
- Hardware SRAM Program only (no Flash/SD): final lint-patch bitstream
  loaded at FT2CH location 13041, UserCode `0x0000C874`, Status
  `0x00006020` (`logs/rv32_tcp_warnfix_program_20261230.log`); UART
  `logs/rv32_tcp_warnfix_uart_20261230.txt` shows DDR3/PLL OK and a DHCP
  lease with `mode=DHCP`.
- Host tests over the wired host interface
  (`logs/ethernet_rv32_tcp_host_test_warnfix_20261230.log`): ICMP ping
  4/4 0% loss (~0.4 ms), HTTP 200 OK status page 291 bytes, TCP echo
  port 7 (14/1024/1000 B) match, UDP echo port 12345 (13/1000 B) match,
  100x1000 B UDP burst 0 failures.
- AutoIP fallback diagnostic hardware test
  (`-DFORCE_AUTOIP`): UART
  `logs/rv32_tcp_autoip_uart_20261230.txt` got
  `169.254.222.12/16 mode=AutoIP(169.254)`; program log
  `logs/rv32_tcp_autoip_program_20261230_180248.log` UserCode
  `0x0000C874`, Status `0x00006020`.
