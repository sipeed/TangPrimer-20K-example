// rv32_tcp application: lwIP DHCP + AutoIP, ICMP, TCP echo, HTTP status, UDP echo.
#include <stdint.h>
#include "console.h"
#include "net.h"
#include "lwip/init.h"
#include "lwip/netif.h"
#include "lwip/dhcp.h"
#include "lwip/autoip.h"
#include "lwip/timeouts.h"
#include "lwip/tcp.h"
#include "lwip/udp.h"
#include "lwip/ip4_addr.h"
#include "lwip/pbuf.h"

#define GPIO_REG (*(volatile uint32_t *)0x80000800u)
#define MS_CNT   (*(volatile uint32_t *)0x80000804u)

static struct tcp_pcb *echo_listen;
static struct tcp_pcb *http_listen;
static struct udp_pcb *udp_echo_pcb;
static volatile uint32_t tcp_conns;
static volatile uint32_t http_reqs;
static volatile uint32_t udp_reqs;

static void print_ip(const ip4_addr_t *ip) {
    const uint8_t *b = (const uint8_t *)ip;
    console_dec(b[0]); console_putc('.');
    console_dec(b[1]); console_putc('.');
    console_dec(b[2]); console_putc('.');
    console_dec(b[3]);
}

static void print_net_status(const char *tag) {
    const ip4_addr_t *ip = ip_2_ip4(&rv_netif.ip_addr);
    const ip4_addr_t *nm = ip_2_ip4(&rv_netif.netmask);
    const ip4_addr_t *gw = ip_2_ip4(&rv_netif.gw);
    const uint8_t *b = (const uint8_t *)ip;
    console_puts(tag);
    console_puts(" ip="); print_ip(ip);
    console_puts(" mask="); print_ip(nm);
    console_puts(" gw="); print_ip(gw);
    if (ip4_addr_isany_val(*ip))
        console_puts(" mode=none");
    else if (b[0] == 169 && b[1] == 254)
        console_puts(" mode=AutoIP(169.254)");
    else if (dhcp_supplied_address(&rv_netif))
        console_puts(" mode=DHCP");
    else
        console_puts(" mode=static");
    console_puts("\r\n");
}

// ---------------------------------------------------------------------------
// TCP echo server (port 7)
// ---------------------------------------------------------------------------
static void echo_err(void *arg, err_t err) {
    (void)arg; (void)err;
}

static err_t echo_recv(void *arg, struct tcp_pcb *pcb, struct pbuf *p, err_t err) {
    (void)arg;
    if (p == NULL) {
        if (err == ERR_OK) tcp_close(pcb);
        return ERR_OK;
    }
    if (err != ERR_OK) {
        pbuf_free(p);
        return err;
    }
    tcp_recved(pcb, p->tot_len);
    for (struct pbuf *q = p; q != NULL; q = q->next) {
        err_t e = tcp_write(pcb, q->payload, q->len, TCP_WRITE_FLAG_COPY);
        if (e != ERR_OK) {
            pbuf_free(p);
            return e;
        }
    }
    tcp_output(pcb);
    pbuf_free(p);
    return ERR_OK;
}

static err_t echo_accept(void *arg, struct tcp_pcb *newpcb, err_t err) {
    (void)arg;
    if (err != ERR_OK || newpcb == NULL) return ERR_VAL;
    tcp_recv(newpcb, echo_recv);
    tcp_arg(newpcb, NULL);
    tcp_err(newpcb, echo_err);
    tcp_conns++;
    return ERR_OK;
}

// ---------------------------------------------------------------------------
// Minimal HTTP server (port 80)
// ---------------------------------------------------------------------------
struct sbuf { char *buf; int len; int cap; };

