<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# UART_HELLO - Development notes

Date: 2026-12-30
Project: `UART/UART_HELLO/uart.gprj`
Top: `uart_top`
Target: `GW2A-LV18PG256C8/I7` (`gw2a18c-011`), GW2A-18C rev C
Toolchain: pinned Gowin EDA **V1.9.12.04 (89079)**

## Baseline audit (read-only, then pinned build)

- Repository baseline: upstream commit
  `e469df4c0c9c41824f405a8515decf24ef1e8e6f` (this directory was unchanged
  before this work). One project with no vendor `.ipc` IP wrappers.
- Files: `src/uart_top.v`, `uart_tx.v`, `uart_rx.v`, `sync_fifo.v`,
  `src/uart_Hello.cst`, `src/uart_Hello.sdc`, `uart.gprj`.
- Original prebuilt `uart_Hello.fs.xz`:
  - 17,244 bytes, SHA-256
    `31bdeb2cc4cf128fe8b70c29b228d4f89f5ea822eb3d6350e6425f018284693b`
  - decompressed `.fs`: 4,620,697 bytes, SHA-256
    `2e5c73a5201c51359ff6ea18b3ed3f69c5b304b731e7e7028ed89afdbca00012`
  - Tool Version `V1.9.12.01 (64-bit) (84072)`, Device `GW2A-18`,
    CheckSum `0x903C`, UserCode `0x0000903C`, Created Time
    `Tue Mar 24 18:53:03 2026`.
- Documentation was only `UART/README.md` containing `TBD`; no
  Development notes or CHANGELOG.
- Baseline build with pinned V1.9.12.04
  (`logs/uart_baseline_audit_20261230.log`) succeeded with zero errors and
  zero warnings (only `NOTE (EX0101)` top module report), but the baseline
  CST still constrained reset to `T5` and clock `H11` as LVCMOS33/3.3 V.

### Duplicate process configuration resolution

Two process configs existed in `impl/`:
- `impl/uart_process_config.json`: newer schema, `TopModule="uart_top"`,
  `OUTPUT_BASE_NAME="uart_Hello"`, explicit VCC 1.0 / VCCAUX 3.3 / VCCX
  3.3, `Synthesize_tool="GowinSyn"`, Verilog 2001.
- `impl/project_process_config.json`: older schema, `TopModule=""`, no
  VCC/VCCAUX/VCCX keys, extra legacy keys (`Allow_Duplicate_Modules`,
  `Pipelining`, `Use_SCF`, etc.).

The pinned tool reads the project-named file `impl/uart_process_config.json`.
Evidence: a temporary probe changed its `OUTPUT_BASE_NAME` to
`uart_probe_named` and a pinned `syn` run generated
`impl/gwsynthesis/uart_probe_named.vg` (`logs/uart_config_probe_20261230.log`),
then the file was restored. The redundant older
`impl/project_process_config.json` was removed; rebuilds with only the
named file succeeded.

## Constraint and configuration fixes

### CST (`src/uart_Hello.cst`)

Schematic check (`SCH/Tang_Primer_20K_Dock_3714_Schematics.pdf`,
`SCH/Tang_Primer_20K_SOM-3961_Schematic.pdf`):
- `T10` is `T10_IOR35B_FPGA_~{RST}` (board reset button `S0`).
- `T5` is `T5_IOB54B_1V5` (a 1.5 V bank/DDR-related pin), not reset.

Fixes:
- Reset moved from `T5` (LVCMOS33, pull-up, 3.3 V) to `T10`
  (`IO_TYPE=LVCMOS33 PULL_MODE=NONE BANK_VCCIO=3.3`), matching verified
  board projects (`HDMI`, `Ethernet/rv32_tcp`).
- Clock `H11` changed from LVCMOS33/3.3 V/UP to LVCMOS25/2.5 V/NONE
  (`IO_TYPE=LVCMOS25 PULL_MODE=NONE BANK_VCCIO=2.5`), since bank 0 is a
  2.5 V bank.
- UART pins remain `M11` TX (LVCMOS33, UP, DRIVE=8, 3.3 V) and `T13` RX
  (LVCMOS33, NONE, 3.3 V), matching the Dock/BL702 UART bridge.

With reset on `T10`, PnR initially failed with:
- `ERROR (PR2028): The constrained location is useless in current package`
- `ERROR (PR2017): 'rst_n' cannot be placed according to constraint, for
  the location is a dedicated pin (SSPI)`

`T10` is a dual-purpose configuration pin (`SI/D2`). Fix: set
`"SSPI": true` in `impl/uart_process_config.json` (same approach used by
verified `Cam2lcd/OV5640_LCD480_DDR3` and other demos with `T10` reset);
the final generated `impl/pnr/device.cfg` shows
`set SSPI regular_io = true`, `set vcc = 1.0`, `set vccx = 3.3`,
`set format = binary`, `set compress = false`. No other dual-purpose pin
setting was changed. Final PnR pin report:

```text
clk      H11/0  LVCMOS25  NONE  BankVccio 2.5
rst_n    T10/3  LVCMOS33  NONE  BankVccio 3.3  CFG=SI/D2
uart_rx  T13/2  LVCMOS33  NONE  BankVccio 3.3
uart_tx  M11/2  LVCMOS33  UP    BankVccio 3.3  DRIVE=8
```

### SDC (`src/uart_Hello.sdc`)

Unchanged: single base clock
`create_clock -name sys_clk -period 37.037 -waveform {0 18.518} [get_ports {clk}]`
(27 MHz). There are no vendor IP/PLL generated clocks in this project;
PnR reports a single clock `sys_clk` at 27.000 MHz with no constraint
messages or unconstrained clocks.

