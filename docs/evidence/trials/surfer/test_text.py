"""cocotb test for the Surfer trial (#20): pins and Monitor text in one wave file."""
import cocotb
from cocotb.triggers import Timer

HALF = 5  # ns
WIDTH = 12  # characters in mon_text


def ascii_value(text):
    """Right-align text in WIDTH characters. Surfer shows the NUL bytes as nothing."""
    data = text.encode("ascii")[:WIDTH]
    return int.from_bytes(data.rjust(WIDTH, b"\0"), "big")


@cocotb.test()
async def i2c_text(dut):
    def say(text):
        dut.mon_text.value = ascii_value(text)

    dut.scl.value, dut.sda.value = 1, 1
    say("")
    await Timer(10, "ns")
    dut.sda.value = 0
    say("START")
    await Timer(HALF, "ns")
    dut.scl.value = 0
    for byte, label in ((0x50 << 1, "0x50 W"), (0xA5, "0xA5")):
        say(label)
        for i in range(8):
            dut.sda.value = (byte >> (7 - i)) & 1
            await Timer(HALF, "ns")
            dut.scl.value = 1
            await Timer(HALF, "ns")
            dut.scl.value = 0
        dut.sda.value = 0
        say("ACK")
        await Timer(HALF, "ns")
        dut.scl.value = 1
        await Timer(HALF, "ns")
        dut.scl.value = 0
    say("")
    await Timer(HALF, "ns")
    dut.scl.value = 1
    await Timer(HALF, "ns")
    dut.sda.value = 1
    say("STOP")
    await Timer(2 * HALF, "ns")
    say("")
    await Timer(HALF, "ns")
