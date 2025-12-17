# TriAxisMapper

**TriAxisMapper** is an FPGA-based coordinate-matching system that processes analog signals from three ADC channels (representing X, Y, and Z axes), computes the Manhattan distance to a set of predefined reference points, and transmits the closest match index over UART.

## Features

- 3-axis analog input using three ADC0820 interfaces
- Manhattan distance calculation between live input and lookup table entries
- Parameterizable lookup table of 8 reference coordinate entries
- UART output of the closest reference index (transmitted as an ASCII character)
- Fully synthesizable Verilog design


## Module Descriptions

### `adc_interface.v`
Reads 8-bit analog data from the ADC0820. One instance is used for each axis (X, Y, Z).

### `lookup_table.v`
Stores a predefined set of 8 coordinate entries. Each entry is 3×8-bit wide (X, Y, Z).

### `manhattan_distance.v`
Computes the sum of absolute differences between two 3D points.

### `system.v`
Wraps the `lookup_table` and `manhattan_distance` modules. Computes the closest reference index for the current ADC reading.

### `uart_tx_8n1.v`
A UART transmitter with baud rate generation (12 MHz clock to 9600 baud). Outputs one byte at a time over the FTDI/UART line.

### `top.v`
Top-level integration module. Coordinates ADC sampling, distance calculation, and UART output through a simple FSM.

## Build & Simulate

To build the design:

```bash
make clean
make  # Ensure your Makefile includes all source files
make burn



