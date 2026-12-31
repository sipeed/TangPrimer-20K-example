<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# PT8211 - Development notes

Date: 2026-12-30
Project: `PT8211/pt8211.gprj`
Top: `top`
Target: `GW2A-LV18PG256C8/I7` (`gw2a18c-011`), GW2A-18C rev C
Toolchain: pinned Gowin EDA **V1.9.12.04 (89079)**

## Baseline audit (read-only before edits)

- Baseline files: `pt8211.gprj` (old family
  `<Device name="GW2A-18" pn="GW2A-LV18PG256C8/I7">gw2a18-002</Device>`),
  `src/top.v`, `src/pt8211_drive.v`, `src/rom_wave_sine.v`,
  `src/gowin_rpll/gowin_rpll.{v,ipc,mod}` and
  `src/gowin_clkdiv/gowin_clkdiv.{v,ipc,mod}` (both wrappers V1.9.8.07,
  `target_device=gw2a18-002`, `Device: GW2A-18`), `src/pinmap.cst`
  (minimal: only `IO_LOC`/`PULL_MODE`/`DRIVE`, no `IO_TYPE`, no SDC),
  legacy `impl/project_process_config.json` (old schema,
  `TopModule=top`, `OUTPUT_BASE_NAME=pt8211`, no VCC/VCCAUX/VCCX keys).
- Tracked prebuilt before refresh: `pt8211.fs.xz` from repo cleanup
  commit `f145943` (original raw `.fs` converted losslessly):
  - source bitstream: Gowin **V1.9.8.09**, UserCode/CheckSum
    `0x000064B0`/`0x64B0`, Created `Thu Mar 30 14:58:26 2023`,
    Device `GW2A-18` / package `GW2A-18-PBGA256`;
  - xz 11,008 bytes SHA-256
    `c06c8560ca584383054567b228d9ca8904313e6e804a6dcc9d5eae16cdc0aa9c`;
  - decompressed raw `.fs` 7,261,942 bytes SHA-256
    `e5e1721a0224754b49bbcd27377156805a467da2b82782506a2223f57583e37d`.
- Baseline pinned V1.9.12.04 audit build
  (`logs/pt8211_baseline_audit_20261230.log`): PnR rc=0 but:
  - `WARN (EX3670)`: actual 10-bit `addr` vs formal 8-bit `addr` of
    `rom_save_sin` at `src/top.v:48`;
  - `WARN (TA1132)`: `clk_div4/clkdiv_inst/CLKOUT.default_gen_clk` was
    determined to be a clock but not created (no SDC);
  - **8 hold violations** (worst `-2.094 ns`) on
    `addr_r_*` (`clk_1p5m`) -> `rom_save_sin_inst/q_w_0_s/AD[*]`
    (`clk_6m`), default unconstrained clocks;
  - all 7 pins defaulted to **LVCMOS18 / BankVccio 1.8 V** because CST
    had no `IO_TYPE`:
    - H11/0 `clk`; N15/1 `HP_BCK`; P16/1 `HP_WS`; P15/1 `HP_DIN`;
      R16/1 `PA_EN`; L16/1 `led`; T3/4 `rst_n`.
  - board reality: bank 0/1 VCCIO 2.5 V (verified in refreshed demos),
    bank 3 (T10) 3.3 V, bank 4 (T3) 1.5 V. `T3_IOB52B_1V5` is the
    1.5 V bank pin; the Dock reset button is `T10_IOR35B_FPGA_~RST`
    (confirmed in UART/other refreshed demos and top-level README).
    Upstream `rst_n //S1按键` comment did not match T3.
- Baseline IP parameters:
  - rPLL `Gowin_rPLL`: `FCLKIN="27"`, `IDIV_SEL=8`, `FBDIV_SEL=1`,
    `ODIV_SEL=128`, `CLKFB_SEL="internal"`, `DYN_DA_EN="true"`,
    `CLKOUT_BYPASS="false"`, unused CLKOUTP/D/D3, no lock -> 6 MHz output.
  - CLKDIV `Gowin_CLKDIV`: `DIV_MODE="4"`, `GSREN="false"` -> 1.5 MHz
    from 6 MHz.
  - RTL: `rom_save_sin` is a 256-entry 16-bit two's-complement sine table
    with full-scale amplitude ±32767 (literals above 32767 represent
    negative values in two's complement, e.g. 16'd64732 = -804);
    `pt8211_drive` shifts 16-bit words MSB-first on `HP_DIN`, toggles
    `HP_WS` low at b_cnt==3 and high at b_cnt==19, `HP_BCK` = 1.5 MHz;
    `addr_r` is 10-bit and increments on `req_w`; `PA_EN=1`; `led`
    toggles every 13,499,999 27 MHz clocks (~0.5 s).
  - PT8211 datasheet (V1.7): LSBJ/Japanese format, DIN latched on BCK
    rising edge, two's complement MSB-first, WS low = right input register
    and WS high = left input register. The upstream RTL comment says low =
    left, so actual hardware channels are swapped relative to that
    comment; with both channels carrying consecutive samples of the same
    sine (one-table-step/1.40625 degree offset), the audible result is a
    centered ~366.21 Hz tone.

