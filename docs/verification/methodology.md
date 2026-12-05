# Methodology: Deterministic Adversarial Protocol Verification (DAPV)

This turns the ideas in [js-lite/testbench-ideas.md](js-lite/testbench-ideas.md) into a plan that judges three Candidates fairly, then carries over to our own chip.

## 0. Verification levels and scope

The suite has three **Verification Levels**. "Tier" is kept for Candidate selection (Tier 1, Tier 2).

| Level | Question it answers | How | Make target |
|---|---|---|---|
| **ISA level** | Does the RTL execute every instruction exactly like the golden model, every cycle? | Reuse Loom's independent golden model and `test/test_cosim.py` (every-cycle full-state compare). Add a thin observer layer in the style of the rp2040pio-docs emulator, logging pins, pin directions, FIFO levels and stalls per cycle (IRQ if Loom has one) for traces and coverage | `make isa` |
| **Pin level** | Does each protocol meet its spec at the pins, including under faults? | Golden Reference G0–G3 (§1), scenarios (§4), Workloads A/B/C (§6) | `make pin`, `make sigrok` |
| **Application level** | Does a real application work end to end, deterministically, under stress? | Workload D (§6a) | `make app`, `make dashboard` |

**Simulators:** Verilator with FST waveforms is primary, for speed on million-cycle runs. Icarus runs SDF gate-level sim and the determinism cross-check.

**Coverage** (`make coverage`):
- **Functional:** PyVSC, or cocotb-coverage as fallback. Covergroups: opcode × stall × event fire; protocol mode × clock-divider setting; Workload condition × FIFO level. 100% of opcode bins is a gate; cross bins are reported, not gated.
- **Code:** Verilator line and toggle coverage, reported.

**Protocol scope** (decided Dec 5):

| Class | Protocols | Notes |
|---|---|---|
| Committed | UART TX/RX (9600–921600 baud), SPI Controller **and** Target modes 0–3 (SCK ≤ clk/4), I²C Controller and Target 100/400 kHz with stretching | SPI Target was stretch in Phase 1; Loom ships `spi_slave` |
| Stretch | 10BASE-T, USB low-speed, JTAG, SWD, PS/2, CAN, I²C multi-controller arbitration | All use Loom's existing Programs (`tenbaset_link*`, `usb_ls_device`, `jtag_master`, `swd_master`, `ps2_host`, `can_loopback`) |
| Measured, not committed | UART 3 Mbps | About 16.7 cycles per bit at 50 MHz; divider error near the 2% limit |
| Not adopted | USB full-speed 12 Mbps, SPI 25 MHz | Need 2–4 cycles per bit, which breaks the 2-FF input sync and the clk/4 rule |
| Unplanned Protocols | SpaceWire, MIPI RFFE | See §4 |

Loom ships 184 Programs in total. Only the ones listed above are verified by our harness; the rest are labelled "Loom-provided, not re-verified" (open question 29). Priority order is open question 28.

## 1. Golden Reference layers

A Golden Reference must not be written by the people who wrote the design it judges, and it must be cross-checked. It is built in layers:

| Layer | What | Source |
|---|---|---|
| G0 | Protocol specifications | UART (common practice, 8N1), SPI modes 0–3, NXP UM10204 for I²C, ECSS-E-ST-50-12C for SpaceWire, MIPI RFFE spec, plus the specs for each stretch protocol |
| G1 | Third-party bus functional models (BFMs) that drive and observe pins | cocotbext-uart, cocotbext-i2c (Forencich, MIT), cocotbext-spi (schang412, MIT); stretch-protocol BFMs pending (open question 27) |
| G2 | Independent protocol Judges that check timing and framing at the pins | TSE's Judges, re-reviewed line by line against G0 before use; our own thin checker only where TSE has none |
| G3 | Cross-check: every Judge verdict is compared with a second, independent observer, a G1 BFM monitor **and** a sigrok-cli decoder run on the waveform (`make sigrok`; FST converted to VCD). Disagreement is investigated by hand and never auto-scored | sigrok-cli / libsigrokdecode (GPL-3, used as a tool only) |
| ISA golden (RP2040-ISA designs only) | pioemu (Apache-2.0) and the RP2350's real PIO through tt-micropython | Only used for the RP2040-compatibility badge |

The Judges and the Adapter contract are written from G0 **before** the first Adapter (Loom) is built, so the suite is not shaped around one design.

## 2. Neutrality rules

