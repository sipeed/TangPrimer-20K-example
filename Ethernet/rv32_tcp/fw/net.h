#ifndef RV32_TCP_NET_H
#define RV32_TCP_NET_H
#include <stdint.h>
#include "lwip/netif.h"

extern struct netif rv_netif;
extern volatile uint32_t net_rx_frames;
extern volatile uint32_t net_tx_frames;
extern volatile uint32_t net_ip_changed;

uint32_t net_mac_status(void);
void net_init(void);
void net_poll(void);
#endif
