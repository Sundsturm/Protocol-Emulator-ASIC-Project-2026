# Coverage of the js-lite ideas

The folder `js-lite/` contains two texts with ideas for the tests. This file shows the position of each idea in our plan. The texts stay without changes.

The texts are suggestions and not sources. Some of their numbers are examples. Use [golden-model.md](golden-model/golden-model.md#1-authority-order) to find the correct source for a value.

## testbench-ideas.md

| Idea | Position | Status |
|---|---|---|
| Market-data bursts through SPI, with UART and I²C | [Workload A](levels.md#workloads-a-b-and-c) | In the plan. The text uses 10 MHz. We use the documented maximum of the DUT |
| 1 to 10 million clocks | Workloads A, B, C | 1 million clocks and 10 seeds. Question 17 decides the size |
| Burst collisions | Workload B | In the plan |
| Adversarial devices | Workload C, and the faults of [Level 2](levels.md#3-level-2-protocol) | In the plan |
| Three reference layers: protocol, instruction, RTL | [golden-model.md](golden-model/golden-model.md#2-golden-reference-layers) | In the plan, with more layers |
| Latency distribution, with jitter | [Workload E](levels.md#workload-e-reaction) and [measurements](levels.md#latency-report) | **Extended:** minimum, mean, p95, p99.9 and jitter |
| Formal time contracts | [methodology.md](methodology.md#5-formal-proofs) | In the plan |
| Mutation tests, with the test that found each mutant | [methodology.md](methodology.md#4-mutation-tests) | In the plan |
| Replay of an event trace, and first difference | [Workload I](levels.md#workload-i-replay) | **New** as a Workload. The trace comparison for pull requests was in the plan |
| The trace as a test for the silicon | Workload I | **New** |
| Comparison of two schedulers with the same workload | Workload E | **New.** We compare a wait, an Event Unit and a Lane, because we do not build a second scheduler |
| Area and timing cost of the better method | [spec.md section 5.4](../spec.md#54-area) | In the plan. Put the two results together in the write-up |
| Gate level and FPGA | [levels.md](levels.md#6-checks-outside-the-levels), question 7 | In the plan |

## testbench-ideas-more.md

| Idea | Position | Status |
|---|---|---|
| Exchange simulator with matching, replies and fills | [market-engine.md](../emulator/market-engine.md#4-python-parts), Workload H | **New** |
| Trading strategy, order book, risk checks | [market-engine.md](../emulator/market-engine.md#4-python-parts) | **New** |
| The strategy is not in the chip | [market-engine.md](../emulator/market-engine.md#2-system) | Accepted. The chip has only the fast path |
| Edge timestamps and event capture | [Workload F](levels.md#workload-f-edge-capture) | **New.** It uses the Edge Timestamp |
| Event FIFO and trigger in the hardware | — | **Not planned.** The chip has one Edge Timestamp for each Thread. The Program supplies the trigger and the queue |
| Feed-handler functions: type, sequence, filter | [Workload D](../emulator/market-engine.md#5-workload-d-tick-to-trade-and-relay), feed handler mode | **Extended** |
| Deterministic replay with faults | Workload I, Workload C | **New** for market data |
| Order after a hardware event | Workload D, tick-to-trade mode | In the plan |
| Observation of many protocols at one time | [Workload J](levels.md#workload-j-observability) | **New** |
| Risk limits, stale data, emergency stop, watchdog | Workload H. The Fault function is the watchdog of a deadline | **New** |
| Lost messages, wrong order, price jumps, late replies, congestion | Workloads C, D and H | **New** for late replies and price jumps |
| Recovery after a sequence gap | Workload H, gap scenario | **New** |
| Dashboard with rates, gaps, FIFO level, p99.9, drops and recovery time | [Measurements](../emulator/market-engine.md#7-measurements), [Emulator](../emulator/emulator.md) | **New** |
| Latency in stages, in clocks and nanoseconds | [market-engine.md](../emulator/market-engine.md#latency) | **New** |
| Do not mix Host time and chip time | market-engine.md, time sources | **New** rule |
| Differential test of model and RTL | [Level 1](levels.md#2-level-1-instruction) co-simulation | In the plan |
| Network interface outside the chip | market-engine.md | Partly. The chip also has 10BASE-T, but the market data uses SPI |
| SoupBinTCP, MoldUDP64, PTP | — | **Not planned.** They are network layers that the chip does not have |
| FPGA feed handler | — | **Not planned.** Python does this work |
| No HFT performance claim | [market-engine.md](../emulator/market-engine.md#1-purpose-and-limits) | Accepted as a rule |
| Jitter and clock variation | [Workload G](levels.md#workload-g-margin) | **New.** The texts name jitter. The sweep to the first failure is our own addition |
