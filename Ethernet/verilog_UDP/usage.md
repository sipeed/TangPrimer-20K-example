<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# UDP demo usage

Quick-start steps for the original UDP echo demo (see
[README.md](./README.md) for full documentation, pins and the refreshed
V1.9.12.04 build notes):

1. Decompress and load the prebuilt to SRAM with Gowin Programmer:
   `xz -dc udp_18k.fs.xz > udp_18k.fs` (use `udp_18k_legacy.fs.xz` for the
   preserved original V1.9.9 Beta-1 image). Do not write Flash/SD unless
   intended.
2. Connect the board Ethernet port to the host/switch with an Ethernet cable
   and wait a few seconds for the RTL8201F SMI initialization/link
   negotiation.
3. Configure the host wired interface with an address that can reach the
   board's default `192.168.15.14` (for example `192.168.15.15/24`), or use
   the firmware-accepted broadcast destination `255.255.255.255`. Ensure
   the host firewall allows inbound UDP port 5001 if needed:

   ```bash
   # Default IPs (host 192.168.15.15/24):
   python3 udp_test.py --board-ip 192.168.15.14 --host-ip 192.168.15.15 \
     --bind-dev eth0 --count 500

   # Broadcast fallback for another host subnet:
   python3 udp_test.py --board-ip 255.255.255.255 --host-ip <host-ip> \
     --bind-dev <iface> --count 100
   ```

4. A passing run prints `RESULT: PASS (...)` and exits 0; timeouts or payload
   mismatches print `[FAIL]` and exit non-zero. `udp_test.py --help` lists
   all options.

The board echoes each received UDP datagram back to the sender IP at
`source_port + 1` with the same payload (reply UDP source port is 11451).
The original upstream usage pictures are retained below.

![tang_primer_20k_udp_test](./../../.assets/tang_primer_20k_udp_test.png)

![tang_primer_20k_udp_loop_test](./../../.assets/tang_primer_20k_udp_loop_test.png)

Original upstream note: this is a UDP loopback demo; if a packet is lost or
the board is unresponsive after an interrupted run, reload the bitstream to
SRAM and rerun the test. If you meet trouble, see the original author's
repository: [ZiyangYE/Verilog_TCP](https://github.com/ZiyangYE/Verilog_TCP).
