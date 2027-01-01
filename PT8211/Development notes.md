<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# PT8211 - Development notes

Date: 2026-12-30 (updated 2026-12-31)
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
    and WS high = left input register. The upstream RTL comment said low =
    left and the original code set WS low at b_cnt==3/high at b_cnt==19,
    so the baseline had swapped channel polarity; fixed in the 2026-12-31
    follow-up below (WS high at b_cnt==3 = left, low at b_cnt==19 = right).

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
- Initial refresh left `pt8211_drive.v`/`rom_wave_sine.v` unchanged; the
  2026-12-31 follow-up changed `pt8211_drive.v` for WS polarity/gain
  scaling and added `fade_pan.v` (see below). `rom_wave_sine.v` remains
  unchanged.

### Follow-up 2026-12-31: WS polarity fix + alternating L/R fade

- Added `src/fade_pan.v` (added to `pt8211.gprj` FileList), clocked by
  `clk_1p5m_w` (1.5 MHz) with active-low `rst_n`:
  - 8-bit triangle `fade` 0..255..0; complementary outputs
    `gain_l = 8'd255 - fade`, `gain_r = fade` (always sum 255).
  - `FADE_STEP_CYCLES` parameter default `16'd6000` (step counter resets
    every 6000 clk_1p5m cycles = 4 ms/step at 1.5 MHz), giving ~1.02 s per
    0..255 fade and ~2.04 s per full L->R->L cycle (simulation: 3,060,000
    clk_1p5m cycles = 2.04 s from R=0 back to R=0).
  - Reset state `fade=0` => `gain_l=255` (left full), `gain_r=0` (right
    silent); then right fades in while left fades out, then reverses
    continuously.
  - Direction reversal at endpoints changes fade 255->254 or 0->1 on the
    same step boundary, so steps remain exactly 6000 cycles apart.
- `src/pt8211_drive.v`:
  - Added `gain_l`/`gain_r` 8-bit inputs and a `load_ch` toggle
    (0=left/WS high phase, 1=right/WS low phase) updated when `req_r1`
    loads a new word.
  - Applied signed gain scaling before loading `idata_r`:
    `wire signed [15:0] idata_s = $signed(idata);`
    `wire signed [8:0] gain_s = $signed({1'b0, gain_sel});`
    `wire signed [24:0] prod_s = idata_s * gain_s;`
    `wire signed [15:0] idata_scaled = prod_s[23:8];`
    (explicit slice avoids EX3791 width warning; 255/256 max gain).
  - Fixed WS polarity to PT8211 datasheet: `HP_WS_r <= 1` at `b_cnt==3`
    (left), `<= 0` at `b_cnt==19` (right); comments updated. `HP_BCK` and
    word/frame timing unchanged.
- `src/top.v`: added top-level
  `parameter [15:0] FADE_STEP_CYCLES = 16'd6000`; instantiated `fade_pan`
  on `clk_1p5m_w` and connected `gain_l_w`/`gain_r_w` to `pt8211_drive`;
  updated WS/audio comments.
- No change to `rom_wave_sine.v`, PLL/CLKDIV wrappers, SDC clocks, CST
  pins or process config. New multiplier inferred one `MULT18X18` DSP
  (0.5/24 reported usage).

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

## Simulation verification (2026-12-31 follow-up)

All testbenches use Icarus Verilog (`-g2012`) and workspace
`scripts/pt8211/rom_wave_sine_ref.hex` (extracted independently from
`rom_wave_sine.v` case statements). Behavioral stubs replace the encrypted
`Gowin_rPLL` (27 -> 6 MHz) and `Gowin_CLKDIV` (/4 -> 1.5 MHz) wrappers.
Active-low reset pulse is applied after clocks start; initial PLL/CLKDIV
startup samples (<3 us) are ignored in protocol tests.

- **Top integration / initial envelope**
  (`scripts/pt8211/tb_pt8211.v`, default `FADE_STEP_CYCLES=6000`, log
  `logs/pt8211_sim_20261231.txt`): **PASS**.
  - `HP_BCK` period 666.664 ns (1.5 MHz nominal stub); WS phases 16 bits;
    `PA_EN=1`, reset `led=1`; no X/Z after settle.
  - WS high (=left) phases carry signed table values scaled by
    `gain_l=255` (e.g. `table[3]=0x096A` -> `0x0960`); WS low (=right)
    phases are exactly `0x0000` during the initial `gain_r=0` interval.
  - 140 consecutive left-channel words matched the 256-entry sine table
    at odd indices advancing +2 (start index 3), including negative half
    (min `-32630`, max `+32629`); 140 right words all zero.
  - Log: `LEFT_TABLE_START_IDX=3`,
    `RESULT: PASS (PT8211 WS high=left, low=right; signed scaling; initial L=full/R=0; ROM sequence)`,
    `SUMMARY bck_period_ns=666.664 left_words=140 right_words=140
    right_nonzero=0 left_min=-32630 left_max=32629 PA_EN=1 led=1`.
