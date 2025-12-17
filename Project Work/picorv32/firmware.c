/*
 * PicoSoC - A simple example SoC using PicoRV32
 *
 * Copyright (C) 2024  [Your Name]
 *
 * Permission to use, copy, modify, and/or distribute this software for any
 * purpose with or without fee is hereby granted, provided that the above
 * copyright notice and this permission notice appear in all copies.
 *
 * THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
 * WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
 * MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR
 * ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
 * WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
 * ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF
 * OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.
 *
 */

#include <stdint.h>
#include <stdbool.h>
#include <math.h> // For sqrt
#include <string.h> // For memset
#include <stddef.h>

#ifdef ICEBREAKER
#  define MEM_TOTAL 0x20000 /* 128 KB */
#elif HX8KDEMO
#  define MEM_TOTAL 0x200 /* 2 KB */
#else
#  error "Set -DICEBREAKER or -DHX8KDEMO when compiling firmware.c"
#endif

// a pointer to this is a null pointer, but the compiler does not
// know that because "sram" is a linker symbol from sections.lds.
extern uint32_t sram;

#define reg_spictrl (*(volatile uint32_t*)0x02000000)
#define reg_uart_clkdiv (*(volatile uint32_t*)0x02000004)
#define reg_uart_data (*(volatile uint32_t*)0x02000008)
#define reg_leds (*(volatile uint32_t*)0x03000000)

// --------------------------------------------------------

extern uint32_t flashio_worker_begin;
extern uint32_t flashio_worker_end;

void flashio(uint8_t *data, int len, uint8_t wrencmd) {
    uint32_t func[&flashio_worker_end - &flashio_worker_begin];

    uint32_t *src_ptr = &flashio_worker_begin;
    uint32_t *dst_ptr = func;

    while (src_ptr != &flashio_worker_end)
        *(dst_ptr++) = *(src_ptr++);

    ((void(*)(uint8_t*, uint32_t, uint32_t))func)(data, len, wrencmd);
}

// ... (Flash configuration functions like set_flash_qspi_flag, etc. remain the same) ...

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



// --------------------------------------------------------
void *memcpy(void *dest, const void *src, size_t n) {
    char *d = dest;
    const char *s = src;

    while (n--) {
        *d++ = *s++;
    }

    return dest;
}

static uint32_t seed = 1; // Initialize seed

uint32_t rand() {
    seed = (seed * 1103515245 + 12345) % (1 << 31); // Simple LCG formula
    return seed;
}

void srand(uint32_t new_seed) {
    seed = new_seed; // Allow setting a custom seed
}

static int abs_custom(int x) {
    return (x < 0) ? -x : x;
}


// --------------------------------------------------------

void putchar(char c) {
    if (c == '\n')
        putchar('\r');
    reg_uart_data = c;
}

void print(const char *p) {
    while (*p)
        putchar(*(p++));
}

void print_hex(uint32_t v, int digits) {
    for (int i = 7; i >= 0; i--) {
        char c = "0123456789abcdef"[(v >> (4*i)) & 15];
        if (c == '0' && i >= digits) continue;
        putchar(c);
        digits = i;
    }
}

void print_dec(uint32_t v) {
    if (v == 0) {
        putchar('0'); // Handle the special case where v is 0
        return;
    }

    char buffer[11]; // A 32-bit number can have up to 10 digits + null terminator
    int pos = 0;

    // Extract digits in reverse order
    while (v > 0) {
        buffer[pos++] = '0' + (v % 10); // Convert the last digit to ASCII
        v /= 10; // Remove the last digit
    }

    // Reverse the buffer and print the digits in the correct order
    for (int i = pos - 1; i >= 0; i--) {
        putchar(buffer[i]);
    }
}

// void print_dec(uint32_t v) {
//     if (v >= 1000) {
//         print(">=1000");
//         return;
//     }

