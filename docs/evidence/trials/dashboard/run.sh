#!/usr/bin/env bash
# Run the dashboard trial (#13): ./run.sh
# cocotb results -> testplanner -> testplan report
# Verilator .dat -> .info -> info-process -> Coverview
# Output: out/testplan/index.html and out/coverview/dist/index.html
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(git -C "$HERE" rev-parse --show-toplevel)"
COVERVIEW="${COVERVIEW:-/foss/designs/.local/opt/coverview}"
OUT="$HERE/out"
cd "$HERE"
rm -rf "$OUT"

# 1. Simulation with coverage (Verilator)
python sim.py

# 2. Testplan report
python cocotb2_xml_fix.py "$OUT/results/results.xml"
cocotbxml-to-hjson -i "$OUT/results" -t "$HERE/testplan.hjson" -o "$OUT/sim_hjson" \
    --project-root-dir "$ROOT" --testplan-file-map filemap.yaml
mkdir -p "$OUT/testplan"
# Give -osum: without it, testplanner writes an empty results page.
testplanner testplan.hjson -s "$OUT/sim_hjson/testplan.hjson" -ot "$OUT/testplan/testplan.md" \
    -os "$OUT/testplan/" --sim-results-format html -osum "$OUT/testplan/index.html" \
    --project-root "$ROOT" --testplan-file-map filemap.yaml

# 3. Coverage: one .info file for each type, with the name coverage_<type>_<dataset>.info
cd "$OUT"
for t in line branch toggle; do
    verilator_coverage --filter-type "$t" --write-info "coverage_${t}_adder.info" coverage.dat
    info-process transform --strip-file-prefix "^$ROOT/" --filter '^docs/evidence/trials/pyuvm/' \
        "coverage_${t}_adder.info" 2>/dev/null
done
cat > config.json <<JSON
{
  "title": "Dashboard trial (#13)",
  "repo": "Protocol-Emulator-ASIC-Project-2026",
  "branch": "$(git -C "$ROOT" branch --show-current)",
  "commit": "$(git -C "$ROOT" rev-parse --short HEAD)",
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%S.000+0000)",
  "testplan_link": "../../testplan/index.html"
}
JSON
info-process pack --output coverage.zip --config config.json \
    --coverage-files coverage_*_adder.info --sources-root "$ROOT" 2>/dev/null

# 4. Coverview: a copy of the build, with the data in index.html
mkdir -p coverview && cp -r "$COVERVIEW/dist" coverview/
(cd coverview && python3 "$COVERVIEW/embed.py" --inject-data ../coverage.zip)

echo "Testplan: $OUT/testplan/index.html"
echo "Coverage: $OUT/coverview/dist/index.html"
