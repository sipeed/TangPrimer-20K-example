#ifndef RV32_TCP_CONSOLE_H
#define RV32_TCP_CONSOLE_H
#include <stdint.h>
void console_putc(char c);
void console_puts(const char *s);
void console_hex32(uint32_t v);
void console_dec(uint32_t v);
#endif