## Changes made

### Device migration and IP regeneration

- `pt8211.gprj` device migrated to
  `<Device name="GW2A-18C" pn="GW2A-LV18PG256C8/I7">gw2a18c-011</Device>`,
  matching actual board part and all other refreshed projects.
- Updated both `.mod` files to `-device GW2A-18C`, `-device_version C`,
  `-dev_type GW2A-18C` (rPLL) and regenerated both wrappers with pinned
  V1.9.12.04 `GowinModGen` via workspace
  `scripts/pt8211/regen_ip.sh` (log `logs/pt8211_regen_ip_20261230.log`).
  - rPLL parameters preserved exactly (`IDIV_SEL=8`, `FBDIV_SEL=1`,
    `ODIV_SEL=128`, `FCLKIN="27"`, `CLKOUT_BYPASS="false"`,
    `DYN_DA_EN="true"`, `CLKFB_SEL="internal"`, `CLKOUTP/D3` disabled,
    no lock); only wrapper header and `DEVICE="GW2A-18C"` changed.
  - CLKDIV parameters preserved exactly (`DIV_MODE="4"`, `GSREN="false"`);
    only wrapper header/device changed.
  - `.mod` `-path` sanitized to generic `src/gowin_rpll/` and
    `src/gowin_clkdiv/`.
  - Both `.ipc` files updated `target_device=gw2a18c-011`; other IPC
    config keys unchanged.
- Netlist confirmed IP instances/defparams:
  `rpll_inst.FCLKIN="27"`, `IDIV_SEL=8`, `FBDIV_SEL=1`,
  `ODIV_SEL=128`, `DEVICE="GW2A-18C"`; `clkdiv_inst.DIV_MODE="4"`.

### RTL (`src/top.v`)

- Fixed `EX3670` by connecting `.addr(addr_r[7:0])` explicitly to
  `rom_save_sin` (8-bit formal port); logic and counter behavior unchanged
  (upstream implicit port width already truncated to low 8 bits). The
  `addr_r > 255` reset condition and all upstream serial timing are
  preserved; decoded serial sequence was verified by simulation.
- Corrected comments: reset button `T10` (was `S1`), `clk_1p5m_w` actual
  1.5 MHz = 6 MHz / 4 (was "1.536 MHz approximate").
- `pt8211_drive.v` and `rom_wave_sine.v` unchanged.

### Constraints

- Rewrote `src/pinmap.cst` with verified board standards/banks:
  - `clk` H11/0: `LVCMOS25`, `PULL_MODE=NONE`, `BANK_VCCIO=2.5`.
  - `rst_n` T10/3: `LVCMOS33`, `PULL_MODE=NONE`, `BANK_VCCIO=3.3`
    (moved from wrong T3; `SSPI=true` enables `SI/D2` as regular IO).
  - `HP_BCK` N15/1, `HP_WS` P16/1, `HP_DIN` P15/1, `PA_EN` R16/1,
    `led` L16/1: `LVCMOS25`, `PULL_MODE=NONE`, `DRIVE=8`,
    `BANK_VCCIO=2.5`.
- Added `src/pt8211.sdc` and added it to `pt8211.gprj` FileList:
  - `clk`: 27 MHz base clock (`37.037 ns`, waveform `{0 18.518}`) on
    port `clk`.
  - `clk_6m`: generated clock, source `clk`, `-divide_by 9 -multiply_by 2`
    (27 * 2/9 = 6 MHz), target
    `[get_pins {pll_27m_6m/rpll_inst/CLKOUT}]`.
  - `clk_1p5m`: generated clock, source `pll_27m_6m/rpll_inst/CLKOUT`,
    master `clk_6m`, `-divide_by 4 -multiply_by 1` (6 / 4 = 1.5 MHz),
    target `[get_pins {clk_div4/clkdiv_inst/CLKOUT}]`.
  - `set_false_path -from [get_clocks {clk_1p5m}] -to [get_clocks {clk_6m}]`:
    `addr_r` changes in the 1.5 MHz domain (CLKDIV output, once per four
    clk_6m cycles) and is read by the synchronous ROM clocked by 6 MHz.
    With the generated clocks defined, Gowin STA still reported the
    same-edge hold checks on `addr_r -> rom_save_sin_inst/AD[*]`
    (`-2.962 ns` worst) because the `clk_1p5m` and `clk_6m` edges align;
    the address is functionally stable for >166 ns (full 1.5 MHz period)
    and the pROM reads the new address on the next 6 MHz edge. The
    direction `clk_1p5m -> clk_6m` false path removes these non-functional
    zero-time checks; the opposite `q_w` path remains timed. Constraints
    report confirms all four SDC commands active.
