#!/bin/bash

set -e

TOP=design
DEV=up5k
PKG=sg48

# 4. flash the bitstream at bitstream 4 address
tinyprog -p $TOP.bin -a 0x060000

# 5. tell the user how to start it
echo
echo "now to start bitstream 4 hold RIGHT, and press reset"
echo
