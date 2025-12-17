# FPGA: ADC → System → FIFO → UART

Samples 3 ADC channels, computes closest LUT entry (Manhattan), queues ASCII index in FIFO, sends over UART (8N1).


---

## Overview

1. **Acquisition:** `adc_interface` (×3) samples `db[7:0]` using active-low handshakes (`rdy`, `adc_int`, `cs`, `rd`).
2. **Classification:** `system` compares `(x,y,z)` to 8 LUT entries with Manhattan distance and picks the minimum index.
3. **Queueing:** The index is converted to ASCII (`"0"+index`) and written to the FIFO **one clock after** `data_ready` (aligned to registered math).
4. **Transmit:** `top` pops the FIFO and sends bytes via `uart_tx_8n1` using **POP → LOAD → SEND → WAIT** (safe with registered FIFO output).

**Expected UART output:** only `'0'..'7'` (hex `0x30..0x37`, dec `48..55`).

---

---

## Diagram

![Hierarchy](doc/design_hierarchy.png)

---


---

## Modules

* **`top.v`**
  Top level. Reads from FIFO and drives UART with a 4-state sequence: **POP → LOAD → SEND → WAIT**.

* **`adc_pipe.v`**
  Pipeline submodule. Instantiates `adc_interface`×3, `system`, and the `fifo`.
  **Key timing:** delays `data_ready` by 1 clock (`dr_d`) and writes `"0"+match_index_q` to the FIFO on that next clock.

* **`adc_interface.v`**
  Reads `db[7:0]` from ADC using active-low `rdy`/`adc_int`, drives active-low `cs`/`rd`. Outputs `data_out` and a 1-cycle `data_ready`.

* **`system.v`**
  Spawns 8× `lookup_table` + 8× `manhattan_distance`. Selects the minimum distance. On a tie, returns index 0.

* **`lookup_table.v`**
  Eight fixed `(x,y,z)` reference points.

* **`manhattan_distance.v`**
  Registered `|dx|+|dy|+|dz|` (1-clock latency).

* **`fifo.v`**
  8-bit, DEPTH=16 FIFO with registered output and `empty/full`.

* **`uart_tx_8n1.v`**
  UART transmitter. Default: 12 MHz → 9600 baud (`BAUD_DIV=1250`).

---

## Run Simulation

```bash
iverilog -g2012 -Wall -s top_tb -o top_tb.vvp src/top_tb.v src/top.v src/adc_pipe.v src/adc_interface.v src/system.v src/lookup_table.v src/manhattan_distance.v src/uart_tx_8n1.v src/fifo.v
```

```bash
vvp top_tb.vvp
```

```bash
gtkwave top_tb.vcd
```



