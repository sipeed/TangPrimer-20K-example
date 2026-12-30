#ifndef LWIPOPTS_H
#define LWIPOPTS_H

#define NO_SYS                        1
#define LWIP_TIMERS                   1
#define LWIP_TIMERS_CUSTOM            0
#define SYS_LIGHTWEIGHT_PROT          0
#define LWIP_TCPIP_CORE_LOCKING       0

#define LWIP_NETCONN                  0
#define LWIP_SOCKET                   0
#define LWIP_NETIF_API                0
#define LWIP_NETIF_LOOPBACK           0
#define LWIP_HAVE_LOOPIF              0
#define LWIP_NETIF_HOSTNAME           0

#define LWIP_IPV4                     1
#define LWIP_IPV6                     0
#define IP_REASSEMBLY                 0
#define IP_FRAG                       0
#define LWIP_ARP                      1
#define LWIP_ETHERNET                 1
#define LWIP_ICMP                     1
#define LWIP_IGMP                     0
#define LWIP_UDP                      1
#define LWIP_TCP                      1
#define LWIP_RAW                      0
#define LWIP_DNS                      0

#define LWIP_DHCP                     1
#define LWIP_AUTOIP                   1
#define LWIP_DHCP_AUTOIP_COOP         1
#define LWIP_DHCP_AUTOIP_COOP_TRIES   3
#define LWIP_DHCP_DOES_ACD_CHECK      0
#define LWIP_DHCP_BOOTP_FILE          0
#define LWIP_DHCP_GET_NTP_SRV         0
#define LWIP_DHCP_DISCOVER_ADD_HOSTNAME 0

#define LWIP_NETIF_LINK_CALLBACK      0
#define LWIP_NETIF_STATUS_CALLBACK    1
#define LWIP_NETIF_EXT_STATUS_CALLBACK 0

#define LWIP_STATS                    0
#define LWIP_DEBUG                    0

#define MEM_ALIGNMENT                 4
#define MEM_SIZE                      (48 * 1024)
#define MEMP_NUM_PBUF                 16
#define MEMP_NUM_UDP_PCB              4
#define MEMP_NUM_TCP_PCB              4
#define MEMP_NUM_TCP_PCB_LISTEN       4
#define MEMP_NUM_TCP_SEG              24
#define MEMP_NUM_ARP_QUEUE            8
#define MEMP_NUM_REASSDATA            2
#define MEMP_NUM_FRAG_PBUF            4
#define MEMP_NUM_SYS_TIMEOUT          16
#define PBUF_POOL_SIZE                16
#define PBUF_POOL_BUFSIZE             1536

#define ARP_TABLE_SIZE                8
#define ARP_QUEUEING                  1

#define TCP_MSS                       1460
#define TCP_WND                       (4 * TCP_MSS)
#define TCP_SND_BUF                   (4 * TCP_MSS)
#define TCP_SND_QUEUELEN              ((4 * (TCP_SND_BUF) + (TCP_MSS - 1)) / (TCP_MSS))
#define TCP_QUEUE_OOSEQ               1
#define TCP_LISTEN_BACKLOG            0
#define TCP_OVERSIZE                  0

#define LWIP_TCP_KEEPALIVE            0
#define LWIP_SO_RCVTIMEO              0
#define LWIP_SO_SNDTIMEO              0
#define LWIP_SO_RCVBUF                0

#define LWIP_COMPAT_SOCKETS           0
#define LWIP_POSIX_SOCKETS_IO_NAMES   0
#define LWIP_PROVIDE_ERRNO            1

#include <stdint.h>
#define LWIP_RAND()                   lwip_rand()

uint32_t lwip_rand(void);

#endif /* LWIPOPTS_H */
