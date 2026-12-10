# SPDX-License-Identifier: Apache-2.0
"""List, make and check the Programs in ``isa/programs/programs.yaml``.

    python -m isa.tools.programs list          # all Programs with their status
    python -m isa.tools.programs new           # make a stub for each entry without a file
    python -m isa.tools.programs check         # check the manifest and assemble each Thread Program
    python -m isa.tools.programs build         # also write isa/programs/build/<id>.json for each Thread Program

``check`` does not assemble PIO Lane Programs. Use ``pioasm`` from the Pico SDK for them.
"""

from __future__ import annotations

import argparse
import pathlib
import re
import sys
from typing import List, Tuple

import yaml

from isa.tools.asm import AsmError, assemble_file

REPO = pathlib.Path(__file__).resolve().parents[2]
ROOT = REPO / "isa" / "programs"
KEYS = {"id", "file", "role", "target", "start", "status"}
STATUS = ("stub", "draft", "model", "passed")
LANE_WORDS = 32

_HEAD = """{c} SPDX-License-Identifier: Apache-2.0
{c} {id}: {role}
{c} Target:      {target}
{c} Start point: {start}
{c} Status:      {status}. The manifest isa/programs/programs.yaml has the same status.
"""
_THREAD = """;
; Pins:     write them with .pins, so that the pin map can move them.
; Host:     write which words the Host sends and receives.
; Deadline: run SETD before the first WAITD and after each wait without a limit.

        .thread 0
start:  HALT                            ; stub
"""
_PIO = """;
; Pins:     the Host sets OUT_BASE, SET_BASE, IN_BASE and SIDESET_BASE.
; Feeder:   write which Thread, or the Host, supplies the words.

.program {id}
.wrap_target
    nop                                 ; stub
.wrap
"""


def load() -> List[dict]:
    with open(ROOT / "programs.yaml", "r", encoding="utf-8") as handle:
        return yaml.safe_load(handle)["programs"]


def stub_text(entry: dict) -> str:
    body = _PIO if entry["file"].endswith(".pio") else _THREAD
    return (_HEAD.format(c=";", **entry) + body).replace("{id}", entry["id"])


def lane_programs(text: str) -> List[Tuple[str, int]]:
    """(name, number of instructions) of each ``.program`` in a PIO source."""
    found: List[Tuple[str, int]] = []
    for line in text.splitlines():
        line = line.split(";")[0].strip()
        match = re.match(r"\.program\s+(\w+)", line)
        if match:
            found.append((match.group(1), 0))
        elif found and line and not line.startswith(".") and not line.endswith(":"):
            found[-1] = (found[-1][0], found[-1][1] + 1)
    return found


def check(entries: List[dict], build: bool = False) -> List[str]:
    problems: List[str] = []
    seen = set()
    for entry in entries:
        name = entry.get("id", "?")
        if set(entry) != KEYS:
            problems.append(f"{name}: the keys must be {', '.join(sorted(KEYS))}")
            continue
        if name in seen:
            problems.append(f"{name}: the id is not unique")
        seen.add(name)
        if entry["status"] not in STATUS:
            problems.append(f"{name}: unknown status '{entry['status']}'")
        path = ROOT / entry["file"]
        if path.stem != name or path.suffix not in (".thr", ".pio"):
            problems.append(f"{name}: the file must be <protocol>/{name}.thr or .pio")
        if not path.exists():
            problems.append(f"{name}: no file. Run: python -m isa.tools.programs new")
            continue
        if f"Status:      {entry['status']}." not in path.read_text(encoding="utf-8"):
            problems.append(f"{name}: the status in the file and in the manifest are different")
        if path.suffix == ".pio":
            programs = lane_programs(path.read_text(encoding="utf-8"))
            if not programs:
                problems.append(f"{name}: no .program")
            problems += [f"{name}: {p} has {n} instructions. Lane Memory has {LANE_WORDS}"
                         for p, n in programs if n > LANE_WORDS]
            continue
        try:
            program = assemble_file(str(path), strict=True)
        except AsmError as error:
            problems += [f"{name}: {d}" for d in error.diagnostics]
            continue
        if build:
            program.write_image(str(ROOT / "build" / f"{name}.json"))
    files = {p.relative_to(ROOT).as_posix() for s in ("thr", "pio") for p in ROOT.rglob(f"*.{s}")}
    problems += [f"{f}: not in programs.yaml" for f in sorted(files - {e.get("file") for e in entries})]
    return problems


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(prog="python -m isa.tools.programs", description=__doc__.splitlines()[0])
    parser.add_argument("command", choices=("list", "new", "check", "build"))
    command = parser.parse_args(argv).command
    entries = load()
    if command == "list":
        for e in entries:
            runs_on = "Lane" if e["file"].endswith(".pio") else "Thread"
            print(f"{e['id']:<16} {runs_on:<7} {e['status']:<7} {e['role']}")
        return 0
    if command == "new":
        for e in entries:
            path = ROOT / e["file"]
            if not path.exists():
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(stub_text(e), encoding="utf-8", newline="\n")
                print(f"made isa/programs/{e['file']}")
        return 0
    problems = check(entries, build=command == "build")
    for line in problems:
        print(f"ERROR: {line}", file=sys.stderr)
    if not problems:
        print(f"{len(entries)} Programs, no problem")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
