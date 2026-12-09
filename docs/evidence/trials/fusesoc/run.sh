#!/usr/bin/env bash
# Run the FuseSoC trial: ./run.sh
# Start `fusesoc run` for Icarus and Verilator with the pyuvm bench of trials/pyuvm.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE"
# edalize 0.6.8 does not set GPI_USERS, which cocotb 2.x needs. Set it here.
export GPI_USERS="$(cocotb-config --libpython);$(cocotb-config --pygpi-entry-point)"
export PYTHONPATH="$HERE/../pyuvm${PYTHONPATH:+:$PYTHONPATH}"
for t in sim_icarus sim_verilator; do
    fusesoc --cores-root . run --build-root "$HERE/out/$t" --target "$t" ::trial_adder:0
    python -c "import sys; from cocotb_tools.runner import get_results; from pathlib import Path; n, f = get_results(Path(sys.argv[1])); print(f'$t: {n - f} of {n} tests pass'); sys.exit(1 if f or not n else 0)" \
        "$(find "$HERE/out/$t" -name results.xml | head -1)"
done
