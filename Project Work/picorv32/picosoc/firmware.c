/*
 *  PicoSoC - A simple example SoC using PicoRV32
 *
 *  Copyright (C) 2017  Claire Xenia Wolf <claire@yosyshq.com>
 *
 *  Permission to use, copy, modify, and/or distribute this software for any
 *  purpose with or without fee is hereby granted, provided that the above
 *  copyright notice and this permission notice appear in all copies.
 *
 *  THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
 *  WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
 *  MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR
 *  ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
 *  WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
 *  ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF
 *  OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.
 *
 */

#include <stdint.h>
#include <stdbool.h>


#include "bitops.h"
#include "crc32.h"

#ifdef ICEBREAKER
#  define MEM_TOTAL 0x20000 /* 128 KB */
#elif HX8KDEMO
#  define MEM_TOTAL 0x200 /* 2 KB */
#else
#  error "Set -DICEBREAKER or -DHX8KDEMO when compiling firmware.c"
#endif



#define reg_spictrl (*(volatile uint32_t*)0x02000000)
#define reg_uart_clkdiv (*(volatile uint32_t*)0x02000004)
#define reg_uart_data (*(volatile uint32_t*)0x02000008)
#define reg_leds (*(volatile uint32_t*)0x03000000)

// --------------------------------------------------------

extern uint32_t flashio_worker_begin;
extern uint32_t flashio_worker_end;

void flashio(uint8_t *data, int len, uint8_t wrencmd)
{
    uint32_t func[&flashio_worker_end - &flashio_worker_begin];

    uint32_t *src_ptr = &flashio_worker_begin;
    uint32_t *dst_ptr = func;

    while (src_ptr != &flashio_worker_end)
        *(dst_ptr++) = *(src_ptr++);

    ((void(*)(uint8_t*, uint32_t, uint32_t))func)(data, len, wrencmd);
}

#ifdef HX8KDEMO
void set_flash_qspi_flag()
{
    uint8_t buffer[8];
    uint32_t addr_cr1v = 0x800002;

    // Read Any Register (RDAR 65h)
    buffer[0] = 0x65;
    buffer[1] = addr_cr1v >> 16;
    buffer[2] = addr_cr1v >> 8;
    buffer[3] = addr_cr1v;
    buffer[4] = 0; // dummy
    buffer[5] = 0; // rdata
    flashio(buffer, 6, 0);
    uint8_t cr1v = buffer[5];

    // Write Enable (WREN 06h) + Write Any Register (WRAR 71h)
    buffer[0] = 0x71;
    buffer[1] = addr_cr1v >> 16;
    buffer[2] = addr_cr1v >> 8;
    buffer[3] = addr_cr1v;
    buffer[4] = cr1v | 2; // Enable QSPI
    flashio(buffer, 5, 0x06);
}

void set_flash_latency(uint8_t value)
{
    reg_spictrl = (reg_spictrl & ~0x007f0000) | ((value & 15) << 16);

    uint32_t addr = 0x800004;
    uint8_t buffer_wr[5] = {0x71, addr >> 16, addr >> 8, addr, 0x70 | value};
    flashio(buffer_wr, 5, 0x06);
}

void set_flash_mode_spi()
{
    reg_spictrl = (reg_spictrl & ~0x00700000) | 0x00000000;
}

void set_flash_mode_dual()
{
    reg_spictrl = (reg_spictrl & ~0x00700000) | 0x00400000;
}

void set_flash_mode_quad()
{
    reg_spictrl = (reg_spictrl & ~0x00700000) | 0x00200000;
}

void set_flash_mode_qddr()
{
    reg_spictrl = (reg_spictrl & ~0x00700000) | 0x00600000;
}
#endif

#ifdef ICEBREAKER
void set_flash_qspi_flag()
{
    uint8_t buffer[8];

    // Read Configuration Registers (RDCR1 35h)
    buffer[0] = 0x35;
    buffer[1] = 0x00; // rdata
    flashio(buffer, 2, 0);
    uint8_t sr2 = buffer[1];

    // Write Enable Volatile (50h) + Write Status Register 2 (31h)
    buffer[0] = 0x31;
    buffer[1] = sr2 | 2; // Enable QSPI
    flashio(buffer, 2, 0x50);
}

void set_flash_mode_spi()
{
    reg_spictrl = (reg_spictrl & ~0x007f0000) | 0x00000000;
}

void set_flash_mode_dual()
{
    reg_spictrl = (reg_spictrl & ~0x007f0000) | 0x00400000;
}

void set_flash_mode_quad()
{
    reg_spictrl = (reg_spictrl & ~0x007f0000) | 0x00240000;
}

void set_flash_mode_qddr()
{
    reg_spictrl = (reg_spictrl & ~0x007f0000) | 0x00670000;
}

void enable_flash_crm()
{
    reg_spictrl |= 0x00100000;
}
#endif

// --------------------------------------------------------

int putchar(int c)
{
    if (c == '\n') {
        reg_uart_data = '\r';
    }
    reg_uart_data = (uint8_t)c;
    return c;
}

