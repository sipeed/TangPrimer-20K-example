<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# DDR-test - a DDR3 read & write test demo for Sipeed Tang Primer 20K

This project is a DDR3 memory test firmware for the Gowin **GW2A-LV18PG256C8/I7**
(Tang Primer 20K core board). It initializes the onboard DDR3 SDRAM, detects the
installed DDR3 size, performs two-stage LFSR-based fill/check passes, and
reports the test progress and result over UART at **115200 baud, 8N1**. The
source project keeps its original directory name `LicheeTang20K_DDR_Test`.

# Main features

- Initializes the Gowin DDR3 Memory Interface IP at DDR3-800 (400 MHz memory
  clock, 1:4 clock ratio, 16-bit DQ).
- Detects the installed DDR3 capacity (`DDR Size: 1G` or `2G`) by checking
  address aliasing.
- Performs two fill/check stages across the whole DDR3 capacity using a
  128-bit LFSR pattern, and reports mismatches immediately.
- Prints test status and final result over UART (`uart_txp` on pin M11),
  115200 baud, 8 data bits, no parity, 1 stop bit.
- Performs an automatic reset every 100 seconds, restarting the test cycle.

Target board: Sipeed Tang Primer 20K, **GW2A-LV18PG256C8/I7** (GW2A-18C,
PBGA256), 27 MHz board clock on `H11`, 1 Gbit DDR3 SDRAM
(H5TQ1G63EFR-PBC, 64M x16) on the core board. The test detects this board as
`DDR Size: 1G`.

## Directory structure

```
| -- README.md                              --> this document
| -- CHANGELOG.md                           --> change history
| -- LicheeTang20K_DDR_Test
     | -- ddr3_ref_design.gprj              --> Gowin project
     | -- ddr3_ref_design.fs.xz             --> prebuilt bitstream (xz compressed)
     | -- LICENSE                            --> license file
     | -- impl
     |    | -- ddr3_ref_design_process_config.json --> process configuration
     | -- src
          | -- ddr3_syn_top.v               --> top module
          | -- tester.v                     --> DDR3 test state machine + UART print
          | -- print.v                      --> print queue/task (included by tester.v)
          | -- uart_tx_V2.v                 --> UART transmitter (115200, 27 MHz)
          | -- ddr3.cst                     --> pin constraints
          | -- ddr3.sdc                     --> timing constraints (27/100/400 MHz clocks)
          | -- ddr3_memory_interface
          |    | -- ddr3_memory_interface.ipc --> IP metadata
          |    | -- ddr3_memory_interface.v   --> Gowin DDR3 Memory Interface IP
          | -- gowin_rpll
               | -- gowin_rpll.ipc          --> rPLL metadata
               | -- gowin_rpll.mod          --> rPLL configuration source
               | -- gowin_rpll.v            --> rPLL IP wrapper (27 -> 400 MHz)
```

## Getting started

Please confirm the following conditions:

- Vendor build toolchain: **Gowin EDA V1.9.12.04 (89079)** — GowinSynthesis
  (synthesis), Gowin Place & Route / bitstream generation, and Gowin
  Programmer; the project was built with the pinned `gw_sh` CLI flow. The
  project is not verified with older tool/IP versions after the IP update.
- Sipeed Tang Primer 20K core board (GW2A-LV18PG256C8/I7) with the Dock board
  (for the onboard BL702 USB-UART) or an external USB-UART connected to the
  FPGA UART pins.
- USB data cable to connect the board to the PC.

## How to use

- Open `LicheeTang20K_DDR_Test/ddr3_ref_design.gprj` in Gowin EDA
  V1.9.12.04 (89079), build the project, and download the resulting bitstream
  to SRAM.
- Alternatively, use the prebuilt `ddr3_ref_design.fs.xz`: decompress it with
  `xz -d ddr3_ref_design.fs.xz` and load the resulting `.fs` to SRAM with the
  Gowin Programmer (the prebuilt file was verified on hardware via SRAM load;
  do not use Flash programming unless intended).
- Connect the UART at **115200 baud, 8N1**:
  - Onboard Dock BL702: FPGA `uart_txp` (`M11`) connects to `BL702_UART1_RX`;
    open the corresponding USB serial port (e.g. `/dev/ttyUSB*` / COM port of
    the Dock debugger).
  - External FT2232H / USB-UART: connect its RX to FPGA `M11` (and GND), then
    open the port at 115200 8N1.
- The test starts automatically after configuration. At power-up it prints
  `Perform Reset` / `Auto Reset Every 100s`, then waits for DDR3 calibration
  (`Init Complete`), detects the DDR3 size, and runs the fill/check stages.

