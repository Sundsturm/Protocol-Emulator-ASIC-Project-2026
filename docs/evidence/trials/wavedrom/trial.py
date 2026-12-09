"""WaveDrom trial: python trial.py

Draw one result row of an Expected Result table: 20 clocks and 10 signals.
The example is a UART byte 0x55 that a PIO Lane sends, with the FIFO and the
Shared Flag signals. The values are an example for the drawing only.
Output: out/result_row.svg
"""
from pathlib import Path

import wavedrom

OUT = Path(__file__).resolve().parent / "out"
OUT.mkdir(exist_ok=True)

# 20 clocks. One character for each clock: '.' keeps the last value.
# 0x55 LSB first: start 0, then 1 0 1 0 1 0 1 0, two clocks each. The stop bit starts in clock 20.
tx = "0." + "1.0.1.0.1.0.1.0." + "1"
assert len(tx) == 19
spec = {
    "signal": [
        {"name": "clk", "wave": "p" + "." * 19},
        {"name": "rst_n", "wave": "01" + "." * 18},
        ["Host",
         {"name": "fifo_push", "wave": "010" + "." * 17},
         {"name": "fifo_data", "wave": "x=x" + "." * 17, "data": ["0x55"]},
        ],
        ["Lane 0",
         {"name": "pc", "wave": "==" + "=." * 9, "data": ["0", "1"] + [str(2 + (i % 4)) for i in range(9)]},
         {"name": "stall", "wave": "1.0" + "." * 17},
         {"name": "osr_count", "wave": "x.=" + "=." * 8 + ".", "data": [str(32 - i) for i in range(9)]},
         {"name": "uart_tx", "wave": "1" + tx},
        ],
        ["Pins",
         {"name": "pin_oe[0]", "wave": "0.1" + "." * 17},
         {"name": "flag[3]", "wave": "0" + "." * 17 + "10"},
        ],
    ],
    "head": {"text": "LANE-08 row 3: UART TX of 0x55, 2 clocks for each bit", "tick": 0},
    "config": {"hscale": 1},
}
n_signals = sum(1 for s in spec["signal"] for _ in ([s] if isinstance(s, dict) else s[1:]))
for s in [x for g in spec["signal"] for x in ([g] if isinstance(g, dict) else g[1:])]:
    assert len(s["wave"]) == 20, (s["name"], len(s["wave"]))
svg = wavedrom.render(str(spec).replace("'", '"'))
svg.saveas(str(OUT / "result_row.svg"))
print(f"{n_signals} signals, 20 clocks: {OUT / 'result_row.svg'}")
