# Verification Levels

We verify the chip in three Verification Levels. This file tells what each level must show, and when it is complete. [organization.md](organization.md) gives the benches. [methodology.md](methodology.md) gives the methods that all levels use.

**Contents**

1. [Overview](#1-overview)
2. [Level 1: Instruction](#2-level-1-instruction)
3. [Level 2: Protocol](#3-level-2-protocol)
4. [Level 3: System](#4-level-3-system)
5. [All Workloads](#5-all-workloads)
6. [Checks outside the levels](#6-checks-outside-the-levels)

## 1. Overview

| Level | Question | Device under test | Correct result comes from | Command |
|---|---|---|---|---|
| **1 Instruction** | Does each block and each instruction operate correctly in each clock? | One Contract Block, then the full chip | Expected Results and Behavioural Models | `make level1` |
| **2 Protocol** | Does each protocol agree with its specification, also with faults? | Full chip with one protocol | Published specifications, through Judges and external bus models | `make level2` |
| **3 System** | Does the chip operate correctly with the Host, many protocols and an application? | Full chip with many Programs. A person can use it in the [Emulator](../emulator/emulator.md) | Reference order book, limits in `spec.md`, trace comparison | `make level3` |

We plan from the system to the blocks, and we test from the blocks to the system:

```
 plan ↓   Level 3   "Four protocols operate together"                        ↑ test
          Level 2   "I²C Target accepts a START in each bit position"
          Level 1   "evt_unit fires if SDA falls while SCL is steady high"
```

**Two important differences**

- Level 1 looks inside the chip. Levels 2 and 3 use only the pins for a pass or fail result.
- A Behavioural Model decides only in Level 1. A Shared Bug can pass Level 1, so Level 2 must not use our model as its reference.

Until our RTL is available, each level runs on the Stand-in DUT. Levels 2 and 3 can also run on the chip model, because the model has the same [Adapter](methodology.md#2-adapter-contract).

## 2. Level 1: Instruction

### Scope

| Part | Contents | Reference |
|---|---|---|
| **Block benches** | 12 Contract Blocks, each one alone ([list](organization.md#4-level-1-benches)) | Expected Results, model block |
| **Thread co-simulation** | Random Thread Programs on `thread_core` | The Thread model ([golden-model.md section 7](golden-model/golden-model.md#7-thread-block)) |
| **Chip co-simulation** | Random Programs for Threads and Lanes together, with Host traffic | Chip model |

The co-simulation compares the pads and the instruction results in each clock. It compares the full state after each 500 clocks.

### Workload E: reaction

One pin changes, and a different pin must react. The same events go to each method:

| Method | Must the Program wait? | Clocks in [spec.md](../spec.md#52-pin-reaction) |
|---|---|---|
| PIO Lane `WAIT`, synchronized | Yes | 4 |
| Thread with a Loom edge wait | Yes | 7–10 |
| Thread with an Event Unit | No | 6–9, maximum 13 |
| TI PRU with a wait or a poll loop | Yes | [2 in the TI simulator](../evidence/README.md#ti-pru-reaction), without an input synchronizer |

1. Apply the event at each clock phase, and after random times.
2. Run each method alone. Then run it with 8, 32 and 128 instructions of other work.
3. Report the [latency](#latency-report), the missed deadlines and the missed events.
4. Add the area of each method from the synthesis report.

This is the main experiment for our architecture. With more work, the latency of a poll loop increases. The latency of an Event Unit must stay in its limit. The TI PRU has a faster clock, so also give nanoseconds.

### Start and end

| Condition | Contents |
|---|---|
| **Start of a block bench** | The ports are accepted. The model block agrees with its approved rows |
| **End of a block bench** | Each testpoint of the block passes. 10,000 random sequences show no difference. The bench fails on the stub |
| **End of Level 1** | All block benches and the chip co-simulation pass. Instruction bins have 100% coverage. Workload E agrees with spec.md section 5.2. A check without a model finds each [Shared Bug](golden-model/golden-model.md#step-3-shared-bug-test) |

## 3. Level 2: Protocol

### Scope

One protocol operates at a time. [spec.md section 4](../spec.md#4-protocol-requirements) gives the rates and the order. [golden-model.md section 2.1](golden-model/golden-model.md#21-references-for-each-protocol) gives the references.

| Order | Protocol | Faults in Level 2 |
|---|---|---|
| 1 | UART TX and RX | Start bit near a sample edge, framing error, parity error, minimum gap, baud error, divider sweep |
| 1 | SPI Controller, SPI Target | Difficult clock phase, chip select that rises in a word, minimum gap |
| 1 | I²C Controller, I²C Target | NACK in a transfer, long clock stretching, START and STOP in each bit position |
| 2 | Low-speed USB device | Incorrect CRC, missing end-of-packet, bit-stuff error |
| 2 | 10BASE-T transmit and receive | Jitter, incorrect CRC, short carrier, full FIFO |
| 3 | SpaceWire, UPDI, two Drawn Protocols | Set with the Program |
| 4 | JTAG, SWD, PS/2, CAN | Parity, acknowledge and stuff errors, as applicable |

**Required matrix.** The [Scorecard](scorecard.md) uses these cells. They are UART at 115200 baud, SPI Controller modes 0–3, I²C Controller and Target at 100 and 400 kHz with stretching, and the Host workflow. The Host workflow is in Level 3.

**Programs of other designs.** Programs of other designs are references only. We test only our own Programs for the protocols in `spec.md`.

| Additional case | Decision |
|---|---|
| Two I²C Controllers that start together | Stretch test. The Controller that loses must release the bus |
| UART at 3 Mbit/s | Measurement only: 20 clocks per bit at 60 MHz, with a divisor of 2.5 |
| USB full-speed, SPI at 25 MHz | Not in the scope. They need 5 and 2.4 clocks per bit |

### Workload F: edge capture

The chip operates as a small logic analyser. The testbench sends a signal that the Program does not know.

| Method | Function | Limit |
|---|---|---|
| **Edge Timestamps** | A Matcher records the time of each edge. The Thread sends the times to the Host | The Thread must run `ARM` again after each edge |
| **Samples** | A PIO Lane reads the pins in each clock. A Thread stores the words | The size of the memory |

- The trigger is a Matcher condition, for example "SDA falls while SCL is high".
- The Host makes the signal again from the times. The Scoreboard compares it with the sent signal.
- Report the shortest distance between two edges without a loss. Make sure that the Program detects each loss.

We have no measured edge rate. [Question 65](../open-questions.md) contains an estimate.

### Workload G: margin

For each protocol, increase one disturbance until the first failure:

| Sweep | Range |
|---|---|
| Jitter of each edge | 0 to one half of a bit |
| Clock error of the external device | 0 to ±10% |
| Pulse length on a data or clock pin | 1 to 10 clocks |
| Phase of the input edge | Each clock phase |

Use 10 seeds for each step. The result is one value for each protocol and sweep, compared with the limit of the protocol specification. **Pass condition:** the chip operates at the specified limit. The distance from that limit to the first failure is a measurement only.

### Unplanned Protocols

SpaceWire and UPDI show the flexibility of the chip. Write each Program in 4 hours or less. If the Judge does not pass in this time, the score is 0 with a reason.

### Drawn Protocols

We selected SpaceWire and UPDI ourselves. A reader can say that we selected easy protocols. The draw prevents this. MarcosAsh uses the same method.

1. Before the RTL freeze, commit the list of protocols and the rule for the draw. Also commit the round number of a public random beacon. The round must be after the freeze.
2. Start with the sigrok decoders. Remove each protocol in our scope and each protocol for which Loom has a Program. Also remove each protocol that does not fit 19 digital pins.
3. After the RTL freeze, calculate the two protocols from the beacon value.
4. Write each Program in 4 hours or less. Do not change the RTL.
5. Test each Program with the sigrok decoder and a test from the published specification.
6. Publish the Program, the time and the result. If a Program fails, publish the failure and its reason.

The result gives no points in the Scorecard.

### Start and end

| Condition | Contents |
|---|---|
| **Start of a protocol** | The Judge agrees with the limits of the published specification. The Program assembles |
| **End of a protocol** | The Judge passes for each mode and rate. The second observer agrees. Each fault in the table has the specified result |
| **End of Level 2** | Protocol orders 1 and 2 are complete. Workload F detects each loss. Workload G passes at the specified limits. No Program causes a Fault at 60 MHz (SAFE-06). A subset passes at gate level |

## 4. Level 3: System

### Scope

| Part | Contents | Pass condition |
|---|---|---|
| **Host workflow** | Reset, load, configure, UART loopback. Then load a different Program while other Programs run | The two Programs operate. The pins of the other Programs do not change. On our chip, a PIO Lane does the load (question 48) |
| **Concurrent protocols** | Four protocols at the same time | Each pin edge occurs on the same clock as when the Program runs alone |
| **Workload A: bursts** | An SPI device sends bursts of 1–16 frames with random gaps. UART and I²C traffic occur at the same time | No missed edge and no FIFO overflow. The p99 latency is in the documented limit |
| **Workload B: collisions** | Four events occur in one clock window. An SPI frame starts, UART transmits, an I²C Target stretches the clock, and a Thread or Lane waits for an edge | No Thread or Lane stops. Report the maximum number of protocols that pass together |
| **Workload C: faults** | See the list below | The design obeys the specification or recovers after a reset. It never stops permanently |
| **Workload D: tick-to-trade and relay** | ITCH messages through SPI, orders through UART ([market-engine.md](../emulator/market-engine.md#5-workload-d-tick-to-trade-and-relay)) | Each order and each recovered message is correct |
| **Workload H: closed trading loop** | The exchange accepts, rejects and fills the orders ([market-engine.md](../emulator/market-engine.md#6-workload-h-closed-trading-loop)) | Each scenario has its specified result |
| **Workload I: replay** | One recorded input on all versions of the chip | No difference at the pins |
| **Workload J: observability** | One Thread monitors the pins of the other Programs | All events are in the report. The other pin traces do not change |

### Workloads A, B and C

Workloads A, B and C have 1 million clocks and 10 seeds each. The clock is 60 MHz for our chip and 50 MHz for the Stand-in DUT.

**Workload A measurements:** latency (p50, p99, maximum), frame gap accuracy, missed edges, FIFO overflow, and lost frames in parts per million. Also measure the SPI latency with and without the other traffic. The SPI "market data" device is a traffic pattern. It does not mean that an exchange uses SPI. The SPI clock is the documented maximum of the DUT, with a limit of clk/4.

**Workload C faults.** Workload C adds the Level 2 faults of one protocol while the other protocols operate. These faults occur only in Level 3:

- Pulses of less than one clock, and a reset in a transfer.
- A Host load while a different Thread or Lane runs.
- A Host that stops its reads of the RX FIFO. The chip must stall or set an overflow flag, and the data must stay correct.
- All protocols with their minimum gap at the same time.

**Determinism.** The same seed must give the same pin trace in 3 runs, and in Icarus and Verilator.

### Workload I: replay

1. Record the inputs, the outputs and the configuration of a run. The record has the format of the [Emulator](../emulator/emulator.md#6-server-and-messages).
2. Apply the same inputs at the same clocks to a different version: model, RTL, gate level or a later commit.
3. Compare the pins in each clock. Show the first difference with the [first-difference report](tooling.md#visual-tools).
4. Report lost events, additional events and the change of each latency.

The inputs must not depend on the outputs during a replay. For Workload H, the record thus also contains the replies of the exchange. After tape-out, the same records test the silicon. A real board has an asynchronous clock, so compare the frames there and not the clocks.

### Workload J: observability

Each Thread can read all pins. One Thread monitors UART, SPI and I²C while the other Threads and the Lanes run them.

- The Thread reports the start and the end of each transfer with a time. The Host puts the events of all protocols in one time line.
- First run the protocols without the monitor Thread. Then run them with it. **Each pin edge must be on the same clock.**
- Compare the time line with the Monitors of the testbench. Report missed events and the largest time error.

### Emulator in Level 3

The [Emulator](../emulator/emulator.md) is the interactive form of Level 3. It uses the same devices, exchange and records as the tests.

| | Level 3 tests | Emulator |
|---|---|---|
| Purpose | Decide pass or fail | Show and explore |
| Start | `make level3`, with seeds | A person, in the browser |
| Device under test | RTL, chip model | Chip model, RTL, replay, TI PRU |
| Result | Metrics, traces, coverage | Display, and a saved session that can become a test |

### Start and end

| Condition | Contents |
|---|---|
| **Start of Level 3** | The protocols of the scenario passed Level 2 on the same build |
| **End of Level 3** | The Host workflow, the concurrent protocols and Workloads A, B and C pass with all seeds. Workloads D, H, I and J pass on the RTL. The determinism check passes |

## 5. All Workloads

A Workload is a repeatable pattern of pin traffic with a seed. Each Workload belongs to one level. The letters do not give an order.

| Workload | Level | Question | Runs on |
|---|---|---|---|
| **E** Reaction | 1 | How constant is the reaction to one pin event? | Our chip, TI PRU simulator, other designs that the owner selects |
| **F** Edge capture | 2 | Can the chip record an unknown signal? | Our chip |
| **G** Margin | 2 | How much jitter, drift and noise does each protocol permit? | Our chip, other designs that the owner selects |
| **A** Bursts | 3 | Does traffic on one protocol change the latency of a different one? | Our chip, other designs that the owner selects |
| **B** Collisions | 3 | How many protocols operate when all events occur together? | Our chip, other designs that the owner selects |
| **C** Faults | 3 | Does the chip recover from each fault? | Our chip, other designs that the owner selects |
| **D** Tick-to-trade and relay | 3 | Is the latency of the fast path constant, and is each order correct? | Our chip |
| **H** Closed trading loop | 3 | Does the full system stay correct when the exchange answers? | Our chip |
| **I** Replay | 3 | Do all versions of the chip behave the same with one recorded input? | Model, RTL, gate level, later silicon |
| **J** Observability | 3 | Can one Thread monitor the other protocols without a change to them? | Our chip |

The [Scorecard](scorecard.md) uses only Workloads A, B and C. Its formulas do not change.

### Latency report

Each Workload that measures latency uses the same report:

- Minimum, mean, p50, p95, p99, p99.9, maximum and jitter. Jitter is the maximum minus the minimum.
- Clocks and nanoseconds, with the clock frequency.
- The number of samples and the seeds. Report p99.9 only with 10,000 samples or more.
- The largest difference from the Timing Contract. This value is more important than the mean.

## 6. Checks outside the levels

These methods test the design or the tests from a different direction. [methodology.md](methodology.md) gives the details.

| Method | Adds |
|---|---|
| Formal proofs | All inputs to a given depth, for Contract Blocks and time contracts |
| Mutation tests | A measurement of the tests in Levels 1 to 3 |
| Gate-level simulation | Subsets of Level 1 and Level 2 on the netlist, also with SDF |
| Static timing | All corners |
| Negative DUTs | Proof that the Lane tests find known bugs |
