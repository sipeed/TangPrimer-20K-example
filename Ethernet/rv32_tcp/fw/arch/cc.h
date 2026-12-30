#ifndef LWIP_ARCH_CC_H
#define LWIP_ARCH_CC_H

#include <stdint.h>
#include <stddef.h>

#define BYTE_ORDER LITTLE_ENDIAN

/* No stdio/abort in freestanding firmware. */
#define LWIP_PLATFORM_DIAG(x) do { } while (0)
#define LWIP_PLATFORM_ASSERT(x) do { while (1) { } } while (0)

#ifndef LWIP_NO_INTTYPES_H
#define LWIP_NO_INTTYPES_H 1
#endif
#ifndef LWIP_NO_LIMITS_H
#define LWIP_NO_LIMITS_H 1
#endif
#ifndef INT_MAX
#define INT_MAX 2147483647
#endif
#ifndef UINT_MAX
#define UINT_MAX 4294967295U
#endif

#endif /* LWIP_ARCH_CC_H */
