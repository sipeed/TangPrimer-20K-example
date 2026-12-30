// Early boot code: no globals/initialized data are used before DDR3 is
// calibrated, .data is copied to DDR3 and .bss is cleared.
#include <stdint.h>

#define UART_TX  (*(volatile uint32_t *)0x80000400u)
#define GPIO_REG (*(volatile uint32_t *)0x80000800u)
#define MS_CNT   (*(volatile uint32_t *)0x80000804u)

extern uint32_t _data_load_start[];
extern uint32_t _data_start[];
extern uint32_t _data_end[];
extern uint32_t _bss_start[];
extern uint32_t _bss_end[];

void app_main(void);

static void boot_delay(volatile int n) {
    while (n--) { __asm__ volatile ("nop"); }
}
static void boot_putc(char c) {
    UART_TX = (uint32_t)(uint8_t)c;
    boot_delay(2500);
}
static void boot_puts(const char *s) {
    while (*s) boot_putc(*s++);
}
static void boot_hex(uint32_t v) {
    const char *h = "0123456789abcdef";
    boot_putc('0'); boot_putc('x');
    for (int i = 28; i >= 0; i -= 4) boot_putc(h[(v >> i) & 0xf]);
}
static void boot_dec(uint32_t v) {
    char b[12]; int n = 0;
    if (!v) { boot_putc('0'); return; }
    while (v && n < 11) { b[n++] = (char)('0' + (v % 10)); v /= 10; }
    while (n) boot_putc(b[--n]);
}

void boot_main(void) {
    volatile uint32_t *gpio = (volatile uint32_t *)0x80000800u;
    volatile uint32_t *uart = (volatile uint32_t *)0x80000400u;
    volatile uint32_t *ms   = (volatile uint32_t *)0x80000804u;
    (void)gpio; (void)uart; (void)ms;

    // LEDs off during boot (active-low); heartbeat becomes visible after init.
    GPIO_REG = 0x3f;

    boot_puts("\r\nrv32_tcp boot\r\n");

    uint32_t t0 = MS_CNT;
    while (!(GPIO_REG & 0x40u)) {
        if ((uint32_t)(MS_CNT - t0) > 4000u) break;
        boot_delay(100);
    }
    uint32_t gpio_st = GPIO_REG;
    boot_puts("DDR calib=");
    boot_putc((gpio_st & 0x40u) ? '1' : '0');
    boot_puts(" pll_lock=");
    boot_putc((gpio_st & 0x80u) ? '1' : '0');
    boot_puts("\r\n");
    if (!(gpio_st & 0x40u)) {
        boot_puts("FATAL: DDR3 calibration timeout\r\n");
        while (1) {
            boot_delay(2000000);
            GPIO_REG = (GPIO_REG & 0x04u) ? 0x00u : 0x3fu;
        }
    }

    // Copy initialized data from ROM/LMA to DDR3 (cached CPU accesses).
    volatile uint32_t *src = (volatile uint32_t *)_data_load_start;
    volatile uint32_t *dst = (volatile uint32_t *)_data_start;
    volatile uint32_t *dst_end = (volatile uint32_t *)_data_end;
    while (dst < dst_end) *dst++ = *src++;

    // Clear BSS in DDR3.
    volatile uint32_t *p = (volatile uint32_t *)_bss_start;
    volatile uint32_t *pe = (volatile uint32_t *)_bss_end;
    while (p < pe) *p++ = 0;

    boot_puts("boot init ms=");
    boot_dec((uint32_t)(MS_CNT - t0));
    boot_puts("\r\n");

    app_main();
    while (1) { }
}
