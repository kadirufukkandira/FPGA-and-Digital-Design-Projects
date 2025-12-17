# Project setup
PROJ      = uart
BUILD     = ./build
DEVICE    = 8k
ifeq ($(DEVICE),8k)
FOOTPRINT = ct256
else
FOOTPRINT = tq144
endif

# Files
FILES = top.v uart_tx_8n1.v

.PHONY: all clean burn timing

all: $(BUILD)/$(PROJ).asc $(BUILD)/$(PROJ).bin

$(BUILD)/$(PROJ).asc: $(BUILD)/$(PROJ).json pinmap.pcf
	# Create build folder if it doesn't exist
	mkdir -p $(BUILD)
	# Synthesize using Yosys
	yosys -p "synth_ice40 -top top -blif $(BUILD)/$(PROJ).blif -json $(BUILD)/$(PROJ).json" $(FILES)
	# Place and route using nextpnr
	nextpnr-ice40 --hx$(DEVICE) --json $(BUILD)/$(PROJ).json --pcf pinmap.pcf --asc $(BUILD)/$(PROJ).asc
	# Convert to bitstream using IcePack
	icepack $(BUILD)/$(PROJ).asc $(BUILD)/$(PROJ).bin

burn: $(BUILD)/$(PROJ).bin
	iceprog $(BUILD)/$(PROJ).bin

timing: $(BUILD)/$(PROJ).asc
	icetime -tmd hx$(DEVICE) $(BUILD)/$(PROJ).asc

clean:
	rm -rf $(BUILD)/*
