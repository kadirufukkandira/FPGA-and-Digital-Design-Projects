/*
Copyright 2018 Embedded Microprocessor Benchmark Consortium (EEMBC)

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.

Original Author: Shay Gal-on
Ported to RISCV32 (for picorv32/picosoc) by: Marek Jahnke
*/

#include "coremark.h"
#include "core_portme.h"



extern void *iterate(void *pres);
extern ee_s32 get_seed_32(int i);
#define get_seed(x)    ((ee_s16)get_seed_32(x))

extern int ee_printf(const char *fmt, ...);
extern void ee_flush(void);

static ee_u16 list_known_crc[]   = { 0xd4b0, 0x3340, 0x6a79, 0xe714, 0xe3c1 };
static ee_u16 matrix_known_crc[] = { 0xbe52, 0x1199, 0x5608, 0x1fd7, 0x0747 };
static ee_u16 state_known_crc[]  = { 0x5e47, 0x39bf, 0xe5a4, 0x8e3a, 0x8d84 };

int coremark_entry(int argc, char *argv[])
{
    ee_u16 i, j = 0, num_algorithms = 0;
    ee_s16 known_id = -1, total_errors = 0;
    ee_u16 seedcrc = 0;
    CORE_TICKS total_time;
    core_results results[MULTITHREAD];

#if (MEM_METHOD == MEM_STACK)
    ee_u8 stack_memblock[TOTAL_DATA_SIZE * MULTITHREAD];
#endif

    portable_init(&(results[0].port), &argc, argv);

    if (sizeof(struct list_head_s) > 128) {
        ee_printf("ERROR: list_head structure too big!\n");
        ee_flush();
        return MAIN_RETURN_VAL;
    }

    results[0].seed1 = get_seed(1);
    results[0].seed2 = get_seed(2);
    results[0].seed3 = get_seed(3);
    results[0].iterations = get_seed_32(4);
#if CORE_DEBUG
    results[0].iterations = 1;
#endif
    results[0].execs = get_seed_32(5);
    if (results[0].execs == 0)
        results[0].execs = ALL_ALGORITHMS_MASK;

    if ((results[0].seed1 == 0) && (results[0].seed2 == 0) && (results[0].seed3 == 0)) {
        results[0].seed1 = 0;
        results[0].seed2 = 0;
        results[0].seed3 = 0x66;
    }

    if ((results[0].seed1 == 1) && (results[0].seed2 == 0) && (results[0].seed3 == 0)) {
        results[0].seed1 = 0x3415;
        results[0].seed2 = 0x3415;
        results[0].seed3 = 0x66;
    }

#if (MEM_METHOD == MEM_STATIC)
    results[0].memblock[0] = (void *)static_memblk;
    results[0].size = TOTAL_DATA_SIZE;
    results[0].err = 0;
#elif (MEM_METHOD == MEM_MALLOC)
    for (i = 0; i < MULTITHREAD; i++) {
        ee_s32 override_size = get_seed(7);
        results[i].size = override_size ? override_size : TOTAL_DATA_SIZE;
        results[i].memblock[0] = portable_malloc((ee_u32)results[i].size);
        results[i].seed1 = results[0].seed1;
        results[i].seed2 = results[0].seed2;
        results[i].seed3 = results[0].seed3;
        results[i].err = 0;
        results[i].execs = results[0].execs;
    }
#elif (MEM_METHOD == MEM_STACK)
    for (i = 0; i < MULTITHREAD; i++) {
        results[i].memblock[0] = stack_memblock + (i * TOTAL_DATA_SIZE);
        results[i].size = TOTAL_DATA_SIZE;
        results[i].seed1 = results[0].seed1;
        results[i].seed2 = results[0].seed2;
        results[i].seed3 = results[0].seed3;
        results[i].err = 0;
        results[i].execs = results[0].execs;
    }
#else
    #error "Please define a valid MEM_METHOD"
#endif

    num_algorithms = 0;
    for (i = 0; i < NUM_ALGORITHMS; i++) {
        if ((1u << (ee_u32)i) & results[0].execs)
            num_algorithms++;
    }
    for (i = 0; i < MULTITHREAD; i++) {
        results[i].size = results[i].size / num_algorithms;
    }

    j = 0;
    for (i = 0; i < NUM_ALGORITHMS; i++) {
        if ((1u << (ee_u32)i) & results[0].execs) {
            for (ee_u32 ctx = 0; ctx < MULTITHREAD; ctx++) {
                results[ctx].memblock[i + 1] =
                    (char *)(results[ctx].memblock[0]) + (results[0].size * j);
            }
            j++;
        }
    }

    for (i = 0; i < MULTITHREAD; i++) {
        if (results[i].execs & ID_LIST) {
            results[i].list = core_list_init(results[0].size, results[i].memblock[1], results[i].seed1);
        }
        if (results[i].execs & ID_MATRIX) {
            core_init_matrix(results[0].size, results[i].memblock[2],
                (ee_s32)results[i].seed1 | (((ee_s32)results[i].seed2) << 16),
                &(results[i].mat));
        }
        if (results[i].execs & ID_STATE) {
            core_init_state(results[0].size, results[i].seed1, results[i].memblock[3]);
        }
    }

    if (results[0].iterations == 0)
        results[0].iterations = 1;

#if (MULTITHREAD > 1)
    (void)default_num_contexts;
#endif

    start_time();
    (void)iterate(&results[0]);
    stop_time();
    total_time = get_time();

    seedcrc  = crc16(results[0].seed1, seedcrc);
    seedcrc  = crc16(results[0].seed2, seedcrc);
    seedcrc  = crc16(results[0].seed3, seedcrc);
    seedcrc  = crc16(results[0].size, seedcrc);

    switch (seedcrc) {
        case 0x8A02: known_id = 0; ee_printf("CoreMark: 6K performance run.\n"); break;
        case 0x7B05: known_id = 1; ee_printf("CoreMark: 6K validation run.\n"); break;
        case 0x4EAF: known_id = 2; ee_printf("CoreMark: Profile generation run.\n"); break;
        case 0xE9F5: known_id = 3; ee_printf("CoreMark: 2K performance run.\n"); break;
        case 0x18F2: known_id = 4; ee_printf("CoreMark: 2K validation run.\n"); break;
        default: total_errors = -1; break;
    }

    if (known_id >= 0) {
        for (i = 0; i < default_num_contexts; i++) {
            results[i].err = 0;
            if ((results[i].execs & ID_LIST) && (results[i].crclist != list_known_crc[known_id])) {
                ee_printf("[ERROR] list CRC mismatch.\n"); results[i].err++;
            }
            if ((results[i].execs & ID_MATRIX) && (results[i].crcmatrix != matrix_known_crc[known_id])) {
                ee_printf("[ERROR] matrix CRC mismatch.\n"); results[i].err++;
            }
            if ((results[i].execs & ID_STATE) && (results[i].crcstate != state_known_crc[known_id])) {
                ee_printf("[ERROR] state CRC mismatch.\n"); results[i].err++;
            }
            total_errors += results[i].err;
        }
    }

    total_errors += check_data_types();

    ee_printf("CoreMark Size    : %lu\n", (long unsigned)results[0].size);
    ee_printf("Total ticks      : %lu\n", (long unsigned)total_time);
    ee_printf("Iterations       : %lu\n", (long unsigned)(default_num_contexts * (ee_u32)results[0].iterations));
    ee_printf("SeedCRC          : 0x%04x\n", seedcrc);

    if (total_errors == 0)
        ee_printf("CoreMark run: SUCCESS.\n");
    else
        ee_printf("CoreMark run: ERROR DETECTED.\n");

#if (MEM_METHOD == MEM_MALLOC)
    for (i = 0; i < MULTITHREAD; i++)
        portable_free(results[i].memblock[0]);
#endif

    portable_fini(&(results[0].port));
    ee_flush();
    return MAIN_RETURN_VAL;
}
