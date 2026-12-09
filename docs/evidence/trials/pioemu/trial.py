"""pioemu trial: ./fetch.sh, then python trial.py

Question: does pioemu run the official UART and SPI programs?

The programs are from raspberrypi/pico-examples at 0d62f75baf (BSD-3-Clause):
pio/uart_tx/uart_tx.pio and pio/spi/spi.pio. fetch.sh gets them, and pioasm
assembles them. We decode the pins and compare them with the sent bytes.

pioemu gives one state for each instruction, not for each clock. A delay [n]
adds n clocks to state.clock. trace_pins() thus repeats each pin value for
the clocks of its instruction.

The exit code is 0 if each case gives the expected result. The UART case
without the patch must be wrong (pioemu has no optional side-set).
"""
import json
import subprocess
import sys
from collections import deque
from pathlib import Path

import pioemu.emulation as emu
from pioemu import State, emulate

HERE = Path(__file__).resolve().parent
SRC = HERE / "out"
UART_DATA = [0x55, 0xA3]
SPI_DATA = [0xA5, 0x3C]


def assemble(pio_file, program):
    """Return the opcodes, wrap_target, wrap_top and side-set data of one program."""
    out = subprocess.run(["pioasm", "-o", "json", str(SRC / pio_file)],
                         capture_output=True, text=True, check=True)
    p = {p["name"]: p for p in json.loads(out.stdout)["programs"]}[program]
    return [int(i["hex"], 16) for i in p["instructions"]], p["wrapTarget"], p["wrap"], p["sideset"]


def trace_pins(opcodes, n_clocks, initial_state, **kw):
    """Return the pin values for each clock, and the last state."""
    pins, final = [], initial_state
    for before, after in emulate(opcodes, stop_when=lambda op, s: s.clock >= n_clocks,
                                 initial_state=initial_state, **kw):
        pins += [after.pin_values] * (after.clock - before.clock)
        final = after
    return pins, final


def uart_decode(levels, clocks_per_bit):
    """Decode 8N1 frames from pin levels, one level for each clock."""
    out, i = [], 1
    while i < len(levels) - 10 * clocks_per_bit:
        if levels[i - 1] == 1 and levels[i] == 0:
            mid = i + clocks_per_bit // 2
            byte = sum(levels[mid + (b + 1) * clocks_per_bit] << b for b in range(8))
            out.append((byte, levels[mid + 9 * clocks_per_bit]))
            i = mid + 9 * clocks_per_bit
        else:
            i += 1
    return out


def optional_side_set_patch(count):
    """Apply side-set only if the enable bit (the MSB of the field) is 1, as the RP2040 does."""
    original = emu._apply_side_set_to_pin_values

    def patched(state, pin_base, pin_count, value):
        if not (value >> (count - 1)) & 1:
            return state
        return original(state, pin_base, count - 1, value & ((1 << (count - 1)) - 1))
    return patched


def run_uart(patch):
    ops, wt, wtop, ss = assemble("uart_tx.pio", "uart_tx")
    count = ss["size"]  # 2: one side-set bit and the opt enable bit
    original = emu._apply_side_set_to_pin_values
    if patch:
        emu._apply_side_set_to_pin_values = optional_side_set_patch(count)
    try:
        # uart_tx_program_init: OUT, SET and side-set base = TX pin, shift right, 8 clocks for each bit.
        st = State(transmit_fifo=deque(UART_DATA), pin_values=1, pin_directions=1)
        pins, _ = trace_pins(ops, 30 * 8, st, out_base=0, out_count=1, set_base=0, set_count=1,
                             side_set_base=0, side_set_count=count, shift_osr_right=True,
                             wrap_target=wt, wrap_top=wtop)
    finally:
        emu._apply_side_set_to_pin_values = original
    frames = uart_decode([1] + [p & 1 for p in pins], 8)
    ok = [b for b, _ in frames] == UART_DATA and all(s == 1 for _, s in frames)
    label = "with the opt patch" if patch else "without a patch  "
    print(f"uart_tx {label}: frames {[(hex(b), 'stop ' + str(s)) for b, s in frames]} -> {'CORRECT' if ok else 'WRONG'}")
    return ok


def miso_loopback(state: State) -> int:
    return (state.pin_values >> 1) & 1  # pin 0 (MISO) = pin 1 (MOSI)


def run_spi():
    ops, wt, wtop, ss = assemble("spi.pio", "spi_cpha0")
    # Pins: 0 = MISO (pioemu reads IN pins from pin 0, it has no IN base), 1 = MOSI, 2 = SCK.
    # pio_spi_init: 8-bit frames, shift left, autopull and autopush at 8 bits.
    st = State(transmit_fifo=deque(d << 24 for d in SPI_DATA), pin_directions=0b110)
    pins, final = trace_pins(ops, 4 * 8 * len(SPI_DATA) + 8, st, input_source=miso_loopback,
                             out_base=1, out_count=1, side_set_base=2, side_set_count=ss["size"],
                             auto_pull=True, auto_push=True, pull_threshold=8, push_threshold=8,
                             shift_osr_right=False, shift_isr_right=False,
                             wrap_target=wt, wrap_top=wtop)
    sck = [(p >> 2) & 1 for p in pins]
    mosi = [(p >> 1) & 1 for p in pins]
    bits = [mosi[i] for i in range(1, len(sck)) if sck[i - 1] == 0 and sck[i] == 1]
    sent = [sum(bits[j * 8 + k] << (7 - k) for k in range(8)) for j in range(len(bits) // 8)]
    rx = [w & 0xFF for w in final.receive_fifo]
    period = [i for i in range(1, len(sck)) if sck[i - 1] == 0 and sck[i] == 1]
    ok = sent[:2] == SPI_DATA and rx[:2] == SPI_DATA
    print(f"spi_cpha0: MOSI at SCK rise {[hex(b) for b in sent]}, RX FIFO {[hex(b) for b in rx]}, "
          f"SCK period {period[1] - period[0]} clocks -> {'CORRECT' if ok else 'WRONG'}")
    return ok


if __name__ == "__main__":
    uart_plain = run_uart(patch=False)
    uart_patched = run_uart(patch=True)
    spi = run_spi()
    sys.exit(0 if (not uart_plain and uart_patched and spi) else 1)
