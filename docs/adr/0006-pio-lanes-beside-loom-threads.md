---
status: accepted Dec 7, 2026. The Lanes stay. ADR 0010 replaces the Loom Threads. Amended Dec 8 for latches. The trial synthesis must confirm area and timing
---

# Two RP2040-compatible PIO Lanes adjacent to the Loom Threads

We add two PIO Lanes to the Loom design. They run the full RP2040 PIO instruction set (PIO version 0) from a Lane Memory of 32 words. The four Loom Threads stay. They do the work of the CPU on an RP2040: frames, CRC, decisions and replies.

There are three reasons:

1. **Speed.** The tested Loom SPI Controller needs 64 clocks per bit. The official RP2040 program needs 4.
2. **A known reference.** The RP2040 datasheet, pioemu and real RP2040 hardware can check a Lane in each clock. No external source can do this for the Loom instructions.
3. **A PIO alone is not sufficient.** It has almost no arithmetic. Our Host Port has a limit of clk/8 and cannot supply a Lane at clk/4. A Thread can.

Lane Memory and the Lane FIFOs use latches. Two State Machines of fpga_pio need 227,000 µm² after synthesis, which is 19 points or more. Latches save approximately 3 points.

[spec.md section 7](../spec.md#7-pio-lane) contains the contract.

## Considered options

- **Loom with its automatic shift mode, which is not built.** Smaller, but only the Loom documents define it.
- **An RP2040-compatible chip without Loom.** It has the strongest reference but the least new content. It also loses the USB and CAN Programs and the Ethernet serializer.
- **Four Lanes.** A simpler compatibility claim, but two times the area, wires and tests of the Lanes.
- **A translator from PIO programs to Loom instructions.** MarcosAsh has a translator for its own ISA. It does not make a Thread faster.
- **One Lane.** Less area, but SPI and UART cannot run together at full speed. It is the fourth item in the cut order.
- **Flip-flops for all memories.** Simpler, but with the highest area.
- **The RTL of fpga_pio or mini_kraken.** Rejected. They fail [7 of 7 and 4 of 4 checks](../candidates.md#pio-designs) from the datasheet. We use them as Negative DUTs: our Lane tests must find their bugs.

## Consequences

- **Authors.** The verification lead writes the Lane model. A different person writes the Lane RTL. Neither reads the code of the other. The same rule applies to AI sessions.
- **Data.** The Host gives each Lane one Lane Feeder: a Thread or the Host. A 16-bit write from a Thread goes into the two halves of the word, as on the RP2040.
- **Flags.** The RP2040 IRQ flags and the Loom Shared Flags are one register.
- **Latches.** Each push must be available in the next clock. Test this at gate level. If it fails, use flip-flops for the FIFOs.
- **Pin inversion.** The official SPI and I²C examples use inversion in the RP2040 pin logic. Our Lanes also have this function. Without it, the claim "programs without changes" is false.
- **Limits of the claim.** It applies to programs with a maximum of 2 State Machines and 32 instructions, and with pins that our chip has. [spec.md section 7.11](../spec.md#711-deviations-from-the-rp2040) lists all deviations.
- **Cut order.** The second Lane is the fourth item, and the last Lane is the fifth item.
