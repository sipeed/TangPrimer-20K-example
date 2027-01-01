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
    generates `HP_WS`/`HP_BCK`, requests a new ROM sample per 16-bit channel
    word, and scales each channel by its 8-bit fade gain (signed
    `sample * gain >> 8`). PT8211 is LSBJ/two's-complement/MSB-first with
    **WS high = left channel / WS low = right channel** per the PT8211
    datasheet; the RTL was fixed to match this polarity (WS goes high at
    `b_cnt==3` for left, low at `b_cnt==19` for right; original upstream
    code/comment had low=left).
  - `fade_pan.v`: complementary alternating L/R fade envelope clocked by
    the 1.5 MHz audio clock. `gain_l = 255 - fade`, `gain_r = fade`,
    triangle `fade` 0..255..0; `FADE_STEP_CYCLES` defaults to 6000
    (4 ms/step at 1.5 MHz -> ~1.02 s per fade, ~2.04 s full L->R->L cycle).
    Reset starts left full (255)/right silent (0): right fades in while
    left fades out for ~1.02 s, then reverse continuously.
  - `top.v`: connects the blocks, exposes top-level
    `parameter FADE_STEP_CYCLES = 6000`, holds `PA_EN = 1` (audio amplifier
    always enabled), and toggles `led` (L16) every 13,499,999 27 MHz clocks
    (~0.5 s).
- Audio timing: `HP_BCK` = 1.5 MHz (period ~666.67 ns); 16 bit clocks per
  channel word, 32 bit clocks per stereo WS frame (~46.875 kHz frame rate).
  Decoded words follow consecutive 256-entry sine-table addresses; with
  the sequential table read the tone is a ~366.21 Hz
  (1.5 MHz / 4096) pure sine wave with alternating left/right fade:
  left starts at full amplitude/right silent, right fades in as left fades
  out over ~1.02 s, then the reverse, cycling every ~2.04 s. Both channels
  carry the same sine with only a one-table-step / ~1.4 degree offset;
  PA_EN=1 makes the tone loud (maximum gain 255/256, about -0.034 dB).
- Reset input `rst_n` is the Dock reset button on **`T10`** (active-low,
  bank 3 3.3 V); the upstream CST pointed at `T3` (`T3_IOB52B_1V5`,
  1.5 V bank, not a button) and has been corrected.
- Refreshed V1.9.12.04 build (including WS polarity fix and L/R fade):
  0 errors, 0 warnings, 0 setup/hold violations; recommended prebuilt
  [`pt8211.fs.xz`](./pt8211.fs.xz) (UserCode `0xF0BF`, Created
  2026-12-31 12:56:55); original prebuilt preserved as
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
     | -- top.v                     --> PLL/CLKDIV, sine ROM, driver, fade, LED
     | -- pt8211_drive.v            --> PT8211 BCK/WS/DIN serializer + gain scaling
     | -- fade_pan.v                --> alternating L/R 8-bit fade envelope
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
`regen_ip.sh`, `package_fs_xz.sh`, simulation testbenches
`tb_pt8211.v`, `tb_pt8211_drive.v`, `tb_fade_pan.v`, `tb_pt8211_pan.v`
and reference hex `rom_wave_sine_ref.hex`. Build/hardware logs are kept in
the workspace `logs/` directory.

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
  software is needed; the ~366 Hz sine starts immediately after
  configuration with left channel full and right silent, then crossfades
  to right over ~1.02 s and back repeatedly; the LED blinks at ~1 Hz.
  Press the Dock reset button (`T10`, active-low) to reset the design
  (left/right envelope restarts from left full/right silent).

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

- The sine table is a 256-entry 16-bit two's-complement full-scale ROM
  running from the 6 MHz clock while the address counter and PT8211
  serializer run from the 1.5 MHz clock; the `addr_r` connection was made
  explicit as `addr_r[7:0]` to remove the baseline `EX3670` width warning
  without changing the serial word sequence. Reset was corrected `T3` ->
  `T10`. The follow-up RTL fix inverted WS to PT8211 polarity (high=left,
  low=right) and added the complementary alternating L/R fade envelope;
  `FADE_STEP_CYCLES` (default 6000 at 1.5 MHz) and the 8-bit gains are
  linear (not equal-power), so the perceived centre level dips slightly
  during the crossfade.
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
- Hardware verification: SRAM configuration program succeeded on retry
  (FT2CH, GW2A-18C, UserCode `0xF0BF`, Status `0x00006020`, no Flash/SD
  writes; first attempt returned UserCode 0x00000000/Status 0x00004460 and
  a retry succeeded) plus RTL simulation of WS polarity, signed gain
  scaling, sine table and alternating envelope. Direct-headphone tests on
  the Dock audio jack confirmed audible output from the legacy `0x64B0`
  image (expected ~366 Hz steady sine) and, after SRAM-loading the
  refreshed `0xF0BF` image on 2027-01-02 (location `12433`, UserCode
  `0x0000F0BF`, Status `0x00006020`, raw `.fs` SHA-256
  `31100d7689436e4d5b59b6cb9be3bfc31b0767f83e040b6aa907ef5293cef251`),
  user-confirmed correct audible left/right alternating fade/panning
  (~1.02 s/fade, ~2.04 s cycle; be careful of volume).
- Documentation (`README.md`, `Development notes.md`, `CHANGELOG.md`) is
  CC-BY-SA-4.0; original RTL and project files retain their upstream terms.
