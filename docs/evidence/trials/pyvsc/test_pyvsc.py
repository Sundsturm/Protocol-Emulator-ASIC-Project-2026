"""PyVSC trial: constrained random items and a covergroup inside a cocotb 2.1 test.

The DUT is the adder of the pyuvm trial.
"""
import cocotb
import vsc
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge

SEED = 1
N_ITEMS = 200


@vsc.randobj
class AddItem:
    def __init__(self):
        self.a = vsc.rand_bit_t(8)
        self.b = vsc.rand_bit_t(8)

    @vsc.constraint
    def carry_half(self):
        # Ask for a carry out of bit 7 in approximately half of the items.
        vsc.dist(self.a, [vsc.weight((0, 127), 1), vsc.weight((128, 255), 1)])
        self.a + self.b <= 400


@vsc.covergroup
class AddCov:
    def __init__(self):
        self.with_sample(dict(a=vsc.bit_t(8), b=vsc.bit_t(8), carry=vsc.bit_t(1)))
        self.cp_a = vsc.coverpoint(self.a, bins=dict(lo=vsc.bin([0, 63]), mid=vsc.bin([64, 191]), hi=vsc.bin([192, 255])))
        self.cp_carry = vsc.coverpoint(self.carry, bins=dict(no=vsc.bin(0), yes=vsc.bin(1)))
        self.cross = vsc.cross([self.cp_a, self.cp_carry])


@cocotb.test()
async def pyvsc_random(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.valid_in.value = 0
    dut.rst_n.value = 0
    await RisingEdge(dut.clk)
    await RisingEdge(dut.clk)
    dut.rst_n.value = 1

    item, cov = AddItem(), AddCov()
    item.set_randstate(vsc.RandState.mkFromSeed(SEED))
    first = None
    for i in range(N_ITEMS):
        item.randomize()
        if i == 0:
            first = (item.a, item.b)
        assert item.a + item.b <= 400
        await FallingEdge(dut.clk)
        dut.a.value, dut.b.value, dut.valid_in.value = item.a, item.b, 1
        await FallingEdge(dut.clk)
        dut.valid_in.value = 0
        await RisingEdge(dut.clk)
        assert int(dut.sum.value) == item.a + item.b
        cov.sample(item.a, item.b, int(item.a + item.b > 255))

    pct = cov.get_coverage()
    dut._log.info(f"seed {SEED}: first item {first}, {N_ITEMS} sums correct, coverage {pct:.1f} %")
    vsc.report_coverage(details=False)
    assert pct > 90.0
