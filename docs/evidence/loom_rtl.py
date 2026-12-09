# SPDX-License-Identifier: Apache-2.0
"""Run cocotb tests of Loom on its RTL with Icarus Verilog, without make.

    python loom_rtl.py <copy of the Loom repository> <build folder> test_alu,test_fifo

For the protocol tests, use the module test_fw and set LOOM_FW_ONLY, for example to test_fw_usb.
Use a different build folder for each run that operates at the same time.
"""

import pathlib
import sys

from cocotb_tools.runner import get_runner

LOOM, BUILD = (pathlib.Path(p).resolve() for p in sys.argv[1:3])
MODULES = sys.argv[3].split(",")
FILES = ("tt_um_loom loom_top loom_sync loom_spi_host loom_host_ctl loom_imem loom_imem_macro loom_core loom_decode "
         "loom_regfile loom_alu loom_timer loom_pins loom_fifo loom_be loom_etx").split()
MACRO = LOOM / "macro" / "RM_IHPSG13_1P_512x16_c2_bm_bist"

sys.path[:0] = [str(LOOM), str(LOOM / "test")]
runner = get_runner("icarus")
runner.build(sources=[LOOM / "src" / f"{name}.v" for name in FILES]
             + [MACRO / "RM_IHPSG13_1P_core_behavioral_bm_bist.v", MACRO / f"{MACRO.name}.v", LOOM / "test" / "tb.v"],
             hdl_toplevel="tb", includes=[LOOM / "src"], defines={"FUNCTIONAL": 1}, build_dir=BUILD, always=True)
runner.test(hdl_toplevel="tb", test_module=MODULES, build_dir=BUILD, test_dir=BUILD,
            results_xml=str(BUILD / "results.xml"))