static void sb_putc(struct sbuf *s, char c) {
    if (s->len < s->cap - 1) s->buf[s->len++] = c;
}
static void sb_puts(struct sbuf *s, const char *str) {
    while (*str) sb_putc(s, *str++);
}
static void sb_dec(struct sbuf *s, uint32_t v) {
    char b[12]; int n = 0;
    if (!v) { sb_putc(s, '0'); return; }
    while (v && n < 11) { b[n++] = (char)('0' + (v % 10)); v /= 10; }
    while (n) sb_putc(s, b[--n]);
}
static void sb_ip(struct sbuf *s, const ip4_addr_t *ip) {
    const uint8_t *b = (const uint8_t *)ip;
    sb_dec(s, b[0]); sb_putc(s, '.');
    sb_dec(s, b[1]); sb_putc(s, '.');
    sb_dec(s, b[2]); sb_putc(s, '.');
    sb_dec(s, b[3]);
}
static void sb_mac(struct sbuf *s, const uint8_t *m) {
    static const char *hex = "0123456789abcdef";
    for (int i = 0; i < 6; i++) {
        if (i) sb_putc(s, ':');
        sb_putc(s, hex[m[i] >> 4]);
        sb_putc(s, hex[m[i] & 0xf]);
    }
}

static err_t http_recv(void *arg, struct tcp_pcb *pcb, struct pbuf *p, err_t err) {
    (void)arg;
    if (p == NULL) {
        if (err == ERR_OK) tcp_close(pcb);
        return ERR_OK;
    }
    if (err != ERR_OK) { pbuf_free(p); return err; }
    tcp_recved(pcb, p->tot_len);
    pbuf_free(p);
    http_reqs++;

    static char body[512];
    static char resp[768];
    struct sbuf b = { body, 0, (int)sizeof(body) };
    const ip4_addr_t *ip = ip_2_ip4(&rv_netif.ip_addr);
    const ip4_addr_t *nm = ip_2_ip4(&rv_netif.netmask);
    const ip4_addr_t *gw = ip_2_ip4(&rv_netif.gw);
    const uint8_t *ipb = (const uint8_t *)ip;

    sb_puts(&b, "rv32_tcp (GW2A-18C VexRiscv + lwIP 2.2.1)\r\n");
    sb_puts(&b, "MAC: "); sb_mac(&b, rv_netif.hwaddr); sb_puts(&b, "\r\n");
    sb_puts(&b, "IP: "); sb_ip(&b, ip);
    sb_puts(&b, "  mask: "); sb_ip(&b, nm);
    sb_puts(&b, "  gw: "); sb_ip(&b, gw); sb_puts(&b, "\r\n");
    sb_puts(&b, "mode: ");
    if (ip4_addr_isany_val(*ip)) sb_puts(&b, "no-address");
    else if (ipb[0] == 169 && ipb[1] == 254) sb_puts(&b, "AutoIP/link-local");
    else if (dhcp_supplied_address(&rv_netif)) sb_puts(&b, "DHCP");
    else sb_puts(&b, "static");
    sb_puts(&b, "\r\nuptime_ms: "); sb_dec(&b, MS_CNT);
    sb_puts(&b, "\r\nrx_frames: "); sb_dec(&b, net_rx_frames);
    sb_puts(&b, "\r\ntx_frames: "); sb_dec(&b, net_tx_frames);
    sb_puts(&b, "\r\ntcp_conns: "); sb_dec(&b, tcp_conns);
    sb_puts(&b, "\r\nhttp_reqs: "); sb_dec(&b, http_reqs);
    sb_puts(&b, "\r\nudp_reqs: "); sb_dec(&b, udp_reqs);
    sb_puts(&b, "\r\nservices: tcp-echo:7 http:80 udp-echo:12345 icmp:enabled\r\n");

    struct sbuf r = { resp, 0, (int)sizeof(resp) };
    sb_puts(&r, "HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nConnection: close\r\nContent-Length: ");
    sb_dec(&r, (uint32_t)b.len);
    sb_puts(&r, "\r\n\r\n");
    for (int i = 0; i < b.len; i++) sb_putc(&r, body[i]);

    tcp_write(pcb, resp, (uint16_t)r.len, TCP_WRITE_FLAG_COPY);
    tcp_output(pcb);
    tcp_close(pcb);
    return ERR_OK;
}

