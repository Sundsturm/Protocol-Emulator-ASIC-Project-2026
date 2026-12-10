# SPDX-License-Identifier: Apache-2.0
"""Checks of isa/, the assembler and isa/programs/. Run: python -m pytest isa/tools/tests

The expected encodings come from docs/spec.md and not from the table that they check.
"""

import re
import shutil
import subprocess

import pytest

from isa.tools import programs
from isa.tools.asm import assemble_text, disassemble
from isa.tools.isa import DECODE_PATH, REPO, generated_files, load, registers

ISA = load()
SPEC = (REPO / "docs" / "spec.md").read_text(encoding="utf-8")


def words(source):
    program = assemble_text("        .thread 0\n" + source + "\n", strict=False)
    return [word for _, word in sorted(program.words.items())]


def test_tables_have_no_problem():
    assert ISA.check() == []
    assert registers.check(registers.load()) == []


def test_generated_files_are_current():
    stale = [str(p) for p, text in generated_files(ISA).items()
             if not p.exists() or p.read_text(encoding="utf-8") != text]
    assert not stale, "run: python -m isa.tools.isa gen"


def test_new_encodings_agree_with_the_specification():
    rows = re.findall(r"^\| `(ARM|DISARM|LPUSH|LPOP|LPEEK)\b[^`]*` \| `([01a-z \-]+)` \|", SPEC, re.M)
    assert {name for name, _ in rows} == {"ARM", "DISARM", "LPUSH", "LPOP", "LPEEK"}
    for name, encoding in rows:
        assert ISA.by_name[name].fmt == encoding.replace(" ", ""), name


def test_new_csrs_agree_with_the_specification():
    rows = re.findall(r"^\| (0x1[0-9A-F]) \| `(\w+)` \|", SPEC, re.M)
    assert len(rows) == 3
    for number, name in rows:
        assert ISA.csrs[int(number, 16)]["name"] == name
    assert "`EVT_TIME` in CSR 0x1E" in SPEC and ISA.csrs[0x1E]["name"] == "EVT_TIME"
    assert 0x1F not in ISA.csrs


@pytest.mark.parametrize("text, word", [
    ("ARM 0", 0xE000), ("ARM 1|2", 0xE003), ("ARM M1", 0xE002), ("DISARM BOTH", 0xE103),
    ("LPUSH r5, r5, 1", 0xE2D5), ("LPUSH r0, r1, LANE0", 0xE201),
    ("LPOP r3, 0, HIGH", 0xE331), ("LPOP r7, LANE1, LOW", 0xE3F0), ("LPEEK r2, LANE1, HIGH", 0xE3A3),
    ("DISARM 0", 0xE100), ("WAITP L1_RX_NE, 1, T", 0x93CC), ("WAITP INQ_NE, 0", 0x92D8),
])
def test_assemble_new_instructions(text, word):
    assert words("        " + text) == [word]
    assert words("        " + disassemble(word)) == [word]


@pytest.mark.parametrize("text", ["ARM 4", "LPUSH r0, r0, 2", "LPOP r0, 0, 2", "LPUSH r0, 0"])
def test_operands_outside_the_field_are_refused(text):
    with pytest.raises(Exception):
        assemble_text("        .thread 0\n        " + text + "\n", strict=True)


@pytest.mark.parametrize("text", ["LPUSH r0, r0, 0", "LPOP r0, 0, LOW", "LPEEK r0, 0, LOW"])
def test_deadline_check_knows_that_lane_access_can_stall(text):
    source = f"        .thread 0\n        .tick 100\n        SETD 1\nl:      WAITD 1\n        {text}\n        JMP l\n"
    program = assemble_text(source, strict=False)
    assert any("unbounded" in str(d) for d in program.diagnostics)


def test_fifo_status_pins_agree_with_the_specification():
    rows = re.findall(r"^\| (2\d(?:, 2\d)?) \| (`\w+`(?:, `\w+`)?) \|", SPEC, re.M)
    found = {int(n): name.strip("`") for ns, names in rows for n, name in zip(ns.split(", "), names.split(", "))}
    assert found == {n: ISA.pins[n]["name"] for n in range(22, 28)}
    assert not any(n in ISA.pins for n in range(28, 32))


@pytest.mark.parametrize("word", [0xB001, 0xB807, 0xE004, 0xE208, 0xE304, 0xE400])
def test_bits_for_later_use_are_reserved(word):
    assert ISA.decode(word) is None


def test_programs_have_no_problem():
    assert programs.check(programs.load()) == []


@pytest.mark.skipif(shutil.which("iverilog") is None, reason="Icarus Verilog is not installed")
def test_decoder_agrees_with_the_table_for_all_words(tmp_path):
    names = [i.name for i in ISA.instructions]
    ports = ", ".join([f".is_{n.lower()}(s[{k}])" for k, n in enumerate(names)]
                      + [".is_reserved(r)", ".f_mask(m)", ".f_lane(l)", ".f_half(h)", ".f_ra(a)", ".f_rd(d)"])
    bench = tmp_path / "tb.sv"
    bench.write_text(f"""module tb; reg [15:0] ir; wire [{len(names) - 1}:0] s; wire r, l, h; wire [1:0] m; wire [2:0] a, d;
  thread_decode dut (.ir(ir), {ports}); integer i;
  initial for (i = 0; i < 65536; i = i + 1) begin ir = i; #1 $display("%h %b %0d %0d %0d %0d %0d", s, r, m, l, h, a, d); end
endmodule
""")
    out = tmp_path / "tb.vvp"
    subprocess.run(["iverilog", "-g2012", "-s", "tb", "-o", str(out), str(bench), str(DECODE_PATH)], check=True)
    lines = subprocess.run(["vvp", "-n", str(out)], check=True, capture_output=True, text=True).stdout.split("\n")
    for word in range(65536):
        strobes, reserved, *fields = lines[word].split()
        found = ISA.decode(word)
        assert int(strobes, 16) == (0 if found is None else 1 << names.index(found[0].name)), hex(word)
        assert int(reserved) == (found is None), hex(word)
        values = found[1] if found else {}
        assert [int(f) for f in fields] == [values.get(k, 0) for k in ("mask", "lane", "half", "ra", "rd")], hex(word)
