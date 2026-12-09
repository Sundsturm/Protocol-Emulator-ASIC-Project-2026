"""Add the simulator name to the cocotb JUnit results for Allure.

    python tag_results.py <simulator> <results.xml> <output.xml>

cocotb writes the same test name for each simulator. Allure then shows the
results of Icarus and Verilator as one test. This script writes
"<simulator>.<module>" into the testsuite name and into each classname.
"""
import sys
import xml.etree.ElementTree as ET

sim, src, dst = sys.argv[1:4]
tree = ET.parse(src)
for suite in tree.iter("testsuite"):
    suite.set("name", f"{sim}.{suite.get('name')}")
for case in tree.iter("testcase"):
    case.set("classname", f"{sim}.{case.get('classname')}")
tree.write(dst, encoding="utf-8", xml_declaration=True)
