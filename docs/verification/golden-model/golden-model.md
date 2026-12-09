# Golden references and golden model

This file answers three questions:

1. Which source is correct if two sources disagree?
2. How is our model of the chip built?
3. In which order do we build it, and who checks each part?

The **Golden Reference** comes from other people: specifications, external models and recordings. The **Behavioural Model** is our own code. It is only as good as the references that check it. [golden-model-organization.md](golden-model-organization.md) gives the files, the interfaces and the work procedure.

**Contents**

1. [Authority order](#1-authority-order)
2. [Golden Reference layers](#2-golden-reference-layers)
3. [Model architecture](#3-model-architecture)
4. [Expected results](#4-expected-results)
5. [Build order](#5-build-order)
6. [PIO Lane block](#6-pio-lane-block)
7. [Thread block](#7-thread-block)
8. [Other blocks](#8-other-blocks)
9. [Negative DUTs](#9-negative-duts)
10. [TI PRU benchmark](#10-ti-pru-benchmark)
11. [Missing references](#11-missing-references)

## 1. Authority order

If two sources disagree, use the source with the lower rank number.

| Rank | Source | Controls |
|---|---|---|
| 1 | Published protocol specifications | The behaviour at the pins |
| 2 | RP2040 datasheet, and a real RP2040 or RP2350 for its unclear points | The behaviour of a PIO Lane |
| 3 | [spec.md](../../spec.md). For the Threads, also the published ISA, if [ADR 0010](../../adr/0010-own-architecture.md) selects one | All other behaviour |
| 4 | Behavioural Models | Nothing. We only compare them |
| 5 | RTL | Nothing |

If a model and the RTL agree but disagree with a source of rank 1 or 2, the model and the RTL are incorrect.

## 2. Golden Reference layers

The authors of a design must not write its reference. A second source must check each reference.

| Layer | Contents | Source |
|---|---|---|
| **G0** | Published specifications | See the table in section 2.1 |
| **G1** | External bus models that drive and monitor the pins | cocotbext-uart, cocotbext-i2c, cocotbext-spi, cocotbext-jtag, and a SpaceWire link partner |
| **G2** | Judges that check time and frames at the pins | TSE Judges. Compare each limit with G0 before use |
| **G3** | A second observer for each Judge result | The G1 monitor and a sigrok decoder. If the results differ, a person examines them |
| **G4** | Recordings of real hardware | One recording of a real RP2040 ([section 6.2](#62-recorded-rp2040-run)) |
| **G5** | Instruction references for PIO Lanes | RP2040 datasheet chapter 3, and pioemu |
| **G6** | References for the application | itch-book for the order book, the Essenceia libraries for ITCH and OUCH ([Workload D](../../emulator/market-engine.md#5-workload-d-tick-to-trade-and-relay)) |

Write the Judges and the Adapter contract from G0 before the first Adapter. The tests then do not depend on one design.

Use pioemu and recordings of PIO hardware only as a reference for RP2040 instructions. They do not show that a protocol is correct. The official I²C program, for example, has an [error in its START time](../../spec.md#131-pio-lane).

### 2.1 References for each protocol

| Protocol | G0 specification | Available? | G1 bus model | G2 Judge | G3 decoder |
|---|---|---|---|---|---|
| UART | 8N1 frame format | Public | cocotbext-uart | TSE | sigrok |
| SPI | Modes 0–3 | Public | cocotbext-spi | TSE | sigrok |
| I²C | NXP UM10204 | Public | cocotbext-i2c | TSE | sigrok |
| JTAG | IEEE 1149.1 | Not free | cocotbext-jtag | TSE | sigrok |
| SWD | Arm Debug Interface (ADIv5) | Public | **None** | TSE | sigrok |
| PS/2 | IBM technical reference | Public | **None** | TSE | sigrok |
| CAN | Bosch CAN 2.0 | Public | **None** | TSE | sigrok |
| Low-speed USB | USB 2.0 | Public | **None** | TSE | sigrok |
| 10BASE-T | IEEE 802.3 clause 14 | IEEE GET program, to confirm | Our transmitter (Golden 8) | TSE `eth10` | **None** |
| SpaceWire | ECSS-E-ST-50-12C Rev.1 | Public | `spacewire-light-verification` at `eb00dd6` (MIT) | **To write** | **None** |
| UPDI | Microchip AVR datasheets | Public | pymcuprog (MIT), as an example | **To write** | sigrok UART, frames only |

**Protocols without an external bus model.** Loom has bus models for SWD, PS/2, CAN and USB. The Loom author also wrote the Programs for these protocols, so the two can contain the same error. Use a Loom bus model only to drive the pins. The TSE Judge and sigrok decide if the result is correct.

**UPDI replaces MIPI RFFE** (Dec 8). The RFFE specification is only for members of the MIPI Alliance. Without it, rank 1 is empty for this protocol.

## 3. Model architecture

### 3.1 Blocks

The model is one chip that consists of small blocks. Each block is a Python module with its own tests.

```
                 Adapter (the same calls as for the RTL)
                              │
 ┌────────────────────────────▼─────────────────────────────┐
 │ Chip: connects the blocks, resolves simultaneous writes  │
 ├──────────┬───────────┬───────────┬───────────┬───────────┤
 │ Host     │ Threads   │ Event     │ PIO Lane  │ Ethernet  │
 │ registers│ (on hold) │ Units     │ pair      │ RX and TX │
 ├──────────┴───────────┴───────────┴───────────┴───────────┤
 │ Shared: Pins · Shared Flags · Lane FIFOs                 │
 ├──────────────────────────────────────────────────────────┤
 │ Frame: clock rule · trace · comparison · result tables   │
 └──────────────────────────────────────────────────────────┘
```

The folder is `test/golden/`. [golden-model-organization.md](golden-model-organization.md#1-files) lists each file.

### 3.2 Clock rule

Hardware blocks operate at the same time, but Python runs one line after the other. Without a rule, the order of the Python code changes the result. Each clock thus has three steps:

1. **Read.** Each block reads the old state of all blocks and calculates its requests. No state changes.
2. **Resolve.** The chip examines the requests for the pins, flags and FIFOs. If two requests are for the same item, the rule in section 3.3 applies.
3. **Change.** All blocks change together. The new state is visible in the next clock.

**Test of the rule:** run the blocks in a random order. The trace must not change.

### 3.3 Simultaneous requests

| Item | Rule | Source |
|---|---|---|
| Pin | Pin Owner removes requests from other writers first. With owner code 6, Lane 1 wins. With owner code 7, the rule waits for the new Threads | [spec.md section 3.5](../../spec.md#35-pin-owner) |
| Shared Flag | Between Threads and Lanes, set wins over clear. The Host changes only the flags that no Thread and no Lane changes in that clock | Proposal, [open question 56](../../open-questions.md) |
| Lane FIFO | A push and a pop in one clock both occur. The new word is available in the next clock | [spec.md section 7.7](../../spec.md#77-pins-flags-and-fifos) |

The work on this table showed the missing flag rule. Two Lanes, or a Lane and a Thread, can change one flag in the same clock.

### 3.4 Speed

`loomsim` runs approximately 27,000 clocks in each second. A Workload of 1 million clocks thus needs less than 40 seconds. Python is sufficient. Measure the speed again when the Lanes are in the chip model.

### 3.5 Trace

Each clock gives one record: the pins, the directions, and the state of each block. The RTL test writes the same record. The comparison stops at the first difference and shows the clock, the block and the signal. The [first-difference report](../tooling.md#visual-tools) shows it as a page.

### 3.6 Rejected options

- **Separate models for Lanes and Threads.** No model then shows a Thread that supplies a Lane, a Shared Flag or Pin Owner. These are our own new functions.
- **All new functions in `loomsim`.** ADR 0010 stopped the use of Loom for the chip.

## 4. Expected results

A model and its expected results must not come from the same author. If they do, one misunderstanding is in the two.

| Person | Work |
|---|---|
| Claude, in the verification sessions | Writes the models. Prepares the result tables without results |
| James | Calculates or approves each expected result with the source document open |
| RTL authors, and their AI sessions | Do not read `test/golden/` |

**Event Unit.** The Hardcaml version ([ADR 0004](../../adr/0004-hardcaml-dual-implementation-of-event-unit.md)) is also RTL. Its author does not read the Event Unit model.

**Result tables** are CSV files in `test/golden/results/`. One row is one small test:

| Column | Example |
|---|---|
| ID and testpoint | `JMP-04`, LANE-01 |
| Instruction and start state | `jmp x-- 5`, PC = 2, X = 0 |
| Expected result | PC = 3, X = 0xFFFFFFFF |
| Source | RP2040 datasheet 3.4.2 |
| Approved by, date | Name of the person |

**Rules**

1. Write the expected result before you run the model. A result that you copy from the model shows only that the model agrees with itself.
2. A row without a source section is not permitted.
3. If a row and the model disagree, read the source again. Record which of the two was wrong.
4. Do not change an approved row without a new approval.

## 5. Build order

We build one block at a time. **A block is complete only when a source that is not our own code confirms it.**

| Step | Block | Confirmed by |
|---|---|---|
| 1 | Frame | Random block order, one planted difference |
| 2 | Expected results for the Lane, approximately 120 rows | RP2040 datasheet |
| 3 | One PIO Lane | Step 2, pioemu |
| 4 | PIO Lane pair | Step 2 |
| 5 | Official PIO programs | Recorded RP2040 run, Judges |
| 6 | **On hold:** audit of the Thread model | Depends on [ADR 0010](../../adr/0010-own-architecture.md) |
| 7 | Pins and Event Unit | Manual timing diagrams, UM10204 |
| 8 | Ethernet receiver and transmitter | IEEE 802.3, TSE `eth10` Judge |
| 9 | **On hold:** Thread block | Depends on ADR 0010 |
| 10 | Chip model | Judges with full Programs |
| 11 | Negative DUTs, Shared Bugs S8 to S10 | Known bugs N1 to N10 |
| 12 | References for the other protocols | Published specifications |
| 13 | Comparison with a real Pico | RP2040 hardware |

**Work that does not wait for the ISA freeze**

| Step | Can start |
|---|---|
| 1, 2, 3 | Now. Step 2 can run together with steps 1 and 3 |
| 4 | Now for two Lanes and the Host. The Thread side of the flags and the Feeder waits for the freeze |
| 5 | After the Lane part of step 4, and after the Judges operate |
| 7 | Pins: after questions 59 and 61. Event Unit: after the freeze |
| 8 | The line, the clock recovery and the transmitter: now. The Thread registers: after the freeze |
| 11, 12 | Step 11 after step 4. Step 12 now |
| 6, 9, 10 | After the freeze |

**Known on Dec 8:** the recording of step 5 is measured, and the 10 bugs of step 11 are confirmed.

## 6. PIO Lane block

The sources are the datasheet and [spec.md section 7](../../spec.md#7-pio-lane).

### 6.1 References

| Reference | Use | Limits |
|---|---|---|
| RP2040 datasheet, chapter 3 | All expected results | [5 unclear points](../../spec.md#712-unclear-points-in-the-datasheet) |
| pioemu `df98f77f0a` | Comparison of random programs | One State Machine. No IRQ and no `OUT EXEC`. Some `MOV` types are missing. `PUSH IFFULL` and `PULL IFEMPTY` ignore the thresholds. `IN` always starts at GPIO 0 |
| Recorded RP2040 run | Cycle counts of one official program | Section 6.2 |
| rp2040js `a4068f7b65` | Comparison of results only | It does not use the clock divider, and delays do not stop the Lane |
| MarcosAsh `pio_check` | Static timing of official PIO programs | Tested by its author, not proved. It needs OCaml |
| Real RP2040 or RP2350 | Final decision on differences | No board is available (open question 42) |

### 6.2 Recorded RP2040 run

We have no Pico. MarcosAsh recorded the official `pio_i2c` program on a real RP2040. The recording has 3 seconds at 24 MHz, and its license is Apache-2.0. We measured it on Dec 8:

| Measurement | Result |
|---|---|
| SCL period, 10,585 values | 31, 32, 40 or 58 PIO cycles |
| Largest distance from a whole number of cycles | 0.13 cycle |
| START hold time, 290 values | 10 cycles, always |

The Lane model must give the same cycle counts. This program uses `OUT EXEC`, side-set on the pin directions, `WAIT PIN`, autopull and delays. pioemu cannot run it.

**Limits.** The recording has one State Machine and one divider value. One PIO cycle has approximately 39 system clocks, so the recording does not show single system clocks. It does not answer the five unclear points. [evidence](../../evidence/README.md) contains the script.

### 6.3 Steps

1. Approve the results for each instruction (LANE-01 to LANE-08).
2. Compare 10,000 random programs for one Lane with pioemu. Use only the functions that pioemu has.
3. Compare the official I²C program with the recording.
4. Run the official `pico-examples` programs without changes. Judges and external bus models check the pins.
5. When a board is available, run the same programs on it, and compare each edge.

**Permitted statement** after step 4: "checked against the RP2040 datasheet, pioemu and one recorded RP2040 run". Do not write "verified against RP2040 hardware" before step 5.

## 7. Thread block

> **On hold.** This section and steps 6 and 9 of the build order describe the old Thread model. [ADR 0010](../../adr/0010-own-architecture.md) stopped the use of Loom for the chip. Do not implement or extend this part.

No external reference exists for the Loom instructions, because the Loom author defined them. We use `loomsim` as the Thread block, but only after an audit.

### 7.1 Limits of loomsim

`loomsim` finds RTL that does not agree with the Loom specification. It is not a source of truth, for these reasons from the Loom records at `bd6dc4d`:

1. **One source.** Two AI sessions wrote the model and the RTL from the same AI-written `SEMANTICS.md`. An error in that file can go into the model and the RTL.
2. **Two Shared Bugs occurred.** A timer tick was lost (bug 3), and an open-drain pin could drive high (bug 5). The specification, the RTL and the model contained each bug.
3. **No recorded bug came from co-simulation.** `docs/BUGS.md` has 13 rows. Other methods found all 13.

Reason 3 is a warning and not a proof. The Loom authors possibly corrected some differences before they recorded them.

A second Thread model is not planned. It can find errors in `loomsim`, but it cannot find errors in the Loom specification.

### 7.2 Audit of loomsim

Do the three steps in this order. Do not change the structure of the code before step 3 is complete.

#### Step 1. Loom test suite

Run the Loom test suite in our environment without changes. Record the number of passed tests and the run times.

**Result on Dec 8:** the software tests of `tools/tests` gave 3,528 passed and 1 skipped in 24 minutes. On the RTL, 219 tests passed and none failed ([list](../../evidence/README.md#loom-rtl-tests)). We do not run the formal proofs on the Loom RTL.

#### Step 2. Source of each rule

Give each section of `SEMANTICS.md` one of these labels:

| Label | Meaning | Action |
|---|---|---|
| **Published** | A published specification gives the result | Compare the section with that specification |
| **Loom** | The Loom authors selected the rule | Examine the rule. Then calculate the expected results manually |
| **Mixed** | The two conditions apply | Do the two actions |

These are the first labels. Confirm them during the audit.

| Section | Label | Check |
|---|---|---|
| 4 Time | Loom | The tick count after *n* clocks is ⌊256*n* ÷ period⌋ |
| 6.1 ALU | Loom | Integer arithmetic with limit values |
| 6.3 Pins | Mixed | I²C (UM10204): no device drives an open-drain line high |
| 6.4 Waits | Loom | Manual timing diagram for each wait, at all four slot phases |
| 6.5 Shared Flags | Loom | Two Threads wait for one flag, and only one Thread continues |
| 6.7 FIFOs | Loom | Comparison with a simple queue |
| 6.9 Shift and CRC | Mixed | Published CRC check values |
| 6.9.1 Encoding and stuffing | Published | USB 2.0 and CAN 2.0 rules |
| 6.10 Deadline pin write | Loom | Manual timing diagram, with integer and fractional ticks |
| 6.11 Data memory | Loom | Comparison with a simple array |
| 6.12 Ethernet serializer | Published | IEEE 802.3 frames, Manchester code and CRC-32 |

The results go into the result tables of section 4.

#### Step 3. Shared Bug test

Mutation tests change only the RTL. They cannot show if we find a bug that is also in the model. For this reason, we do the Shared Bug test:

1. Select a rule, and change it in the model and in the RTL.
2. Run the co-simulation. A pass shows that the change is a Shared Bug.
3. Run all other checks: manual results, Judges, external bus models and formal proofs.
4. Record the check that found the bug. If no check found it, record this result.

| # | Shared Bug | Expected to find it |
|---|---|---|
| S1 | Loom bug 3: a tick between execute and commit is lost | Manual check of `WAITB 3` with a tick period of 41 |
| S2 | Loom bug 5: an open-drain pin can drive high | Monitor for open-drain pins |
| S3 | The tick generator uses `>` as a replacement for `>=` | Tick arithmetic. A UART Judge does not find it, because the rate is correct |
| S4 | Each deadline is one tick late | Manual timing diagram. A UART Judge possibly does not find it |
| S5 | `WAITE` exchanges the rise and fall edges | Manual timing diagram |
| S6 | The CRC register shifts in the incorrect direction | Published CRC check values |
| S7 | CAN adds a stuff bit after 6 equal bits. The correct number is 5 | CAN decoder |
| S8 | Lane: `JMP X--` tests the value after the decrement | pioemu, and a UART Judge |
| S9 | Lane: one cycle fills an empty OSR and uses it | Manual check from the datasheet figure |
| S10 | The Event Unit fires on levels only | I²C Target test |

Do S1 to S7 first, on Loom. Do S8 to S10 when the Lanes and the Event Units are available.

**Pass condition:** a check that does not use a Behavioural Model finds each Shared Bug. If no check finds a bug, add a check and report the result. Put the detection rate in the write-up.

### 7.3 New structure for loomsim

`machine.py` has 1,967 lines. The length is usual for a processor: PicoRV32 has 3,049 lines in one file. The structure is the problem. One class has 1,798 lines, 76 methods and a dispatch function of 244 lines.

Divide the class into these modules: pipeline, timer, waits, bit engine, FIFOs, memory, Host registers and dispatch. The Thread block gets the pins, the Shared Flags and the Lane FIFOs from the shared blocks. It does not keep its own copy.

**Rules**

- Complete step 3 of the audit first.
- Move code without a change in behaviour. Put each change in behaviour in a separate commit.
- Compare the pin and state traces before and after each move. The traces must be identical.
- Keep an unchanged copy of `loomsim` for the Compatibility Build.
- Add the redirect, `LPUSH`, `LPOP`, `LPEEK`, the FIFO status pins and the Fault after the division.

Do not change the structure of the Loom RTL for style. `loom_core.v` has 1,612 lines, which is usual for a core. Change it only for timing, our new functions or a bug.

## 8. Other blocks

Only our specification defines most of these blocks. Their checks are thus weaker than the checks of the PIO Lane. State this in the write-up.

| Block | Source | Independent check | Not confirmed by an external source |
|---|---|---|---|
| Pins | [spec.md section 3.5](../../spec.md#35-pin-owner) | UM10204: an open-drain line is never driven high | Owner codes, owner lock, violation flags |
| Event Unit | [Section 8](../../spec.md#8-event-unit) | UM10204: START and STOP at each bit position | Redirect time, timestamp value |
| Ethernet receiver | [Section 9](../../spec.md#9-ethernet-receiver) | IEEE 802.3 frames from a separate transmitter, CRC-32 | CSR fields |
| Fault | [Section 10.2](../../spec.md#102-missed-deadline) | Manual timing diagrams | All |
| Load Check | [Section 10.3](../../spec.md#103-load-check) | Python `zlib.crc32` | Error bits |
| Host registers of the Lanes | [Section 7.10](../../spec.md#710-host-registers) | Register table of the RP2040 datasheet | Our own registers from 0x180 |

For a block without an external source, use two methods: manual timing diagrams for the model, and formal proofs for the RTL. The proofs come directly from the specification and do not use the model.

**Ethernet transmitter.** It makes frames, Manchester code, jitter and clock error from IEEE 802.3. It must not use code of the receiver model or of the Loom serializer. The TSE `eth10` Judge checks it first.

## 9. Negative DUTs

A test suite that always passes shows nothing. We thus run the PIO Lane tests also on two designs with known bugs. **The tests must fail on them.** A bug that our tests do not find shows a missing test.

We found these bugs on Dec 8 with directed tests. [evidence](../../evidence/README.md) contains the tests and the commands.

| # | Design | Bug | Datasheet | Testpoint that must fail |
|---|---|---|---|---|
| N1 | fpga_pio | `JMP PIN` tests the number of the pin, not its level | 3.4.2 | LANE-01 |
| N2 | fpga_pio | `IN` with an `IN_BASE` other than 0 shifts the pins in the wrong direction | 3.4.4 | LANE-01 |
| N3 | fpga_pio, mini_kraken | `JMP X--` does not decrement when X is 0 | 3.4.2 | LANE-01 |
| N4 | fpga_pio | Autopull with a threshold of 32 sends no data | 3.5.4 | LANE-04 |
| N5 | fpga_pio | Each autopull adds a gap of one clock | 3.5.4.2 | LANE-05 |
| N6 | fpga_pio | `OUT` changes a maximum of 5 pins | 3.4.5 | LANE-01 |
| N7 | fpga_pio | The IRQ flags are not connected | 3.4.9 | LANE-14 |
| N8 | mini_kraken | `JMP !OSRE` is inverted | 3.4.2 | LANE-01 |
| N9 | mini_kraken | `MOV OSR` does not clear the shift count | 3.4.8 | LANE-01 |
| N10 | mini_kraken | One cycle fills an empty OSR and uses it | 3.5.4.2 | LANE-05 |

The 9 tests of mini_kraken pass in its CI, but they do not find these bugs. N10 is the same error as Shared Bug S9.

The two designs have different interfaces. Write one small Adapter for each. Do not correct the bugs.

## 10. TI PRU benchmark

The write-up contains one comparison: the number of clocks from a pin change to the reaction on a different pin.

| Design | Method |
|---|---|
| TI PRU | `TexasInstruments/pru-simulator` at `e9dc9b8a67`. A loop polls the input register and sets an output |
| Thread with an edge wait, Thread with an Event Unit, PIO Lane | Our RTL |

[Workload E](../levels.md#workload-e-reaction) is the full experiment. It runs each method alone and with other work.

**First result, Dec 8.** We ran three small PRU programs at 36 input phases ([evidence](../../evidence/README.md#ti-pru-reaction)):

| PRU program | Clocks |
|---|---|
| Wait for the pin (`WBS`), then set the output | 2 |
| Poll loop, then set the output | 2 |
| Poll loop with 8 instructions of other work | 2–10 |

- The simulator reads the pin without an input synchronizer. Real hardware possibly needs more clocks, so do not publish these values without this limit.
- A PRU operates at 200 MHz or more, so its time in nanoseconds is shorter. Compare the clocks, the range and the need to wait.
- The PRU is a comparison target. It is not a reference for our chip, because it has a different instruction set.

## 11. Missing references

| Reference | Necessary for | Effect if we do not get it |
|---|---|---|
| A Pico or Pico 2 | The five unclear points of the PIO | We write "one recorded RP2040 run". The five points stay our interpretation |
| IEEE 802.3 clauses 7 and 14 | Ethernet receiver and transmitter | We use the values that Loom, TSE and MarcosAsh quote. These are second-hand |
| IEEE 1149.1 | JTAG | The TSE Judge and cocotbext-jtag check each other |
| External bus models for SWD, PS/2, CAN and USB | Protocol order 2 and 4 | We use the Loom bus models only to drive the pins |
| A second SpaceWire or UPDI observer | Unplanned Protocols | Only our own Judge checks the frames |
| More PIO recordings from real hardware | UART, SPI and two State Machines | Only the datasheet and pioemu check these |

A logic analyser is available. It can record a Pico, an AVR board or our chip on the PYNQ-Z1.
