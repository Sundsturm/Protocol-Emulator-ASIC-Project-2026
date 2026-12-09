"""Run the pyuvm trial on Verilator and Icarus: python run.py

The exit code is 1 if a test fails in a simulator.
"""
import sys
from pathlib import Path

from cocotb_tools.runner import get_results, get_runner

HERE = Path(__file__).resolve().parent
failed = 0
for sim in ("verilator", "icarus"):
    runner = get_runner(sim)
    runner.build(sources=[HERE / "adder.sv"], hdl_toplevel="adder",
                 build_dir=HERE / f"sim_build_{sim}",
                 build_args=["-j", "1"] if sim == "verilator" else [], always=True)
    xml = runner.test(hdl_toplevel="adder", test_module="test_adder", test_dir=HERE,
                      build_dir=HERE / f"sim_build_{sim}", results_xml=f"results_{sim}.xml")
    n_tests, n_fail = get_results(xml)
    print(f"{sim}: {n_tests - n_fail} of {n_tests} tests pass")
    failed += n_fail
sys.exit(1 if failed else 0)
