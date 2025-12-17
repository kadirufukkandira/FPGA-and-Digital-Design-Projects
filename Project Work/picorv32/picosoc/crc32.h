#ifndef CRC32_H
#define CRC32_H

#include <stddef.h>
#include <stdint.h>

typedef uint32_t DWORD;

DWORD crc32buf(char *buf, size_t len);

#endif
