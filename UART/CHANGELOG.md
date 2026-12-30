<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# UART_HELLO Changelog

Notable changes to the UART_HELLO demo for the Sipeed Tang Primer 20K
(`GW2A-LV18PG256C8/I7`). Dates are in YYYY-MM-DD.

The upstream baseline of this directory is commit
`e469df4c0c9c41824f405a8515decf24ef1e8e6f`. At baseline:
- `UART/README.md` contained only `TBD`.
- `UART/UART_HELLO/` had no vendor IP wrappers, one Gowin project
  (`uart.gprj`, top `uart_top`), RTL (`uart_top.v`, `uart_tx.v`,
  `uart_rx.v`, `sync_fifo.v`), CST/SDC constraints, two duplicate process
  configs (`impl/uart_process_config.json` and
  `impl/project_process_config.json`), and a prebuilt
  `uart_Hello.fs.xz` built with Gowin EDA V1.9.12.01 (UserCode `0x903C`,
  raw `.fs` SHA-256 `2e5c73a5...`).

## [2026-12-30] - Refresh UART_HELLO for Gowin V1.9.12.04 and document

### Changed

- `UART/UART_HELLO/src/uart_Hello.cst`:
  - Reset corrected from `T5` (schematic `T5_IOB54B_1V5`, not reset) to
    `T10` (`T10_IOR35B_FPGA_~{RST}`, reset button `S0`) with LVCMOS33 /
    BANK_VCCIO=3.3 / PULL_MODE=NONE.
  - 27 MHz clock `H11` corrected from LVCMOS33/3.3 V/UP to LVCMOS25 /
    BANK_VCCIO=2.5 / PULL_MODE=NONE.
  - UART pins unchanged: `M11` TX and `T13` RX, LVCMOS33 / 3.3 V.
- `UART/UART_HELLO/impl/uart_process_config.json`: enabled `"SSPI": true`
  so dual-purpose pin `T10` (`SI/D2`) can be used as regular IO (fixes
  PR2028/PR2017 after the CST reset fix); other settings unchanged
  (`TopModule=uart_top`, `OUTPUT_BASE_NAME=uart_Hello`, VCC 1.0 /
  VCCAUX 3.3 / VCCX 3.3, GowinSyn, Verilog 2001).
- Removed redundant `UART/UART_HELLO/impl/project_process_config.json`
  (older schema, empty `TopModule`) after confirming with a pinned probe
  that the tool reads the project-named `impl/uart_process_config.json`.
- Recommended prebuilt refreshed:
  `UART/UART_HELLO/uart_Hello.fs.xz` built with Gowin EDA V1.9.12.04
  (89079), 15,108 bytes, SHA-256
  `12430377bd9eea6dd0c755fccff17576f391b6dc9a3662f89f7362ab743387f5`;
  raw `.fs` 4,619,310 bytes, SHA-256
  `647e3a9b520e6e0922dae9291e41099786f52946d5d0b4600da88922977ddf31`;
  UserCode/CheckSum `0x0000B073`/`0xB073`; Created Time
  `Wed Dec 30 18:58:59 2026`; `xz -dc` round-trip verified.
- Preserved original prebuilt unchanged as
  `UART/UART_HELLO/uart_Hello_legacy.fs.xz` (17,244 bytes, SHA-256
  `31bdeb2c...`; raw V1.9.12.01 `.fs` SHA-256 `2e5c73a5...`,
  UserCode `0x0000903C`).

### Added

- `UART/README.md` rewritten (identity, features, directory structure,
  getting started, usage, UART output/echo examples, pins table, prebuilt
  and legacy notes).
- `UART/Development notes.md` (baseline audit, duplicate process-config
  evidence, schematic/CST/SSPI fixes, build/timing/resource evidence,
  hardware UART logs, sensitive-path check).
- `UART/CHANGELOG.md` (this file).
- Workspace build/programming scripts under `scripts/uart/`
  (`build.tcl`, `run_build.sh`, `package_fs_xz.sh`,
  `board_sram_program.sh`).

### Verified

- Build (Gowin EDA V1.9.12.04 (89079),
  `logs/uart_build_final_20261230.log`): 0 errors, 0 warnings, 0
  unrouted nets, 0 setup/hold violations; worst setup slack +30.264 ns,
  worst hold slack +0.316 ns; Fmax `sys_clk` 147.654 MHz at 27 MHz;
  Logic 289/20736, Register 118/16173, I/O 4/207.
- Hardware SRAM Program only (no Flash/SD): FT2CH location 13041,
  GW2A-18C, rc=0, User Code `0x0000B073`, Status `0x00006020`
  (`logs/uart_final_sram_program_20261230_185918.log`).
- UART 115200 8N1 hardware capture: periodic `\r\n你好  GOWIN\r\n` at
  ~1.0 s spacing (4 banners in 3.3 s) and RX echo verified with
  `ECHO-TEST-123\r\n` and `abcXYZ\r\n` (`logs/uart_final_uart_20261230.txt`,
  `logs/uart_final_uart_echo_20261230.txt`).
- No RTL changes were needed; SDC unchanged (single 27 MHz clock
  constraint).
