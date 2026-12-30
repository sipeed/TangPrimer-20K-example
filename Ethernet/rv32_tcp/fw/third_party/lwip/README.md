# lwIP 2.2.1 (subset vendored for rv32_tcp)

Source: https://download.savannah.nongnu.org/releases/lwip/lwip-2.2.1.zip
License: BSD-3-Clause (see `COPYING`).

Only the IPv4 core, ARP/ICMP/UDP/TCP, DHCP, AutoIP/ACD, ethernet netif and
headers needed by the bare-metal `rv32_tcp` firmware are included.  HTTP/TCP
echo/UDP echo applications are implemented locally in `fw/`.
