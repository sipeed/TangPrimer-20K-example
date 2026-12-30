#include "console.h"

#define UART_TX (*(volatile uint32_t *)0x80000400u)

void console_putc(char c) {
    UART_TX = (uint32_t)(uint8_t)c;
    for (volatile int i = 0; i < 2500; i++) { __asm__ volatile ("nop"); }
}
void console_puts(const char *s) {
    while (*s) console_putc(*s++);
}
void console_hex32(uint32_t v) {
    const char *h = "0123456789abcdef";
    console_putc('0'); console_putc('x');
    for (int i = 28; i >= 0; i -= 4)
        console_putc(h[(v >> i) & 0xf]);
}
void console_dec(uint32_t v) {
    char b[12]; int n = 0;
    if (!v) { console_putc('0'); return; }
    while (v && n < 11) { b[n++] = (char)('0' + (v % 10)); v /= 10; }
    while (n) console_putc(b[--n]);
}
