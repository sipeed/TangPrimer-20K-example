<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# LiteX sipeed_tang_primer_20k Changelog

Notable changes to the LiteX `sipeed_tang_primer_20k` demo for the Sipeed
Tang Primer 20K (`GW2A-LV18PG256C8/I7`). Dates are in YYYY-MM-DD.

The upstream baseline of this directory is commit
`e469df4c0c9c41824f405a8515decf24ef1e8e6f`. At baseline:
- One generated LiteX SoC project (`sipeed_tang_primer_20k.gprj`, top
  `sipeed_tang_primer_20k`) with no vendor `.ipc` wrappers:
  `src/sipeed_tang_primer_20k.v`, `src/VexRiscv.v`, three `.init` files,
  `src/sipeed_tang_primer_20k.cst` (pins without bank VCCIO/pull/drive,
  clock `H11` as LVCMOS33, dedicated pins `A13`/`C13`/`T10` not enabled),
  and `src/sipeed_tang_primer_20k.sdc` (only the 27 MHz `clk27` base
  clock).
- Tracked `sipeed_tang_primer_20k.gprj.user`; no `impl/*_process_config.json`;
  no README, Development notes or CHANGELOG.
- Tracked raw prebuilt `Litex/sipeed_tang_primer_20k.fs`: 7,261,990 bytes,
  SHA-256
  `2341e85b275d8d9d16b9d52e128d04f81e9eeadf23c105d3719a7f19ef28f23f`,
  Tool Version V1.9.10.02, UserCode/CheckSum `0x0000AED5`/`0xAED5`,
  Created Time Sat Oct 5 04:49:46 2024.
- LiteX SoC generated with BIOS git sha1 `64cf925b3`, BIOS built
  Oct 5 2024 12:37:28; VexRiscv SpinalHDL generator 1.9.4.

## [2026-12-30] - Refresh sipeed_tang_primer_20k for Gowin V1.9.12.04 and verify

### Changed

- `Litex/sipeed_tang_primer_20k/impl/sipeed_tang_primer_20k_process_config.json`
  added: `TopModule=sipeed_tang_primer_20k`,
  `OUTPUT_BASE_NAME=sipeed_tang_primer_20k`, `Synthesize_tool=GowinSyn`,
  VCC 1.0 / VCCAUX 3.3 / VCCX 3.3, `COMPRESS=true`, `SSPI=true` (for
  `T10`/`btn_n0`), `READY=true` (`A13`/`led4`), `DONE=true` (`C13`/`led5`);
  `impl/pnr/device.cfg` verified.
- `Litex/sipeed_tang_primer_20k/src/sipeed_tang_primer_20k.cst`:
  aligned all 59 pins to verified board IO standards/banks:
  - `clk27` `H11` LVCMOS25 / 2.5 V (was LVCMOS33);
  - `serial_rx` `T13` / `serial_tx` `M11` LVCMOS33 / 3.3 V (TX pull-up,
    DRIVE=8);
  - `led0..led3` (`L16`,`L14`,`N14`,`N16`) LVCMOS25 / 2.5 V, DRIVE=8;
    `led4`/`led5` (`A13`/`C13`, READY/DONE) LVCMOS33 / 3.3 V, DRIVE=8;
  - `btn_n0` (`T10`, S0/FPGA_RST, `SI/D2`) LVCMOS33 / 3.3 V;
    `btn_n1..btn_n4` (`T3`,`T2`,`D7`,`C7`) LVCMOS15 / 1.5 V;
  - DDR3 `ddram_*` SSTL15 / SSTL15D, BANK_VCCIO=1.5, PULL_MODE=NONE,
    DRIVE=8, DQ VREF=INTERNAL; original pin/differential-pair locations
    preserved.
- `Litex/sipeed_tang_primer_20k/src/sipeed_tang_primer_20k.sdc` updated:
  base `clk27` 27 MHz; generated `sys2x_clk` 96 MHz on `rPLL/CLKOUT`
  (27 x 32 / 9); generated `sys_clk` 48 MHz on `CLKDIV/CLKOUT` (/2);
  async clock group for the 27 MHz POR/DDRPHY-init control domain vs the
  PLL-derived clocks; false path from `DFFP_3/Q` (`sys_rst` asynchronous
  reset distribution). All functional `sys_clk`/`sys2x_clk` data and
  control paths remain timed.
- `Litex/sipeed_tang_primer_20k/src/sipeed_tang_primer_20k.v`:
  - local Gowin V1.9.12.04 hardware workaround in the generated 8 KiB
    SRAM: replaced the LiteX write-first template (registered read address
    + async read, which Gowin inferred as SP `WRITE_MODE=2'b01`
    write-through) with an explicit registered-output synchronous read
    (`sram_dat_r <= sram[basesoc_ram_adr]`, inferring
    `WRITE_MODE=2'b10` read-before-write). A netlist-only experiment
    flipping only the four SRAM SP `WRITE_MODE` defparams from `2'b01` to
    `2'b10` on the pristine netlist fixed hardware boot, isolating the
    cause; the single-port Wishbone SRAM does not consume read data on
    write cycles. Change documented in the RTL comment and Development
    notes.