void print(const char *p)
{
    while (*p)
        putchar(*(p++));
}

void print_hex(uint32_t v, int digits)
{
    for (int i = 7; i >= 0; i--) {
        char c = "0123456789abcdef"[(v >> (4*i)) & 15];
        if (c == '0' && i >= digits) continue;
        putchar(c);
        digits = i;
    }
}

void print_dec(uint32_t v)
{
    if (v >= 1000000000) { putchar('0' + v / 1000000000); v %= 1000000000; }
    else if (v >= 900000000) { putchar('9'); v -= 900000000; }
    else if (v >= 800000000) { putchar('8'); v -= 800000000; }
    else if (v >= 700000000) { putchar('7'); v -= 700000000; }
    else if (v >= 600000000) { putchar('6'); v -= 600000000; }
    else if (v >= 500000000) { putchar('5'); v -= 500000000; }
    else if (v >= 400000000) { putchar('4'); v -= 400000000; }
    else if (v >= 300000000) { putchar('3'); v -= 300000000; }
    else if (v >= 200000000) { putchar('2'); v -= 200000000; }
    else if (v >= 100000000) { putchar('1'); v -= 100000000; }

    if (v >= 90000000) { putchar('9'); v -= 90000000; }
    else if (v >= 80000000) { putchar('8'); v -= 80000000; }
    else if (v >= 70000000) { putchar('7'); v -= 70000000; }
    else if (v >= 60000000) { putchar('6'); v -= 60000000; }
    else if (v >= 50000000) { putchar('5'); v -= 50000000; }
    else if (v >= 40000000) { putchar('4'); v -= 40000000; }
    else if (v >= 30000000) { putchar('3'); v -= 30000000; }
    else if (v >= 20000000) { putchar('2'); v -= 20000000; }
    else if (v >= 10000000) { putchar('1'); v -= 10000000; }

    if (v >= 9000000) { putchar('9'); v -= 9000000; }
    else if (v >= 8000000) { putchar('8'); v -= 8000000; }
    else if (v >= 7000000) { putchar('7'); v -= 7000000; }
    else if (v >= 6000000) { putchar('6'); v -= 6000000; }
    else if (v >= 5000000) { putchar('5'); v -= 5000000; }
    else if (v >= 4000000) { putchar('4'); v -= 4000000; }
    else if (v >= 3000000) { putchar('3'); v -= 3000000; }
    else if (v >= 2000000) { putchar('2'); v -= 2000000; }
    else if (v >= 1000000) { putchar('1'); v -= 1000000; }

    if (v >= 900000) { putchar('9'); v -= 900000; }
    else if (v >= 800000) { putchar('8'); v -= 800000; }
    else if (v >= 700000) { putchar('7'); v -= 700000; }
    else if (v >= 600000) { putchar('6'); v -= 600000; }
    else if (v >= 500000) { putchar('5'); v -= 500000; }
    else if (v >= 400000) { putchar('4'); v -= 400000; }
    else if (v >= 300000) { putchar('3'); v -= 300000; }
    else if (v >= 200000) { putchar('2'); v -= 200000; }
    else if (v >= 100000) { putchar('1'); v -= 100000; }

    if (v >= 90000) { putchar('9'); v -= 90000; }
    else if (v >= 80000) { putchar('8'); v -= 80000; }
    else if (v >= 70000) { putchar('7'); v -= 70000; }
    else if (v >= 60000) { putchar('6'); v -= 60000; }
    else if (v >= 50000) { putchar('5'); v -= 50000; }
    else if (v >= 40000) { putchar('4'); v -= 40000; }
    else if (v >= 30000) { putchar('3'); v -= 30000; }
    else if (v >= 20000) { putchar('2'); v -= 20000; }
    else if (v >= 10000) { putchar('1'); v -= 10000; }

    if (v >= 9000) { putchar('9'); v -= 9000; }
    else if (v >= 8000) { putchar('8'); v -= 8000; }
    else if (v >= 7000) { putchar('7'); v -= 7000; }
    else if (v >= 6000) { putchar('6'); v -= 6000; }
    else if (v >= 5000) { putchar('5'); v -= 5000; }
    else if (v >= 4000) { putchar('4'); v -= 4000; }
    else if (v >= 3000) { putchar('3'); v -= 3000; }
    else if (v >= 2000) { putchar('2'); v -= 2000; }
    else if (v >= 1000) { putchar('1'); v -= 1000; }

    if (v >= 900) { putchar('9'); v -= 900; }
    else if (v >= 800) { putchar('8'); v -= 800; }
    else if (v >= 700) { putchar('7'); v -= 700; }
    else if (v >= 600) { putchar('6'); v -= 600; }
    else if (v >= 500) { putchar('5'); v -= 500; }
    else if (v >= 400) { putchar('4'); v -= 400; }
    else if (v >= 300) { putchar('3'); v -= 300; }
    else if (v >= 200) { putchar('2'); v -= 200; }
    else if (v >= 100) { putchar('1'); v -= 100; }

    if (v >= 90) { putchar('9'); v -= 90; }
    else if (v >= 80) { putchar('8'); v -= 80; }
    else if (v >= 70) { putchar('7'); v -= 70; }
    else if (v >= 60) { putchar('6'); v -= 60; }
    else if (v >= 50) { putchar('5'); v -= 50; }
    else if (v >= 40) { putchar('4'); v -= 40; }
    else if (v >= 30) { putchar('3'); v -= 30; }
    else if (v >= 20) { putchar('2'); v -= 20; }
    else if (v >= 10) { putchar('1'); v -= 10; }

    if (v >= 9) { putchar('9'); v -= 9; }
    else if (v >= 8) { putchar('8'); v -= 8; }
    else if (v >= 7) { putchar('7'); v -= 7; }
    else if (v >= 6) { putchar('6'); v -= 6; }
    else if (v >= 5) { putchar('5'); v -= 5; }
    else if (v >= 4) { putchar('4'); v -= 4; }
    else if (v >= 3) { putchar('3'); v -= 3; }
    else if (v >= 2) { putchar('2'); v -= 2; }
    else if (v >= 1) { putchar('1'); v -= 1; }
    else putchar('0');
}


