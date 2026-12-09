#!/usr/bin/env bash
# Make the Python environment of the verification benches.
#
#   scripts/setup_venv.sh            Install the packages of test/verif/requirements.lock into .venv
#   scripts/setup_venv.sh --update   Write requirements.lock again from requirements.in, then install
#
# The venv sees the packages of the IIC-OSIC-TOOLS image (--system-site-packages),
# but the locked versions in .venv have priority.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VENV="$ROOT/.venv"
REQ_IN="$ROOT/test/verif/requirements.in"
REQ_LOCK="$ROOT/test/verif/requirements.lock"

command -v uv >/dev/null || { echo "error: uv not found. It is in the IIC-OSIC-TOOLS image at /foss/tools/bin/uv." >&2; exit 1; }

if [[ ! -x "$VENV/bin/python" ]]; then
    uv venv --system-site-packages --python python3 "$VENV"
fi

if [[ "${1:-}" == "--update" ]]; then
    uv pip compile --python "$VENV/bin/python" --quiet \
        --output-file "$REQ_LOCK" "$REQ_IN"
fi

uv pip install --python "$VENV/bin/python" -r "$REQ_LOCK"

echo "Done. Run: source $VENV/bin/activate"
