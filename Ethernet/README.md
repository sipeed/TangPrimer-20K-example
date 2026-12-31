<!-- SPDX-License-Identifier: CC-BY-SA-4.0 -->

# Ethernet examples for Tang Primer 20K

This directory contains two Ethernet projects for the Tang Primer 20K
(`GW2A-18C` / `GW2A-LV18PG256C8/I7`) and its Dock RTL8201F PHY:

- [`rv32_tcp/`](./rv32_tcp/README.md) — new bare-metal RV32 VexRiscv +
  lwIP 2.2.1 + DDR3 demo with DHCP, AutoIP (`169.254.x.x`) fallback, ICMP
  ping, TCP echo (port 7), HTTP status page (port 80) and UDP echo (port
  12345). Licensing: VexRiscv MIT (`rv32_tcp/src/vexriscv/LICENSE`),
  lwIP 2.2.1 BSD-3-Clause (`rv32_tcp/fw/third_party/lwip/COPYING`,
  copyright (c) 2001, 2002 Swedish Institute of Computer Science), RMII
  MAC approach derived from Apache-2.0 `verilog_UDP`. See
  [rv32_tcp/README.md](./rv32_tcp/README.md),
  [rv32_tcp/Development notes.md](./rv32_tcp/Development%20notes.md) and
  [rv32_tcp/CHANGELOG.md](./rv32_tcp/CHANGELOG.md).
- [`verilog_UDP/udp_18k/`](./verilog_UDP/udp_18k/udp_18k.gprj) — UDP/ARP
  echo demo by LAKKA/JA_P_S, restructured for readability and refreshed with
  **Gowin EDA V1.9.12.04 (89079)**. The FPGA IP and MAC are top-level
  parameters in `udp_18k/src/top.sv`: `IP_ADR` (default `192.168.15.14`)
  and `MAC_ADR` (default `06:00:AA:BB:0C:DD`). Recommended prebuilt:
  [`udp_18k.fs.xz`](./verilog_UDP/udp_18k/udp_18k.fs.xz) (V1.9.12.04,
  UserCode `0x00007491`); preserved original:
  [`udp_18k_legacy.fs.xz`](./verilog_UDP/udp_18k/udp_18k_legacy.fs.xz).
  Host test [`udp_test.py`](./verilog_UDP/udp_test.py), quick start
  [`verilog_UDP/usage.md`](./verilog_UDP/usage.md), full docs
  [`verilog_UDP/README.md`](./verilog_UDP/README.md),
  [`verilog_UDP/Development notes.md`](./verilog_UDP/Development%20notes.md)
  and [`verilog_UDP/CHANGELOG.md`](./verilog_UDP/CHANGELOG.md). The original
  multilingual implementation notes are retained below.

---

# UDP and ARP Implementation

**Warning:** This code was written by the author while highly intoxicated, therefore it is rather messy, though functional. The author takes no responsibility for any issues within the code.

## Features

The code includes the following functionalities:

- ARP reception and response, as well as ARP request
- UDP packet sending and reception
- Generation and verification of UDP checksum

*Note:* The code is suitable for IPv4 only.

The Verilog file for the UDP interface can be found at: `udp_18k/src/udp.sv`

In the top-level file `udp_18k/src/top.sv`, the FPGA IP and MAC are top-level parameters `IP_ADR` (default `192.168.15.14`) and `MAC_ADR` (default `06:00:AA:BB:0C:DD`).

This code will send received packets to the source port +1 of the source address.

## Testing

`udp_test.py` includes a test case, which has been tested on Linux but not on Windows. For this test case, please set the local IP address to `192.168.15.15`. Many abnormal terminations of the test case are due to the inability to open ports or the failure to timely listen to received packets. If necessary, please add a delay.

## Interface and Compatibility

This code uses an RMII interface, and is only suitable for 100M Ethernet, not suitable for 10M Ethernet.

The serial management interface of this code is only suitable for RTL8201. It configures the CRS/CRS_DV pin as RXDV function, waits for the connection to be established, sets the `phy_rdy` bit (i.e., sets the ready interface), and then can start working. This logic could be modified for other PHY chips if needed.

This code is written in System Verilog and is not compatible with Verilog 2005.

## Clock Generation and Usage

The code uses Gowin's PLL to generate a 1MHz clock and does not use any primitives apart from this.

## Warranty and Issues

This code comes with no warranty, but if you encounter any bugs, please feel free to raise an issue.

