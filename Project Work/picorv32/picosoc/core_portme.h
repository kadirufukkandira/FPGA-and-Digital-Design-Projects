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
Ported to RISCV32 (for picorv32/picosoc) by Marek Jahnke
*/

#ifndef COREPORTME_H
#define COREPORTME_H

#include <stdint.h>
#include <stddef.h> /* for size_t */

#define CLOCKS_PER_SEC 12000000 /* Assume 12 MHz RISC-V clock for rate */
#define MEM_METHOD MEM_STACK


/************************/
/* Data types and settings */
/************************/

/* Configuration : HAS_FLOAT
   Define to 0 (integer mode) since we cannot link libgcc’s FP helpers. */
#ifndef HAS_FLOAT
#define HAS_FLOAT 0
#endif

/* Configuration : HAS_TIME_H
   We do not rely on <time.h> on bare‐metal. */
#ifndef HAS_TIME_H
#define HAS_TIME_H 0
#endif

/* Configuration : USE_CLOCK
   We do not rely on the host clock(). */
#ifndef USE_CLOCK
#define USE_CLOCK 0
#endif

/* Configuration : HAS_STDIO
   No stdio on bare‐metal. */
#ifndef HAS_STDIO
#define HAS_STDIO 0
#endif

/* Configuration : HAS_PRINTF
   We provide ee_printf(...) ourselves, so set to 0. */
#ifndef HAS_PRINTF
#define HAS_PRINTF 0
#endif

/*
 Definitions : COMPILER_VERSION, COMPILER_FLAGS, MEM_LOCATION
  Initialize these strings per platform (if needed). 
*/
#ifndef COMPILER_VERSION
#ifdef __GNUC__
#define COMPILER_VERSION "GCC" __VERSION__
#else
#define COMPILER_VERSION "Unknown"
#endif
#endif

#ifndef COMPILER_FLAGS
#define COMPILER_FLAGS FLAGS_STR
#endif

#ifndef MEM_LOCATION
#define MEM_LOCATION "STACK"
#endif

/*
 Data Types:
   To avoid compiler issues, define the fixed‐width types used by CoreMark.
  ee_ptr_int must hold a pointer.
*/
typedef int16_t   ee_s16;
typedef uint16_t  ee_u16;
typedef int32_t   ee_s32;
typedef double    ee_f32;
typedef uint8_t   ee_u8;
typedef uint32_t  ee_u32;
typedef ee_u32    ee_ptr_int;
typedef size_t    ee_size_t;

/* Null pointer */
#ifndef NULL
#define NULL ((void *)0)
#endif

/*
 align_mem(x):
   Align an address to 32-bit boundary. Used by the matrix module.
*/
#define align_mem(x) (void *)(4 + (((ee_ptr_int)(x) - 1) & ~3))

/*
 Configuration : CORE_TICKS
   Choose the type returned by get_time(); we use a 32-bit unsigned.
*/
#define CORETIMETYPE ee_u32
typedef ee_u32     CORE_TICKS;

/*
 Definitions : SEED_METHOD
   We always take seeds from `volatile` variables on bare-metal.
*/
#ifndef SEED_METHOD
#define SEED_METHOD SEED_VOLATILE
#endif

/*
 Configuration : MEM_METHOD
   We use stack‐allocated memory (MEM_STACK). 
*/
#ifndef MEM_METHOD
#define MEM_METHOD MEM_STACK
#endif

/*
 Configuration : MULTITHREAD
   Only single context on this port.
*/
#ifndef MULTITHREAD
#define MULTITHREAD 1
#define USE_PTHREAD 0
#define USE_FORK    0
#define USE_SOCKET  0
#endif

/*
 Configuration : MAIN_HAS_NOARGC
   Main() does not accept argc/argv on bare-metal.
  (core_main.c already avoids `main()`). 
*/
#ifndef MAIN_HAS_NOARGC
#define MAIN_HAS_NOARGC 1
#endif

/*
 Configuration : MAIN_HAS_NORETURN
   We do return an int from coremark_entry, so set to 1 (no return from main).
*/
#ifndef MAIN_HAS_NORETURN
#define MAIN_HAS_NORETURN 1
#endif

/*
 Variable : default_num_contexts
   Single-thread constant. 
*/
extern ee_u32 default_num_contexts;

/*
 CORE_PORTABLE_S:
   Used by portable_init()/portable_fini().
*/
typedef struct CORE_PORTABLE_S {
    ee_u8 portable_id;
} core_portable;

/*
 Target-specific init/fini – Implemented in core_portme.c:
*/
void portable_init(core_portable *p, int *argc, char *argv[]);
void portable_fini(core_portable *p);

/*
 Since HAS_FLOAT==0, all floating‐point code in ee_printf.c is excluded.
 We still need to declare ee_printf here so that calls link properly:
*/
int ee_printf(const char *fmt, ...);
void ee_flush(void);

/*
 If no run mode has been defined, choose based on TOTAL_DATA_SIZE:
*/
#if !defined(PROFILE_RUN) && !defined(PERFORMANCE_RUN) && !defined(VALIDATION_RUN)
  #if (TOTAL_DATA_SIZE == 1200)
    #define PROFILE_RUN 1
  #elif (TOTAL_DATA_SIZE == 2000)
    #define PERFORMANCE_RUN 1
  #else
    #define VALIDATION_RUN 1
  #endif
#endif

#endif /* COREPORTME_H */
