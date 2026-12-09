"""Write an I2C write to address 0x50 with the Monitor text as a VCD string variable.

    python make_vcd.py out/i2c_text.vcd

Text values have no spaces: pyvcd writes a space as \\x20. "-" means idle.
The text variable "monitor" changes at the same time as the pins, so Surfer
shows "START", "0x50_W", "ACK" and so on adjacent to scl and sda.
"""
import sys
from pathlib import Path

from vcd import VCDWriter

HALF = 5  # ns, half an SCL period


def bits(byte):
    return [(byte >> (7 - i)) & 1 for i in range(8)]


def main(path):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w") as f, VCDWriter(f, timescale="1 ns", date="today") as w:
        scl = w.register_var("tb", "scl", "wire", size=1, init=1)
        sda = w.register_var("tb", "sda", "wire", size=1, init=1)
        mon = w.register_var("tb.monitor", "i2c", "string", init="-")
        t = 10
        # START: sda falls while scl is high
        w.change(sda, t, 0); w.change(mon, t, "START"); t += HALF
        w.change(scl, t, 0); t += HALF
        for byte, label in ((0x50 << 1, "0x50_W"), (0xA5, "0xA5")):
            w.change(mon, t, label)
            for b in bits(byte):
                w.change(sda, t, b); t += HALF
                w.change(scl, t, 1); t += HALF
                w.change(scl, t, 0)
            w.change(sda, t, 0); w.change(mon, t, "ACK"); t += HALF   # target drives ACK
            w.change(scl, t, 1); t += HALF
            w.change(scl, t, 0)
        w.change(sda, t, 0); w.change(mon, t, "-"); t += HALF
        w.change(scl, t, 1); t += HALF
        # STOP: sda rises while scl is high
        w.change(sda, t, 1); w.change(mon, t, "STOP"); t += 2 * HALF
        w.change(mon, t, "-")


if __name__ == "__main__":
    main(sys.argv[1])