static err_t http_accept(void *arg, struct tcp_pcb *newpcb, err_t err) {
    (void)arg;
    if (err != ERR_OK || newpcb == NULL) return ERR_VAL;
    tcp_recv(newpcb, http_recv);
    tcp_arg(newpcb, NULL);
    tcp_err(newpcb, echo_err);
    return ERR_OK;
}

// ---------------------------------------------------------------------------
// UDP echo (port 12345)
// ---------------------------------------------------------------------------
static void udp_recv_cb(void *arg, struct udp_pcb *pcb, struct pbuf *p,
                        const ip_addr_t *addr, u16_t port) {
    (void)arg;
    if (!p) return;
    udp_reqs++;
    udp_sendto(pcb, p, addr, port);
    pbuf_free(p);
}

static struct tcp_pcb *make_listener(u16_t port, tcp_accept_fn accept) {
    struct tcp_pcb *pcb = tcp_new();
    if (!pcb) return NULL;
    if (tcp_bind(pcb, IP_ADDR_ANY, port) != ERR_OK) {
        tcp_close(pcb);
        return NULL;
    }
    pcb = tcp_listen(pcb);
    if (!pcb) return NULL;
    tcp_accept(pcb, accept);
    return pcb;
}

static void setup_servers(void) {
    echo_listen = make_listener(7, echo_accept);
    http_listen = make_listener(80, http_accept);
    udp_echo_pcb = udp_new();
    if (udp_echo_pcb) {
        if (udp_bind(udp_echo_pcb, IP_ADDR_ANY, 12345) == ERR_OK)
            udp_recv(udp_echo_pcb, udp_recv_cb, NULL);
    }
    console_puts("servers: tcp-echo:");
    console_dec(echo_listen ? 7 : 0);
    console_puts(" http:");
    console_dec(http_listen ? 80 : 0);
    console_puts(" udp-echo:");
    console_dec(udp_echo_pcb ? 12345 : 0);
    console_puts("\r\n");
}

void app_main(void) {
    console_puts("\r\nrv32_tcp lwIP 2.2.1 DHCP/AutoIP demo\r\n");
    net_init();
    setup_servers();
    print_net_status("NET");

    int last_link = -1;
    int hb = 0;
    uint32_t last_hb_ms = MS_CNT;

    while (1) {
        net_poll();
        sys_check_timeouts();

        uint32_t st = net_mac_status();
        int link = ((st & 0x01u) != 0) && ((st & 0x10u) != 0);
        if (link != last_link) {
            last_link = link;
            if (link) {
#ifdef FORCE_AUTOIP
                console_puts("LINK up, FORCE_AUTOIP test (169.254/16)\r\n");
                netif_set_link_up(&rv_netif);
                autoip_start(&rv_netif);
#else
                console_puts("LINK up, starting DHCP (AutoIP fallback 169.254/16)\r\n");
                netif_set_link_up(&rv_netif);
                dhcp_start(&rv_netif);
#endif
            } else {
                console_puts("LINK down\r\n");
                netif_set_link_down(&rv_netif);
                dhcp_stop(&rv_netif);
                autoip_stop(&rv_netif);
                net_ip_changed = 1;
            }
        }

        if (net_ip_changed) {
            net_ip_changed = 0;
            print_net_status("IP");
        }

        uint32_t now = MS_CNT;
        if ((uint32_t)(now - last_hb_ms) >= 500u) {
            last_hb_ms = now;
            hb = !hb;
        }
        // active-low LEDs: 0=link, 1=DHCP IP, 2=AutoIP, 3=heartbeat, 5=~heartbeat
        uint32_t led = 0x3fu;
        if (link) led &= ~0x01u;
        const ip4_addr_t *ip = ip_2_ip4(&rv_netif.ip_addr);
        const uint8_t *b = (const uint8_t *)ip;
        int has_ip = !ip4_addr_isany_val(*ip);
        int ll = has_ip && (b[0] == 169 && b[1] == 254);
        if (has_ip && !ll) led &= ~0x02u;
        if (ll) led &= ~0x04u;
        if (hb) { led &= ~0x08u; led &= ~0x20u; }
        else    { led &= ~0x10u; }
        GPIO_REG = led;
    }
}
