<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# TangPrimer-20K-example

---

- IDE 基础使用步骤:[点我](https://wiki.sipeed.com/hardware/zh/tang/tang-primer-20k/examples/led.html)
- IDE Instructions:[Click me](https://wiki.sipeed.com/hardware/en/tang/tang-primer-20k/examples/led.html)

---

- [TangPrimer-20K-example](#tangprimer-20k-example)
  - [Note](#note)
    - [Error code:RP2017](#error-coderp2017)
  - [Repository conventions](#repository-conventions)
  - [Examples](#examples)
    - [Lite-bottom\_test\_project](#lite-bottom_test_project)
    - [DDR-Test](#ddr-test)
    - [SPI\_lcd](#spi_lcd)
    - [RGB\_lcd](#rgb_lcd)
    - [Cam2HDMI](#cam2hdmi)
    - [HDMI](#hdmi)
    - [Cam2lcd](#cam2lcd)
    - [Micarray](#micarray)
    - [rocket](#rocket)
    - [LiteX](#litex)
    - [WS2812](#ws2812)
    - [USB](#usb)
    - [UART](#uart)
    - [PT8211 (Stereo Audio)](#pt8211-stereo-audio)
    - [Ethernet](#ethernet)
  - [Tang Primer 20K Dock pin constrain](#tang-primer-20k-dock-pin-constrain)
    - [Clk pin](#clk-pin)
    - [Reset pin](#reset-pin)
    - [RGB LCD](#rgb-lcd)
    - [Camera](#camera)
    - [USB](#usb-1)
    - [Ethernet](#ethernet)
    - [DDR](#ddr)
    - [SPI LCD](#spi-lcd)
    - [UART](#uart-1)
    - [SD card/SDIO](#sd-cardsdio)
    - [Audio DAC](#audio-dac)

## Note

### Error code:RP2017

When you meet error code `PR2017`, just enable corresponding IO as regular IO.

![rp2017](./.assets/rp2017.png)

Click `Project` in top menu bar and choose `Configuration`, then enable the corresponding Dual Purpose Pin to deal with this error.

## Repository conventions

- **Target hardware**: Sipeed Tang Primer 20K core board
  (`GW2A-LV18PG256C8/I7`, GW2A-18C, PBGA256) with Dock/carrier board as
  required by each demo.
- **Toolchain**: the refreshed demos are built and verified with pinned
  **Gowin EDA V1.9.12.04 (89079)**. Upstream baseline demos (`USB`,
  `SPI_lcd`, `Lite-bottom_test_project`, `rocket`) keep their
  original project files and preserved prebuilt bitstreams; they are
  clearly marked as upstream baseline and were not rebuilt with V1.9.12.04.
- **Prebuilt bitstreams**: all tracked prebuilt bitstreams use `.fs.xz`
  compression (raw `.fs` files are not tracked). Decompress with
  `xz -dc <name>.fs.xz > <name>.fs` and load the resulting `.fs` to
  **SRAM** with Gowin Programmer for testing; do not write Flash/SD unless
  intended. `*_legacy.fs.xz` files preserve original/upstream bitstreams
  for comparison or rollback.
- **Refresh status at a glance**: refreshed/verified demos are
  [DDR-test](./DDR-test/README.md), [WS2812](./WS2812/README.md),
  [Cam2HDMI](./Cam2HDMI/README.md), [Cam2lcd](./Cam2lcd/README.md),
  [RGB_lcd](./RGB_lcd/README.md), [HDMI](./HDMI/README.md),
  [Micarray](./Micarray/README.md), [PT8211](./PT8211/README.md),
  [Ethernet/verilog_UDP](./Ethernet/verilog_UDP/README.md),
  [Ethernet/rv32_tcp](./Ethernet/rv32_tcp/README.md),
  [UART](./UART/README.md) and [LiteX](./Litex/README.md). Each has a
  `README.md`, `Development notes.md` and `CHANGELOG.md` with build and
  hardware verification records.
- **Workspace helper scripts/logs**: several docs mention scripts under
  `scripts/...` (for example `scripts/uart/` or `scripts/ethernet/`) or
  hardware logs under `logs/...`. Those are maintainer workspace automation
  and evidence outside this example repository; every project can be
  opened, built and programmed directly with Gowin EDA, and the demo
  READMEs describe that standard flow.

## Examples

### [Lite-bottom_test_project](./Lite-bottom_test_project/README.md)

This is the factory-test project for testing the Lite-bottom and core
board, combining the DDR3 memory test with another demo that toggles all
usable IOs (`test_board/bottom_board_test.gprj`, top `top`). No prebuilt
bitstream is tracked for this upstream baseline demo; see
[Lite-bottom_test_project/README.md](./Lite-bottom_test_project/README.md).

### [DDR-Test](./DDR-test/README.md)

Thanks [ZiyangYE](https://github.com/ZiyangYE) providing this example.

DDR3 memory test for Tang Primer 20K (GW2A-LV18PG256C8/I7), with DDR3 size
detection, two-stage LFSR fill/check and UART result output at 115200 8N1
(`uart_txp` on `M11`). The vendor IP and source were refreshed with **Gowin
EDA V1.9.12.04 (89079)**; the prebuilt bitstream is
[`ddr3_ref_design.fs.xz`](./DDR-test/LicheeTang20K_DDR_Test/ddr3_ref_design.fs.xz).
See [DDR-test/README.md](./DDR-test/README.md) for usage, expected UART
output and pin constraints, and
[Development notes.md](./DDR-test/Development%20notes.md) /
[CHANGELOG.md](./DDR-test/CHANGELOG.md) for technical and change history.

### [SPI_lcd](./SPI_lcd/README.md)

This is an example driving a 1.14 inch SPI LCD (ST7789-style 240 x 135
init sequence and three horizontal RGB565 color bands). The upstream
project `spi_lcd/lcd114_test.gprj` (top `lcd114_test`) and preserved
prebuilt [`lcd114_test.fs.xz`](./SPI_lcd/spi_lcd/lcd114_test.fs.xz) are in
`SPI_lcd/`; see [SPI_lcd/README.md](./SPI_lcd/README.md) for pins and
usage.

![spi_lcd](./.assets/spi_lcd.jpg)

### [RGB_lcd](./RGB_lcd/README.md)

Screen datasheet: [Click me](https://dl.sipeed.com/shareURL/TANG/Nano%209K/6_Chip_Manual/EN/LCD_Datasheet)

Cross colorbar on the screen.

| 480x272_4.3inch_lcd                         | 800x480_5inch_lcd                           |
| ------------------------------------------- | ------------------------------------------- |
| ![lcd_4_3_inch](./.assets/lcd_4_3_inch.jpg) | ![lcd_5_0_inch](./.assets/lcd_5_0_inch.jpg) |

Colorbar on screen

| rgb_lcd_4.3inch_colorbar                                    | rgb_lcd_5inch_colorbar                                  |
| ----------------------------------------------------------- | ------------------------------------------------------- |
| ![lcd_4.3inch_colorbar](./.assets/lcd_4.3inch_colorbar.jpg) | ![lcd_5inch_colorbar](./.assets/lcd_5inch_colorbar.jpg) |

Refreshed with **Gowin EDA V1.9.12.04 (89079)**: four rPLL wrappers
regenerated with pinned `GowinModGen`, explicit `lcd.sdc` clock constraints
added, process configs fixed, and 5" colorbar `rst_n`/LVCMOS33/CDC issues
fixed. Recommended `.fs.xz` prebuilts (SRAM-loadable after `xz -d`; original
V1.9.8.07/V1.9.8.09 prebuilts preserved separately as `*_legacy.fs.xz`):

| Project | Display | Recommended prebuilt | Preserved legacy |
| --- | --- | --- | --- |
| `480x272_4.3inch_lcd` | 480x272 (4.3") | [`lcd_test.fs.xz`](./RGB_lcd/480x272_4.3inch_lcd/lcd_test.fs.xz) | [`lcd_test_legacy.fs.xz`](./RGB_lcd/480x272_4.3inch_lcd/lcd_test_legacy.fs.xz) |
| `800x480_5inch_lcd` | 800x480 (5") | [`lcd_test.fs.xz`](./RGB_lcd/800x480_5inch_lcd/lcd_test.fs.xz) | [`lcd_test_legacy.fs.xz`](./RGB_lcd/800x480_5inch_lcd/lcd_test_legacy.fs.xz) |
| `rgb_lcd_4.3inch_colorbar` | 480x272 (4.3") | [`fpga_project_14.fs.xz`](./RGB_lcd/rgb_lcd_4.3inch_colorbar/fpga_project_14.fs.xz) | [`fpga_project_14_legacy.fs.xz`](./RGB_lcd/rgb_lcd_4.3inch_colorbar/fpga_project_14_legacy.fs.xz) |
| `rgb_lcd_5inch_colorbar` | 800x480 (5") | [`rgb_lcd.fs.xz`](./RGB_lcd/rgb_lcd_5inch_colorbar/rgb_lcd.fs.xz) | [`rgb_lcd_legacy.fs.xz`](./RGB_lcd/rgb_lcd_5inch_colorbar/rgb_lcd_legacy.fs.xz) |

See [RGB_lcd/README.md](./RGB_lcd/README.md),
[Development notes.md](./RGB_lcd/Development%20notes.md) and
[CHANGELOG.md](./RGB_lcd/CHANGELOG.md).

### [Cam2HDMI](./Cam2HDMI/README.md)

OV5640 camera capture to 1280x720 HDMI output using a DDR3 triple frame
buffer, OV5640 SCCB initialization and a Gowin DVI_TX/TMDS transmitter.
Refreshed with **Gowin EDA V1.9.12.04 (89079)**; the OV5640 is configured for
1280x720 30 fps capture with 1x pad drive for DVP signal integrity and lower
sensor heating while the frame buffer drives 60 Hz HDMI. See
[README.md](./Cam2HDMI/README.md),
[Development notes.md](./Cam2HDMI/Development%20notes.md),
[CHANGELOG.md](./Cam2HDMI/CHANGELOG.md) and the recommended prebuilt
[`OV5640_HDMI720P.fs.xz`](./Cam2HDMI/OV5640_HDMI720P_DDR3/OV5640_HDMI720P.fs.xz);
the original 60 fps/4x-drive prebuilt is preserved separately as
[`OV5640_HDMI720P_60fps_legacy.fs.xz`](./Cam2HDMI/OV5640_HDMI720P_DDR3/OV5640_HDMI720P_60fps_legacy.fs.xz)
for comparison/rollback (clean image but higher sensor heat).

### [HDMI](./HDMI/README.md)

Standalone 1280x720p60 HDMI/TMDS test-pattern demo (no camera or DDR3),
using the Gowin DVI_TX 3.0 transmitter and a regenerated `TMDS_rPLL`
(27 MHz -> 371.25 MHz serial clock -> 74.25 MHz pixel clock). Four patterns
advance every ~4.27 s: color bars, red net grid, gray gradient and single
green. Refreshed with **Gowin EDA V1.9.12.04 (89079)** with explicit
generated-clock SDC constraints, fixed IO standards/process config, and
stale `.vo`/local path cleanup. Recommended prebuilt
[`dk_video.fs.xz`](./HDMI/dk_video.fs.xz) (UserCode `0x0000DB22`) and
preserved original
[`dk_video_legacy.fs.xz`](./HDMI/dk_video_legacy.fs.xz). See
[HDMI/README.md](./HDMI/README.md),
[Development notes.md](./HDMI/Development%20notes.md) and
[CHANGELOG.md](./HDMI/CHANGELOG.md).

### [Cam2lcd](./Cam2lcd/README.md)

There are 4 projects, their name rules are as followings:

| Folder name        | Camera | Screen resolution | Frame storage | Recommended prebuilt |
| ------------------ | ------ | ----------------- | ------------- | -------------------- |
| OV5640_LCD480_DDR3 | OV5640 | 480x272           | DDR3          | [`OV5640_LCD480_DDR3.fs.xz`](./Cam2lcd/OV5640_LCD480_DDR3/OV5640_LCD480_DDR3.fs.xz) |
| OV5640_LCD800_DDR3 | OV5640 | 800x480           | DDR3          | [`OV5640_LCD800_DDR3.fs.xz`](./Cam2lcd/OV5640_LCD800_DDR3/OV5640_LCD800_DDR3.fs.xz) |
| OV5640_LCD480_FIFO | OV5640 | 480x272           | FIFO          | [`ov5640_480272.fs.xz`](./Cam2lcd/OV5640_LCD480_FIFO/ov5640_480272.fs.xz) |
| OV5640_LCD800_FIFO | OV5640 | 800x480           | FIFO          | [`ov5640_800480.fs.xz`](./Cam2lcd/OV5640_LCD800_FIFO/ov5640_800480.fs.xz) |

Refreshed with **Gowin EDA V1.9.12.04 (89079)**: DDR3_Deprecated 4.1 at
400 MHz, corrected 800x480 DDR3 display timing, and a unified top-level
`CAMERA_60FPS` mode parameter across all four projects. Default `0` = 30Hz
bundle (OV5640 30 fps, 1x drive, LCD ~30 Hz); `1` = 60Hz bundle (OV5640
60 fps, 3x drive, LCD ~60 Hz). Recommended prebuilts use default 30Hz bundle
(1x drive, lower heat). Switching to `CAMERA_60FPS=1` binds 60 fps + 3x
drive + 60 Hz LCD; **3x drive can cause significant OV5640 heating/high
temperature**, so use 30Hz/1x default for thermal safety and monitor
temperature in 60Hz mode. LEDs are active-low and on/blinking in normal
state (off = fault/reset). Prebuilt `.fs.xz` archives can be decompressed with
`xz -d` and loaded to SRAM; press `S0` (`rst_n`, `T10`) to reset if needed. The original V1.9.8.01 baseline
prebuilts are preserved separately as `*_legacy.fs.xz` for
comparison/rollback only. See
[Cam2lcd/README.md](./Cam2lcd/README.md),
[Development notes.md](./Cam2lcd/Development%20notes.md) and
[CHANGELOG.md](./Cam2lcd/CHANGELOG.md) for details.

![cam2lcd](./.assets/cam2lcd.jpg)

### [Micarray](./Micarray/README.md)

SK9822 RGB LED chain demo (`SK9822_RGB_LED/SK9822.gprj`, top `top`): drives
the chain from `sk9822_ck` (`P9`) / `sk9822_da` (`T9`) with a continuously
shifting color from the 27 MHz clock. Refreshed with **Gowin EDA V1.9.12.04
(89079)**: lint/timing fixes, SDC clock constraints (27 MHz `clk` plus
divided `clk_slow`), board-bank CST alignment, authoritative process
configuration, and clean build (0 warnings/0 violations). Hardware-verified
(simulation PASS + SRAM Program + user-confirmed SK9822 chain output).
Recommended prebuilt [`SK9822.fs.xz`](./Micarray/SK9822_RGB_LED/SK9822.fs.xz)
(UserCode `0x00001BC3`); preserved upstream prebuilt
[`SK9822_legacy.fs.xz`](./Micarray/SK9822_RGB_LED/SK9822_legacy.fs.xz)
(V1.9.8.07 Education, UserCode `0x00004A05`). See
[Micarray/README.md](./Micarray/README.md),
[Development notes.md](./Micarray/Development%20notes.md) and
[CHANGELOG.md](./Micarray/CHANGELOG.md).

### [rocket](./rocket/README.md)

This runs a `rv32ic` rocket core with a UART peripheral attached. This
example system outputs `A` via UART infinitely. The prebuilt
[`openrigil-uart-wrapper-reset.fs.xz`](./rocket/openrigil-uart-wrapper-reset.fs.xz)
is preserved in `rocket/` (decompress with `xz -dc` before programming);
there is no `.gprj` project in the repository (see
[rocket/README.md](./rocket/README.md) for the upstream RTL/Yosys/PnR flow).

### [LiteX](./Litex/README.md)

Generated LiteX SoC (`sipeed_tang_primer_20k`, LiteX git sha1 `64cf925b3`):
VexRiscv RV32 CPU at 48 MHz, 128 KiB BootROM with LiteX BIOS, 8 KiB SRAM,
8 KiB L2 cache, 128 MiB DDR3 (GW2DDRPHY), 115200 8N1 UART on `M11`/`T13`,
six LEDs and five buttons. Refreshed with **Gowin EDA V1.9.12.04 (89079)**:
corrected CST IO standards/banks, generated-clock/SDC constraints, a
Gowin V1.9.12.04 BSRAM write-mode workaround in the 8 KiB SRAM, and
VexRiscv lint cleanup. The prebuilt boots the BIOS (CRC `f683bc30`), passes
the 2 MiB DDR3 memtest and reaches the `litex>` console on hardware (SRAM
Program only).

- Demo documentation: [Litex/README.md](./Litex/README.md)
- Development notes: [Litex/Development notes.md](./Litex/Development%20notes.md)
- Changelog: [Litex/CHANGELOG.md](./Litex/CHANGELOG.md)
- Recommended prebuilt:
  [`sipeed_tang_primer_20k.fs.xz`](./Litex/sipeed_tang_primer_20k.fs.xz)
  (Gowin EDA V1.9.12.04 (89079), UserCode `0x0000826C`)
- Legacy prebuilt preserved:
  [`sipeed_tang_primer_20k_legacy.fs.xz`](./Litex/sipeed_tang_primer_20k_legacy.fs.xz)
  (original V1.9.10.02 build, UserCode `0x0000AED5`).

### [WS2812](./WS2812/README.md)

Smooth HSV hue-rotating gradient for the onboard WS2812 LED, with fixed-point
HSV->RGB (hue 0..359, S=200, V=30, 10 fps) and deterministic WS2812 timing on
27 MHz (`clk` H11, `WS2812` T9). Refreshed with **Gowin EDA V1.9.12.04
(89079)**; see [README.md](./WS2812/README.md),
[Development notes.md](./WS2812/Development%20notes.md),
[CHANGELOG.md](./WS2812/CHANGELOG.md) and the prebuilt
[`WS2812.fs.xz`](./WS2812/WS2812.fs.xz).

### [USB](./USB/Readme.md)

USB3317 ULPI Hi-Speed USB serial demo based on LUNA
(`usb_serial/usb_example.gprj`, top `top`). Preserved upstream prebuilt:
[`usb_example.fs.xz`](./USB/usb_serial/usb_example.fs.xz). See
[USB/Readme.md](./USB/Readme.md) for the upstream usage notes and
screenshots.

### UART

A demo of UART, set baudrate and open the onboard COM port to see the message.
It sends `\r\n你好  GOWIN\r\n` (UTF-8) at 115200 8N1 about once per second and
echoes received bytes back to the host.

- Demo documentation: [UART/README.md](./UART/README.md)
- Development notes: [UART/Development notes.md](./UART/Development%20notes.md)
- Changelog: [UART/CHANGELOG.md](./UART/CHANGELOG.md)
- Recommended prebuilt: [`uart_Hello.fs.xz`](./UART/UART_HELLO/uart_Hello.fs.xz)
  (Gowin EDA V1.9.12.04 (89079), UserCode `0x0000B073`)
- Legacy prebuilt preserved: [`uart_Hello_legacy.fs.xz`](./UART/UART_HELLO/uart_Hello_legacy.fs.xz)
  (original V1.9.12.01 build, UserCode `0x0000903C`)

![hello_gowin](./.assets/hello_gowin.png)

### PT8211 (Stereo Audio)

A demo driving the PT8211-S audio DAC on the Primer 20K Dock with a ROM-based
sine wave (`pt8211.gprj`, top `top`). Refreshed with **Gowin EDA V1.9.12.04
(89079)**: migrated from legacy `GW2A-18/gw2a18-002` to `GW2A-18C/gw2a18c-011`,
regenerated rPLL (27->6 MHz) and CLKDIV (/4->1.5 MHz) wrappers, fixed RTL
width warning, corrected reset pin `T3`->`T10`, aligned CST IO standards/banks
(H11 bank0 2.5 V, audio/LED bank1 2.5 V, T10 bank3 3.3 V), added SDC for
27 MHz/6 MHz/1.5 MHz clocks with 0 warnings / 0 timing violations. Follow-up
RTL update fixed WS polarity per PT8211 datasheet (WS high=left, low=right)
and added an alternating L/R fade envelope (`fade_pan.v`): left starts full
and right silent, right fades in while left fades out over ~1.02 s (~2.04 s
full left->right->left cycle), with top-level parameter `FADE_STEP_CYCLES`
(default 6000 at 1.5 MHz). Expected audio output is a full-scale ~366.21 Hz
pure sine tone that pans left/right with fade in/out continuously (LED blinks
at ~1 Hz). Recommended prebuilt
[`pt8211.fs.xz`](./PT8211/pt8211.fs.xz) (UserCode `0xF0BF`); preserved upstream
prebuilt [`pt8211_legacy.fs.xz`](./PT8211/pt8211_legacy.fs.xz) (V1.9.8.09,
UserCode `0x000064B0`). Hardware verification: direct-headphone playback on the
Dock audio jack confirmed audible output with both the legacy `0x64B0` image
and the refreshed `0xF0BF` image (user confirmed the alternating left/right
fade/panning, ~1.02 s/fade, ~2.04 s cycle). See [PT8211/README.md](./PT8211/README.md),
[Development notes.md](./PT8211/Development%20notes.md) and
[CHANGELOG.md](./PT8211/CHANGELOG.md). **Be careful of the volume — the
output can be loud.**

### Ethernet

- [verilog_UDP](./Ethernet/verilog_UDP/README.md) — UDP/ARP echo demo from
  [LAKKA](https://github.com/ZiyangYE)
  [verilog_UDP](https://github.com/ZiyangYE/verilog_UDP), restructured for
  readability and refreshed with **Gowin EDA V1.9.12.04 (89079)**. The FPGA
  IP/MAC are top-level parameters `IP_ADR` (default `192.168.15.14`) and
  `MAC_ADR` (default `06:00:AA:BB:0C:DD`) in `src/top.sv`. Recommended
  prebuilt [`udp_18k.fs.xz`](./Ethernet/verilog_UDP/udp_18k/udp_18k.fs.xz)
  (UserCode `0x00007491`) and preserved original
  [`udp_18k_legacy.fs.xz`](./Ethernet/verilog_UDP/udp_18k/udp_18k_legacy.fs.xz).
  Host test: [`udp_test.py`](./Ethernet/verilog_UDP/udp_test.py); quick
  usage: [`usage.md`](./Ethernet/verilog_UDP/usage.md); details:
  [README.md](./Ethernet/verilog_UDP/README.md),
  [Development notes.md](./Ethernet/verilog_UDP/Development%20notes.md),
  [CHANGELOG.md](./Ethernet/verilog_UDP/CHANGELOG.md).
- [rv32_tcp](./Ethernet/rv32_tcp/README.md) — new bare-metal RV32 VexRiscv +
  lwIP 2.2.1 + onboard DDR3 Ethernet demo with DHCP + AutoIP (`169.254.x.x`)
  fallback, ICMP ping, TCP echo (port 7), HTTP status page (port 80) and UDP
  echo (port 12345). Prebuilt
  [`rv32_tcp.fs.xz`](./Ethernet/rv32_tcp/rv32_tcp.fs.xz) built with Gowin EDA
  V1.9.12.04. See [Ethernet/README.md](./Ethernet/README.md) for both
  projects, [rv32_tcp/README.md](./Ethernet/rv32_tcp/README.md) for usage and
  [rv32_tcp/Development notes.md](./Ethernet/rv32_tcp/Development%20notes.md)
  for technical/verification details.

## Tang Primer 20K Dock pin constrain

### Clk pin

The clock pin on primer 20K is `H11`

### Reset pin

The reset pin on primer 20K is `T10`

### RGB LCD

| PORT     | IO     | Pin | PORT     | IO     | Pin |
| -------- | ------ | --- | -------- | ------ | --- |
| lcd_dclk | output | R9  | lcd_de   | output | E15 |
| lcd_hs   | output | A15 | lcd_vs   | output | D14 |
| lcd_r[0] | output | L9  | lcd_r[1] | output | N8  |
| lcd_r[2] | output | N9  | lcd_r[3] | output | N7  |
| lcd_r[4] | output | N6  | lcd_g[0] | output | D11 |
| lcd_g[1] | output | A11 | lcd_g[2] | output | B11 |
| lcd_g[3] | output | P7  | lcd_g[4] | output | R7  |
| lcd_g[5] | output | D10 | lcd_b[0] | output | B12 |
| lcd_b[1] | output | C12 | lcd_b[2] | output | B13 |
| lcd_b[3] | output | A14 | lcd_b[4] | output | B14 |

### Camera

| PORT       | IO     | Pin | PORT       | IO     | Pin |
| ---------- | ------ | --- | ---------- | ------ | --- |
| cmos_scl   | inout  | F14 | cmos_sda   | inout  | F16 |
| cmos_vsync | input  | G15 | cmos_href  | input  | G14 |
| cmos_pclk  | input  | F13 | cmos_xclk  | output | G12 |
| cmos_rst_n | output | L13 | cmos_pwdn  | output | C10 |
| cmos_db[0] | input  | T12 | cmos_db[1] | input  | T11 |
| cmos_db[2] | input  | P11 | cmos_db[3] | input  | R11 |
| cmos_db[4] | input  | M15 | cmos_db[5] | input  | M14 |
| cmos_db[6] | input  | J16 | cmos_db[7] | input  | J14 |

### USB

| PORT         | IO     | Pin | PORT         | IO     | Pin |
| ------------ | ------ | --- | ------------ | ------ | --- |
| ulpi_stp     | output | K11 | ulpi_rst     | output | F10 |
| ulpi_data[7] | inout  | R12 | ulpi_data[6] | inout  | P13 |
| ulpi_data[5] | inout  | R13 | ulpi_data[4] | inout  | T14 |
| ulpi_data[3] | inout  | H13 | ulpi_data[2] | inout  | J12 |
| ulpi_data[1] | inout  | H12 | ulpi_data[0] | inout  | G11 |
| ulpi_nxt     | input  | K13 | ulpi_dir     | input  | K12 |
| ulpi_clk     | input  | T15 | rst_n        | input  | T3  |

### Ethernet

| PORT           | IO     | Pin | PORT            | IO     | Pin |
| -------------- | ------ | --- | --------------- | ------ | --- |
| phyrst         | output | F10 | netrmii_clk50m  | input  | A9  |
| netrmii_txd[0] | output | D16 | netrmii_txd[1]  | output | E14 |
| netrmii_txen   | output | E16 | netrmii_rx_crs  | input  | M6  |
| netrmii_rxd[0] | input  | F15 | netrmii_rxd[1]  | input  | C9  |
| netrmii_mdc    | output | F14 | netrmii_mdio    | inout  | F16 |

### DDR

| PORT         | IO     | Pin   | PORT         | IO     | Pin   |
| ------------ | ------ | ----- | ------------ | ------ | ----- |
| ddr_bank[0]  | output | H4    | ddr_bank[1]  | output | D3    |
| ddr_bank[2]  | output | H5    | ddr_odt      | output | R3    |
| ddr_addr[0]  | output | F7    | ddr_addr[1]  | output | A4    |
| ddr_addr[2]  | output | D6    | ddr_addr[3]  | output | F8    |
| ddr_addr[4]  | output | C4    | ddr_addr[5]  | output | E6    |
| ddr_addr[6]  | output | B1    | ddr_addr[7]  | output | D8    |
| ddr_addr[8]  | output | A5    | ddr_addr[9]  | output | F9    |
| ddr_addr[10] | output | K3    | ddr_addr[11] | output | B7    |
| ddr_addr[12] | output | A3    | ddr_addr[13] | output | C8    |
| ddr_cke      | output | J2    | ddr_we       | output | L2    |
| ddr_cas      | output | R6    | ddr_ras      | output | R4    |
| ddr_dm[0]    | output | G1    | ddr_dm[1]    | output | K5    |
| ddr_ck       | output | J1,J3 | ddr_reset_n  | output | B9    |
| ddr_dqs[0]   | inout  | G2,G3 | ddr_dqs[1]   | inout  | J5,K6 |
| ddr_dq[0]    | inout  | G5    | ddr_dq[1]    | inout  | F5    |
| ddr_dq[2]    | inout  | F4    | ddr_dq[3]    | inout  | F3    |
| ddr_dq[4]    | inout  | E2    | ddr_dq[5]    | inout  | C1    |
| ddr_dq[6]    | inout  | E1    | ddr_dq[7]    | inout  | B3    |
| ddr_dq[8]    | inout  | M3    | ddr_dq[9]    | inout  | K4    |
| ddr_dq[10]   | inout  | N2    | ddr_dq[11]   | inout  | L1    |
| ddr_dq[12]   | inout  | P4    | ddr_dq[13]   | inout  | H3    |
| ddr_dq[14]   | inout  | R1    | ddr_dq[15]   | inout  | M2    |
| ddr_cs       | output | P5    |              |        |       |

### SPI LCD

| PORT    | IO     | Pin | PORT       | IO     | Pin |
| ------- | ------ | --- | ---------- | ------ | --- |
| lcd_bl  | output | P12 | lcd_data   | output | L15 |
| lcd_rs  | output | J13 | lcd_cs     | output | C16 |
| lcd_clk | output | F12 | lcd_resetn | output | G13 |

### UART

| PORT    | IO     | Pin | PORT    | IO    | Pin |
| ------- | ------ | --- | ------- | ----- | --- |
| uart_tx | output | M11 | uart_rx | input | T13 |

### SD card/SDIO

| PORT  | IO     | Pin | PORT | IO    | Pin |
| ----- | ------ | --- | ---- | ----- | --- |
| CLK   | output | N10 | CMD  | input | R14 |
| DAT0  | inout  | M8  | DAT1 | inout | M7  |
| DAT2  | inout  | M10 | DAT3 | inout | N11 |
| DET_A | input  | D15 |      |       |     |


### Audio DAC

| PORT  | IO     | Pin | PORT   | IO     | Pin |
| ----- | ------ | --- | ------ | ------ | --- |
| PA_EN | output | R16 | HP_DIN | output | P15 |
| HP_WS | output | P16 | HP_BCK | output | N15 |