### RTL

No RTL changes were required. The baseline RTL already had a clean
V1.9.12.04 synthesis (zero warnings/errors, only `NOTE (EX0101)`), and
functional behavior was verified on hardware:
- `uart_top` parameters: `SEND_DELAY=1`, `FIFO_DEPTH=64`, `CLK_FRE=27`,
  `BAUD_RATE=115200`.
- TX sends 17 bytes `\r\n你好  GOWIN\r\n` (UTF-8) when the TX path is idle
  for 1 second; the RX echo path writes into the 64-byte FIFO and takes
  priority over the periodic string (`req_rx` over `req_str`).
- `sync_fifo` has an `initial $error(...)` depth guard, but no synthesis
  warning was emitted at the fixed `DEPTH=64`; it was left unchanged.

## Build evidence (pinned V1.9.12.04)

- Build workspace scripts: `scripts/uart/build.tcl`, `run_build.sh`,
  `package_fs_xz.sh`, `board_sram_program.sh`.
- Final build (`run all`, log `logs/uart_build_final_20261230.log`):
  - 0 errors, 0 warnings (only `NOTE (EX0101)`), 0 unrouted nets,
    0 setup/hold violations; 413 paths / 400 endpoints analyzed.
  - Worst setup slack `+30.264 ns`; worst hold slack `+0.316 ns`;
    `sys_clk` Fmax `147.654 MHz` at 27.000 MHz constraint.
  - Resources: Logic `289/20736` (2%; `241 (224 LUT, 17 ALU)` + 8
    SSRAM(RAM16)), Register `118/16173`, CLS `175/10368`, I/O Port
    `4/207`, I/O Buf `4` (3 input, 1 output); banks 0 (clk), 2 (UART),
    3 (reset).
  - Netlist `impl/gwsynthesis/uart_Hello.vg` SHA-256
    `6dbf04c3133ccbccf4848a8742260f7709be6a0683a1dc77028c700df9dee4df`;
    `.bin` SHA-256
    `bd64e963908c0e3bad5f17b35c07736bdbedc23f5bcd120c97279733d76cc633`.
  - Raw `.fs`: 4,619,310 bytes, SHA-256
    `647e3a9b520e6e0922dae9291e41099786f52946d5d0b4600da88922977ddf31`;
    Tool Version `V1.9.12.04 (89079)`, Device `GW2A-18` rev C,
    CheckSum `0xB073`, UserCode `0x0000B073`, Created Time
    `Wed Dec 30 18:58:59 2026`.
- Packaging (`scripts/uart/package_fs_xz.sh`, log
  `logs/package_fs_xz_uart_20261230.log`):
  - Recommended prebuilt `UART_HELLO/uart_Hello.fs.xz`: 15,108 bytes,
    SHA-256
    `12430377bd9eea6dd0c755fccff17576f391b6dc9a3662f89f7362ab743387f5`;
    `xz -dc` round-trip SHA-256 matches the raw `.fs`
    `647e3a9b...` byte-for-byte.
  - Original prebuilt copied byte-for-byte to
    `UART_HELLO/uart_Hello_legacy.fs.xz` (17,244 bytes, SHA-256
    `31bdeb2c...`, raw legacy `.fs` SHA-256 `2e5c73a5...`, 4,620,697
    bytes, V1.9.12.01, UserCode `0x0000903C`). No raw `.fs` is tracked in
    this directory.

## Hardware verification (SRAM Program only; no Flash/SD)

- Programmer: pinned `programmer_cli`, dynamically resolved FT2CH location
  with GW2A-18C ID `0x0000081B`; SRAM Program only. Program log
  `logs/uart_final_sram_program_20261230_185918.log` (SHA-256
  `1ac2204356fbd14bde800d1c629bf1f4792398b646640a30948e5794c4ffd339`):
  location `13041`, target `GW2A-18C (0x0000081B)`, rc=0, User Code
  `0x0000B073`, Status Code `0x00006020`.
- UART capture at 115200 8N1 through the FT2232H by-path serial port
  (`/dev/serial/by-path/pci-0000:00:14.0-usb-0:5.2:1.1-port0`, resolved to
  `/dev/ttyUSB4` at capture time; tty numbers are not hardcoded):
  - Periodic banner capture `logs/uart_final_uart_20261230.txt`: 4
    occurrences of the 17-byte `\r\n你好  GOWIN\r\n` sequence, chunks at
    ~0.291, 1.296, 2.288, 3.298 s (about 1.0 s spacing), SHA-256
    `823db574515fa254428d5c342bb6518f37b2696ef705c33484623ea7cadd948f`.
  - Echo capture `logs/uart_final_uart_echo_20261230.txt`: 4 periodic
    banners plus both host echo strings (`ECHO-TEST-123\r\n` sent at
    1.352 s returned by 1.361 s; `abcXYZ\r\n` sent at 3.254 s returned by
    3.265 s), `banner_count=4 echo1_count=1 echo2_count=1 result=PASS`,
    SHA-256
    `a76f32f302be530d7fe3b65cd018e59a3b73ea0b5ca7444df4aae9fe0137f0c8`.

## Sensitive-path / hygiene check

- Modified/new tracked text scanned for local absolute paths and
  credentials: none.
- `git diff --check` clean; no raw `.fs` added; legacy prebuilt preserved
  and recommended prebuilt packaged as `.fs.xz`.
- Decompressed new `.fs.xz` strings scanned for local workspace paths: no
  matches (only vendor/tool identifiers and generic generated names).