char getchar_prompt(char *prompt)
{
    int32_t c = -1;

    uint32_t cycles_begin, cycles_now, cycles;
    __asm__ volatile ("rdcycle %0" : "=r"(cycles_begin));

    reg_leds = ~0;

    if (prompt)
        print(prompt);

    while (c == -1) {
        __asm__ volatile ("rdcycle %0" : "=r"(cycles_now));
        cycles = cycles_now - cycles_begin;
        if (cycles > 12000000) {
            if (prompt)
                print(prompt);
            cycles_begin = cycles_now;
            reg_leds = ~reg_leds;
        }
        c = reg_uart_data;
    }

    reg_leds = 0;
    return c;
}

int getchar(void)
{
    return (int)getchar_prompt(NULL);
}

void cmd_print_spi_state()
{
    print("SPI State:\n");

    print("  LATENCY ");
    print_dec((reg_spictrl >> 16) & 15);
    print("\n");

    print("  DDR ");
    if ((reg_spictrl & (1 << 22)) != 0)
        print("ON\n");
    else
        print("OFF\n");

    print("  QSPI ");
    if ((reg_spictrl & (1 << 21)) != 0)
        print("ON\n");
    else
        print("OFF\n");

    print("  CRM ");
    if ((reg_spictrl & (1 << 20)) != 0)
        print("ON\n");
    else
        print("OFF\n");
}



//---------------------------------------------------------

// ===== 64-bit helpers for timing & progress (RV32-safe) =====

// --- 64-bit CSR readers (use *h on RV32, direct on RV64) ---
static inline uint64_t read_cycle64(void) {
#if __riscv_xlen == 32
    uint32_t hi, lo, hi2;
    asm volatile ("rdcycleh %0" : "=r"(hi));
    asm volatile ("rdcycle  %0" : "=r"(lo));
    asm volatile ("rdcycleh %0" : "=r"(hi2));
    if (hi != hi2) {
        asm volatile ("rdcycle  %0" : "=r"(lo));
        asm volatile ("rdcycleh %0" : "=r"(hi));
    }
    return ((uint64_t)hi << 32) | lo;
#else
    uint64_t v;
    asm volatile ("rdcycle %0" : "=r"(v));
    return v;
#endif
}

static inline uint64_t read_instret64(void) {
#if __riscv_xlen == 32
    uint32_t hi, lo, hi2;
    asm volatile ("rdinstreth %0" : "=r"(hi));
    asm volatile ("rdinstret  %0" : "=r"(lo));
    asm volatile ("rdinstreth %0" : "=r"(hi2));
    if (hi != hi2) {
        asm volatile ("rdinstret  %0" : "=r"(lo));
        asm volatile ("rdinstreth %0" : "=r"(hi));
    }
    return ((uint64_t)hi << 32) | lo;
#else
    uint64_t v;
    asm volatile ("rdinstret %0" : "=r"(v));
    return v;
#endif
}

// --- Minimal 64-bit hex printer using existing 32-bit print_hex() ---
static void print_hex64(uint64_t v) {
    uint32_t hi = (uint32_t)(v >> 32);
    uint32_t lo = (uint32_t)(v & 0xffffffffu);
    if (hi) {
        print_hex(hi, 1);   // high dword (no suppressed leading non-zero)
        print_hex(lo, 8);   // always 8 hex digits for low part
    } else {
        print_hex(lo, 1);   // small numbers: only low part
    }
}

// --- Optional: convert cycles to minutes:seconds (assumes fixed FCLK) ---
#ifndef FCLK_HZ
#define FCLK_HZ 12000000u   // default 12 MHz for iCE40UP PicoSoC
#endif

