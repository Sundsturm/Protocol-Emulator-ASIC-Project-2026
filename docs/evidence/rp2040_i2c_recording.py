"""Measure a recording of the official pio_i2c program on a real RP2040, in PIO cycles.

Usage: python rp2040_i2c_recording.py start_hold.sr
Source: MarcosAsh/protocol-emulator at 7089bdd, test/board/start_hold_pio/start_hold.sr (Apache-2.0)
SHA-256: c1eb4e3d2c2c8b4686603c9aa476efd1b4ae3b80ce68b8e2e1c2bd67bc3adeca
SDA is channel D6, SCL is channel D7. One PIO cycle is 312.5 ns (32 cycles for each bit at 100 kHz).
"""
import collections
import re
import sys
import zipfile

SDA, SCL = 6, 7
PIO_CYCLE_NS = 312.5


def edges(path):
    z = zipfile.ZipFile(path)
    meta = z.read("metadata").decode()
    rate = float(re.search(r"samplerate=(\d+) MHz", meta).group(1)) * 1e6
    parts = sorted((n for n in z.namelist() if n.startswith("logic-1-")), key=lambda n: int(n.split("-")[-1]))
    data = b"".join(z.read(n) for n in parts)
    out, prev = [], data[0]
    for i, b in enumerate(data):
        if b != prev:
            for name, bit in (("SCL", SCL), ("SDA", SDA)):
                if (b ^ prev) >> bit & 1:
                    out.append((i, name, b >> bit & 1))
            prev = b
    return out, PIO_CYCLE_NS * 1e-9 * rate


def main(path):
    ev, per_cycle = edges(path)
    falls = [i for i, name, level in ev if (name, level) == ("SCL", 0)]
    gaps = [(b - a) / per_cycle for a, b in zip(falls, falls[1:]) if (b - a) / per_cycle < 60]
    print("SCL fall to fall, {cycles: count}:", dict(sorted(collections.Counter(map(round, gaps)).items())))
    print("largest distance from a whole cycle:", round(max(abs(g - round(g)) for g in gaps), 2))
    hold = [(b[0] - a[0]) / per_cycle for a, b in zip(ev, ev[1:]) if a[1:] == ("SDA", 0) and b[1:] == ("SCL", 0)]
    print("START hold, {cycles: count}:", dict(collections.Counter(map(round, hold))))


if __name__ == "__main__":
    main(sys.argv[1])
