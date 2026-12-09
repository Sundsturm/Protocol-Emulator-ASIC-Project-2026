# SPDX-License-Identifier: Apache-2.0
"""Count the instruction words in the 9 Loom Programs for the protocols in our scope.

Run from the root of our repository:

    python -B docs/evidence/scope_isa.py <Loom copy>/firmware
"""
import collections
import pathlib
import sys

sys.path.insert(0, ".")
from isa.tools.asm import assemble  # noqa: E402
from isa.tools.isa import load  # noqa: E402

SCOPE = ("spi_slave", "i2c_master", "i2c_slave_eeprom", "usb_ls_device", "eth_tx",
         "jtag_master", "swd_master", "ps2_host", "can_loopback")

isa = load()
count = collections.Counter()
for name in SCOPE:
    for info in assemble(str(pathlib.Path(sys.argv[1]) / f"{name}.loom"), imem_words=512).word_info:
        if info.timing == "data" or info.text.strip().lower().startswith(".word"):
            continue
        count[next(i.name for i in isa.instructions if info.word & i.mask == i.match)] += 1

total = sum(count.values())
covered = 0
print(f"{total} instruction words, {len(count)} different instructions")
for rank, (name, words) in enumerate(count.most_common(), 1):
    covered += words
    print(f"{rank:3} {name:7} {words:4} {100 * covered / total:6.1f}%")
print("not used:", ", ".join(i.name for i in isa.instructions if i.name not in count))
