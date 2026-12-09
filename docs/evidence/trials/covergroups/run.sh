#!/usr/bin/env bash
# Bound covergroups in Verilator 5.052 (trial #8): ./run.sh
# Builds Loom bd6dc4d with loom_cov.sv bound into it, runs the UART TX firmware
# test, then writes out/coverage_covergroup.info and prints the bins.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE"
../loom/fetch.sh
rm -rf out && mkdir -p out
python run.py ../loom/out/loom out/build > out/build.log 2>&1 \
    || { echo "build or test failed, see out/build.log"; exit 1; }
for t in covergroup line toggle; do
    verilator_coverage --filter-type "$t" --write-info "out/coverage_$t.info" out/build/coverage.dat
done
echo "covergroup records in the .info file: $(grep -c '^BRDA:' out/coverage_covergroup.info)"
python report.py out/build/coverage.dat