// 64/32 unsigned divide with remainder (no libgcc needed)
static inline uint64_t udivmod_u64_u32(uint64_t n, uint32_t d, uint32_t *rem_out)
{
    // assumes d != 0
    uint64_t q = 0;
    uint64_t r = 0;
    for (int i = 63; i >= 0; --i) {
        r = (r << 1) | ((n >> i) & 1ULL);
        if (r >= d) {
            r -= d;
            q |= (1ULL << i);
        }
    }
    if (rem_out) *rem_out = (uint32_t)r;
    return q;
}

// Uses software division to avoid __udivdi3/__umoddi3
static void print_elapsed_from_cycles(uint64_t cycles) {
    uint32_t rem_cyc = 0;
    uint64_t seconds = udivmod_u64_u32(cycles, (uint32_t)FCLK_HZ, &rem_cyc);

    uint32_t rem_sec = 0;
    uint64_t mins64 = udivmod_u64_u32(seconds, 60u, &rem_sec);

    uint32_t mins = (uint32_t)mins64;
    uint32_t secs = rem_sec;

    print("Elapsed: ");
    print_dec(mins); print(" min ");
    print_dec(secs); print(" s\n");
}

// --- Compact progress printer (0–100%), keeps your existing style ---
static inline void progress_percent(uint32_t done, uint32_t total, uint8_t *last_pct)
{
    if (!total) return;
    uint8_t pct = (uint8_t)((done * 100u) / total);
    if (pct != *last_pct) {
        print("\rProgress: ");
        print_dec(pct);
        print("%");
        *last_pct = pct;
    }
}

// --- Convenience: print both counters and elapsed (hex cycles/instret) ---
static void print_timing_summary(uint64_t cycles, uint64_t instret)
{
    print("Cycles: 0x");  print_hex64(cycles);  print("\n");
    print("Instns: 0x");  print_hex64(instret); print("\n");
    print_elapsed_from_cycles(cycles);
}

// Avoid divide-by-zero when total is small (e.g. ITERATIONS < 10)
static inline int prog_step(int total, int parts) {
    int s = total / parts;
    return s ? s : 1;
}



// --------------------------------------------------------
#ifndef ITERATIONS
#define ITERATIONS 100000 // Adjust as needed
#endif

volatile long bitcount_checksum = 0;

void run_bitcount(void) {
    long j, n, seed;

    // 64-bit start timestamp
    uint64_t cycles_begin = read_cycle64();

    for (int func_id = 0; func_id < 5; func_id++) {
        // Reset accumulator for this function
        n = 0;
        seed = 0xF0F0F0F0;

        for (j = 0; j < ITERATIONS; j++, seed += 13) {
            // Show progress every 10% (unchanged)
            if ((j % (ITERATIONS / 10)) == 0) {
                print("\rFunction ");
                print_dec(func_id + 1);
                print(": ");
                print_dec((j * 100) / ITERATIONS);
                print("%");
            }

            switch (func_id) {
                case 0: n += bit_count(seed); break;
                case 1: n += bitcount(seed); break;
                case 2: n += ntbl_bitcount(seed); break;
                case 3: n += BW_btbl_bitcount(seed); break;
                case 4: n += AR_btbl_bitcount(seed); break;
            }
        }

        bitcount_checksum += n;
        print("\rFunction ");
        print_dec(func_id + 1);
        print(": 100%\n");
    }

    // 64-bit end timestamp and delta
    uint64_t cycles_taken = read_cycle64() - cycles_begin;

    print("Bitcount benchmark completed.\n");
    print("Checksum: ");
    print_dec(bitcount_checksum);
    print("\n");

    // Report 64-bit cycles + human-readable time
    print("Total Computation Time (cycles, 64-bit): 0x");
    print_hex64(cycles_taken);
    print("\n");
    print_elapsed_from_cycles(cycles_taken);
}

// --------------------------------------------------------

#ifndef CRC32_ITERATIONS
#define CRC32_ITERATIONS 10000 // Start smaller for testing
#endif

volatile uint32_t crc32_checksum = 0;

void run_crc32() {
    const char *inputs[] = {
        "The quick brown fox jumps over the lazy dog",
        "123456789",
        "Lorem ipsum dolor sit amet",
        "Embedded systems performance test",
        "Benchmarking CRC32 with MiBench input"
    };
    const int input_count = sizeof(inputs) / sizeof(inputs[0]);

    // 64-bit start time
    uint64_t cycles_begin = read_cycle64();

    for (int iter = 0; iter < CRC32_ITERATIONS; iter++) {
        // Progress display every 10% (unchanged)
        if ((iter % (CRC32_ITERATIONS / 10)) == 0) {
            print("\rProgress: ");
            print_dec((iter * 100) / CRC32_ITERATIONS);
            print("%");
        }

        for (int i = 0; i < input_count; i++) {
            const char *data = inputs[i];

            // Calculate string length
            int len = 0;
            while (data[len] != 0)
                len++;

            uint32_t crc = crc32buf((char *)data, len);
            crc32_checksum += crc; // Accumulate so compiler can't skip
        }
    }

    // 64-bit end time and delta
    uint64_t cycles_taken = read_cycle64() - cycles_begin;

    print("\rProgress: 100%\n"); // End progress line
    print("CRC32 benchmark completed.\n");
    print("Checksum: 0x");
    print_hex(crc32_checksum, 8);
    print("\n");

    // Report 64-bit cycles and human-readable time
    print("Total Computation Time (cycles, 64-bit): 0x");
    print_hex64(cycles_taken);
    print("\n");
    print_elapsed_from_cycles(cycles_taken);
}


