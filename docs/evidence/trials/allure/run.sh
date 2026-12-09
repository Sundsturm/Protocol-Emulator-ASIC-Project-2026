#!/usr/bin/env bash
# Run the Allure trial: ./run.sh
# Run the pyuvm trial, tag the results with the simulator name, and make an Allure report.
# Run it two times: the second report shows a history trend of two points.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PYUVM="$HERE/../pyuvm"
mkdir -p "$HERE/out/results"
(cd "$PYUVM" && python run.py) || true
for sim in icarus verilator; do
    python "$HERE/tag_results.py" "$sim" "$PYUVM/results_$sim.xml" "$HERE/out/results/pyuvm_$sim.xml"
done
# Keep the history of the last report.
[[ -d "$HERE/out/report/history" ]] && cp -r "$HERE/out/report/history" "$HERE/out/results/"
allure generate "$HERE/out/results" -o "$HERE/out/report" --clean
python -c "import json,sys; print(json.load(open(sys.argv[1]))['statistic'])" "$HERE/out/report/widgets/summary.json"
echo "Open the report: allure open $HERE/out/report"