- `Litex/sipeed_tang_primer_20k/src/VexRiscv.v`: local synthesis-lint
  patch analogous to `Ethernet/rv32_tcp` (tie off 14 undriven optional
  plugin nets and 2 undriven DataCache outputs, tie
  `CsrPlugin_mtvec_mode` to `2'b00`, remove simulation-only `$display`
  branch; no core logic change). VexRiscv warnings reduced from 17 to 0.
- Removed tracked `Litex/sipeed_tang_primer_20k/sipeed_tang_primer_20k.gprj.user`.
- Removed tracked raw `Litex/sipeed_tang_primer_20k.fs` from the working
  tree (converted to `.fs.xz` deliverables); recommended prebuilt
  refreshed:
  `Litex/sipeed_tang_primer_20k.fs.xz`, 278,752 bytes, SHA-256
  `6f29a156f6a475e3c48399b7e8ca7d38245a5852302e4f744165a9ee819b96a1`;
  raw `.fs` 7,261,998 bytes, SHA-256
  `59797b895f709ae478f8b31f8975a118b48f85c9303532f8eacd84bf2f66bc18`;
  Tool Version V1.9.12.04 (89079), UserCode/CheckSum
  `0x0000826C`/`0x826C`, Created Time `Wed Dec 30 20:30:32 2026`;
  `xz -dc` round-trip verified.

### Added

- Preserved original prebuilt unchanged as
  `Litex/sipeed_tang_primer_20k_legacy.fs.xz`: 278,848 bytes, SHA-256
  `966f3315c509b67a8008df3c90d235338bd0d50aea7c85094c26439300192989`;
  decompressed raw `.fs` SHA-256
  `2341e85b275d8d9d16b9d52e128d04f81e9eeadf23c105d3719a7f19ef28f23f`,
  7,261,990 bytes (V1.9.10.02, UserCode `0x0000AED5`).
- `Litex/sipeed_tang_primer_20k/src/VexRiscv.LICENSE` (MIT license text
  for the generated VexRiscv core).
- `Litex/README.md`, `Litex/Development notes.md`, `Litex/CHANGELOG.md`
  (SPDX CC-BY-SA-4.0).
- Workspace scripts under `scripts/litex/` (`build.tcl`, `run_build.sh`,
  `package_fs_xz.sh`, `capture_uart.py`) and hardware/build logs under
  workspace `logs/`.

### Verified

- Build (Gowin EDA V1.9.12.04 (89079), final logs
  `logs/litex_final_build_sdcnew_20261230.log` and
  `logs/litex_final_pnr_sdcnew_20261230.log`): 0 errors, 0 PnR
  warnings/errors, 0 setup/hold violations (28,980 paths / 9,894
  endpoints); synthesis warnings only 99 `EX3780` + 8 `EX3791` in the
  generated SoC; worst setup slack +3.765 ns, hold +0.319 ns, recovery
  +18.393 ns, removal +1.462 ns, min pulse width +8.654 ns; Fmax clk27
  219.439 MHz @ 27 MHz, sys2x_clk 2016.128 MHz @ 96 MHz, sys_clk
  58.587 MHz @ 48 MHz.
- Resources: Logic 6490/20736 (6082 LUT/ALU/ROM16 + 68 SSRAM), Register
  3208/16173, BSRAM 46/46 (21 SP, 9 SDPB, 16 pROM; SRAM SP blocks
  `WRITE_MODE=2'b10`), DSP 4/24, I/O 62/207 (59 I/O buffers), IOLOGIC
  61/207 (16 IODES, 25+20 OSER, 25 IODELAY).
- Hardware SRAM Program only (no Flash/SD), FT2CH location 13041,
  GW2A-18C, UserCode `0x0000826C`, Status `0x00006020`; two independent
  clean legacy-primed loads both reached `Memtest OK` (2 MiB), `Memspeed`
  (11.7 / 19.2 MiB/s), `Booting from serial` timeout and `litex>` prompt
  with BIOS CRC `f683bc30`, Read leveling `m0/m1 b02 delays: 01+-00`;
  interactive `help` command verified. Logs:
  `logs/litex_final_uart_run1.bin/.txt`,
  `logs/litex_final_uart_run2.bin/.txt`,
  `logs/litex_final_uart_help.bin/.txt`,
  `logs/litex_final_sram_run1_program_20261230_203102.log`,
  `logs/litex_final_sram_run2_program_20261230_203238.log`.
- Hardware boot failure investigation preserved:
  `logs/litex_iso_pristine_bad_uart.bin`,
  `logs/litex_iso_netlist_wm10_uart.bin`,
  `logs/litex_iso_netlist_wm10_pnr2_20261230.log` (netlist-only
  `WRITE_MODE` 01 -> 10 fix). Legacy V1.9.10.02 prebuilt verified by
  earlier hardware boot capture and byte-identical xz round-trip.
