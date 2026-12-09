# SPDX-License-Identifier: Apache-2.0
"""Count the slots that each Thread instruction uses in the Loom protocol tests.

This file is a pytest plugin for the Loom repository, and it also prints the report.
Run it from the Loom folder. Set PYTHONPATH to the folder of this file:

    ISA_PROFILE=out.json python -B -m pytest -q -p no:cacheprovider -p isa_profile tools/tests/test_fw_uart.py ...
    python isa_profile.py out.json

Limits: the tests select the data and the rates, so the result is not a typical load of a chip.
Each test file has the same weight in the report. A long test thus does not hide a short one.
"""

import collections
import json
import os
import sys

TABLES = ("slots", "pairs")
_data = {name: collections.defaultdict(collections.Counter) for name in TABLES}
_now = ["?"]
_last = {}


def pytest_runtest_setup(item):
    _now[0] = os.path.basename(str(item.fspath))
    _last.clear()


def pytest_configure(config):
    from tools.loomsim.machine import Machine
    execute = Machine._execute

    def counted(self, slot, x):
        execute(self, slot, x)
        record = slot.record
        name = record.mnemonic or "RESERVED"
        if slot.mem_access:             # the second slot of LD and ST
            name += ".2"
        _data["slots"][_now[0]][name if record.done else name + "~stall"] += 1
        if record.done and not slot.mem_access:
            key = (id(self), record.thread)
            if key in _last:
                _data["pairs"][_now[0]][_last[key] + " " + name] += 1
            _last[key] = name

    Machine._execute = counted


def pytest_sessionfinish(session):
    with open(os.environ["ISA_PROFILE"], "w", encoding="utf-8") as handle:
        json.dump(_data, handle)


def mean_share(table):
    """Percent of completed slots for each key, with equal weight for each file."""
    mean = collections.Counter()
    for counts in table.values():
        done = {k: v for k, v in counts.items() if not k.endswith("~stall")}
        for key, value in done.items():
            mean[key] += 100 * value / sum(done.values()) / len(table)
    return mean


def main(path):
    with open(path, encoding="utf-8") as handle:
        data = json.load(handle)
    for name, counts in data["slots"].items():
        stalled = sum(v for k, v in counts.items() if k.endswith("~stall"))
        done = sum(counts.values()) - stalled
        print(f"{name:26} completed {done:7}  stalled {stalled:7}  busy {100 * done / (done + stalled):5.1f}%")
    for name in TABLES:
        print(f"\n{name}: " + ", ".join(f"{k} {v:.1f}%" for k, v in mean_share(data[name]).most_common(30)))


if __name__ == "__main__":
    main(sys.argv[1])
