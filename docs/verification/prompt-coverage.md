# Map from tiers to Verification Levels

On Dec 5, 2026, we compared a general "three-tier verification framework" prompt with our plan. This file shows where each part of that prompt is in our documents. The plan of the levels is in [levels.md](levels.md).

We use the word "Level" for a layer of our tests. The word "tier" was also in use for the selection of Candidates.

## Division

| Tier in the prompt | Our Level | Question | Reference | Command |
|---|---|---|---|---|
| Tier 1 | **Level 1 Instruction** | Does each block and each instruction operate correctly in each clock? | Datasheet, Expected Results, Behavioural Models | `make level1` |
| Tier 2 | **Level 2 Protocol** | Does each protocol agree with its specification, also with faults? | Judges, external bus models, sigrok | `make level2`, `make sigrok` |
| Tier 3 | **Level 3 System** | Does the chip operate correctly with the Host, many protocols and an application? | Reference order book, limits in `spec.md` | `make level3` |

## Level 1 Instruction (tier 1)

| Item in the prompt | Our plan |
|---|---|
| Cycle-accurate Python model with the same binary | Threads: the Thread model, with the reference of [golden-model.md section 7](golden-model/golden-model.md#7-thread-block). PIO Lanes: [our own model](golden-model/golden-model.md#6-pio-lane-block) |
| Separate observers for PC, FIFO, GPIO and IRQ | One [Monitor](organization.md#3-shared-agents) for each interface: pins, directions, FIFO levels, stalls, waits, flags and `HOST_IRQ` |
| Comparison of pins, directions, FIFO levels and stalls in each clock | Our co-simulation bench for the Threads and the Lanes. Co-simulation benches of other designs are examples |
| First test with a small toggle or shift Program | The first co-simulation test of our bench. Run it with Verilator |
| Verilator with FST waveforms | Yes. Icarus does the gate-level simulation with SDF |

We add the [Shared Bug test](golden-model/golden-model.md#step-3-shared-bug-test), which is not in the prompt.

## Level 2 Protocol (tier 2)

| Item in the prompt | Our plan |
|---|---|
| UART from 115.2 kbit/s to 3 Mbit/s | Commitment: 9600 to 921600 baud. We measure 3 Mbit/s |
| SPI modes 0–3, to 25 MHz | Commitment: modes 0–3 and the two roles. The limit for a Controller is clk/4, which is 15 MHz |
| I²C at 100 and 400 kHz, with ACK, NACK and stretching | Yes |
| I²C with many Controllers | Stretch: a test in which one Controller loses the arbitration |
| 10BASE-T with a half-bit of 2.5 clocks | Transmit with 3 clocks for each half-bit at 60 MHz. Receive with 12 samples for each bit |
| USB low-speed at 1.5 Mbit/s | Yes, second in the protocol order |
| USB full-speed at 12 Mbit/s | No. At 60 MHz, 5 clocks per bit are not sufficient to receive and decode |
| cocotbext models for UART, SPI and I²C | Yes |
| Bus models for 10BASE-T and USB | Question 27 |
| Bursts with the minimum frame gap | Level 2 for one protocol, Workload C for many |
| A Host that does not read the RX FIFO | Workload C (Level 3) |
| Clock divider jitter | Divider sweep in Level 2, and a clock sweep |
| sigrok decode after each run | Yes, as a second observer. 10BASE-T and SpaceWire have no decoder |

## Level 3 System (tier 3)

| Item in the prompt | Our plan |
|---|---|
| Order book only in the testbench | Yes ([Workload D](../emulator/market-engine.md#5-workload-d-tick-to-trade-and-relay)) |
| ITCH 5.0 bursts: Add Order, Executed, Cancel, Trade | Yes, and also Order Delete |
| ITCH in 10BASE-T frames or SPI bursts | Input through SPI. Relay output through UART or 10BASE-T |
| Essenceia `libitch.so` generates the frames | No. That library only decodes. We generate the frames from its XML layout |
| Reference order book with itch-book | Yes (question 26) |
| A second order book from the recovered bytes | Yes, in relay mode |
| No lost message and no incorrect message | Pass condition of relay mode |
| "FINOS-style" display | FINOS Perspective for the replay page, and the Trading view of the [Emulator](../emulator/emulator.md) |

## Design and deliverables

| Item in the prompt | Our plan |
|---|---|
| RP2040 PIO with 32 instructions, side-set and 24 GPIOs | Partial: 2 PIO Lanes use this architecture. The Thread architecture is not selected (ADR 0010). There are 19 Protocol Pins |
| Clock of 50 MHz | 60 MHz in all corners, with a [fallback](../spec.md#51-clock) |
| Examine the RTL first | We have only [stubs](../rtl/rtl-organization.md). We use the Stand-in DUT |
| Folders `tb/`, `sim/`, `scripts/`, `firmware/` | `test/` for Tiny Tapeout, `isa/programs/`, and [`test/verif/`](organization.md#2-folders-and-files) for our tests |
| Commands `sim_tier1` to `sim_tier3` | The commands in the first table, and `make coverage` and `make dashboard` |
| Report with latency, throughput and coverage | Metrics JSON, Markdown summary and dashboard |
| Python 3.11 or later | The Python version of the IIC-OSIC-TOOLS image |

## Not in the prompt

Our plan also contains these items:

- Rules for a neutral comparison, and Unplanned Protocols.
- Mutation tests, formal time contracts and a memory test.
- Timing corners, and gate-level simulation with SDF.
- Trace comparison for each pull request.
- Latency comparison with an Oracle, and slippage.