1. Score only at the pins, using third-party BFMs and the Judges. Never read a Candidate's internal signals to decide pass or fail.
2. Adapters are thin (load · run · capture · teardown) and are reviewed by a second person, who checks that the Adapter adds no protocol logic.
3. A repo's own tests are **reported, not scored**.
4. Seeds, tool versions, and the container image are pinned and written into each metrics JSON.
5. Our own suite gets a Mutation Score too: mcy mutants of each Candidate's RTL are run against our suite. A low score means our suite is weak, not that the Candidate is.
6. pioemu and the RP2350 PIO are the ISA golden only for RP2040-ISA designs.

## 3. Adapter contract

Each Candidate gets one FuseSoC `.core` file and one small Python Adapter class. The scenario runner may call only these:

| Call | Does | Must not |
|---|---|---|
| `load(program_name, pin_map)` | Assemble the Candidate's own Program source with its own assembler; load it through the Candidate's **own Host interface at the pins** (no memory backdoor); apply the pin map | Patch RTL or bypass the Host interface |
| `run(cycles \| until=event)` | Release the State Machines and advance the clock | Change timing or inject stimulus |
| `capture()` | Return the pin trace: every Protocol Pin transition with its cycle number | Filter or interpret transitions |
| `teardown()` | Stop, save the waveform (FST), record the SHA and seeds | — |

Stimulus comes only from the BFMs and Workload generators, never from the Adapter. Each Candidate's Programs for the scenarios are written in its own ISA and kept beside its Adapter, with the time spent on each recorded.

## 4. Scenarios (Tier 2)

| Scenario | Purpose | Pass criteria |
|---|---|---|
| **Host workflow** | Reset → load → configure → run UART loopback → hot-reload a different Program into a stopped State Machine while another keeps running | Both Programs work; the running one shows no glitch on its pins |
| **Required matrix** | UART TX+RX 115200; SPI Controller modes 0–3; I²C Controller and Target at 100 and 400 kHz with stretching | Judge checks pass, cross-check agrees |
| **Unplanned Protocols** | **SpaceWire** (data-strobe encoding) and **MIPI RFFE** (2-wire bus with parity and bus park), absent from Loom, TSE and MarcosAsh by grep on Dec 5. SENT and TM1637 were dropped because Loom ships both. Written in each Candidate's ISA under a time-box (proposed 4 hours per protocol per Candidate) | Judge passes within the time-box; otherwise score 0 for that protocol with a note on why |
| **Workloads A/B/C** | See section 6 | See scorecard |
| **mcy on their own suite** | Verification truthfulness | Mutation Score |

## 5. Digital PVT and Monte Carlo analogues

Analog PVT and Monte Carlo do not apply to a synchronous digital design directly. These are the digital equivalents we use:

| Analog idea | Digital analogue | Applies to |
|---|---|---|
| Process / voltage / temperature corners | Static timing at the IHP corners `fast_1p32V_m40C`, `typ_1p20V_25C`, `slow_1p08V_125C` | Candidates: self-reported. Our chip: measured |
| Corner simulation | SDF-annotated gate-level sim (Icarus) at slow and typ, reusing MarcosAsh's `gl_sdf` CI scripts (Apache-2.0) | Baseline after Dec 10, and our chip |
| Monte Carlo mismatch | **Seeded random stress**: many seeds per Workload; report the distribution (p50 / p99 / max), not one run | All Candidates |
| Supply / clock variation | **Clock-ratio sweep**: the same Program at 40, 50 and 60 MHz system clock; UART baud error and I²C timing checked at each | All Candidates |
| Noise | **Input phase sweep**: asynchronous inputs arrive at a random phase against the clock, and glitches shorter than one cycle are injected | All Candidates (Workload C) |
| Power-on variation | Reset asserted at a random cycle mid-transfer; flops not zero-initialised in GL sim | All Candidates (Workload C), GL for our chip |

**Not available:** OpenROAD/LibreLane writes per-corner SDF and runs STA, but it does not simulate. Verilator has no SDF support and Icarus supports only part of SDF. SDF GL results therefore carry a stated accuracy caveat.

## 6. JS-lite Workloads

Taken from the ideas doc, at one size for Tier 2: **1 million system cycles at 50 MHz, 10 seeds each**.