Expected output (captured from a Tang Primer 20K with 1 Gbit DDR3):

```
Perform Reset
Auto Reset Every 100s
Init Complete
DDR Size: 1G
Begin to Fill
Fill Stage 1 Finished
Begin to Check Stage 1
Check Stage 1 Finished without Mismatch
Begin to Fill Stage 2
Fill Stage 2 Finished
Begin to Check Stage 2
Check Stage 2 Finished without Mismatch
Test Finished
```

The test automatically resets after about 100 seconds and repeats the cycle.
The fill and check rate is limited by the LFSR (about 12 MB/s); each
fill/check stage takes about 11 s for the 1 Gbit board (about 22 s for a 2 Gbit
variant).

## Pins & controls

| Signal / Function | Pin / Value | Description |
| ----------------- | ----------- | ----------- |
| `clk` | `H11` | 27 MHz board oscillator |
| `uart_txp` | `M11` | UART TX, 115200 baud, 8N1, LVCMOS33 |
| DDR3 pins | see `src/ddr3.cst` | SSTL15 / SSTL15D, BANK_VCCIO = 1.5 V |
| Auto reset | 100 s | Internal timer resets the test every 100 s |
| LEDs / buttons | none | No LED or button is used by this demo |

## Development notes

See [`CHANGELOG.md`](./CHANGELOG.md) for the change history and verification
summary.

- The DDR3 Memory Interface IP was regenerated with the pinned Gowin EDA
  **V1.9.12.04 (89079)** for `GW2A-LV18PG256C8/I7` (`gw2a18c-011`). The
  regenerated IP is the official **DDR3_Deprecated 4.1** variant (400 MHz,
  1:4 clock ratio, DQ 16 / DRAM 16, `app_burst_number` interface), produced
  from the V1.9.12.04 `ipcore/DDR3_Deprecated/data/ddr3_1_4` templates through
  the pinned `GowinSynthesis` flow. The newer DDR3 6.1 IP was evaluated but
  failed `init_calib_complete` at 400 MHz on this GW2A board; the 4.1 IP
  preserves the original DDR3-800 operation and the existing test logic.
- `gowin_rpll.v` was regenerated with the V1.9.12.04 `GowinModGen` legacy
  `.mod` flow (27 MHz input -> 400 MHz requested; actual 398.25 MHz, same
  PLL divider settings as the original project).
- `src/ddr3_syn_top.v` now connects the IP `O_ddr_cs_n` output to `ddr_cs`
  (previously `ddr_cs` was tied to 0 and the IP output used an undeclared
  implicit net). This also removes the synthesis undeclared-symbol warning.
- The stale old-IDE `ddr3_memory_interface.vo` post-PnR model sibling (not
  listed in the `.gprj` file list) was removed; the project builds from
  `ddr3_memory_interface.v`.
- Build verified with the vendor toolchain **Gowin EDA V1.9.12.04 (89079)**
  (`run all` = GowinSynthesis + Gowin Place & Route via pinned `gw_sh`):
  0 errors, 0 synthesis warnings, 0 setup/hold violations; timing and resource
  details are recorded in the workspace worklog.
- The generated DDR3 IP wrapper header's comment-only source index table uses
  generic `ipcore/DDR3_Deprecated/...` paths (the local build-machine install
  prefix was removed); this does not affect synthesis or the bitstream.
- The two baseline synthesis warnings in the UART/print RTL were fixed:
  - `uart_tx_V2.v`: `tx_clkcnt <= tx_clkcnt + 10'd1;` uses a sized increment
    matching the 10-bit counter (removes EX3791 11->10 expression truncation;
    counter range/wrap behavior is unchanged).
  - `print.v`: the `STR` branch of `int_print` also assigns
    `print_length <= 7'd0;` (removes EX1998 undriven `print_length[6]`;
    `print_length` is only consumed by the HEX conversion state, so the
    STR-only callers are unaffected and HEX behavior is preserved).
  - The resulting `.bin` is byte-identical to the pre-fix build.

The DDR3 interface uses Gowin's DDR3 Memory Interface IP, which is intended
for use with the Gowin FPGA Designer. The original project notes also mention
an open-source `slowDDR3` branch with a slower interface; this port keeps the
Gowin IP implementation running at DDR3-800.

## License

Documentation in this directory is provided under CC-BY-SA-4.0 (see the
SPDX header at the top of this file and `CHANGELOG.md`). The original
DDR-test source is under the BSD 3-Clause License in
[`LicheeTang20K_DDR_Test/LICENSE`](./LicheeTang20K_DDR_Test/LICENSE);
Gowin-generated vendor IP retains Gowin's terms.
