// lwIP netif driver for rv32_tcp RMII MAC (register/FIFO MMIO).
#include "net.h"
#include "lwip/init.h"
#include "lwip/netif.h"
#include "lwip/etharp.h"
#include "lwip/dhcp.h"
#include "lwip/autoip.h"
#include "lwip/timeouts.h"
#include "lwip/pbuf.h"
#include "lwip/ip4_addr.h"
#include "lwip/def.h"
#include "netif/ethernet.h"

#define MAC_STATUS  (*(volatile uint32_t *)0x80000000u)
#define MAC_RX_LEN  (*(volatile uint32_t *)0x80000004u)
#define MAC_RX_DATA (*(volatile uint32_t *)0x80000008u)
#define MAC_RX_POP  (*(volatile uint32_t *)0x8000000Cu)
#define MAC_TX_DATA (*(volatile uint32_t *)0x80000010u)
#define MAC_TX_LEN  (*(volatile uint32_t *)0x80000014u)
#define MAC_TX_KICK (*(volatile uint32_t *)0x80000018u)
#define MAC_ADDR_LO (*(volatile uint32_t *)0x80000020u)
#define MAC_ADDR_HI (*(volatile uint32_t *)0x80000024u)
#define MS_CNT      (*(volatile uint32_t *)0x80000804u)

struct netif rv_netif;
volatile uint32_t net_rx_frames;
volatile uint32_t net_tx_frames;
volatile uint32_t net_ip_changed;

static uint32_t rng_state = 0x12345678u;

uint32_t sys_now(void) { return MS_CNT; }

uint32_t lwip_rand(void) {
    uint32_t x = rng_state;
    x ^= x << 13; x ^= x >> 17; x ^= x << 5;
    rng_state = x;
    return x;
}

uint32_t net_mac_status(void) { return MAC_STATUS; }

static err_t low_level_output(struct netif *netif, struct pbuf *p) {
    (void)netif;
    // wait until MAC TX engine is idle (bounded)
    uint32_t t0 = MS_CNT;
    while ((MAC_STATUS & 0x04u) && ((uint32_t)(MS_CNT - t0) < 1000u)) { }
    if (MAC_STATUS & 0x04u) return ERR_IF;
    uint16_t total = p->tot_len;
    if (total < 14 || total > 1518) return ERR_IF;
    MAC_TX_LEN = total;
    uint32_t word = 0;
    uint32_t idx = 0;
    for (struct pbuf *q = p; q != NULL; q = q->next) {
        const uint8_t *src = (const uint8_t *)q->payload;
        for (uint16_t i = 0; i < q->len; i++) {
            word |= ((uint32_t)src[i]) << ((idx & 3u) * 8u);
            idx++;
            if ((idx & 3u) == 0u) {
                MAC_TX_DATA = word;
                word = 0;
            }
        }
    }
    if (idx & 3u) {
        MAC_TX_DATA = word;
        idx = (idx + 3u) & ~3u;
    }
    MAC_TX_KICK = 1u;
    net_tx_frames++;
    return ERR_OK;
}

static struct pbuf *low_level_input(void) {
    uint32_t st = MAC_STATUS;
    if (!(st & 0x02u)) {
        if (st & 0x08u) MAC_RX_POP = 1u; // clear sticky overflow
        return NULL;
    }
    uint16_t len = (uint16_t)(MAC_RX_LEN & 0x7ffu);
    if (len < 14 || len > 1518) {
        MAC_RX_POP = 1u;
        return NULL;
    }
    struct pbuf *p = pbuf_alloc(PBUF_RAW, len, PBUF_POOL);
    if (!p) {
        MAC_RX_POP = 1u;
        return NULL;
    }
    uint32_t idx = 0;
    uint32_t word = 0;
    for (struct pbuf *q = p; q != NULL; q = q->next) {
        uint8_t *dst = (uint8_t *)q->payload;
        for (uint16_t i = 0; i < q->len; i++) {
            if ((idx & 3u) == 0u)
                word = MAC_RX_DATA;
            *dst++ = (uint8_t)(word >> ((idx & 3u) * 8u));
            idx++;
        }
    }
    MAC_RX_POP = 1u;
    net_rx_frames++;
    return p;
}

static err_t netif_init_cb(struct netif *netif) {
    uint32_t lo = MAC_ADDR_LO;
    uint32_t hi = MAC_ADDR_HI;
    netif->name[0] = 'r';
    netif->name[1] = 'v';
    netif->hwaddr_len = 6;
    netif->hwaddr[0] = (uint8_t)((hi >> 8) & 0xffu);
    netif->hwaddr[1] = (uint8_t)(hi & 0xffu);
    netif->hwaddr[2] = (uint8_t)((lo >> 24) & 0xffu);
    netif->hwaddr[3] = (uint8_t)((lo >> 16) & 0xffu);
    netif->hwaddr[4] = (uint8_t)((lo >> 8) & 0xffu);
    netif->hwaddr[5] = (uint8_t)(lo & 0xffu);
    netif->mtu = 1500;
    netif->flags = NETIF_FLAG_BROADCAST | NETIF_FLAG_ETHARP;
    netif->output = etharp_output;
    netif->linkoutput = low_level_output;
    rng_state = lo ^ hi ^ 0x9e3779b9u;
    return ERR_OK;
}

static void netif_status_cb(struct netif *netif) {
    (void)netif;
    net_ip_changed = 1;
}

void net_init(void) {
    lwip_init();
    ip4_addr_t ip, nm, gw;
    ip4_addr_set_zero(&ip);
    ip4_addr_set_zero(&nm);
    ip4_addr_set_zero(&gw);
    netif_add(&rv_netif, &ip, &nm, &gw, NULL, netif_init_cb, ethernet_input);
    netif_set_default(&rv_netif);
    netif_set_status_callback(&rv_netif, netif_status_cb);
    netif_set_up(&rv_netif);
}

void net_poll(void) {
    uint32_t st = MAC_STATUS;
    if ((st & 0x08u) && !(st & 0x02u))
        MAC_RX_POP = 1u;
    if (st & 0x02u) {
        struct pbuf *p = low_level_input();
        if (p) {
            if (rv_netif.input(p, &rv_netif) != ERR_OK)
                pbuf_free(p);
        }
    }
}
