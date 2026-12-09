# SPDX-License-Identifier: Apache-2.0
"""Count the instruction words if all unused bits must be 0, and check the Loom Programs.

Run from the root of our repository:

    python -B docs/evidence/unused_bits.py <Loom copy>/firmware
"""
import pathlib
import sys

sys.path.insert(0, ".")
from isa.tools.asm import assemble  # noqa: E402
from isa.tools.isa import load  # noqa: E402

isa = load()
now = [(i.mask, i.match) for i in isa.instructions]
strict = [(i.mask | int("".join("01"[c == "-"] for c in i.fmt), 2), i.match) for i in isa.instructions]


def decodes(word, table):
    return any(word & mask == match for mask, match in table)


print("instructions with unused bits:", sum("-" in i.fmt for i in isa.instructions))
print("instruction words now:        ", sum(decodes(w, now) for w in range(65536)))
print("instruction words, strict:    ", sum(decodes(w, strict) for w in range(65536)))

programs = words = changed = 0
for path in sorted(pathlib.Path(sys.argv[1]).glob("*.loom")):
    programs += 1
    for info in assemble(str(path), imem_words=512).word_info:
        if info.timing == "data" or info.text.strip().lower().startswith(".word"):
            continue
        words += 1
        changed += decodes(info.word, now) and not decodes(info.word, strict)
print(f"{programs} Programs, {words} instruction words, {changed} with an unused bit that is not 0")