// --------------------------------------------------------

uint32_t cmd_benchmark(bool verbose, uint32_t *instns_p)
{
    uint8_t data[256];
    uint32_t *words = (void*)data;

    uint32_t x32 = 314159265;

    uint32_t cycles_begin, cycles_end;
    uint32_t instns_begin, instns_end;
    __asm__ volatile ("rdcycle %0" : "=r"(cycles_begin));
    __asm__ volatile ("rdinstret %0" : "=r"(instns_begin));

    for (int i = 0; i < 20; i++)
    {
        for (int k = 0; k < 256; k++)
        {
            x32 ^= x32 << 13;
            x32 ^= x32 >> 17;
            x32 ^= x32 << 5;
            data[k] = x32;
        }

        for (int k = 0, p = 0; k < 256; k++)
        {
            if (data[k])
                data[p++] = k;
        }

        for (int k = 0, p = 0; k < 64; k++)
        {
            x32 = x32 ^ words[k];
        }
    }

    __asm__ volatile ("rdcycle %0" : "=r"(cycles_end));
    __asm__ volatile ("rdinstret %0" : "=r"(instns_end));

    if (verbose)
    {
        print("Cycles: 0x");
        print_hex(cycles_end - cycles_begin, 8);
        putchar('\n');

        print("Instns: 0x");
        print_hex(instns_end - instns_begin, 8);
        putchar('\n');

        print("Chksum: 0x");
        print_hex(x32, 8);
        putchar('\n');
    }

    if (instns_p)
        *instns_p = instns_end - instns_begin;

    return cycles_end - cycles_begin;
}

// --------------------------------------------------------

#ifdef HX8KDEMO
void cmd_benchmark_all()
{
    uint32_t instns = 0;

    print("default        ");
    reg_spictrl = (reg_spictrl & ~0x00700000) | 0x00000000;
    print(": ");
    print_hex(cmd_benchmark(false, &instns), 8);
    putchar('\n');

    for (int i = 8; i > 0; i--)
    {
        print("dspi-");
        print_dec(i);
        print("         ");

        set_flash_latency(i);
        reg_spictrl = (reg_spictrl & ~0x00700000) | 0x00400000;

        print(": ");
        print_hex(cmd_benchmark(false, &instns), 8);
        putchar('\n');
    }

    for (int i = 8; i > 0; i--)
    {
        print("dspi-crm-");
        print_dec(i);
        print("     ");

        set_flash_latency(i);
        reg_spictrl = (reg_spictrl & ~0x00700000) | 0x00500000;

        print(": ");
        print_hex(cmd_benchmark(false, &instns), 8);
        putchar('\n');
    }

    for (int i = 8; i > 0; i--)
    {
        print("qspi-");
        print_dec(i);
        print("         ");

        set_flash_latency(i);
        reg_spictrl = (reg_spictrl & ~0x00700000) | 0x00200000;

        print(": ");
        print_hex(cmd_benchmark(false, &instns), 8);
        putchar('\n');
    }

    for (int i = 8; i > 0; i--)
    {
        print("qspi-crm-");
        print_dec(i);
        print("     ");

        set_flash_latency(i);
        reg_spictrl = (reg_spictrl & ~0x00700000) | 0x00300000;

        print(": ");
        print_hex(cmd_benchmark(false, &instns), 8);
        putchar('\n');
    }

    for (int i = 8; i > 0; i--)
    {
        print("qspi-ddr-");
        print_dec(i);
        print("     ");

        set_flash_latency(i);
        reg_spictrl = (reg_spictrl & ~0x00700000) | 0x00600000;

        print(": ");
        print_hex(cmd_benchmark(false, &instns), 8);
        putchar('\n');
    }

    for (int i = 8; i > 0; i--)
    {
        print("qspi-ddr-crm-");
        print_dec(i);
        print(" ");

        set_flash_latency(i);
        reg_spictrl = (reg_spictrl & ~0x00700000) | 0x00700000;

        print(": ");
        print_hex(cmd_benchmark(false, &instns), 8);
        putchar('\n');
    }

    print("instns         : ");
    print_hex(instns, 8);
    putchar('\n');
}
#endif