## Usage and Attribution

This code is free to use, but please retain the author information.

## Author

LAKKA/JA_P_S

# UDP 和 ARP 实现

**警告：**这段代码是作者在烂醉如泥的状态下编写的，因此可能显得混乱，但基本上功能是正常的。作者对代码中的任何问题不承担责任。

## 功能

这段代码包括以下功能：

- ARP 接收和回复，以及 ARP 请求
- UDP 包的发送和接收
- UDP 校验和的生成和验证

*注意：* 该代码仅适用于 IPv4。

UDP 接口的 Verilog 文件可以在这里找到：`udp_18k/src/udp.sv`

在本项目的顶级文件 `udp_18k/src/top.sv` 中，FPGA 的 IP 和 MAC 为顶层参数 `IP_ADR`（默认 `192.168.15.14`）与 `MAC_ADR`（默认 `06:00:AA:BB:0C:DD`）。

这段代码会将接收到的数据包发送到源地址的源端口 +1 的端口。

## 测试

`udp_test.py` 包含了一个测试用例，已在 Linux 上测试，但未在 Windows 上测试。对于这个测试用例，请将本地 IP 地址设置为 `192.168.15.15`。测试用例的异常结束很多来自于端口无法打开以及没有来得及监听到收到的包，如果需要的话，请增加延时。

## 接口和兼容性

这段代码使用 RMII 接口，仅适用于 100M 以太网，不适用于 10M 以太网。

这段代码的串行管理接口仅适用于 RTL8201。它将 CRS/CRS_DV 引脚配置为 RXDV 功能，等待连接建立后，设置 `phy_rdy` 位（即设置 ready 接口），然后可以开始工作。如果需要，可以修改此逻辑以用于其他 PHY 芯片。

这段代码使用 System Verilog 编写，不兼容于 Verilog 2005。

## 时钟生成和使用

这段代码使用 Gowin 的 PLL 生成一个 1MHz 的时钟，除此之外没有使用任何原语。

## 保修和问题

这段代码不提供任何保修，但如果你发现任何问题，请随时提出问题。

## 使用和归属

这段代码可以免费使用，但请保留作者信息。

## 作者

LAKKA/JA_P_S

# UDPおよびARPの実装

**警告:** このコードは作者が泥酔状態で書かれましたので、非常に混乱していますが、基本的には機能します。作者はコード内の問題について一切の責任を負いません。

## 特徴

このコードには以下の機能が含まれています：

- ARP受信と応答、およびARPリクエスト
- UDPパケットの送信と受信
- UDPチェックサムの生成と検証

*注意:* このコードはIPv4専用です。

UDPインターフェイスのVerilogファイルは、`udp_18k/src/udp.sv`にあります。

このプロジェクトのトップレベルのファイル`udp_18k/src/top.sv`では、FPGAのIPとMACはトップレベルパラメータ`IP_ADR`（デフォルト`192.168.15.14`）と`MAC_ADR`（デフォルト`06:00:AA:BB:0C:DD`）で設定されています。

このコードは、受信したパケットを送信元アドレスの送信元ポート+1のポートに送信します。

## テスト

`udp_test.py`にはテストケースが含まれており、Linux上でテストされていますが、Windows上ではテストされていません。このテストケースを使用する場合は、ローカルIPアドレスを`192.168.15.15`に設定してください。テストケースの異常終了の多くは、ポートが開かれない、または受信したパケットをタイムリーにリッスンできないことに起因します。必要であれば、遅延を追加してください。

## インターフェイスと互換性

このコードはRMIIインターフェイスを使用し、100M Ethernet専用であり、10M Ethernetには適していません。

このコードのシリアル管理インターフェイスはRTL8201専用です。これはCRS/CRS_DVピンをRXDV機能として設定し、接続が確立されるのを待ってから`phy_rdy`ビットを設定（つまり、readyインターフェイスを設定）し、その後作業を開始します。必要であれば、このロジックは他のPHYチップに対して修正可能です。

このコードはSystem Verilogで記述されており、Verilog 2005とは互換性がありません。

## クロック生成と使用

このコードはGowinのPLLを使用して1MHzのクロックを生成し、それ以外のプリミティブは使用していません。

## 保証と問題

このコードには保証はありませんが、バグを発見した場合は気軽に問題を提出してください。

## 使用と帰属

このコードは自由に使用することができますが、作者の情報を保持してください。

## 作者

LAKKA/JA_P_S