| Workload | Traffic | Measures |
|---|---|---|
| **A: microbursts** | SPI peer sends 1–16-frame bursts with random gaps; UART management traffic and I²C device traffic run at the same time | Completion latency p50/p99/max, inter-frame gap accuracy, missed edges, FIFO overflow, framed-stream loss in parts per million, and **interference**: SPI latency with versus without the UART and I²C traffic |
| **B: collisions** | SPI frame arrives, UART starts transmitting, I²C Target stretches, and another State Machine waits on a pin edge, all in the same cycle window | Max simultaneous protocols passing; whether any State Machine is starved |
| **C: adversarial** | SPI clock at awkward phases; UART start bit near a sampling edge; I²C NACK mid-transfer; over-long stretching; sub-cycle glitches; reset mid-transfer; Host reload while another State Machine runs. **Added Dec 5:** Host stops draining the RX FIFO mid-packet (backpressure); back-to-back frames at each protocol's minimum gap; two I²C Controllers colliding (arbitration loss); clock-divider and fractional-baud sweep | Handled per spec, or clean recovery after reset; never a hang; under backpressure the chip stalls or flags overflow, never corrupts data; the losing I²C Controller backs off cleanly |

The SPI "market-data" peer is a traffic shape, not a claim that exchanges use SPI. SPI SCK is set to each Candidate's documented maximum, capped at clk/4.

**Determinism**: the same seed must give a bit-identical pin trace on 3 runs, and across Icarus and Verilator.

## 6a. Workload D: order-book application (our chip only, not scored)

Workloads A, B and C are generic and apply to every protocol. **Workload D** is the end-to-end application check: it shows A, B and C acting on one specific application, a market-data feed handler that trades. It runs on our chip (Loom-based), and its results feed the dashboard and the write-up.

### What the chip does

Workload D has two modes. Both share the generator, the golden order book and the dashboard.

| Mode | Data path | Pass criterion | Headline metric |
|---|---|---|---|
| **Tick-to-trade** | ITCH in over SPI → chip filters and decides → OUCH order out over UART | Every order matches the golden book's view at its trigger | Processing and total latency |
| **Relay** | ITCH in over SPI → chip retransmits the bytes over UART or 10BASE-T → a BFM recovers them | A second itch-book built from the recovered bytes matches the golden one exactly: zero dropped messages, zero corrupted prices or order IDs | **Max sustainable burst throughput** before FIFO overflow |

### What the chip does (tick-to-trade mode)