#ifdef ICEBREAKER
void cmd_benchmark_all()
{
    uint32_t instns = 0;

    print("default   ");
    set_flash_mode_spi();
    print_hex(cmd_benchmark(false, &instns), 8);
    putchar('\n');

    print("dual      ");
    set_flash_mode_dual();
    print_hex(cmd_benchmark(false, &instns), 8);
    putchar('\n');

    // print("dual-crm  ");
    // enable_flash_crm();
    // print_hex(cmd_benchmark(false, &instns), 8);
    // putchar('\n');

    print("quad      ");
    set_flash_mode_quad();
    print_hex(cmd_benchmark(false, &instns), 8);
    putchar('\n');

    print("quad-crm  ");
    enable_flash_crm();
    print_hex(cmd_benchmark(false, &instns), 8);
    putchar('\n');

    print("qddr      ");
    set_flash_mode_qddr();
    print_hex(cmd_benchmark(false, &instns), 8);
    putchar('\n');

    print("qddr-crm  ");
    enable_flash_crm();
    print_hex(cmd_benchmark(false, &instns), 8);
    putchar('\n');
}
#endif

// --------------------------------------------------------
// Dijkstra's Algorithm (Simple Example) + timing + safe progress
#define DIJKSTRA_NODES 5
#define DIJKSTRA_INF   9999

#ifndef DIJKSTRA_SIMPLE_ITERATIONS
#define DIJKSTRA_SIMPLE_ITERATIONS 20000   // “just a bit longer”; tune up/down
#endif

volatile uint64_t dijkstra_simple_checksum = 0; // keep compiler honest

void cmd_dijkstra(void) {
    // --- your original fixed graph (unchanged) ---
    static const int graph[DIJKSTRA_NODES][DIJKSTRA_NODES] = {
        {0, 2, DIJKSTRA_INF, 6, DIJKSTRA_INF},
        {2, 0, 3, 8, 5},
        {DIJKSTRA_INF, 3, 0, DIJKSTRA_INF, 7},
        {6, 8, DIJKSTRA_INF, 0, 9},
        {DIJKSTRA_INF, 5, 7, 9, 0}
    };

    int dist[DIJKSTRA_NODES];
    bool sptSet[DIJKSTRA_NODES];
    int dist_print[DIJKSTRA_NODES]; // we keep the last run to print like before

    // --- timing start (64-bit, RV32-safe) ---
    uint64_t t0 = read_cycle64();

    // --- progress setup: ~10 updates, never zero/lock ---
    uint32_t step = DIJKSTRA_SIMPLE_ITERATIONS / 10u;
    if (step == 0) step = 1;
    uint32_t next_mark = step;
    print("\rProgress: 0%");

    for (uint32_t it = 0; it < DIJKSTRA_SIMPLE_ITERATIONS; ++it) {
        // init (unchanged)
        for (int i = 0; i < DIJKSTRA_NODES; i++) {
            dist[i] = DIJKSTRA_INF;
            sptSet[i] = false;
        }
        dist[0] = 0;

        // main loop (unchanged)
        for (int count = 0; count < DIJKSTRA_NODES - 1; count++) {
            int u = -1, min = DIJKSTRA_INF;
            for (int v = 0; v < DIJKSTRA_NODES; v++) {
                if (!sptSet[v] && dist[v] <= min) {
                    min = dist[v];
                    u = v;
                }
            }
            if (u == -1) break;
            sptSet[u] = true;

            for (int v = 0; v < DIJKSTRA_NODES; v++) {
                // keep your original condition exactly as-is
                if (!sptSet[v] && graph[u][v] && dist[u] != DIJKSTRA_INF &&
                    dist[u] + graph[u][v] < dist[v]) {
                    dist[v] = dist[u] + graph[u][v];
                }
            }
        }

        // prevent optimizing away; also remember the last run for printing
        for (int i = 0; i < DIJKSTRA_NODES; i++) {
            dijkstra_simple_checksum += (uint32_t)dist[i];
            if (it == DIJKSTRA_SIMPLE_ITERATIONS - 1)
                dist_print[i] = dist[i];
        }

        // progress (throttled; UART-friendly)
        if ((it + 1) >= next_mark || (it + 1) == DIJKSTRA_SIMPLE_ITERATIONS) {
            uint32_t pct = ((it + 1) * 100u) / DIJKSTRA_SIMPLE_ITERATIONS;
            print("\rProgress: ");
            print_dec(pct);
            print("%");
            next_mark += step;
        }
    }

    // --- timing end ---
    uint64_t cycles = read_cycle64() - t0;

    print("\rProgress: 100%\n");
    print("Dijkstra's Shortest Paths from Node 0:\n");
    for (int i = 0; i < DIJKSTRA_NODES; i++) {
        print("Node ");
        print_dec(i);
        print(": ");
        print_dec(dist_print[i]);
        print("\n");
    }

    // small integrity + time
    print("Checksum (accum): 0x");
    print_hex64(dijkstra_simple_checksum);
    print("\n");

    print("Total Computation Time (cycles, 64-bit): 0x");
    print_hex64(cycles);
    print("\n");
    print_elapsed_from_cycles(cycles);
}


//------------------------------------------------------------------

