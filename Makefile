.PHONY: synth flash sim clean

PATH_APIO := $(HOME)/.apio/packages/oss-cad-suite/bin
export PATH := $(PATH_APIO):$(PATH)

TOP ?= top
BOARD ?= ice40_generic
DEVICE ?= hx8k
PACKAGE ?= tq144:4k

SRC := src/top.v src/tinorv.v src/memory.v src/display7seg.v
SIM_SRC := $(SRC) src/sb_ram40_4k_sim.v
TB ?= test/tinorv_counter_tb.v

all: synth

synth:
	yosys -p "synth_ice40 -top $(TOP) -json build/$(TOP).json" $(SRC)

pnr:
	nextpnr-ice40 --$(DEVICE) --package $(PACKAGE) \
		--json build/$(TOP).json --pcf pinout.pcf --asc build/$(TOP).asc

pack:
	icepack build/$(TOP).asc build/$(TOP).bin

build: synth pnr pack

flash:
	openFPGALoader -b $(BOARD) build/$(TOP).bin

sim:
	iverilog -o build/sim.vvp $(SIM_SRC) $(TB)
	vvp build/sim.vvp

clean:
	rm -rf build/