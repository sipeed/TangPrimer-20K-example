<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# PT8211 - Stereo Audio DAC demo for Sipeed Tang Primer 20K

A small RTL-only stereo audio demo for the Sipeed Tang Primer 20K
(`GW2A-18C` / `GW2A-LV18PG256C8/I7`) driving the **PT8211-S** audio DAC on
the Tang Primer 20K Dock with a ROM-based sine wave. The project
(`pt8211.gprj`, top `top`) has been refreshed and verified with pinned
**Gowin EDA V1.9.12.04 (89079)**.

> **Be careful of the volume — the output can be loud.** Start with the
> speaker/amplifier volume low before configuring the FPGA.

Target board: Tang Primer 20K core board with Dock (PT8211-S audio DAC and
headphone/audio output jack), 27 MHz board clock `H11`, and reset button
`T10`.

## Main features

- No vendor-generated DSP/audio IP; single small RTL design:
  - `Gowin_rPLL` (rPLL 1.0, V1.9.12.04 regenerated): 27 MHz input ->
    6 MHz `clkout`.
  - `Gowin_CLKDIV` (CLKDIV 1.0, V1.9.12.04 regenerated): /4 -> 1.5 MHz
    bit clock `HP_BCK` (6 MHz / 4; earlier comments called this "1.536 MHz
    approximate", actual is 1.5 MHz).
  - `rom_wave_sine.v` (`rom_save_sin`): 256-entry, 16-bit two's-complement
    sine table with full-scale amplitude ±32767 (literals above 32767 are
    negative values in two's complement, e.g. `16'd64732` = -804), read
    from a Gowin pROM clocked by 6 MHz.
  - `pt8211_drive.v`: serializes 16-bit words MSB-first on `HP_DIN`,
    generates `HP_WS` and `HP_BCK`; requests a new ROM sample for each
    16-bit channel word. PT8211 is LSBJ/two's-complement with MSB first and
    **WS low = right channel / WS high = left channel** per the PT8211
    datasheet (the upstream RTL comment says low = left; actual L/R
    channels are therefore swapped relative to that comment).
  - `top.v`: connects the blocks, holds `PA_EN = 1` (audio power amplifier
    always enabled), and toggles `led` (L16) every 13,499,999 27 MHz clocks
    (~0.5 s).
- Audio timing: `HP_BCK` = 1.5 MHz (period ~666.67 ns); 16 bit clocks per
  channel word, 32 bit clocks per stereo WS frame (~46.875 kHz frame rate).
  Decoded words follow consecutive 256-entry sine-table addresses; with
  the sequential table read the generated tone is a full-scale ~366 Hz
  (366.2109375 Hz = 1.5 MHz / 4096) pure sine wave, essentially identical
  on both channels (consecutive table addresses alternate between channels,
  a one-table-step / ~1.4 degree phase difference).
- Reset input `rst_n` is the Dock reset button on **`T10`** (active-low,
  bank 3 3.3 V); the upstream CST pointed at `T3` (`T3_IOB52B_1V5`,
  1.5 V bank, not a button) and has been corrected.
- Refreshed V1.9.12.04 build: 0 errors, 0 warnings, 0 setup/hold
  violations; recommended prebuilt
  [`pt8211.fs.xz`](./pt8211.fs.xz) (UserCode `0xA650`, Created
  2026-12-30 23:58:42); original prebuilt preserved as
  [`pt8211_legacy.fs.xz`](./pt8211_legacy.fs.xz) (upstream V1.9.8.09,
  UserCode `0x64B0`).

## Directory structure

```
| -- README.md, Development notes.md, CHANGELOG.md
| -- pt8211.gprj                    --> Gowin project (top: top, GW2A-18C)
| -- pt8211.fs.xz                   --> recommended prebuilt (V1.9.12.04)
| -- pt8211_legacy.fs.xz            --> preserved original prebuilt (V1.9.8.09)
| -- impl
|    | -- pt8211_process_config.json --> authoritative process configuration
| -- src
     | -- top.v                     --> PLL/CLKDIV, sine ROM, PT8211 driver, LED
     | -- pt8211_drive.v            --> PT8211 BCK/WS/DIN serializer
     | -- rom_wave_sine.v           --> 256-entry 16-bit sine table
     | -- pinmap.cst                --> pin and IO-standard constraints
     | -- pt8211.sdc                --> clock and timing constraints
     | -- gowin_rpll
     |    | -- gowin_rpll.v, .mod, .ipc --> rPLL 27 MHz -> 6 MHz (V1.9.12.04)
     | -- gowin_clkdiv
          | -- gowin_clkdiv.v, .mod, .ipc --> CLKDIV /4 -> 1.5 MHz (V1.9.12.04)
```

Workspace build/packaging/regeneration scripts (outside the example
repository) are in `scripts/pt8211/`: `build.tcl`, `run_build.sh`,
`regen_ip.sh`, `package_fs_xz.sh`, `tb_pt8211.v` (simulation testbench and
reference hex `rom_wave_sine_ref.hex`). Build/hardware logs are kept in the
workspace `logs/` directory.

## Getting started

- Vendor build toolchain: **Gowin EDA V1.9.12.04 (89079)** —
  GowinSynthesis, Place & Route and Gowin Programmer; the project was built
  with the pinned `gw_sh` CLI flow.
- Open `pt8211.gprj` in Gowin EDA V1.9.12.04, build the project (top
  `top`), and download the resulting bitstream to **SRAM**.
- Alternatively decompress the recommended prebuilt and load it to SRAM:
  `xz -dc pt8211.fs.xz > pt8211.fs` (or `pt8211_legacy.fs.xz` for the
  preserved original image). Do not write Flash/SD unless intended.
- Connect audio output/headphones or a speaker to the Dock audio jack;
  keep the volume low (the sine output can be loud). No UART or host
  software is needed; the sine wave and LED blink start immediately after
  configuration. Press the Dock reset button (`T10`, active-low) to reset
  the design.

## Pins and controls

| Signal | Pin | IO standard / bank | Description |
| ------ | --- | ------------------ | ----------- |
| `clk` | `H11` | LVCMOS25, bank 0 at 2.5 V | 27 MHz board oscillator |
| `rst_n` | `T10` | LVCMOS33, bank 3 at 3.3 V | Reset button (active-low; `SSPI=true`) |
| `HP_BCK` | `N15` | LVCMOS25, bank 1 at 2.5 V, DRIVE=8 | PT8211 bit clock (1.5 MHz from CLKDIV) |
| `HP_WS` | `P16` | LVCMOS25, bank 1 at 2.5 V, DRIVE=8 | Word select (PT8211: low = right / high = left) |
| `HP_DIN` | `P15` | LVCMOS25, bank 1 at 2.5 V, DRIVE=8 | PT8211 serial data (MSB-first) |
| `PA_EN` | `R16` | LVCMOS25, bank 1 at 2.5 V, DRIVE=8 | Audio power amplifier enable (tied high) |
| `led` | `L16` | LVCMOS25, bank 1 at 2.5 V, DRIVE=8 | Board LED, toggles every ~0.5 s |

Full pin definitions are in `src/pinmap.cst`; clock constraints are in
`src/pt8211.sdc`.

## Notes and limitations

- The upstream audio RTL behavior was preserved: the sine table is a
  256-entry 16-bit two's-complement full-scale ROM running from the 6 MHz
  clock while the address counter and PT8211 serializer run from the
  1.5 MHz clock; the `addr_r` connection was made explicit as
  `addr_r[7:0]` to remove the baseline `EX3670` width warning without
  changing the serial word sequence. The only functional board-constraint
  correction is reset `T3` -> `T10`. Because PT8211 defines WS low =
  right / high = left while the upstream RTL comment says low = left, the
  left/right channel labels are swapped relative to the RTL comment; both
  channels carry the same ~366 Hz sine with only a one-table-step offset,
  so the audible result is a centered pure tone.
- The original prebuilt (`pt8211_legacy.fs.xz`, V1.9.8.09, UserCode
  `0x64B0`) is preserved for rollback/comparison. The upstream project was
  built for old family id `GW2A-18/gw2a18-002`; this refresh migrates the
  project and both IP wrappers to `GW2A-18C/gw2a18c-011` matching the
  actual `GW2A-LV18PG256C8/I7` part.
- Baseline V1.9.12.04 build had `EX3670`/`TA1132` warnings and 8 hold
  violations (`-2.094 ns`) on the `addr_r` -> ROM address crossing; the
  new SDC constrains the 27 MHz / 6 MHz / 1.5 MHz clocks and excludes the
  stable 1.5 MHz address crossing (see
  [Development notes.md](./Development%20notes.md)). Final timing has
  0 setup/hold violations.
- Hardware verification completed for SRAM configuration program
  (FT2CH, GW2A-18C, UserCode `0xA650`, Status `0x00006020`, no Flash/SD
  writes) and RTL simulation of the serial protocol/sine table; audible
  playback confirmation is a user bench check (be careful of volume).
- Documentation (`README.md`, `Development notes.md`, `CHANGELOG.md`) is
  CC-BY-SA-4.0; original RTL and project files retain their upstream terms.
