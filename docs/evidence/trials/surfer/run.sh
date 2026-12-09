#!/usr/bin/env bash
# Surfer transactions trial (#20): ./run.sh [--shot]
# A: cocotb writes the Monitor text into a 96-bit vector of the bench. Verilator
#    writes it with the pins into out/dump.vcd. View: surfer out/dump.vcd -c view_ascii.sucl
# B: pyvcd writes a separate VCD with a string variable: out/i2c_text.vcd.
#    View: surfer out/i2c_text.vcd -c view_string.sucl
# --shot: also save screenshots out/ascii.xwd and out/string.xwd (needs Xvfb).
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE"
mkdir -p out
python run.py
python make_vcd.py out/i2c_text.vcd
if [ "${1:-}" = "--shot" ]; then
    ./shot.sh out/dump.vcd view_ascii.sucl out/ascii.xwd
    ./shot.sh out/i2c_text.vcd view_string.sucl out/string.xwd
fi