1. **Market data in, over SPI:** byte-exact NASDAQ TotalView-ITCH 5.0 messages. The subset is Add Order, Order Delete, Order Cancel, Order Executed and Trade.
2. **Filter:** the Program keeps only chosen stock IDs (stock locate) and checks the sequence for gaps.
3. **Decide:** when a price crosses a threshold set by the Host, the Program sends an order.
4. **Order out, over UART:** a full **OUCH 5.0 Enter Order**. The fixed bytes are stored as immediate-load instructions in Instruction Memory (about 100 of Loom's 512 words), and the price is patched in from a register.
   - **Fallback:** if that does not fit or is too slow, the chip sends a short frame (side, stock ID, price) and the testbench expands it into OUCH using a fixed template. The dashboard then labels every such order **"testbench-expanded"**.

### How A, B and C appear inside D

| Generic Workload | In Workload D |
|---|---|
| A: microbursts | The ITCH feed arrives in seeded bursts with random gaps |
| B: collisions | A UART management link and I²C device traffic run while the feed bursts and orders go out |
| C: adversarial | Sequence gaps, malformed or truncated messages, SPI clock at awkward phases, reset or Host reload mid-burst |

### What the testbench does

- **Generates** ITCH messages from Essenceia's ITCH layout XML, using a small generic Python packer, so no message type is hand-coded.
- **Decodes**, as an independent check, both what was sent and what the chip emits. It calls Essenceia's ITCH and OUCH C libraries through ctypes.
- **Keeps the golden order book with itch-book** (MIT), which rebuilds BBO, L2 and L3 from ITCH 5.0, and replays every chip decision against it. If itch-book cannot update per message in a streaming testbench (open question 26), the fallback is a small Python book built on Essenceia's parsed messages.

### Two latencies, measured at the pins

| Name | From | To | What it shows |
|---|---|---|---|
| **Processing latency** | Last SPI bit of the triggering ITCH message | First edge of the order on UART | Chip decision time; the Timing Contract says this is constant |
| **Total (serialization) latency** | Last SPI bit of the triggering ITCH message | Last bit of the order on UART | What a counterparty sees; dominated by UART speed |

Both are reported as distributions (p50 / p99 / max) per seed and per Workload A/B/C condition.

### Two ideals the chip is compared against

| Ideal | Definition | The gap to it means |
|---|---|---|
| **Oracle** | A zero-latency trader that acts the instant a triggering message ends | The unavoidable cost of wire time plus chip time |
| **Spec** | The chip's own promise: SPI wire time plus Timing Contract cycles plus UART time | Any non-zero gap is a defect or jitter |

### Trading-cost analytics

For every order, the testbench checks the reference book at the moment the order would arrive and records:
- whether it would still fill at the intended price, compared with the Oracle's order;
- the **slippage in ticks**;
- missed and late fills.

These numbers are computed in Python, not on the chip.

### Dashboard

Built on **FINOS Perspective** (Apache-2.0):
- **Replay mode, built first:** the run writes the feed, reference book, chip orders, latencies and the ideal comparisons to files. A static browser page replays them. Deterministic, and published as a CI artifact.
- **Live mode:** cocotb streams the same records to a `perspective-python` server over a WebSocket while the simulation runs.

### Dates

| By | Done |
|---|---|
| Dec 18 | ITCH generator, Essenceia decode, itch-book golden book, replay dashboard, all run against a Python model of the Program |
| Dec 23 | Tick-to-trade and relay (UART) Programs on the transplanted Loom in RTL sim, with both latencies and burst throughput measured |
| Jan 8 | Live streaming, Oracle/Spec comparison and slippage analytics on the dashboard; relay over 10BASE-T if open question 25 allows |

Real-data replay (a slice of a NASDAQ ITCH day file through Essenceia's server library) comes later, for the demo only.

### Playground (interactive front-end, stretch)

The [Playground](playground.md) is the interactive front-end of Workload D. It uses the same scenario peers, generator, order book and metrics, and adds emulator panels (Program and thread positions, FIFOs, pins and timing) next to the trading panel. Every screen is labelled RTL or Model. It is built Jan 8–15 only if the replay dashboard works by Dec 18.

## 7. Mutation testing

- **Tool:** mcy (in IIC-OSIC-TOOLS), with a fixed mutant count and seed per Candidate. Equivalent mutants are removed by mcy's formal equivalence step before scoring.
- **Mutation Score** = detected non-equivalent mutants ÷ total non-equivalent mutants.
- **Two uses:**
  - Their tests on their RTL. This gives the Verification truthfulness axis.
  - Our suite on their RTL. This measures our own suite's strength and is reported only.
- For our own chip, each mutant is tagged with the test or property that caught it, per the ideas doc table: timer off-by-one, FIFO full/empty swap, synchronizer removed, shift-counter off-by-one, arbitration priority, non-owner drives a pin, reset corruption.

## 8. Trace replay and regression (Chromatic-style)

1. A Workload is generated from a fixed seed.
2. `capture()` gives a canonical event list (pin, value, cycle), stored as JSON with a hash. The FST waveform is kept as a CI artifact.
3. The golden trace for each scenario is committed.
4. Every PR re-runs the scenarios and diffs its traces against the golden ones (pyvcd/vcdvcd).
5. A changed trace fails CI until a reviewer approves the new golden trace in the PR. This mirrors Chromatic's approve-the-snapshot model.

## 9. Temporal formal contracts (our chip, after transplant)

These are the five properties from the ideas doc, written as SymbiYosys properties on our chip. Candidates' own sby proofs are only run and counted, not rewritten.

1. **Deadline execution**: a pin transition scheduled for cycle T appears at T + the documented output latency.
2. **Independent execution**: a blocked State Machine never stops another runnable one, except on a stated shared resource.
3. **FIFO safety**: 0 ≤ occupancy ≤ depth.
4. **Pin ownership**: only the Pin Owner changes a pin's value or direction.
5. **Bounded response**: a valid event is serviced within a stated bound, **under stated resource and arbitration assumptions**; the bound is meaningless without them.

Bounded proofs state their depth.

## 10. MBIST and self-test (our chip, after Dec 9)

- **MBIST:** a March C− engine on the SRAM Instruction Memory, started by the Host. The source is TSE's `src/tse_selftest.sv` (Apache-2.0), which already runs March C− on a 512×32 SRAM through the macro's test port; it is adapted to Loom's 512×16 SRAM.
- **How it is verified:** the behavioural SRAM model is wrapped so a test can inject stuck-at, transition and coupling faults. Each injected fault must be flagged and each clean run must pass. A clean run's cycle count is checked against the March C− formula (10 operations × words).
- **Self-test Program:** a loopback Program that drives Protocol Pins and reads them back. It runs in sim with an external loopback model, and on silicon through tt-micropython.
- **Not in scope:** logic BIST (LBIST) and scan.
