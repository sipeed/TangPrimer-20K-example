<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# DDR-test Development notes

Detailed technical and verification notes for the DDR-test demo. See
[README.md](./README.md) for concise usage and [CHANGELOG.md](./CHANGELOG.md)
for the dated change and verification record.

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
