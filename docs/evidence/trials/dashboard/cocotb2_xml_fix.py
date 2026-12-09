"""Add the cocotb 1.x attribute sim_time_ns to cocotb 2.x results for testplanner.

    python cocotb2_xml_fix.py <results.xml> [...]   (changes the files in place)

cocotb 2.x writes the simulation time as the properties sim_time_duration and
sim_time_unit. cocotbxml-to-hjson (testplanner at 4c190dd) reads the testcase
attribute sim_time_ns, and stops with KeyError if it is missing.
"""
import sys
import xml.etree.ElementTree as ET

TO_NS = {"fs": 1e-6, "ps": 1e-3, "ns": 1.0, "us": 1e3, "ms": 1e6, "s": 1e9, "sec": 1e9}

for path in sys.argv[1:]:
    tree = ET.parse(path)
    for case in tree.iter("testcase"):
        if "sim_time_ns" in case.attrib:
            continue
        props = {p.get("name"): p.get("value") for p in case.iter("property")}
        duration = float(props.get("sim_time_duration", 0.0))
        case.set("sim_time_ns", repr(duration * TO_NS[props.get("sim_time_unit", "ns")]))
    tree.write(path, encoding="utf-8", xml_declaration=True)
