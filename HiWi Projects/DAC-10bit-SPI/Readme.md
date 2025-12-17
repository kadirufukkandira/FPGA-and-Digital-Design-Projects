# FPGA SPI Interface for LTC1664 Quad 10-Bit DAC

This repository contains Verilog code and project setup files for interfacing an FPGA with the **LTC1664**, a quad 10-bit Digital-to-Analog Converter (DAC). The design uses an SPI interface to communicate with the DAC, allowing you to control its four channels and send 10-bit data values.

## Overview

The **LTC1664** is a micropower quad 10-bit DAC that supports rail-to-rail voltage outputs. It integrates four individually addressable DACs in a compact package, making it ideal for applications such as mobile communications, portable instruments, and automatic calibration systems. This project provides a Verilog implementation of an SPI interface to control the LTC1664 using an FPGA.

Key features of the implementation:

* Configures the FPGA to send a 16-bit word to the LTC1664 via SPI.
* Supports addressing individual DAC channels (A, B, C, D) or broadcasting to all channels.
* Implements a finite state machine (FSM) to manage the SPI protocol timing and data transfer.
* Includes pin assignments and build scripts for easy deployment on an ICE40 FPGA.

### Example Input

In `top.v`:

```verilog
reg [9:0] data = 10'b1100101010;   // Example 10-bit data value
reg [3:0] address = 4'b0001;       // Address for DAC A
```

### Expected Output

The DAC output voltage for channel A will be calculated as:

```
V_OUT = (data / 1024) × V_REF
```

where `V_REF` is the reference voltage applied to the LTC1664.

---

## Repository Structure

### Source Files

* **`top.v`**: Top-level module that instantiates the SPI interface and connects it to FPGA pins.
* **`spi_interface.v`**: Core module implementing the SPI protocol for communicating with the LTC1664.

### Testbench Files

* **`spi_interface_tb.v`**: Testbench for verifying the functionality of the `spi_interface` module.

### Build Scripts

* **`Makefile`**: Automates synthesis, place-and-route, and bitstream generation for the ICE40 FPGA.
* **`pinmap.pcf`**: Pin constraints file mapping FPGA pins to external signals (e.g., `clk`, `CS`, `SCK`, `MOSI`).

### Documentation

* **`README.md`**: This file, providing an overview of the project and instructions for use.

---

## Hardware Setup

### Required Components

1. **FPGA Board**: Tested with an ICE40 FPGA (e.g., HX8K).
2. **LTC1664 DAC**: Connected to the FPGA via SPI pins (`CS`, `SCK`, `MOSI`).
3. **Power Supply**: Ensure the LTC1664 is powered with a supply voltage between 2.7V and 5.5V.
4. **Oscilloscope/Multimeter**: For verifying DAC output voltages.

### Connections

| FPGA Pin | Signal Name | LTC1664 Pin   |
| -------- | ----------- | ------------- |
| `J3`     | `clk`       | -             |
| `B2`     | `CS`        | Pin 7 (CS/LD) |
| `B1`     | `SCK`       | Pin 8 (SCK)   |
| `D2`     | `MOSI`      | Pin 9 (DIN)   |

---

## Usage Instructions

To build and program the FPGA (assuming you have the necessary toolchain for ICE40):

```bash
make clean && make
make burn
```

To simulate the SPI interface using Icarus Verilog and GTKWave:

```bash
iverilog -o spi_interface_tb spi_interface.v spi_interface_tb.v
vvp spi_interface_tb
gtkwave spi_interface_tb.vcd
```

---