//     if      (v >= 900) { putchar('9'); v -= 900; }
//     else if (v >= 800) { putchar('8'); v -= 800; }
//     else if (v >= 700) { putchar('7'); v -= 700; }
//     else if (v >= 600) { putchar('6'); v -= 600; }
//     else if (v >= 500) { putchar('5'); v -= 500; }
//     else if (v >= 400) { putchar('4'); v -= 400; }
//     else if (v >= 300) { putchar('3'); v -= 300; }
//     else if (v >= 200) { putchar('2'); v -= 200; }
//     else if (v >= 100) { putchar('1'); v -= 100; }

//     if      (v >= 90) { putchar('9'); v -= 90; }
//     else if (v >= 80) { putchar('8'); v -= 80; }
//     else if (v >= 70) { putchar('7'); v -= 70; }
//     else if (v >= 60) { putchar('6'); v -= 60; }
//     else if (v >= 50) { putchar('5'); v -= 50; }
//     else if (v >= 40) { putchar('4'); v -= 40; }
//     else if (v >= 30) { putchar('3'); v -= 30; }
//     else if (v >= 20) { putchar('2'); v -= 20; }
//     else if (v >= 10) { putchar('1'); v -= 10; }

//     if      (v >= 9) { putchar('9'); v -= 9; }
//     else if (v >= 8) { putchar('8'); v -= 8; }
//     else if (v >= 7) { putchar('7'); v -= 7; }
//     else if (v >= 6) { putchar('6'); v -= 6; }
//     else if (v >= 5) { putchar('5'); v -= 5; }
//     else if (v >= 4) { putchar('4'); v -= 4; }
//     else if (v >= 3) { putchar('3'); v -= 3; }
//     else if (v >= 2) { putchar('2'); v -= 2; }
//     else if (v >= 1) { putchar('1'); v -= 1; }
//     else putchar('0');
// }

