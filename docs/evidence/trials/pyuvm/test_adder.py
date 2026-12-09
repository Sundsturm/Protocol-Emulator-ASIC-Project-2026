"""pyuvm trial: one small bench with the parts of organization.md section 1.

Sequence -> Sequencer -> Driver -> DUT -> Monitor -> Scoreboard.
"""
import random

import cocotb
import pyuvm
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge
from pyuvm import (ConfigDB, uvm_analysis_port, uvm_component, uvm_driver,
                   uvm_env, uvm_scoreboard, uvm_sequence, uvm_sequence_item,
                   uvm_sequencer, uvm_test, uvm_tlm_analysis_fifo)

SEED = 1
N_ITEMS = 50


class AddItem(uvm_sequence_item):
    def __init__(self, name="add_item", a=0, b=0):
        super().__init__(name)
        self.a, self.b = a, b


class RandomSeq(uvm_sequence):
    async def body(self):
        rng = random.Random(SEED)
        for _ in range(N_ITEMS):
            item = AddItem(a=rng.randrange(256), b=rng.randrange(256))
            await self.start_item(item)
            await self.finish_item(item)


class Driver(uvm_driver):
    def start_of_simulation_phase(self):
        self.dut = cocotb.top

    async def run_phase(self):
        while True:
            item = await self.seq_item_port.get_next_item()
            await FallingEdge(self.dut.clk)
            self.dut.a.value, self.dut.b.value, self.dut.valid_in.value = item.a, item.b, 1
            await FallingEdge(self.dut.clk)
            self.dut.valid_in.value = 0
            self.seq_item_port.item_done()


class Monitor(uvm_component):
    """Passive: reads the inputs and the outputs, never drives."""

    def build_phase(self):
        self.ap_in = uvm_analysis_port("ap_in", self)
        self.ap_out = uvm_analysis_port("ap_out", self)

    async def run_phase(self):
        dut = cocotb.top
        while True:
            await RisingEdge(dut.clk)
            if dut.valid_in.value == 1:
                self.ap_in.write((int(dut.a.value), int(dut.b.value)))
            if dut.valid_out.value == 1:
                self.ap_out.write(int(dut.sum.value))


class Scoreboard(uvm_scoreboard):
    def build_phase(self):
        self.in_fifo = uvm_tlm_analysis_fifo("in_fifo", self)
        self.out_fifo = uvm_tlm_analysis_fifo("out_fifo", self)
        self.in_get = self.in_fifo.get_peek_export
        self.out_get = self.out_fifo.get_peek_export
        self.n_ok = 0

    def check_phase(self):
        while self.out_get.can_get():
            _, got = self.out_get.try_get()
            _, (a, b) = self.in_get.try_get()
            assert got == a + b, f"{a}+{b}: expected {a + b}, got {got}"
            self.n_ok += 1
        assert self.n_ok == N_ITEMS, f"compared {self.n_ok} of {N_ITEMS}"
        self.logger.info(f"seed {SEED}: {self.n_ok} sums compared, all correct")


class Env(uvm_env):
    def build_phase(self):
        self.seqr = uvm_sequencer("seqr", self)
        self.driver = Driver("driver", self)
        self.monitor = Monitor("monitor", self)
        self.scoreboard = Scoreboard("scoreboard", self)
        ConfigDB().set(None, "*", "SEQR", self.seqr)

    def connect_phase(self):
        self.driver.seq_item_port.connect(self.seqr.seq_item_export)
        self.monitor.ap_in.connect(self.scoreboard.in_fifo.analysis_export)
        self.monitor.ap_out.connect(self.scoreboard.out_fifo.analysis_export)


@pyuvm.test()
class AdderTest(uvm_test):
    def build_phase(self):
        self.env = Env("env", self)

    async def run_phase(self):
        self.raise_objection()
        dut = cocotb.top
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
        dut.valid_in.value = 0
        dut.rst_n.value = 0
        for _ in range(2):
            await RisingEdge(dut.clk)
        dut.rst_n.value = 1
        await RandomSeq("seq").start(self.env.seqr)
        for _ in range(3):
            await RisingEdge(dut.clk)
        self.drop_objection()
