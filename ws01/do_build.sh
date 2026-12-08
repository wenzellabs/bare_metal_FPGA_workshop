#!/bin/bash

set -e

TOP=design
DEV=up5k
PKG=sg48

# 1. synthesis and technology mapping
yosys -p "synth_ice40 -top $TOP -json $TOP.json" $TOP.v

# 2. place and route
nextpnr-ice40 \
    --$DEV \
    --package $PKG \
    --json $TOP.json \
    --pcf $TOP.pcf \
    --asc $TOP.asc

# 3. Generate bitstream
icepack $TOP.asc $TOP.bin
