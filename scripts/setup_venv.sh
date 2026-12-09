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

# The image sets PYTHONPATH to /usr/local/lib/python3.12/dist-packages and other
# folders. PYTHONPATH has priority over the venv, so the image packages hide the
# locked packages. Put the venv site-packages first when the venv is activated.
SITE="$("$VENV/bin/python" -c 'import sysconfig; print(sysconfig.get_paths()["purelib"])')"
MARK="# setup_venv.sh: venv site-packages first"
if ! grep -qF "$MARK" "$VENV/bin/activate"; then
    printf '\n%s\nexport PYTHONPATH="%s${PYTHONPATH:+:$PYTHONPATH}"\n' "$MARK" "$SITE" >> "$VENV/bin/activate"
fi

echo "Done. Run: source $VENV/bin/activate"
