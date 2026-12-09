"""Run the PyVSC trial on Icarus and Verilator: python run.py

The exit code is 1 if a test fails in a simulator.
"""
import sys
from pathlib import Path

from cocotb_tools.runner import get_results, get_runner

HERE = Path(__file__).resolve().parent
DUT = HERE.parent / "pyuvm" / "adder.sv"
failed = 0
for sim in ("icarus", "verilator"):
    runner = get_runner(sim)
    runner.build(sources=[DUT], hdl_toplevel="adder", build_dir=HERE / f"sim_build_{sim}",
                 build_args=["-j", "1"] if sim == "verilator" else [], always=True)
    xml = runner.test(hdl_toplevel="adder", test_module="test_pyvsc", test_dir=HERE,
                      build_dir=HERE / f"sim_build_{sim}", results_xml=f"results_{sim}.xml")
    n_tests, n_fail = get_results(xml)
    print(f"{sim}: {n_tests - n_fail} of {n_tests} tests pass")
    failed += n_fail
sys.exit(1 if failed else 0)
