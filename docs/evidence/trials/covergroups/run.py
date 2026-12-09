"""Build Loom with Verilator, bound covergroups and --coverage, and run one test.

    python run.py <Loom copy> <build folder> [Loom module] [test filter]

Default test: the UART TX firmware test (test_fw, LOOM_FW_ONLY=test_fw_uart).
The file list is the one of ../../loom_rtl.py. Writes <build>/coverage.dat.
"""
import os
import pathlib
import sys

from cocotb_tools.runner import get_results, get_runner

HERE = pathlib.Path(__file__).resolve().parent
LOOM, BUILD = (pathlib.Path(p).resolve() for p in sys.argv[1:3])
os.environ.setdefault("LOOM_FW_ONLY", sys.argv[3] if len(sys.argv) > 3 else "test_fw_uart")
FILTER = sys.argv[4] if len(sys.argv) > 4 else "test_uart_tx_sends_a_host_pushed_string"
FILES = ("tt_um_loom loom_top loom_sync loom_spi_host loom_host_ctl loom_imem loom_imem_macro loom_core loom_decode "
         "loom_regfile loom_alu loom_timer loom_pins loom_fifo loom_be loom_etx").split()
MACRO = LOOM / "macro" / "RM_IHPSG13_1P_512x16_c2_bm_bist"

sys.path[:0] = [str(LOOM), str(LOOM / "test")]
runner = get_runner("verilator")
runner.build(
    sources=[LOOM / "src" / f"{name}.v" for name in FILES]
    + [MACRO / "RM_IHPSG13_1P_core_behavioral_bm_bist.v", MACRO / f"{MACRO.name}.v",
       LOOM / "test" / "tb.v", HERE / "loom_cov.sv"],
    hdl_toplevel="tb", includes=[LOOM / "src"], defines={"FUNCTIONAL": 1}, build_dir=BUILD,
    build_args=["--coverage", "-Wno-fatal", "-Wno-lint", "-Wno-style", "--timing", "-j", "1"],
    always=True)
results = runner.test(hdl_toplevel="tb", test_module="test_fw", build_dir=BUILD, test_dir=BUILD,
                      test_filter=FILTER, results_xml=str(BUILD / "results.xml"))
total, failed = get_results(pathlib.Path(results))
sys.exit(1 if failed or not total else 0)
