"""Run the Surfer trial bench with Verilator and write out/dump.vcd.

    python run.py
"""
import sys
from pathlib import Path

from cocotb_tools.runner import get_results, get_runner

HERE = Path(__file__).resolve().parent
runner = get_runner("verilator")
runner.build(
    sources=[HERE / "text_tb.sv"],
    hdl_toplevel="text_tb",
    build_dir=HERE / "out" / "sim_build",
    # waves=True adds --trace (VCD). --trace-fst does not build in the
    # 2026.09 image: Verilator 5.052 needs lz4.h, which is not installed.
    build_args=["-j", "1"],
    waves=True,
    always=True,
)
results = runner.test(
    test_module="test_text",
    hdl_toplevel="text_tb",
    test_dir=HERE,
    waves=True,
    results_xml=HERE / "out" / "results.xml",
)
total, failed = get_results(Path(results))
(HERE / "dump.vcd").replace(HERE / "out" / "dump.vcd")  # Verilator writes it in test_dir
sys.exit(1 if failed or not total else 0)
