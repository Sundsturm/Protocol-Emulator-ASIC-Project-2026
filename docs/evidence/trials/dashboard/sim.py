"""Step 1 of the dashboard trial: run the pyuvm bench in Verilator with coverage.

Writes out/results/results.xml and out/coverage.dat.
"""
import shutil
from pathlib import Path

from cocotb_tools.runner import get_runner

HERE = Path(__file__).resolve().parent
PYUVM = HERE.parent / "pyuvm"
OUT = HERE / "out"
(OUT / "results").mkdir(parents=True, exist_ok=True)
runner = get_runner("verilator")
runner.build(sources=[PYUVM / "adder.sv"], hdl_toplevel="adder", build_dir=OUT / "sim_build",
             build_args=["--coverage", "-j", "1"], always=True)
runner.test(hdl_toplevel="adder", test_module="test_adder", test_dir=PYUVM,
            build_dir=OUT / "sim_build", results_xml=str(OUT / "results" / "results.xml"))
dat = next((OUT / "sim_build").rglob("coverage.dat"), None) or next(PYUVM.rglob("coverage.dat"))
shutil.move(dat, OUT / "coverage.dat")
print("coverage:", OUT / "coverage.dat")
