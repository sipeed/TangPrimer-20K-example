# lwIP 2.2.1 (subset vendored for rv32_tcp)

Source release: https://download.savannah.nongnu.org/releases/lwip/lwip-2.2.1.zip
Upstream project: https://savannah.nongnu.org/projects/lwip/

License: **BSD-3-Clause**.
Copyright (c) 2001, 2002 Swedish Institute of Computer Science.
All rights reserved.

Additional copyright notices in individual source files are retained from
upstream lwIP 2.2.1 where present (for example Simon Goldschmidt / MINIX 3
Project notices). The full BSD-3-Clause conditions and disclaimer are in
`COPYING` in this directory.

Only the IPv4 core, ARP/ICMP/UDP/TCP, DHCP, AutoIP/ACD, ethernet netif and
headers needed by the bare-metal `rv32_tcp` firmware are included. HTTP/TCP
echo/UDP echo applications are implemented locally in `fw/`. The vendored
lwIP source/header files are upstream lwIP 2.2.1 files with their headers
preserved; local lwIP port/configuration glue (`fw/lwipopts.h`,
`fw/arch/cc.h`, `fw/net.c`, `fw/net.h`, etc.) is project code.
