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
| -- Development notes.md                   --> detailed technical notes and verification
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

See [`Development notes.md`](./Development%20notes.md) for detailed IP
regeneration, RTL/constraint/config rationale, simulation and build evidence,
and hardware verification notes. See [`CHANGELOG.md`](./CHANGELOG.md) for the
dated change record.

## License

Documentation in this directory is provided under CC-BY-SA-4.0 (see the
SPDX header at the top of this file and `CHANGELOG.md`). The original
DDR-test source is under the BSD 3-Clause License in
[`LicheeTang20K_DDR_Test/LICENSE`](./LicheeTang20K_DDR_Test/LICENSE);
Gowin-generated vendor IP retains Gowin's terms.