- Build tool no longer emits `TA1132`; all timing checks report 0
  violations (see below).

### Process configuration and project

- Removed legacy `impl/project_process_config.json`; created authoritative
  V1.9.12.04-format `impl/pt8211_process_config.json`:
  - `TopModule=top`, `OUTPUT_BASE_NAME=pt8211`,
    `Synthesize_tool=GowinSyn`, `Verilog_Standard=Vlg_Std_2001`,
    `COMPRESS=false`.
  - `VCC=1.0`, `VCCAUX=3.3`, `VCCX=3.3`.
  - `SSPI=true` (required for T10 reset regular IO), `READY=false`,
    `DONE=false`, `CRC_CHECK=true`, `SECURITY_BIT=true`.
  - `impl/pnr/device.cfg` confirms `SSPI regular_io=true`,
    `vcc=1.0`, `vccx=3.3`, `compress=false`, `format=binary`,
    `security_bit_enable=true`.
- `pt8211.gprj` FileList now includes `src/pt8211.sdc`.

## Simulation verification

- Testbench: workspace `scripts/pt8211/tb_pt8211.v` (Icarus Verilog
  `-g2012`) with behavioral stubs for `Gowin_rPLL` (27 -> 6 MHz) and
  `Gowin_CLKDIV` (/4 -> 1.5 MHz); the real encrypted wrappers are excluded.
  Reference table `scripts/pt8211/rom_wave_sine_ref.hex` is extracted
  independently from `rom_wave_sine.v` case statements.
- Testbench behavior: starts clocks, applies an active-low reset pulse
  (reset button) after clocks start, ignores the initial PLL/CLKDIV
  startup glitch (`check_en` after 3 us), decodes `HP_DIN` on `HP_BCK`
  falling edges aligned to `HP_WS` phases (16 bits per channel word), and
  checks:
  - `HP_BCK` period within 660..675 ns (measured `666.664 ns` nominal
    stub 1.5 MHz);
  - every WS phase has exactly 16 bits and alternates low/high;
  - no X/Z on `HP_WS`/`HP_DIN`/`HP_BCK` after reset/settle;
  - `PA_EN=1`; reset `led=1`;
  - decoded words match consecutive 256-entry ROM table entries: waits
    for unique sync word `0x7FFF` (table[64], observed at word 61 in the
    simulation), then verifies 300 consecutive words (including one full
    wrap 255 -> 0) against `ref_table[(64+i) mod 256]`.
- Result **PASS**, log `logs/pt8211_sim_20261230.txt`:
  `SYNC word61=7fff at t=686081000` (log time display),
  `RESULT: PASS (PT8211 serial protocol + ROM table sequence, wrap verified)`,
  `SUMMARY bck_period_ns=666.664 (min=666.664 max=666.664) ws_phases=360
  checked_words=300 wraps=1 PA_EN=1 led=1`.
  (Initial startup samples before 3 us are ignored because PLL/CLKDIV
  outputs are not yet stable; real hardware relies on configuration/GSR
  and reset button.)
