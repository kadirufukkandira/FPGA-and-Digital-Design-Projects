# Project setup
PROJ      = blank
BUILD     = ./build
DEVICE    = 8k #5k
FOOTPRINT = ct256
TOP_MODULE = top
PINMAP_FILE = pinmap_hx8k.pcf #pinmap_test_on_up5k.pcf #pinmap_hx8k.pcf

# Files
FILES = top.v #test_dbg_tx_pulse.v
FILES += ClockGenerator.v Fifo.v SerialOut.v uart_tx_8n1.v Controller.v ADC_Reader.v ADC_MultiChannel_Reader.v ADCSamplingController.v clock_divider.v adc_buffer_output_manager.v


.PHONY: all clean burn timing

all $(BUILD)/$(PROJ).asc $(BUILD)/$(PROJ).bin:
	# if build folder doesn't exist, create it
	mkdir -p $(BUILD)

	#check syntax
	iverilog $(FILES) 

	# synthesize using Yosys
	yosys -p "synth_ice40 -top $(TOP_MODULE) -blif $(BUILD)/$(PROJ).blif -json $(BUILD)/$(PROJ).json" $(FILES) 
	# Place and route using arachne
	#arachne-pnr -d $(DEVICE) -P $(FOOTPRINT) -o $(BUILD)/$(PROJ).asc -p $(PINMAP_FILE) $(BUILD)/$(PROJ).blif 
	
	nextpnr-ice40 --hx$(DEVICE) --package $(FOOTPRINT) --placer-heap-cell-placement-timeout 10 --json build/$(PROJ).json --pcf $(PINMAP_FILE) --asc build/$(PROJ).asc
	
	# Convert to bitstream using IcePack
	icepack $(BUILD)/$(PROJ).asc $(BUILD)/$(PROJ).bin

$(BUILD)/$(PROJ).bin: $(FILES)

burn: $(BUILD)/$(PROJ).bin
	iceprog $(BUILD)/$(PROJ).bin

timing: $(BUILD)/$(PROJ).asc
	icetime -tmd hx$(DEVICE) $(BUILD)/$(PROJ).asc

clean:
	rm build/* sim_build/*.vcd sim_build/*.out


# Tests


testbenches = serial_test_tb.vcd top_tb_simu_001.vcd

SIM_BUILD_DIR = sim_build


TEST_FILES = $(FILES)
TEST_FILES += ad7829_emu.v


$(testbenches): %.vcd: %.v

#test_small_test_tb: small_test_tb.vcd

%.out: %.v $(TEST_FILES)
	iverilog -o $(SIM_BUILD_DIR)/$@ $^

%.vcd: %.out
	cd $(SIM_BUILD_DIR) && vvp -N $< +vcd=$@ 
# 	cd $(SIM_BUILD_DIR) && vvp -v -N $< +vcd=$@