- **Driver unit test** (`scripts/pt8211/tb_pt8211_drive.v`, log
  `logs/pt8211_sim_drive_20261231.txt`): **PASS**.
  - Constant `idata = -2048`, `gain_l=200`, `gain_r=100`; decoded WS high
    (left) = `-1600` (`-2048*200>>8`), WS low (right) = `-800`
    (`-2048*100>>8`), confirming polarity, channel/gain selection and
    signed fractional scaling.
- **Fade envelope unit test** (`scripts/pt8211/tb_fade_pan.v`, log
  `logs/pt8211_sim_fade_pan_20261231.txt`): **PASS**.
  - Complementary gain sum always 255; triangle transitions every 6000
    cycles; 510 changes over full cycle; reset `gain_l=255/gain_r=0`;
    cycle 6000 -> L=254/R=1; cycle 1,530,000 -> L=0/R=255; cycle
    3,060,000 -> L=255/R=0 (full L->R->L period 3,060,000 clk_1p5m cycles
    = 2.04 s at 1.5 MHz).
- **Top integration / accelerated alternating fade**
  (`scripts/pt8211/tb_pt8211_pan.v`, `FADE_STEP_CYCLES=64` override, log
  `logs/pt8211_sim_pan_20261231.txt`): **PASS**.
  - Left starts full; right first nonzero after ~67 us (fade starts at 0,
    then ramps); right reaches >30000 amplitude as fade approaches full;
    left max ~30709/right max ~30683 over the 12 ms run; WS polarity and
    BCK period checked. `RESULT: PASS (alternating L/R fade: left starts
    full, right fades in to full as left fades out)`.
