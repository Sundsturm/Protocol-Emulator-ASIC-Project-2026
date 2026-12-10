# ISA review, Dec 8, 2026

> **On hold.** The decisions about Thread instructions are history. The measurements and the method to compare two instruction sets stay useful. [ADR 0010](../adr/0010-own-architecture.md) stopped the use of Loom for the chip. Do not implement or extend this part.

An independent reviewer examined the draft ISA. The reviewer compared it with the RP2040 PIO, the TI PRU, XMOS XS1 and two contest designs. A second person measured the instruction use and checked the main findings. The two reviewers are AI sessions. The RTL and ISA owners must still approve the result.

**Result:** keep the Loom instructions and the RP2040 PIO instruction set. Change our own new instructions, because they had errors.

**Contents**

1. [Decisions](#decisions)
2. [Errors that we corrected](#errors-that-we-corrected)
3. [Measurements](#measurements)
4. [Return from an event](#return-from-an-event)
5. [Steps to the freeze](#steps-to-the-freeze)
6. [Sources](#sources)

## Decisions

| Item | Decision | Reason |
|---|---|---|
| 64 Loom instructions | **Keep** | All 184 Loom Programs stay valid. To remove `ROR`, `NEG`, `SHL` and `SHR` saves little and breaks Programs |
| RP2040 PIO version 0 | **Keep, without changes** | The datasheet is our only external reference for a processor. A changed instruction set loses it |
| `ARM`, `DISARM` | **Modified** | `ARM` deleted pending events. `DISARM 0` is new and stops redirects for a short sequence |
| `LPUSH` | **Modified** | It writes 32 bits from two registers. The draft could write only 16 different bits |
| `LPOP` | **Modified** | New encoding. The function is the same |
| `LPEEK` | **Added** | A Thread can now read the two halves of a word |
| FIFO status, pins 22 to 27 | **Added** | A test needs 1 slot. Loom needs 3 slots and destroys the deadline |
| Bits 2:0 of `CSRR` and `CSRW` | **Modified**, must be 0 | The draft had one free CSR number. These bits permit 224 more |
| Unused bits of our instructions | **Modified**, must be 0 | They are available for later changes |
| `ERX_STAT.END` | **Added** | A Thread could not identify the end word of a frame |
| `BE_RELOAD` | **Keep** | No block uses it, but Loom tests read it. The saving is only 20 flip-flops |

**Not added**

| Function | From | Reason |
|---|---|---|
| Test of one register bit | TI PRU `QBBS` | Saves 0.6% of the words |
| Hardware loop, multiply, `LMBD`, burst load | TI PRU | No protocol in the scope needs them |
| Indirect jump | — | It adds a path from the registers to the PC |
| Add with carry | — | Only 3 clear uses in 184 Programs |
| Pin write together with a wait | RP2040 side-set | Lanes have it. It needs a full opcode class |
| PIO version 1 functions | RP2350 | Not necessary for our protocols |

## Errors that we corrected

| # | Error in the draft | Correction |
|---|---|---|
| 1 | In the I²C example, `ARM BOTH` deleted a STOP that occurred during the START handler. Testpoint EVT-05 says that this event is not lost | [Section 8.4](../spec.md#84-instructions) |
| 2 | `SETD` in a handler could start an old staged pin write | [Case E5](../spec.md#86-corner-cases) |
| 3 | The specification said that the Event Unit finds a UART break and a USB end-of-packet. A Matcher has no duration, and USB permits a short SE0 in a usual transition | [Section 8](../spec.md#8-event-unit) |
| 4 | A Thread could not supply the official WS2812 program, which needs 24 bits in one word (LANE-18) | [Section 7.7](../spec.md#77-pins-flags-and-fifos) |
| 5 | Nothing marked the end word of the Ethernet receiver | [Section 9.3](../spec.md#93-data-for-the-thread) |

**Not corrected:** I²C devices must ignore pulses shorter than 50 ns in fast mode (UM10204). A Matcher fires on a pulse of one clock. See [question 69](../open-questions.md).

## Measurements

We counted each slot in 131 Loom protocol tests on `loomsim` ([commands](../evidence/README.md#instruction-use)).

| Result | Meaning |
|---|---|
| `WAITD`, `JP`, `DJNZ` and `SETP` use 40% of the completed slots | Waits, pin tests and loops are important. More arithmetic is not |
| In the I²C Target tests, 45% of the instruction pairs are `JP` after `JP` | The Thread polls SCL and SDA. The Event Unit can remove this loop |
| In the SPI Target tests, the sequence `SETD`, `WAITB`, `BT`, `JP` uses approximately 70% of the pairs | This is a FIFO poll. With the status pins, it is one `JP` |
| `usb_ls_device` uses 511 of 512 words | The memory is the limit, not the instructions. USB runs alone |

The test data controls these values. Use them to compare instructions, not as the load of a chip.

### How to compare two instruction sets

1. Select the Programs that matter: the protocols in [spec.md section 4](../spec.md#4-protocol-requirements).
2. Write the critical loop of each Program with the old and the new instructions.
3. Count three values: **slots per bit**, **words** and **clocks from pin to pin**.
4. Add the instruction to a copy of the model. Run the protocol tests again.
5. Synthesise the changed block. Compare the area and the slowest path.
6. Keep the change only if it makes a protocol possible or faster, and the clock target stays possible.

## Return from an event

A redirect does not save the address of the stopped instruction. Thus a Thread cannot continue its work after an event. XMOS XS1 interrupts and the TI Task Manager can do this.

The reviewer recommends a new instruction `RETE`. The redirect then becomes an inserted `CALL`.

| | ISA v1 | With `RETE` (estimate) |
|---|---|---|
| Reaction | 6 to 9 clocks, maximum 13 | 10 to 13 clocks, maximum 17 |
| The stopped work continues | No | Yes |
| Multiplexer before the SRAM address | Yes, a timing risk | No |
| New cases to verify | — | Saved waits, deadlines and flags |

**Decision: not in ISA v1.** I²C does not need it, because a START always starts the protocol again. The Event Unit is also the third item in the cut order. The encodings `1110 0100 xxxx xxxx` are kept for this function. Examine it again if the SRAM path limits the clock.

## Steps to the freeze

| Step | Work | Complete when |
|---|---|---|
| 1 | Approve the decisions on this page | The RTL and ISA owners agree |
| 2 | Answer the questions for the freeze in [open-questions.md](../open-questions.md) | The list is empty |
| 3 | Write the critical loops of I²C Target, SPI with a Lane, and WS2812 with a Lane | They assemble, and the slot count agrees with the target |
| 4 | Run these loops on the model | The pins agree with the timing diagrams |
| 5 | Make a trial synthesis of `thread_core` with the new instructions | The slowest path does not become worse |
| 6 | Change the version to `1.0.0` | The tests pass |

After the freeze, change an instruction only to correct a bug.

**Work that does not wait for the freeze**

| Golden model step | Needs the freeze? |
|---|---|
| 1 to 5: frame, Expected Results, PIO Lane, official PIO programs | **No.** The RP2040 datasheet is the source |
| 6: audit of `loomsim` | **No.** It examines the Loom instructions, which do not change |
| 7: pins and Event Unit | Pins: no, after [questions 59 and 61](../open-questions.md). Event Unit: yes |
| 8: Ethernet receiver and transmitter | Only the CSR fields |
| 9 and 10: Thread block and chip model | **Yes** |
| 11 to 13 | No |

## Sources

| Source | Use |
|---|---|
| RP2040 datasheet, sections 2.1.4, 3.6.1 and 3.6.2 | Narrow writes, SPI and WS2812 examples |
| TI SPRUIJ2 | PRU instructions |
| NXP UM10204, Rev. 7 | I²C times and the pulse limit |
| USB 2.0, sections 7.1.4 and 7.1.13.2 | SE0 and end-of-packet |
| XMOS XS1 Architecture, section 16 | Events and interrupts |
| Loom `SEMANTICS.md` at `bd6dc4d` | Thread instructions |
| TI SPRADQ5 and SPRUIM2H, Pico SDK headers for PIO version 1 | Read only as summaries |

**Not read:** the AM335x reference manual (SPRUH73) and chapter 11 of the RP2350 datasheet. The lists of PRU and PIO version 1 functions are thus possibly not complete.