// ==================== FFT Testbench (Q15, no deps) ====================
// - Power-of-two length (8..64 supported out of the box)
// - Fixed-point Q1.15 math (int16 samples, int16 twiddles, int32 intermed.)
// - Scaled by 1 bit at each stage to avoid overflow
// - Uses your read_cycle64(), print(), print_hex64(), print_elapsed_from_cycles()

#ifndef FFT_N
#define FFT_N 32                 // supported: 8, 16, 32, 64
#endif

#ifndef FFT_BENCH_ITERS
#define FFT_BENCH_ITERS 500      // tune this for runtime (e.g. 2000+ for longer)
#endif

#ifndef FFT_STAGE_SHIFT
#define FFT_STAGE_SHIFT 1        // shift by 1 bit at each stage (prevents overflow)
#endif

#include <stdint.h>

// --- small helpers ---
static inline int16_t clamp16(int32_t x)
{
    if (x >  32767) return  32767;
    if (x < -32768) return -32768;
    return (int16_t)x;
}

static inline int16_t mul_q15(int16_t a, int16_t b)
{
    // (a*b)>>15 with rounding, fits in int32
    int32_t t = (int32_t)a * (int32_t)b;
    t += 1 << 14;
    return (int16_t)(t >> 15);
}

// In-place bit reversal for N = power of two
static void bit_reverse_inplace(int16_t *re, int16_t *im, int n)
{
    int j = 0;
    for (int i = 1; i < n - 1; i++) {
        int bit = n >> 1;
        for (; j & bit; bit >>= 1) j ^= bit;
        j |= bit;
        if (i < j) {
            int16_t tr = re[i]; re[i] = re[j]; re[j] = tr;
            int16_t ti = im[i]; im[i] = im[j]; im[j] = ti;
        }
    }
}

// log2(N) (assumes N is power-of-two)
static int ilog2_pow2(int n)
{
    int k = 0;
    while ((1 << k) < n) k++;
    return k;
}

// --- stage rotation constants (Q15) for Δ = 2π / m, m=2..64 ---
// index 0 -> stage s=1 (m=2, Δ=π), index 1 -> s=2 (m=4, Δ=π/2), etc.
// For e^{-jΔ} we use (cosΔ, -sinΔ); we keep SIN positive here and negate when used.
static const int16_t COS_DELTA[6] = {
    -32767,  // cos(pi)
     0,      // cos(pi/2)
     23170,  // cos(pi/4)
     30274,  // cos(pi/8)
     32138,  // cos(pi/16)
     32610   // cos(pi/32)
};
static const int16_t SIN_DELTA[6] = {
     0,      // sin(pi)
     32767,  // sin(pi/2)
     23170,  // sin(pi/4)
     12540,  // sin(pi/8)
     6383,   // sin(pi/16)
     3212    // sin(pi/32)
};

// In-place iterative radix-2 DIT FFT (Q15, with per-stage 1-bit scaling)
static void fft_q15_inplace(int16_t *re, int16_t *im, int n)
{
    // 1) bit-reversal
    bit_reverse_inplace(re, im, n);

    // 2) stages
    int log2n = ilog2_pow2(n);
    if (log2n < 1 || log2n > 6) {
        print("FFT_N unsupported (choose 8,16,32,64)\n");
        return;
    }

    for (int s = 1; s <= log2n; s++) {
        int m = 1 << s;             // butterfly size
        int mh = m >> 1;            // half size
        int idx = s - 1;            // index into COS/SIN tables (0..5)

        // rotator per stage: rot = e^{-jΔ} = cosΔ - j sinΔ
        int16_t rc = COS_DELTA[idx];
        int16_t rs = (int16_t)-SIN_DELTA[idx];  // note the minus

        // w starts at 1+0j; for each k we multiply by rot to advance
        int16_t wr = 1 << 15;   // 1.0 in Q15 is 0x7FFF, but we use 0x8000≈1.0; stick to 0x7FFF:
        wr = 32767;
        int16_t wi = 0;

        for (int k = 0; k < mh; k++) {
            // butterflies for this twiddle
            for (int j = k; j < n; j += m) {
                int l = j + mh;

                // t = w * x[l]
                int32_t tr = ((int32_t)wr * re[l] - (int32_t)wi * im[l] + (1 << 14)) >> 15;
                int32_t ti = ((int32_t)wr * im[l] + (int32_t)wi * re[l] + (1 << 14)) >> 15;

                // u = x[j]
                int32_t ur = re[j];
                int32_t ui = im[j];

                // x[j] = (u + t) >> scale
                int32_t rj = (ur + tr) >> FFT_STAGE_SHIFT;
                int32_t ij = (ui + ti) >> FFT_STAGE_SHIFT;

                // x[l] = (u - t) >> scale
                int32_t rl = (ur - tr) >> FFT_STAGE_SHIFT;
                int32_t il = (ui - ti) >> FFT_STAGE_SHIFT;

                re[j] = clamp16(rj); im[j] = clamp16(ij);
                re[l] = clamp16(rl); im[l] = clamp16(il);
            }

            // w = w * rot
            int32_t nwr = ((int32_t)wr * rc - (int32_t)wi * rs + (1 << 14)) >> 15;
            int32_t nwi = ((int32_t)wr * rs + (int32_t)wi * rc + (1 << 14)) >> 15;
            wr = (int16_t)nwr;
            wi = (int16_t)nwi;
        }
    }
}

