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

#include "core_portme.h"  /* Typedefs, macros, etc. */
#include "coremark.h"     /* coremark data structures */



/*
 Time-measuring: use RISC-V “rdcycle” CSR to measure cycles.
 We store start/stop cycle counts in static variables.
 get_time() returns the difference in cycles, and time_in_secs(...) 
 returns that same number (integer). 
*/

static CORETIMETYPE start_time_val;
static CORETIMETYPE stop_time_val;

/* Bare RISC-V cycle counter read */
CORETIMETYPE barebones_clock(void)
{
    CORETIMETYPE cycles;
    __asm__ volatile ("rdcycle %0" : "=r"(cycles));
    return cycles;
}

#define GETMYTIME(_t)       (*_t = barebones_clock())
#define MYTIMEDIFF(fin, ini) ((fin) - (ini))
#define EE_TICKS_PER_SEC     (CLOCKS_PER_SEC) /* we return raw cycles */

void start_time(void)
{
    GETMYTIME(&start_time_val);
}

void stop_time(void)
{
    GETMYTIME(&stop_time_val);
}

CORE_TICKS get_time(void)
{
    return (CORE_TICKS)(MYTIMEDIFF(stop_time_val, start_time_val));
}

secs_ret time_in_secs(CORE_TICKS ticks)
{
    /*
     On bare metal, we simply return the raw cycle count. 
     (HAS_FLOAT==0, so we’re on integer‐time path anyway.)
    */
    return (secs_ret)ticks;
}

/*
 Default number of contexts (single-threaded).
*/
ee_u32 default_num_contexts = 1;

/*
 portable_init / portable_fini are called at the very start/end of CoreMark.
 We set up any target-specific hardware here (UART baud, LED, etc.)
 We no longer call ee_printf() before `reg_uart` is ready.
*/

void portable_init(core_portable *p, int *argc, char *argv[])
{
    (void)argc;
    (void)argv;

    /* 
      If you need to initialize UART/LEDs, do it here. 
      firmware.c already handled flash/QSPI, so we skip those routines. 
    */

    /* Sanity check data‐type sizes */
    if (sizeof(ee_ptr_int) != sizeof(ee_u8 *)) {
        ee_printf("ERROR! ee_ptr_int not pointer-sized!\n");
    }
    if (sizeof(ee_u32) != 4) {
        ee_printf("ERROR! ee_u32 is not 32-bit!\n");
    }

    p->portable_id = 1;
    ee_flush(); /* force any UART output out */
}

void portable_fini(core_portable *p)
{
    p->portable_id = 0;
    ee_flush();
}
