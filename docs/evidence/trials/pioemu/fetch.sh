#!/usr/bin/env bash
# Get the official PIO programs at the pinned commit into out/.
set -euo pipefail
C=0d62f75bafc2c8120d3276c3343d1a9195e909e9
mkdir -p "$(dirname "$0")/out" && cd "$(dirname "$0")/out"
for f in pio/uart_tx/uart_tx.pio pio/spi/spi.pio; do
    curl -fsSL -o "$(basename "$f")" "https://raw.githubusercontent.com/raspberrypi/pico-examples/$C/$f"
done
