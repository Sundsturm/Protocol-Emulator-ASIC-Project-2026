#!/usr/bin/env bash
# Emulator speed with a stand-in engine (trial #18): ./run.sh
# Uses the TI PRU simulator of the PRU trial as the engine. Rerun this trial
# with the Model engine when it exists.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PRU="$HERE/../pru/out/pru-simulator"
if [ ! -d "$PRU/.git" ]; then
    git clone -q https://github.com/TexasInstruments/pru-simulator.git "$PRU"
fi
git -C "$PRU" checkout -q e9dc9b8a679ba8adcee90b86dd7b53397a3ecd45
cd "$HERE"
PRU_ROOT="$PRU" python bench.py
