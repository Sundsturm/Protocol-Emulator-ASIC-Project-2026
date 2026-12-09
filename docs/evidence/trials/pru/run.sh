#!/usr/bin/env bash
# PRU simulator trial (#16): ./run.sh
# Gets TexasInstruments/pru-simulator at e9dc9b8 into out/, then runs
# ../../pru_reaction.py and the upstream tests. The simulator core needs only
# the Python standard library. The tests of the web UI and the MCP server need
# fastapi and mcp, which are not in our venv, so they fail on import.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMMIT=e9dc9b8a679ba8adcee90b86dd7b53397a3ecd45
SRC="$HERE/out/pru-simulator"
if [ ! -d "$SRC/.git" ]; then
    git clone -q https://github.com/TexasInstruments/pru-simulator.git "$SRC"
fi
git -C "$SRC" checkout -q "$COMMIT"
python -B "$HERE/../../pru_reaction.py" "$SRC"
(cd "$SRC" && python -m pytest -q -p no:cacheprovider tests --continue-on-collection-errors | tail -1) || true