// ---------------------- Testbench: cmd_fft ----------------------
volatile uint32_t fft_checksum = 0;   // keep work "live"

void cmd_fft(void)
{
    // guard: size
    if ((FFT_N & (FFT_N - 1)) != 0 || FFT_N < 8 || FFT_N > 64) {
        print("FFT_N must be 8,16,32,64.\n");
        return;
    }

    // data buffers
    static int16_t re[FFT_N];
    static int16_t im[FFT_N];

    // timing + progress
    uint64_t t0 = read_cycle64();

    uint32_t step = FFT_BENCH_ITERS / 10u;
    if (step == 0) step = 1;
    uint32_t next_mark = step;
    print("\rProgress: 0%");

    // simple deterministic pseudo-random input per iteration (no libm)
    uint32_t x = 0x12345678u;

    for (uint32_t it = 0; it < FFT_BENCH_ITERS; ++it) {
        // generate input (Q15-ish)
        for (int n = 0; n < FFT_N; n++) {
            // xorshift32
            x ^= x << 13; x ^= x >> 17; x ^= x << 5;
            // center around 0, keep in int16 range
            re[n] = (int16_t)((x & 0xFFFFu) - 32768);
            im[n] = 0;
        }

        // run FFT
        fft_q15_inplace(re, im, FFT_N);

        // accumulate checksum (lightweight)
        int32_t acc = 0;
        for (int n = 0; n < FFT_N; n++) {
            acc += (int32_t)re[n] + (int32_t)im[n];
        }
        fft_checksum += (uint32_t)(acc & 0xFFFFFFFFu);

        // coarse progress
        if ((it + 1) >= next_mark || (it + 1) == FFT_BENCH_ITERS) {
            uint32_t pct = ((it + 1) * 100u) / FFT_BENCH_ITERS;
            print("\rProgress: "); print_dec(pct); print("%");
            next_mark += step;
        }
    }

    uint64_t cycles = read_cycle64() - t0;

    // final report
    print("\rProgress: 100%\n");
    print("FFT benchmark completed.\n");
    print("Size N: "); print_dec(FFT_N); print("\n");
    print("Iterations: "); print_dec(FFT_BENCH_ITERS); print("\n");
    print("Checksum: 0x"); print_hex(fft_checksum, 8); print("\n");

    print("Total Computation Time (cycles, 64-bit): 0x");
    print_hex64(cycles); print("\n");
    print_elapsed_from_cycles(cycles);
}


//-------------------------------------------------





void main()
{
    reg_leds = 31;
    reg_uart_clkdiv = 104;
    print("Booting..\n");

    reg_leds = 63;
    set_flash_qspi_flag();

    // --- SAFE AT BOOT: keep XIP in plain SPI mode ---
#if defined(ICEBREAKER) || defined(HX8KDEMO)
    set_flash_mode_spi();
#endif
    // -------------------------------------------------

    reg_leds = 127;
    while (getchar_prompt("Press ENTER to continue..\n") != '\r') { /* wait */ }

    print("\n");
    print("  ____  _          ____         ____\n");
    print(" |  _ \\(_) ___ ___/ ___|  ___  / ___|\n");
    print(" | |_) | |/ __/ _ \\___ \\ / _ \\| |\n");
    print(" |  __/| | (_| (_) |__) | (_) | |___\n");
    print(" |_|   |_|\\___\\___/____/ \\___/ \\____|\n");
    print("\n");

    print("Total memory: ");
    print_dec(MEM_TOTAL / 1024);
    print(" KiB\n");
    print("\n");

    //cmd_memtest(); // test overwrites bss and data memory
    print("\n");

    cmd_print_spi_state();
    print("\n");

    while (1)
    {
        print("\n");

        print("Select an action:\n");
        print("\n");
        print("   [1] Mibench_run_bitcount\n");
        print("   [2] Mibench_run_crc32\n");
        print("   [3] Dijkstra's Algorithm\n");
        print("   [4] FFT\n");
        print("   [0] Benchmark all configs\n");
        print("   [S] Print SPI state\n");
        print("\n");

        for (int rep = 10; rep > 0; rep--)
        {
            print("Command> ");
            char cmd = getchar();
            if (cmd > 32 && cmd < 127)
                putchar(cmd);
            print("\n");

            switch (cmd)
            {
            case '1':
                run_bitcount();
                break;
            case '2':
                run_crc32();
                break;
            case '3':
                cmd_dijkstra();
                break;
            case '4':
                cmd_fft();
                break;
            case '0':
                cmd_benchmark_all();
                break;
            case 'S':
                cmd_print_spi_state();
                break;
            default:
                continue;
            }

            break;
        }
    }
}

