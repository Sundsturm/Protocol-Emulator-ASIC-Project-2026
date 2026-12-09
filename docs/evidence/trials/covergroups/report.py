"""Print the covergroup bins of a Verilator coverage.dat, and check the core group.

    python report.py <coverage.dat>

Exit 1 if core_cg has no hit bins. fifo_cg is printed only: with Verilator 5.052
its data is wrong (see tooling.md, trial #8).
"""
import re
import sys
from collections import defaultdict


def bins(path):
    out = {}
    for line in open(path, errors="replace"):
        if "v_covergroup/" not in line:
            continue
        m = re.match(r"C '(.*)' (\d+)", line.strip())
        kv = dict(x.split("\x02", 1) for x in m.group(1).split("\x01") if "\x02" in x)
        out[kv["h"]] = out.get(kv["h"], 0) + int(m.group(2))
    return out


groups = defaultdict(list)
for name, count in sorted(bins(sys.argv[1]).items()):
    groups[name.split(".")[0]].append((name, count))
for group, rows in groups.items():
    hit = sum(1 for _, c in rows if c)
    print(f"{group}: {hit} of {len(rows)} bins hit")
    for name, count in rows:
        if count or group == "fifo_cg":
            print(f"    {name:45} {count}")
sys.exit(0 if any(c for _, c in groups.get("core_cg", [])) else 1)