char getchar_prompt(char *prompt) {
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

char getchar() {
    return getchar_prompt(0);
}

// --------------------------------------------------------

// Dijkstra's Algorithm (Simple Example)
#define DIJKSTRA_NODES 10
#define DIJKSTRA_INF 9999

void cmd_dijkstra() {
    // Predefined adjacency matrix for 10 nodes
    int graph[DIJKSTRA_NODES][DIJKSTRA_NODES] = {
        {0,   4,  DIJKSTRA_INF, 1,   DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF},
        {4,   0,  2,            DIJKSTRA_INF, 5,   DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF},
        {DIJKSTRA_INF, 2,  0,   DIJKSTRA_INF, DIJKSTRA_INF, 1,   DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF},
        {1,   DIJKSTRA_INF, DIJKSTRA_INF, 0,   DIJKSTRA_INF, DIJKSTRA_INF, 7,   DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF},
        {DIJKSTRA_INF, 5,  DIJKSTRA_INF, DIJKSTRA_INF, 0,   2,   DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF},
        {DIJKSTRA_INF, DIJKSTRA_INF, 1,  DIJKSTRA_INF, 2,   0,   6,            DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF},
        {DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, 7,   DIJKSTRA_INF, 6,   0,   3,            DIJKSTRA_INF, DIJKSTRA_INF},
        {DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, 3,            0,   1,       2},
        {DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, 1,   0,       DIJKSTRA_INF},
        {DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, DIJKSTRA_INF, 2,   DIJKSTRA_INF, 0}
    };

    uint32_t cycles_begin, cycles_end;
    __asm__ volatile("rdcycle %0" : "=r"(cycles_begin)); // Start timing

    // Run Dijkstra's algorithm for all source nodes
    for (int source = 0; source < DIJKSTRA_NODES; source++) {
        int dist[DIJKSTRA_NODES];
        bool sptSet[DIJKSTRA_NODES];

        // Initialize distance array and set all nodes as unvisited
        for (int i = 0; i < DIJKSTRA_NODES; i++) {
            dist[i] = DIJKSTRA_INF;
            sptSet[i] = false;
        }

        dist[source] = 0;

        // Perform Dijkstra's algorithm
        for (int count = 0; count < DIJKSTRA_NODES - 1; count++) {
            int u = -1, min = DIJKSTRA_INF;

            // Find the vertex with the minimum distance value
            for (int v = 0; v < DIJKSTRA_NODES; v++) {
                if (!sptSet[v] && dist[v] <= min) {
                    min = dist[v];
                    u = v;
                }
            }

            if (u == -1) break; // No unvisited nodes left

            sptSet[u] = true;

            // Update distances of adjacent vertices
            for (int v = 0; v < DIJKSTRA_NODES; v++) {
                if (!sptSet[v] && graph[u][v] && dist[u] != DIJKSTRA_INF && dist[u] + graph[u][v] < dist[v]) {
                    dist[v] = dist[u] + graph[u][v];
                }
            }
        }

        // Print results for the current source node
        print("Dijkstra's Shortest Paths from Node ");
        print_dec(source);
        print(":\n");
        for (int i = 0; i < DIJKSTRA_NODES; i++) {
            print("Node ");
            print_dec(i);
            print(": ");
            print_dec(dist[i]);
            print("\n");
        }
    }

    __asm__ volatile("rdcycle %0" : "=r"(cycles_end)); // End timing

    // Print computation time
    uint32_t cycles_taken = cycles_end - cycles_begin;
    print("Total Computation Time: ");
    print_dec(cycles_taken);
    print(" cycles\n");
}

// Mathematical Computation (Square Root)
 void cmd_sqrt() {
    uint32_t x = 12345; // Input value scaled by 1000 (123.45 -> 12345)
    uint32_t guess = x / 2; // Initial guess
    uint32_t tolerance = 1; // Tolerance for convergence
    int max_iterations = 100; // Maximum number of iterations
    int iterations = 0;

    uint32_t cycles_begin, cycles_end;
    __asm__ volatile("rdcycle %0" : "=r"(cycles_begin)); // Start timing

    while (iterations < max_iterations) {
        uint32_t guess_squared_hi = (guess / 1000) * guess; // Approximate high part
        uint32_t guess_squared_lo = (guess % 1000) * guess; // Approximate low part
        int32_t error = guess_squared_hi + (guess_squared_lo / 1000) - x;
        if (abs_custom(error) <= tolerance) { // Use abs for integers
            break; // Converged to the desired accuracy
        }
        guess = guess - ((error * 1000) / (2 * guess)); // Newton-Raphson update
        iterations++;
    }

    __asm__ volatile("rdcycle %0" : "=r"(cycles_end)); // End timing

    print("Square Root of 123.45: ");
    print_dec(guess); // Result is in fixed-point format (scaled by 1000)
    print("\n");

    // Print computation time
    uint32_t cycles_taken = cycles_end - cycles_begin;
    print("Computation Time: ");
    print_dec(cycles_taken);
    print(" cycles\n");
}

// CRC32 (Simple Example)
#define PACKET_SIZE 64 // Size of each data packet in bytes
#define NUM_PACKETS 10 // Number of packets to process

uint32_t crc32(const uint8_t *data, size_t length) {
    uint32_t crc = 0xFFFFFFFF;
    for (size_t i = 0; i < length; i++) {
        uint8_t byte = data[i];
        crc ^= byte;
        for (int j = 0; j < 8; j++) {
            if (crc & 1) {
                crc = (crc >> 1) ^ 0xEDB88320;
            } else {
                crc >>= 1;
            }
        }
    }
    return ~crc;
}

void cmd_crc32() {
    // Simulate multiple data packets
    uint8_t packets[NUM_PACKETS][PACKET_SIZE];
    for (int i = 0; i < NUM_PACKETS; i++) {
        for (int j = 0; j < PACKET_SIZE; j++) {
            packets[i][j] = i + j; // Fill packets with sample data
        }
    }

    uint32_t cycles_begin, cycles_end;

    // Start timing
    __asm__ volatile("rdcycle %0" : "=r"(cycles_begin));

    // Process all packets and compute CRC32 checksums
    for (int i = 0; i < NUM_PACKETS; i++) {
        uint32_t result = crc32(packets[i], PACKET_SIZE);

        print("CRC32 of Packet ");
        print_dec(i);
        print(": ");
        print_hex(result, 8);
        print("\n");
    }

    // End timing
    __asm__ volatile("rdcycle %0" : "=r"(cycles_end));

    // Print total computation time
    uint32_t cycles_taken = cycles_end - cycles_begin;
    print("Total Computation Time: ");
    print_dec(cycles_taken);
    print(" cycles\n");
}

// AES Encryption 
void cmd_aes() {
    print("This is a placeholder for AES. Skipping...\n");
}

// Polynomial Function Calculation
void cmd_polynomial() {
    int x = 5; // Input value

    uint32_t cycles_begin, cycles_end;

    // Start timing
    __asm__ volatile("rdcycle %0" : "=r"(cycles_begin));

    // Define a more complex polynomial: f(x) = 4x^5 - 3x^4 + 2x^3 - x^2 + 5x - 7
    int term1 = 4 * x * x * x * x * x; // 4x^5
    int term2 = -3 * x * x * x * x;    // -3x^4
    int term3 = 2 * x * x * x;         // 2x^3
    int term4 = -1 * x * x;            // -x^2
    int term5 = 5 * x;                 // 5x
    int term6 = -7;                    // Constant term

    int result = term1 + term2 + term3 + term4 + term5 + term6;

    // End timing
    __asm__ volatile("rdcycle %0" : "=r"(cycles_end));

    // Print intermediate results
    print("Polynomial Terms:\n");
    print("4x^5: ");
    print_dec(term1);
    print("\n");

    print("-3x^4: ");
    print_dec(term2);
    print("\n");

    print("2x^3: ");
    print_dec(term3);
    print("\n");

    print("-x^2: ");
    print_dec(term4);
    print("\n");

    print("5x: ");
    print_dec(term5);
    print("\n");

    print("-7: ");
    print_dec(term6);
    print("\n");

    // Print final result
    print("Polynomial result for x=5: ");
    print_dec(result);
    print("\n");

    // Print computation time
    uint32_t cycles_taken = cycles_end - cycles_begin;
    print("Computation Time: ");
    print_dec(cycles_taken);
    print(" cycles\n");
}

// Fast Fourier Transform 
#include <stdint.h>

#define FFT_SIZE 8
#define SCALE_FACTOR 1000

// Fixed-point sine and cosine tables (scaled by SCALE_FACTOR)
static const int sin_table[FFT_SIZE] = {0, 707, 1000, 707, 0, -707, -1000, -707};
static const int cos_table[FFT_SIZE] = {1000, 707, 0, -707, -1000, -707, 0, 707};

// Using existing function declarations - assuming these are defined elsewhere
// No redeclarations to avoid conflicts
extern void print(const char *str);
extern void print_dec(uint32_t val);

// Function to perform bit-reversal permutation
void bit_reversal(int real[], int imag[]) {
    int rev[FFT_SIZE] = {0, 4, 2, 6, 1, 5, 3, 7}; // Bit-reversal indices for N=8
    
    for (int i = 0; i < FFT_SIZE; i++) {
        if (i < rev[i]) {
            // Swap real parts
            int temp_real = real[i];
            real[i] = real[rev[i]];
            real[rev[i]] = temp_real;
            
            // Swap imaginary parts
            int temp_imag = imag[i];
            imag[i] = imag[rev[i]];
            imag[rev[i]] = temp_imag;
        }
    }
}

// Perform in-place fixed-point FFT
void fft(int real[], int imag[]) {
    bit_reversal(real, imag); // Step 1: Bit reversal
    
    // Step 2: Butterfly operations for each stage
    for (int stage = 1; stage <= 3; stage++) { // log2(FFT_SIZE) = 3
        int m = 1 << stage;
        int half_m = m >> 1;
        
        for (int k = 0; k < half_m; k++) {
            // Twiddle factor indexing
            int w_index = k * (FFT_SIZE / m);
            int w_real = cos_table[w_index];
            int w_imag = -sin_table[w_index]; // Negative for forward FFT
            
            for (int j = k; j < FFT_SIZE; j += m) {
                int l = j + half_m;
                
                // Complex multiplication (Fixed-point scaled)
                // Breaking down operations to avoid 64-bit division
                int tr1 = (real[l] * w_real) / SCALE_FACTOR;
                int tr2 = (imag[l] * w_imag) / SCALE_FACTOR;
                int t_real = tr1 - tr2;
                
                int ti1 = (real[l] * w_imag) / SCALE_FACTOR;
                int ti2 = (imag[l] * w_real) / SCALE_FACTOR;
                int t_imag = ti1 + ti2;
                
                // Butterfly operation
                real[l] = real[j] - t_real;
                imag[l] = imag[j] - t_imag;
                real[j] += t_real;
                imag[j] += t_imag;
            }
        }
    }
}

// Print a signed integer using the existing print_dec function
void print_signed(int val) {
    if (val < 0) {
        print("-");
        print_dec((uint32_t)(-val));
    } else {
        print_dec((uint32_t)val);
    }
}

// Magnitude calculation (squared magnitude to avoid square root)
int magnitude_squared(int real, int imag) {
    // Using smaller multiplications to avoid overflow
    return ((real * real) / SCALE_FACTOR + (imag * imag) / SCALE_FACTOR) / SCALE_FACTOR * 1000;
}

// Test function for FFT - uses the same command number (6) as in your original code
void cmd_fft() {
    // Test data (same as in your original code)
    int real[FFT_SIZE] = {1000, 500, 800, 300, 600, 100, 900, 200};
    int imag[FFT_SIZE] = {200, 900, 100, 600, 300, 800, 500, 1000};
    
    uint32_t cycles_begin, cycles_end;
    
    print("Performing FFT...\n");
    
    // Measure computation time
    __asm__ volatile("rdcycle %0" : "=r"(cycles_begin));
    fft(real, imag);
    __asm__ volatile("rdcycle %0" : "=r"(cycles_end));
    
    print("FFT Results:\n");
    for (int i = 0; i < FFT_SIZE; i++) {
        print("Bin ");
        print_dec((uint32_t)i);
        print(": Real=");
        print_signed(real[i]);
        print(", Imag=");
        print_signed(imag[i]);
        print("\n");
    }
    
    uint32_t cycles_taken = cycles_end - cycles_begin;
    print("Computation Time: ");
    print_dec(cycles_taken);
    print(" cycles\n");
}

// Lookup Tables (LUTs)
// void cmd_luts() {
//     uint8_t lut[256];
//     for (int i = 0; i < 256; i++) {
//         lut[i] = i ^ 0xAA; // Example LUT
//     }
//     print("LUT Example (XOR with 0xAA):\n");
//     for (int i = 0; i < 16; i++) {
//         for (int j = 0; j < 16; j++) {
//             print_hex(lut[i * 16 + j], 2);
//             print(" ");
//         }
//         print("\n");
//     }
// }



// Function prototypes
void print(const char *str);
void print_dec(uint32_t num);
void print_hex(uint32_t num, int width);

// Simple modulus function to avoid `__umoddi3` (software division)
uint32_t mod(uint32_t a, uint32_t b) {
    while (a >= b) {
        a -= b;
    }
    return a;
}

// Prints progress percentage
void print_progress(int percentage) {
    print("\rProgress: ");
    print_dec(percentage);
    print("% completed");
}

// LUT Performance Test
void cmd_luts() {
    print("=== Extended LUT Performance Test ===\n");

    // Define LUTs
    uint8_t lut_xor[128];
    uint8_t lut_rev[128];
    uint8_t lut_swap[128];
    uint8_t lut_and[128];
    uint8_t lut_or[128];

    uint32_t cycles_begin, cycles_end;
    uint32_t cycles_init = 0, cycles_apply = 0;
    volatile uint8_t dummy = 0;

    // Initialize LUTs
    asm volatile("rdcycle %0" : "=r"(cycles_begin));

    for (int i = 0; i < 128; i++) {
        lut_xor[i]  = i ^ 0xAA;
        lut_swap[i] = ((i & 0x0F) << 4) | ((i & 0xF0) >> 4);
        lut_and[i]  = i & 0x55;
        lut_or[i]   = i | 0x33;

        uint8_t x = i, r = 0;
        for (int b = 0; b < 8; b++) {
            r = (r << 1) | (x & 1);
            x >>= 1;
        }
        lut_rev[i] = mod(r, 127);
    }

    asm volatile("rdcycle %0" : "=r"(cycles_end));
    cycles_init = cycles_end - cycles_begin;
    print("LUT init: ");
    print_dec(cycles_init);
    print(" cycles\n");

    uint8_t test_data[64]; 
    for (int i = 0; i < 64; i++) {
        test_data[i] = i * 3;
    }
    
    uint8_t result[64];

    int iterations = 5000;
    int total_tests = 5;
    int completed_tests = 0;
    
    // Function to run a LUT test with progress updates
    void run_lut_test(const char *test_name, uint8_t *lut) {
        print("\nTesting ");
        print(test_name);
        print(" LUT\n");
        
        asm volatile("rdcycle %0" : "=r"(cycles_begin));
        
        for (int iter = 0; iter < iterations; iter++) {
            if (iter % (iterations / 10) == 0) { // Update every 10%
                print_progress((iter * 100) / iterations);
            }
            
            for (int i = 0; i < 64; i++) {
                result[i] = lut[test_data[i] % 128];
                dummy ^= result[i];
            }
        }

        asm volatile("rdcycle %0" : "=r"(cycles_end));
        cycles_apply = cycles_end - cycles_begin;
        
        print("\r"); // Clear progress line
        print(test_name);
        print(" apply: ");
        print_dec(cycles_apply);
        print(" cycles for 64 bytes x ");
        print_dec(iterations);
        print(" iterations\n");

        completed_tests++;
        print("\nOverall Progress: ");
        print_dec((completed_tests * 100) / total_tests);
        print("% of LUT tests completed\n");
    }

    // Run tests with progress tracking
    run_lut_test("XOR", lut_xor);
    run_lut_test("Bit Reversal", lut_rev);
    run_lut_test("Nibble Swap", lut_swap);
    run_lut_test("AND", lut_and);
    run_lut_test("OR", lut_or);

    if (dummy == 0xFF) {
        print("\nThis should never print\n");
    }
}




// CoreMark (Placeholder - Requires Implementation)
void cmd_coremark() {
    print("CoreMark (Placeholder - Needs Implementation)\n");
    // You'll need to integrate a CoreMark implementation here.
}

// Embench (Placeholder - Requires Implementation)
void cmd_embench() {
    print("Embench (Placeholder - Needs Implementation)\n");
    // You'll need to integrate an Embench implementation here.
}

void cmd_echo() {
    print("Return to menu by sending '!'\n\n");
    char c;
    while ((c = getchar()) != '!')
        putchar(c);
}

// --------------------------------------------------------

void main() {
    reg_leds = 31;
    reg_uart_clkdiv = 104;
    print("Booting..\n");

    reg_leds = 63;
    set_flash_qspi_flag();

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

    while (1) {
        print("\n");

        print("Select a test:\n");
        print("1. Dijkstra's Algorithm\n");
        print("2. Mathematical Computation (Sqrt)\n");
        print("3. CRC32 Checksum\n");
        print("4. AES Encryption\n");
        print("5. Polynomial Calculation\n");
        print("6. FFT\n");
        print("7. LUTs\n");
        print("8. CoreMark\n");
        print("9. Embench\n");
        print("e. Echo\n");
        print("\n");

        for (int rep = 10; rep > 0; rep--) {
            print("Command> ");
            char cmd = getchar();
            if (cmd > 32 && cmd < 127)
                putchar(cmd);
            print("\n");

            switch (cmd) {
                case '1': cmd_dijkstra(); break;
                case '2': cmd_sqrt(); break;
                case '3': cmd_crc32(); break;
                case '4': cmd_aes(); break;
                case '5': cmd_polynomial(); break;
                case '6': cmd_fft(); break;
                case '7': cmd_luts(); break;
                case '8': cmd_coremark(); break;
                case '9': cmd_embench(); break;
                case 'e': cmd_echo(); break;
                default: continue;
            }
            break;
        }
    }
}