- Derived audible behavior (current RTL): continuous ~366.21 Hz
  (93.75 kHz word rate / 256 entries, period 2.7307 ms, ~17.8 cents below
  F#4) full-scale sine with **alternating left/right crossfade**:
  - reset starts left gain 255/right 0 (left full, right silent);
  - every 4 ms gain steps ±1/255; each fade (left full->silent or
    right silent->full) takes ~1.02 s; full L->R->L cycle ~2.04 s;
  - 8-bit gain resolution and linear (not equal-power) crossfade; maximum
    gain 255/256 (~-0.034 dB); both channels share the same sine table
    with one-table-step (1.40625 degree) offset; `PA_EN=1` always on;
  - LED `L16` toggles every 0.5 s (~1 Hz) independently.
  - The previous 2026-12-30 simulation log `logs/pt8211_sim_20261230.txt`
    corresponds to the pre-fade refresh testbench (historical baseline);
    current RTL is covered by the 2026-12-31 logs above.

## Final build evidence (pinned V1.9.12.04, 2026-12-31 follow-up)

- Build log: `logs/pt8211_build_pan_final_20261231.log`; 0 errors, 0
  warnings, only `NOTE (EX0101)` current top module `top`; 0 PnR
  warnings/errors.
- Timing (`impl/pnr/pt8211.tr`): 444 paths / 205 endpoints analyzed;
  **0 setup, 0 hold violated**; worst setup slack `+32.959 ns` (`clk`
  counter chain), worst hold slack `+0.425 ns`
  (`u_fade_pan/step_cnt_3_s0/Q -> D`), worst min pulse width `+16.189 ns`;
  no recovery/removal paths reported; TNS 0.000 for all clocks.
  Clocks: `clk` 27 MHz, Fmax 245.236 MHz; `clk_6m` 6 MHz generated;
  `clk_1p5m` 1.5 MHz, Fmax 129.373 MHz (multiplier/fade paths timed under
  `clk_1p5m`; the documented `addr_r` crossing exception still applies;
  no timing paths reported for `clk_6m`, unconstrained PLL CLKOUTP/D/D3
  clocks have no paths and no warnings).
- Resources (`impl/pnr/pt8211.rpt.txt`): Logic `154/20736` (149 LUT, 5 ALU,
  0 ROM16), Register `84/16173` (82 logic FF + 2 I/O FF, 0 latches),
  CLS `85/10368`, I/O Port `7/207` (bank 0: 1, bank 1: 5, bank 3: 1),
  BSRAM `1/46` pROM, DSP `0.5/24` (1 `MULT18X18` for gain multiply), clock
  resources PRIMARY 3/8, LW 1/8, GCLK_PIN 1/8, CLKDIV 1/8, rPLL 1/4;
  global clocks `clk_d`, `clk_6m_w`, `HP_BCK_d`.
- Pinout verified unchanged: clk H11/0 LVCMOS25/BankVccio 2.5; rst_n T10/3
  LVCMOS33/3.3 (`SI/D2`); HP_BCK N15/1, HP_WS P16/1, HP_DIN P15/1,
  PA_EN R16/1, led L16/1 all LVCMOS25/2.5 DRIVE=8; all 7 pins constrained
  (`Constraint=Y`), no auto-placed ports.
- Artifacts:
  - netlist `impl/gwsynthesis/pt8211.vg` SHA-256
    `b126f2445f3277026284b9ee3a2cd7a92dbf88d73828017f64887bab57c47b98`;
  - `.bin` SHA-256
    `c9d15d61e36c54c84c224a4ba6c35ed22df183c32154ce6bd9c2ae911df0d5b8`;
  - raw `.fs` 7,261,998 bytes SHA-256
    `31100d7689436e4d5b59b6cb9be3bfc31b0767f83e040b6aa907ef5293cef251`;
    Tool Version V1.9.12.04 (89079), Device Version C, package
    GW2A-18C-PBGA256, CheckSum `0xF0BF`, UserCode `0x0000F0BF`, Created
    `Thu Dec 31 12:56:55 2026`.
- Prebuilts (`logs/package_fs_xz_pt8211_pan_20261231.log`):
  - recommended `PT8211/pt8211.fs.xz`: 13,236 bytes, SHA-256
    `44c73af10f27a91bdb82580d94e3c64467504abd03645d4502ea3b25e17fcc48`;
    xz round-trip SHA-256 matches raw `.fs` `31100d76...` byte-for-byte.
  - preserved legacy `PT8211/pt8211_legacy.fs.xz`: 11,008 bytes,
    SHA-256 `c06c8560...`; round-trip raw 7,261,942 bytes SHA-256
    `e5e1721a...` matches upstream V1.9.8.09 prebuilt; no raw `.fs` tracked.
  - The earlier initial-refresh prebuilt (UserCode `0xA650`) was superseded
    by this follow-up build; historical hashes remain in `CHANGELOG.md`.

## Hardware verification (SRAM Program only; no Flash/SD)

- Pinned FT2CH `programmer_cli` resolved GW2A-18C (`0x0000081B`) at
  location `13041`; operation `SRAM Program` only.
- First attempt log `logs/pt8211_pan_program_20261231_125700.log` SHA-256
  `4d3ab3c396a72b77cd162ea1fe44d97a5ed539aeb0046879f934956d32bd6b1a`
  returned rc=17, `User Code is: 0x00000000`, "User code mismatch",
  `Status Code is: 0x00004460` (device did not complete configuration;
  likely transient board/cable state).
- Retry log `logs/pt8211_pan_retry_program_20261231_125937.log` SHA-256
  `96952989728553110ee550e0baae4315249d0cf2dacd4c95271c313d1f8863b2`:
  rc=0, `User Code is: 0x0000F0BF`, `Status Code is: 0x00006020`, cost
  5.48 s. SRAM Program succeeded; no Flash/SD writes.
- Physical audio output (alternating L/R ~366 Hz sine fade/polarity) was
  not captured by the host; audible confirmation with low volume remains
  a user bench check.
- 2026-12-31 direct-headphone check: user confirmed audible output from
  the Dock audio jack using the legacy `0x64B0` image loaded in SRAM
  (program log `logs/pt8211_legacy_program_20261231_162929.log`,
  UserCode `0x000064B0`, Status `0x00006020`, no Flash/SD writes; expected
  ~366 Hz steady sine, LED blinking). This confirms the PT8211 DAC,
  amplifier and AC-coupled output path work. Earlier host combo-jack
  capture attempts were inconclusive because the PC-side capture path
  also failed in a PC-only loopback test; see workspace
  `HANDOFF-20261231.md`.
- 2027-01-02 refreshed-image direct-headphone check: decompressed
  `PT8211/pt8211.fs.xz` to raw `.fs` (7,261,998 bytes, SHA-256
  `31100d7689436e4d5b59b6cb9be3bfc31b0767f83e040b6aa907ef5293cef251`)
  and ran SRAM Program only via `scripts/uart/board_sram_program.sh`
  (FT2CH location `12433`, GW2A-18C `0x0000081B`, no Flash/SD writes; log
  `logs/pt8211_pan_confirm_program_20270102_003949.log` SHA-256
  `08a2c02ef46429cf041f1314ff417470a076c8a6ee6af5459d63e8bb166923fc`,
  rc=0, UserCode `0x0000F0BF`, Status `0x00006020`). User confirmed the
  audible output is correct, including the left/right alternating fade
  envelope (~1.02 s/fade, ~2.04 s full cycle). Both PT8211 output content
  and the WS polarity/fade implementation are now hardware-confirmed on
  the Dock audio jack.

## Hygiene notes

- Documentation has SPDX `CC-BY-SA-4.0` headers; changed/new files contain
  no local absolute paths, usernames, or lab network identifiers;
  decompressed new `.fs.xz` scan clean. `git diff --check` clean;
  markdown relative-link check has no new broken links (only pre-existing
  `Lite-bottom_test_project/README.md` asset links remain outside this
  directory scope).
- Workspace scripts `scripts/pt8211/{build.tcl,run_build.sh,regen_ip.sh,
  package_fs_xz.sh,tb_pt8211.v,tb_pt8211_drive.v,tb_fade_pan.v,
  tb_pt8211_pan.v,rom_wave_sine_ref.hex}` and logs remain outside the
  demo repo.
