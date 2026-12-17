TOP := design
SYNTH_TOP := top
DEVICE := up5k
PACKAGE := sg48

SLOT ?= 3

ifeq ($(SLOT),1)
FLASH_ADDR := -a 0x020000
else ifeq ($(SLOT),2)
FLASH_ADDR := -a 0x040000
else ifeq ($(SLOT),3)
FLASH_ADDR := -a 0x060000
else
$(error Invalid SLOT=$(SLOT). Only slots 1, 2, and 3 are allowed.)
endif

SOURCES := $(TOP).v

.PHONY: all build flash clean help

all: build

build: $(TOP).bin

$(TOP).json: $(SOURCES)
	yosys -p "synth_ice40 -top $(SYNTH_TOP) -json $@" $(SOURCES)

$(TOP).asc: $(TOP).json $(TOP).pcf
	nextpnr-ice40 --$(DEVICE) --package $(PACKAGE) --json $< --pcf $(TOP).pcf --asc $@

gui: $(TOP).json $(TOP).pcf
	nextpnr-ice40 --$(DEVICE) --package $(PACKAGE) --json $< --pcf $(TOP).pcf --gui

$(TOP).bin: $(TOP).asc
	icepack $< $@

flash: $(TOP).bin
	tinyprog -p $< $(FLASH_ADDR)
	@echo
	@echo "Flashed to slot $(SLOT). Hold RIGHT and press reset to start it."
	@echo

clean:
	rm -f abc.history $(TOP).asc $(TOP).json $(TOP).bin

help:
	@echo "targets: build, flash, clean, help"
