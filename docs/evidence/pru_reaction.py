"""Clocks from a pin change to the reaction on a different pin, in the TI PRU simulator.

Usage: python -B pru_reaction.py <path to TexasInstruments/pru-simulator at e9dc9b8>

The input (R31 bit 0) changes before the instruction in clock c. The result is the
number of clocks from c to the end of the instruction that changes the output (R30 bit 1).
"""
import os
import sys

root = os.path.abspath(sys.argv[1])
sys.path.insert(0, root)
os.chdir(root)  # the simulator reads memory.cfg from its own folder
from simulator import Simulator  # noqa: E402

PROGRAMS = {
    "WBS, then SET": "start:\n    wbs r31, 0\n    set r30, r30, 1\nend:\n    qba end\n",
    "QBBC poll loop, then SET": "start:\n    qbbc start, r31, 0\n    set r30, r30, 1\nend:\n    qba end\n",
    "Poll with 8 instructions of other work": "start:\n" + "    add r5, r5, 1\n" * 8
    + "    qbbc start, r31, 0\n    set r30, r30, 1\nend:\n    qba end\n",
}


def reaction(source, clock):
    sim = Simulator()
    errors = sim.load("pru0", source)
    assert not errors, errors
    pin_set = False
    for _ in range(400):
        now = sim.step("pru0", 0)["cycles"]
        if now >= clock and not pin_set:
            sim.set_input("pru0", 0, True)
            pin_set, start = True, now
        state = sim.step("pru0")
        assert state["fault"] is None, state
        if sim._get_core("pru0").io_port.gpo & 2:
            assert pin_set, "output changed before the input"
            return state["cycles"] - start
    raise AssertionError("no reaction")


for name, source in PROGRAMS.items():
    results = [reaction(source, clock) for clock in range(20, 56)]
    print(f"{name}: minimum {min(results)}, maximum {max(results)} clocks, {len(results)} phases")
