<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# UART - UART_HELLO demo

A small RTL-only UART demo for the Sipeed Tang Primer 20K (`GW2A-18C` /
`GW2A-LV18PG256C8/I7`). It sends a UTF-8 greeting over the 115200 8N1
UART approximately once per second and echoes bytes received from the
host, using a 64-byte transmit FIFO so RX echo takes priority over the
periodic message. No vendor IP cores are used.

## Main features

- 27 MHz board clock (`H11`) with a 115200 8N1 UART transmitter and
  receiver implemented in plain Verilog.
- Periodic 17-byte UTF-8 message:
  `\r\n你好  GOWIN\r\n` (hex
  `0D 0A E4 BD A0 E5 A5 BD 20 20 47 4F 57 49 4E 0D 0A`),
  approximately every 1 second (`SEND_DELAY=1`).
- RX echo into the transmit path with priority over the periodic message
  (`rx_data_valid && !fifo_full` wins over the string loader); a 64-byte
  synchronous FIFO (`FIFO_DEPTH=64`) buffers transmit bytes.
- Active-low asynchronous reset on the board reset button (`T10`), and
  Dock/BL702 USB-UART bridge pins `uart_tx` (`M11`) / `uart_rx` (`T13`).
- Recommended prebuilt: `UART_HELLO/uart_Hello.fs.xz` built with pinned
  **Gowin EDA V1.9.12.04 (89079)**, UserCode `0x0000B073`, zero errors,
  zero synthesis warnings and zero setup/hold violations.
- Legacy prebuilt preserved unchanged as
  `UART_HELLO/uart_Hello_legacy.fs.xz` (original V1.9.12.01 build,
  UserCode `0x0000903C`).

Target board: Tang Primer 20K core board with Dock/carrier board and a
host serial connection to the UART pins (`M11`/`T13`, 115200 8N1).

## Directory structure

```
| -- README.md, Development notes.md, CHANGELOG.md
| -- UART_HELLO
     | -- uart.gprj                         --> Gowin project (top: uart_top)
     | -- uart_Hello.fs.xz                   --> recommended prebuilt (V1.9.12.04)
     | -- uart_Hello_legacy.fs.xz            --> original prebuilt (V1.9.12.01)
     | -- impl
     |    | -- uart_process_config.json      --> process configuration
     | -- src
          | -- uart_top.v                    --> top: periodic string + FIFO + RX/TX wiring
          | -- uart_tx.v                     --> 115200 8N1 UART transmitter
          | -- uart_rx.v                     --> 115200 8N1 UART receiver
          | -- sync_fifo.v                   --> synchronous FIFO (8-bit x 64)
          | -- uart_Hello.cst                --> pins and IO standards
          | -- uart_Hello.sdc                --> 27 MHz clock constraint
```

Workspace build/programming scripts (outside the example repository) are
in `scripts/uart/`: `build.tcl`, `run_build.sh`, `package_fs_xz.sh`, and
`board_sram_program.sh`.

## Getting started

- Vendor build toolchain: **Gowin EDA V1.9.12.04 (89079)** — build with
  GowinSynthesis and Place & Route, and program with Gowin Programmer.
  The project was verified with the pinned `gw_sh` CLI flow.
- Open `UART/UART_HELLO/uart.gprj` in Gowin EDA, build the project (top
  `uart_top`), and download the resulting bitstream to **SRAM**.
- Alternatively decompress the prebuilt:
  `xz -dc UART_HELLO/uart_Hello.fs.xz > uart_Hello.fs` and load it to
  **SRAM** with Gowin Programmer. SRAM load is sufficient for testing; do
  not write Flash/SD unless intended.
- Connect a 3.3 V USB-UART adapter to `uart_tx` (`M11`, FPGA TX) / `uart_rx`
  (`T13`, FPGA RX) with common ground, or use the Dock serial connection,
  and open the port at **115200 8N1**, no flow control.
- Rebuild from the workspace with `scripts/uart/run_build.sh` and repackage
  with `scripts/uart/package_fs_xz.sh`. SRAM-load a built `.fs` with
  `scripts/uart/board_sram_program.sh <file.fs> [prefix]` (SRAM only).

## How to use

Open the serial port at 115200 8N1 and reset/power the board. You should
see the greeting repeated roughly once per second:

```text
\r\n你好  GOWIN\r\n
\r\n你好  GOWIN\r\n
```

Type or send bytes from the host; the FPGA echoes them back through the
same UART (echo bytes have priority over the periodic string):

```bash
python3 - <<'PY'
import serial  # or any 115200 8N1 serial terminal
s = serial.Serial("/dev/ttyUSB0", 115200, timeout=1)
s.write(b"ECHO-TEST-123\r\n")
print(s.read(64))
s.close()
PY
```

The sample in the workspace logs uses a raw 115200 8N1 capture: four
periodic messages were received at ~1.0 s spacing and two host echo
strings (`ECHO-TEST-123\r\n`, `abcXYZ\r\n`) returned intact.

## Pins and controls

| Signal | Pin | Standard | Description |
| ------ | --- | -------- | ----------- |
| `clk` | `H11` | LVCMOS25, bank 0 at 2.5 V | 27 MHz board oscillator |
| `rst_n` | `T10` | LVCMOS33, bank 3 at 3.3 V | Reset button `S0` (active-low); dual-purpose pin enabled as regular IO via `SSPI=true` |
| `uart_tx` | `M11` | LVCMOS33, bank 2 at 3.3 V, pull-up | FPGA TX, 115200 8N1 |
| `uart_rx` | `T13` | LVCMOS33, bank 2 at 3.3 V | FPGA RX, 115200 8N1 |

LEDs/buttons other than reset are not used. See
[Development notes.md](./Development%20notes.md) for the baseline audit,
constraint fix details, build evidence and hardware logs.

## Notes and limitations

- The RTL parameters in `uart_top` are `SEND_DELAY=1` second,
  `FIFO_DEPTH=64`, `CLK_FRE=27` (MHz) and `BAUD_RATE=115200`; the TX/RX
  modules are instantiated with the top-level `CLK_FRE`/`BAUD_RATE`, so
  the baud divider matches the 27 MHz board clock.
- The original prebuilt (`V1.9.12.01`, UserCode `0x0000903C`) is preserved
  as `uart_Hello_legacy.fs.xz` and is byte-identical to the original
  tracked `.fs.xz`. The refreshed recommended prebuilt is
  `uart_Hello.fs.xz` (`V1.9.12.04`, UserCode `0x0000B073`).
- Hardware verification used SRAM programming only; no Flash/SD writes.
- See [CHANGELOG.md](./CHANGELOG.md) for dated changes and verification
  records.
