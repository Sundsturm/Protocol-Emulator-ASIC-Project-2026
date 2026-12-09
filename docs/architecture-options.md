# Architecture options for the Threads

This file compares the options for the part of the chip that makes decisions. [ADR 0010](adr/0010-own-architecture.md) gives the reasons and gets the final decision. [open-questions.md](open-questions.md#architecture-references) lists the references to examine.

**Status:** the options, the loops and the first estimates are ready. The results are empty.

**Contents**

1. [Options](#1-options)
2. [Critical loops](#2-critical-loops)
3. [Results](#3-results)
4. [Area](#4-area)
5. [Conditions for the decision](#5-conditions-for-the-decision)

## 1. Options

The two PIO Lanes, Pin Owner, the Host Port and Load Check are in options A and B. Option C has four Lanes.

| | A. RV32E Threads (lead) | B. Own lean ISA | C. Lanes without Threads |
|---|---|---|---|
| Instructions | 37 for computation, jumps and memory. Also 3 system instructions, and our additions | 16 to 25 | 9 (PIO) |
| Instruction size | 32 bits. 16 and 32 bits with the compressed extension | 16 bits | 16 bits |
| Registers of each Thread | 15 of 32 bits, and a constant 0 | 4 to 8 of 16 bits | None |
| Who makes the decisions? | The Thread | The Thread | The Host and small helpers |
| External reference | RISC-V specification, models and tests | None | RP2040 datasheet |
| Tools | GCC or LLVM | We write the assembler | `pioasm` |
| Main advantage | A person outside the team can confirm the result | Smallest code and state | Fewest instructions |
| Main risk | Area of registers and memory | Shared Bugs in our own text, model and RTL | A reply through the slow Host Port is too late |

**Parts that A and B must add**

| Function | Examples to examine |
|---|---|
| Act at an exact time | FlexPRET, BIO "quantum", XMOS XS1 |
| Read and write pins in one instruction | BIO, TI PRU, Nordic VPR |
| React to a pin without a poll loop | XMOS XS1, Propeller 2, our Event Unit |
| Exchange words with a Lane | BIO blocking FIFO registers |
| Stop and release the pins after a missed deadline | Our [safety functions](spec.md#10-safety-functions) |
| Load one Thread while others run | TSE constant memory slots |

## 2. Critical loops

Each option must do the same five loops. The clock is 60 MHz. Write each loop from the protocol specification and not from a Program of a different design.

| # | Loop | Limit | Source |
|---|---|---|---|
| L1 | I²C Target: receive one byte, and react to a START in the byte | 150 clocks per bit at 400 kHz. START hold time: 36 clocks | NXP UM10204 |
| L2 | SPI Controller: a Thread supplies a Lane without a gap | One 16-bit word in 64 clocks | [Section 7.8](spec.md#78-spi-at-4-clocks-per-bit) |
| L3 | Low-speed USB: receive a token, check it and reply | 40 clocks per bit. Find the maximum reply time in the source | USB 2.0, section 7.1.18 |
| L4 | CAN: one bit with stuffing, CRC and arbitration, and the ACK | 120 clocks per bit at 500 kbit/s | Bosch CAN 2.0 |
| L5 | 10BASE-T: supply the transmitter | One 16-bit word in 96 clocks | IEEE 802.3 |

**L3 is the most difficult loop.** If a Thread runs one instruction in 4 clocks, it has only 10 instructions for each USB bit. A Lane can move the bits, and the Thread then works on bytes or words.

## 3. Results

Use these rules:

1. Count the slowest path through the loop.
2. Show the code. A number without code is an estimate, so write "estimate" adjacent to it.
3. Give the part of the loop that a Lane or a helper does.
4. Use the Loom column only as a number to compare. Do not read its code before you write a loop.

| Loop | Value | A. RV32E | B. Lean ISA | C. Lanes only | Loom, number only |
|---|---|---|---|---|---|
| L1 | Clocks per bit | | | | 125 at 50 MHz (400 kHz) |
| L1 | Clocks from START to the handler | | | | No events |
| L1 | Code bytes | | | | |
| L2 | Clocks for each word | | | | No Lanes. 64 clocks per bit |
| L3 | Clocks per bit | | | | 33 minimum |
| L3 | Clocks from the end of the token to the reply | | | | |
| L3 | Code bytes of the full device | | | | 1,022 |
| L4 | Clocks per bit | | | | 100 minimum |
| L5 | Clocks for each word | | | | |

For each failed cell, write the missing function. It is a candidate for a helper ([question 78](open-questions.md#architecture-references)).

## 4. Area

One point is 1% of the area, approximately 12,100 µm². These values are estimates. They use 71.2 µm² for a flip-flop bit and 27.6 µm² for a latch bit (TSE values).

| Registers | Bits | In flip-flops | In latches |
|---|---:|---:|---:|
| A with 4 Threads | 1,920 | 11.3 points | 4.4 points |
| A with 2 Threads | 960 | 5.6 points | 2.2 points |
| B with 4 Threads, 8 registers each | 512 | 3.0 points | 1.2 points |
| B with 2 Threads, 8 registers each | 256 | 1.5 points | 0.6 points |

| Memory macro | Area | Difference from 512×16 |
|---|---:|---:|
| 512×16 | 45,300 µm² | — |
| 512×32 | 79,700 µm² | +2.8 points |
| 1024×16 | 79,700 µm² | +2.8 points |

The macro sizes come from the LEF files of IHP SG13G2. Confirm them for SG13CMOS5L.

**Values that are missing**

| Value | A | B | C |
|---|---|---|---|
| Logic of the pipeline, from a trial synthesis or a measured core | | | |
| Timers, events and FIFOs | | | |
| Helpers from section 3 | | | |
| Total of the chip | | | |

The earlier total of 69–78% used the Loom build as its start. It does not apply to these options.

**Start point for option A:** 2 Threads, latch registers and a 512×32 memory. Change it if a reference or a loop shows a better value.

## 5. Conditions for the decision

The architecture is a viable baseline when all these items are complete. The RTL and ISA owners then take over.

- [ ] ADR 0010 contains one selected option, with its numbers.
- [ ] The instruction list is complete. Each instruction has a use in a critical loop or is a part of the RISC-V profile.
- [ ] The five loops fit, or a written decision removes the protocol from the scope.
- [ ] The area estimate of the chip is 70% or less.
- [ ] Each instruction has an external reference, or an Expected Result that a person can calculate.
- [ ] `spec.md` defines the Threads without the Loom documents.
- [ ] Each open question has an owner.
