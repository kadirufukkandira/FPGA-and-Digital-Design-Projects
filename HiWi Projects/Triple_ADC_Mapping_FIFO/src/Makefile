# Project setup
PROJ      = adc_project3
BUILD     = ./build
DEVICE    = 8k
FOOTPRINT = hx8k

# Output files
BLIF_FILE = $(BUILD)/$(PROJ).blif
JSON_FILE = $(BUILD)/$(PROJ).json
ASC_FILE  = $(BUILD)/$(PROJ).asc
BIN_FILE  = $(BUILD)/$(PROJ).bin

# Source files
SRC_FILES = top.v uart_tx_8n1.v adc_interface.v system.v manhattan_distance.v lookup_table.v fifo.v adc_pipe.v

# Target to build everything
.PHONY: all clean burn timing

all: $(ASC_FILE) $(BIN_FILE)

# Build directory and synthesize the project
$(ASC_FILE): | create_build_dir
	yosys -p "read_verilog -sv $(SRC_FILES); synth_ice40 -top top -blif $(BLIF_FILE) -json $(JSON_FILE)"
	nextpnr-ice40 --hx$(DEVICE) --package ct256 --json $(JSON_FILE) --pcf pinmap.pcf --asc $(ASC_FILE)
	icepack $(ASC_FILE) $(BIN_FILE)

# Create build directory if it doesn't exist
create_build_dir:
	mkdir -p $(BUILD)

# Burn the design to the FPGA
burn: $(BIN_FILE)
	iceprog $(BIN_FILE)

# Clean the build directory
clean:
	rm -rf $(BUILD)/*

# Timing analysis
timing: $(ASC_FILE)
	icetime -tmd hx$(DEVICE) $(ASC_FILE)