- Derived audio behavior: 1.5 MHz BCK / (16 bits x 2 channels) =
  46.875 kHz WS frame rate, 93.75 kHz channel-word update rate (16 BCK per
  word); one table address per word over 256 entries gives
  f = 93.75 kHz / 256 = 366.2109375 Hz (period 2.7307 ms, ~17.8 cents below
  F#4). The table is a 16-bit two's-complement sine of full-scale ±32767
  (max approximation error < 1 LSB); consecutive table addresses alternate
  between the two channels (left/right both ~366.21 Hz, one table-step
  phase difference 1.40625 degrees), and PT8211 updates both channel
  registers together after both are settled. The upstream implementation
  distributes consecutive table addresses across left/right words and was
  preserved; the sound should be a continuous full-scale ~366 Hz pure sine
  tone, loud with PA_EN=1 and no envelope/melody, plus the LED at ~1 Hz
  blink (0.5 s toggle).

## Final build evidence (pinned V1.9.12.04)

- Build log: `logs/pt8211_build_final_20261230.log`; 0 errors, 0
  warnings, only `NOTE (EX0101)` current top module `top`; 0 PnR
  warnings/errors.
- Timing (`impl/pnr/pt8211.tr`): 257 paths / 146 endpoints analyzed;
  **0 setup, 0 hold violated**; worst setup slack `+32.715 ns`
  (`clk` counter chain), worst hold slack `+0.425 ns`
  (`led_s3/Q -> led_s3/D`), worst min pulse width `+16.189 ns`;
  no recovery/removal paths reported; TNS 0.000 for all clocks.
  Clocks: `clk` 27 MHz, Fmax 231.349 MHz; `clk_6m` 6 MHz generated;
  `clk_1p5m` 1.5 MHz, Fmax 272.458 MHz. No timing paths reported for
  `clk_6m` after the explicit `addr_r` crossing exception (pROM address
  capture excluded as documented); unconstrained PLL CLKOUTP/D/D3
  generated clocks have no paths and no warnings.
- Resources (`impl/pnr/pt8211.rpt.txt`): Logic `93/20736` (88 LUT, 5 ALU,
  0 ROM16), Register `59/16173` (57 logic FF + 2 I/O FF, 0 latches),
  CLS `53/10368`, I/O Port `7/207` (bank 0: 1, bank 1: 5, bank 3: 1),
  BSRAM `1/46` pROM, clock resources PRIMARY 3/8, LW 1/8, GCLK_PIN 1/8,
  CLKDIV 1/8, rPLL 1/4; global clocks `clk_d`, `clk_6m_w`, `HP_BCK_d`.
- Pinout verified: clk H11/0 LVCMOS25/BankVccio 2.5; rst_n T10/3
  LVCMOS33/3.3 (`SI/D2`); HP_BCK N15/1, HP_WS P16/1, HP_DIN P15/1,
  PA_EN R16/1, led L16/1 all LVCMOS25/2.5 DRIVE=8; all 7 pins
  constrained (`Constraint=Y`), no auto-placed ports.
- Artifacts:
  - netlist `impl/gwsynthesis/pt8211.vg` SHA-256
    `79b5b49faaf50c058aa8277a44e442867c5e3c8c779ecab091948fb930418869`;
  - `.bin` SHA-256
    `93059b257abe0c821b47930d34370de754abc1dc50e711d374bff35623f15d28`;
  - raw `.fs` 7,261,998 bytes SHA-256
    `53c42d061987bad53c0322f8d79b8acc43df6d71f337c8f4eb21f577f852f848`;
    Tool Version V1.9.12.04 (89079), Device Version C, package
    GW2A-18C-PBGA256, CheckSum `0xA650`, UserCode `0x0000A650`, Created
    `Wed Dec 30 23:58:42 2026`.
- Prebuilts (`logs/package_fs_xz_pt8211_20261230.log`):
  - recommended `PT8211/pt8211.fs.xz`: 10,452 bytes, SHA-256
    `94b74c3410c9fba229bce74f164e9d1617214fdd822ac220bb135c37aab35128`;
    xz round-trip SHA-256 matches raw `.fs` `53c42d06...` byte-for-byte.
  - preserved legacy `PT8211/pt8211_legacy.fs.xz`: 11,008 bytes,
    SHA-256 `c06c8560...`; round-trip raw 7,261,942 bytes SHA-256
    `e5e1721a...` matches upstream V1.9.8.09 prebuilt; no raw `.fs`
    tracked.

## Hardware verification (SRAM Program only; no Flash/SD)

- Pinned FT2CH `programmer_cli` resolved GW2A-18C (`0x0000081B`) at
  location `13041`; operation `SRAM Program` only.
- Program log `logs/pt8211_program_20261230_235921.log` SHA-256
  `c690f8f14b2daa9ad1e7fde1c4e6290deb0701bf846ae28db41e1c0e3464a621`;
  rc=0, `User Code is: 0x0000A650`, `Status Code is: 0x00006020`.
- Physical audio output was not captured by the host; audible playback
  confirmation (with low volume) remains a user bench check. No Flash/SD
  writes were performed.
- Note: before the reset pin fix, `rst_n` was on T3 (unrouted 1.5 V
  bank pin); the new bitstream uses the Dock reset button T10. Users
  should press/release the reset button if needed after configuration.

## Hygiene notes

- Documentation has SPDX `CC-BY-SA-4.0` headers; changed/new files contain
  no local absolute paths, usernames, or lab network identifiers;
  decompressed new `.fs.xz` scan clean. `git diff --check` clean;
  markdown relative-link check has no new broken links (only pre-existing
  `Lite-bottom_test_project/README.md` asset links remain outside this
  directory scope).
- Workspace scripts `scripts/pt8211/{build.tcl,run_build.sh,regen_ip.sh,
  package_fs_xz.sh,tb_pt8211.v}` and logs remain outside the demo repo.
