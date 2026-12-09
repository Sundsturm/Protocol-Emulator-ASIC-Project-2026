#!/usr/bin/env bash
# Run each verification tool and record its version.
#
#   scripts/check_tools.sh           Write test/verif/tools.lock
#   scripts/check_tools.sh --check   Compare with test/verif/tools.lock. Fail on a difference
#
# Each tool must run. If one tool fails, the script prints FAIL and the exit code is 1.
# Python packages are locked in test/verif/requirements.lock (scripts/setup_venv.sh).
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOOLS_PREFIX="${TOOLS_PREFIX:-/foss/designs/.local}"
LOCK="$ROOT/test/verif/tools.lock"
IMAGE="hpretl/iic-osic-tools:2026.09"

export PATH="$TOOLS_PREFIX/bin:$PATH"
export OPAMROOT="$TOOLS_PREFIX/opt/opam"
[[ -f "$ROOT/.venv/bin/activate" ]] || { echo "error: .venv is missing. Run scripts/setup_venv.sh first." >&2; exit 1; }
# shellcheck disable=SC1091
source "$ROOT/.venv/bin/activate"
PY="$ROOT/.venv/bin/python"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
FAILED=0
OUT="$WORK/tools.lock"

# version <name> <source> <command...>
# The first line of the output that contains a digit is the version.
version() {
    local name="$1" src="$2"; shift 2
    local v
    v="$(timeout 120 "$@" 2>&1 </dev/null | grep -m1 '[0-9]' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
    if [[ -z "$v" ]]; then
        echo "FAIL  $name ($*)" >&2
        FAILED=1
        v="MISSING"
    fi
    printf '%-24s %-8s %s\n' "$name" "$src" "$v" >> "$OUT"
}

# smoke <name> <command...>: a short functional run, not only a version print.
smoke() {
    local name="$1"; shift
    if (cd "$WORK" && timeout 300 "$@") > "$WORK/$name.log" 2>&1; then
        echo "ok    $name"
    else
        echo "FAIL  $name smoke test. See the log below." >&2
        tail -20 "$WORK/$name.log" >&2
        FAILED=1
    fi
}

sha() { [[ -f "$1" ]] && sha256sum "$1" | cut -d' ' -f1 || echo MISSING; }

{
    echo "# Versions of the verification tools. Written by scripts/check_tools.sh."
    echo "# Do not edit. Python packages are in requirements.lock."
    echo "#"
    printf '%-24s %-8s %s\n' "# tool" "source" "version"
    printf '%-24s %-8s %s\n' "image" "docker" "$IMAGE"
} > "$OUT"

# Tools in the image
version verilator          image  verilator --version
version iverilog           image  iverilog -V
version yosys              image  yosys -V
version yosys-slang        image  slang --version
version sby                image  sby --version
version eqy                image  eqy --version
version mcy                image  bash -c 'ls -l "$(command -v mcy)" | grep -o "yosys" && yosys -V'
version librelane          image  librelane --version
version opensta            image  sta -version
version openroad           image  openroad -version
version surfer             image  surfer --version
version gtkwave            image  gtkwave --version
version fst2vcd            image  bash -c 'command -v fst2vcd >/dev/null && gtkwave --version'
version covered            image  covered -v
version verible            image  verible-verilog-lint --version
version python             image  python3 --version
version uv                 image  uv --version
version java               image  java -version

# Tools from scripts/setup_tools.sh
version svlint             local  svlint --version
version ebmc               local  ebmc --version
version allure             local  allure --version
version pioasm             local  pioasm --version
version sigrok-cli         local  sigrok-cli --version
version node               local  node --version
version npm                local  npm --version
version opam               local  opam --version
version rsync              local  rsync --version
version oxcaml             local  opam exec --switch oxcaml -- ocamlfind ocamlopt -version
version coverview          local  git -C "$TOOLS_PREFIX/opt/coverview" rev-parse HEAD
printf '%-24s %-8s %s\n' "sigrok-cli.appimage" "sha256" "$(sha "$TOOLS_PREFIX/downloads/sigrok-cli.appimage")" >> "$OUT"
[[ -f "$TOOLS_PREFIX/opt/coverview/dist/index.html" ]] || { echo "FAIL  coverview build (dist/index.html)" >&2; FAILED=1; }

# Python packages of the venv: each must import
smoke python-imports "$PY" -c '
import cocotb, pyuvm, vsc, cocotb_coverage, cocotbext.uart, cocotbext.spi, cocotbext.i2c, cocotbext.jtag
import fusesoc, vcd, vcdvcd, wavedrom, itch_book, pioemu, testplanner, info_process
print(cocotb.__version__)'
# Each locked package must load from .venv, not from the image (see setup_venv.sh).
smoke venv-priority "$PY" -c '
import importlib.metadata as md, pathlib, re, sys
venv = pathlib.Path(sys.prefix).resolve()
bad = []
for line in open("'"$ROOT"'/test/verif/requirements.lock"):
    m = re.match(r"^([A-Za-z0-9_.-]+)==", line)
    if not m:
        continue
    d = md.distribution(m.group(1))
    if venv not in pathlib.Path(d.locate_file("")).resolve().parents:
        bad.append(f"{m.group(1)} {d.version} from {d.locate_file(chr(46))}")
print("\n".join(bad))
sys.exit(1 if bad else 0)'
version fusesoc            venv   "$ROOT/.venv/bin/fusesoc" --version

# Short functional runs
cat > "$WORK/t.sv" <<'EOF'
module t(input logic clk, output logic [3:0] q);
  always_ff @(posedge clk) q <= q + 1;
endmodule
EOF
cat > "$WORK/tb.sv" <<'EOF'
module tb;
  initial begin $display("verilator ok"); $finish; end
endmodule
EOF
# An empty svlint configuration: only parse the file, with no style rules.
printf '[option]\n[rules]\n' > "$WORK/svlint.toml"
cat > "$WORK/t.sby" <<'EOF'
[options]
mode bmc
depth 4
[engines]
smtbmc
[script]
read -formal t.sv
prep -top t
[files]
t.sv
EOF
smoke verilator-lint  verilator --lint-only -Wall t.sv
smoke verilator-run   bash -c 'verilator --binary -o tb tb.sv >/dev/null && obj_dir/tb | grep -q "verilator ok"'
smoke iverilog-build  iverilog -g2012 -o t.vvp t.sv
smoke yosys-slang     yosys -q -p 'plugin -i slang; read_slang t.sv; synth -top t'
smoke sby-bmc         sby -f t.sby
smoke svlint-parse    svlint --config svlint.toml t.sv
smoke sigrok-decoders bash -c 'sigrok-cli -L | grep -E "^\s+(uart|spi|i2c|jtag|can|swd|ps2|usb_signalling)\s" | wc -l | grep -qx 8'

if [[ "${1:-}" == "--check" ]]; then
    if diff -u "$LOCK" "$OUT"; then
        echo "tools.lock: no difference"
    else
        echo "FAIL  the tools differ from test/verif/tools.lock" >&2
        FAILED=1
    fi
else
    cp "$OUT" "$LOCK"
    echo "Wrote $LOCK"
fi

[[ $FAILED -eq 0 ]] && echo "All tools run." || echo "One or more tools failed." >&2
exit $FAILED
