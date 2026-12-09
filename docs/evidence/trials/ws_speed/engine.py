"""Stand-in engine for the speed trial (#18): the TI PRU simulator behind the
engine calls of docs/emulator/emulator.md (load, step, observe).

This is not the Model engine. The Model engine does not exist on Dec 9.
"""
import os
import sys

LABEL = "stand-in: TI PRU simulator"
# A counter on R30: the output pins change at each loop of 2 instructions.
PROGRAM = "start:\n    add r30, r30, 1\n    add r5, r5, 3\n    qba start\n"


class PruEngine:
    def __init__(self, root):
        root = os.path.abspath(root)
        sys.path.insert(0, root)
        os.chdir(root)  # the simulator reads memory.cfg from its own folder
        from simulator import Simulator
        self.sim = Simulator()
        self.core = None

    def load(self, programs=PROGRAM, setup=None):
        errors = self.sim.load("pru0", programs)
        assert not errors, errors
        self.core = self.sim._get_core("pru0")

    def step(self, clocks):
        """Advance at least `clocks` clocks. Returns the clock number."""
        start = self.core.counters.cycles
        while self.core.counters.cycles - start < clocks:
            self.core.step()
        return self.core.counters.cycles

    def observe(self):
        """Pins and the visible state: R30 (out), R31 (in), PC and R0..R29."""
        regs = self.core.registers
        state = {"pins_out": self.core.io_port.gpo, "pins_in": self.core.io_port.gpi,
                 "pc": self.core.pc}
        state.update({f"r{i}": regs.read_full(i) for i in range(30)})
        return state
