# Bench organization

This file tells how each bench is built, where its files go, and what it checks. [levels.md](levels.md) tells when a level is complete. [rtl-organization.md](../rtl/rtl-organization.md) gives the ports of each block.

**Status, Dec 8, 2026:** the folders exist. They contain no test code.

**Contents**

1. [Parts of a bench](#1-parts-of-a-bench)
2. [Folders and files](#2-folders-and-files)
3. [Shared agents](#3-shared-agents)
4. [Level 1 benches](#4-level-1-benches)
5. [Level 2 benches](#5-level-2-benches)
6. [Level 3 benches](#6-level-3-benches)
7. [Refactor of the Loom tests](#7-refactor-of-the-loom-tests)
8. [Order, dates and cut order](#8-order-dates-and-cut-order)

## 1. Parts of a bench

Each bench has the same parts. We use pyuvm with cocotb.

```
┌ testbench ─────────────────────────────────────────────────────────────┐
│ ┌ test ─────────────────────────────────────────┐                      │
│ │ ┌ environment ──────────────────────────────┐ │                      │
│ │ │ ┌ scoreboard ───────────────────────────┐ │ │                      │
│ │ │ │ reference ──expected──► compare       │ │ │                      │
│ │ │ │     ▲                      ▲ actual   │ │ │                      │
│ │ │ └─────┼──────────────────────┼──────────┘ │ │                      │
│ │ │       └──────────┬───────────┘            │ │  interface           │
│ │ │ ┌ agent ─────────┴──────────────────────┐ │ │     ┃      ┌───────┐ │
│ │ │ │             monitor ◄─────────────────┼─┼─┼─────┃◄─────┤       │ │
│ │ │ │ sequencer ──► driver ─────────────────┼─┼─┼────►┃─────►│  DUT  │ │
│ │ │ └───────────────────────────────────────┘ │ │     ┃      └───────┘ │
│ │ └───────────────────────────────────────────┘ │                      │
│ └───────────────────────────────────────────────┘                      │
└────────────────────────────────────────────────────────────────────────┘
```

| Part | Function | File |
|---|---|---|
| **Testbench** | Contains the DUT, the clock and the signals | `tb_<name>.sv` |
| **Interface** | The group of signals that one agent uses | `tb_<name>.sv` |
| **Transaction** | One action, for example "push 0x1234" or "UART byte 0x55" | `items.py` |
| **Sequence** | A list of transactions with a purpose and a seed | `sequences.py` |
| **Sequencer** | Gives the transactions to the Driver, one after the other | pyuvm |
| **Driver** | Converts a transaction to signal changes | `test/verif/lib/agents/` |
| **Monitor** | Reads the signals and makes transactions. It never drives a signal | `test/verif/lib/agents/` |
| **Agent** | One Sequencer, one Driver and one Monitor for one interface | `test/verif/lib/agents/` |
| **Scoreboard** | Gets the expected result, and compares it with the Monitor values | `scoreboard.py` |
| **Environment** | Contains the agents, the Scoreboard and the coverage | `env.py` |
| **Test** | Selects the sequences, the seed and the configuration | `test_<name>.py` |

**Rules**

1. The reference gets its inputs from the Monitor, not from the Driver.
2. A Monitor is passive. The same Monitor thus operates in a block bench and in the full chip.
3. A Scoreboard uses our model only through [`predict`](../golden-model/golden-model-organization.md#3-connection-to-a-bench).
4. In Levels 2 and 3, only pin values decide the result.
5. Compare a value only when the port table says that it is valid.
6. Each test prints its seed. The same seed gives the same signals.
7. First run each new bench on the stub. The bench must fail.

**The parts in each level**

| Part | Level 1 | Level 2 | Level 3 |
|---|---|---|---|
| Transaction | Instruction, port write, pin edge | Frame of one protocol | Burst, collision, fault, market message |
| Driver | Driver for the ports of the block | External bus model, and the Adapter | Many Level 2 agents together |
| Monitor | Each port in each clock | Pins | Pins and `HOST_IRQ` |
| Reference | Model block, Expected Results | The sent frames and the published limits | Order book, limits in `spec.md` |
| Compare | Each clock. Stop at the first difference | Judge, then the second observer | Lost data, order, latency, determinism |

## 2. Folders and files

```
src/rtl/<block>/      RTL: top, host, threads, lanes, events, pins, safety, ethernet
test/                 Tiny Tapeout: Makefile, tb.v, test.py
└─ verif/
   ├─ blocks.yaml     map: block, specification, RTL, model, bench, testpoints
   ├─ lib/
   │  ├─ base/        base classes for the agent, Scoreboard, environment and test
   │  ├─ agents/      one folder for each shared agent
   │  ├─ market/      exchange, feed, order book, strategy, risk checks
   │  ├─ scoreboards/ clock-by-clock compare, frame compare, latency
   │  └─ coverage/    covergroup module
   ├─ level1/
   │  ├─ block/<name>/ one folder for each Contract Block
   │  ├─ threads/     refactored Loom tests for unchanged functions
   │  ├─ cosim/       Thread and chip co-simulation
   │  └─ workload_e/
   ├─ level2/         <protocol>/, workload_f, workload_g
   ├─ level3/         host_workflow, concurrent, workload_a, _b, _c, _d, _h, _i, _j
   ├─ adapters/       loom, chip, model, pru, fpga_pio, mini_kraken
   ├─ judges/         TSE Judges, and our Judges for SpaceWire and UPDI
   ├─ testplan/       testplan in Hjson (PER2-66)
   ├─ formal/         properties for each Contract Block
   ├─ mutation/       mcy configuration
   ├─ gate/           gate-level and SDF runs
   └─ viz/            visual tools
golden/               Behavioural Models. CLOSED to RTL authors
emulator/             engines, server and UI
```

A bench folder contains `tb_<name>.sv`, `items.py`, `sequences.py`, `scoreboard.py`, `env.py` and `test_<name>.py`. Add a local `agent.py` only if no shared agent is applicable.

`test/verif/` is open to RTL authors, but `golden/` is not ([reason](../../golden/README.md)). The other files in `test/` are for Tiny Tapeout. They are a small set of pin tests that also run on the netlist.

## 3. Shared agents

An agent that we write for a block operates again in the chip. The columns show where each agent is active (A) or only monitors (M).

| Agent | Transactions | Start point | Block | Level 2 | Level 3 |
|---|---|---|---|---|---|
| `clock_reset` | Clock period, reset at a random clock | Our own code | A | A | A |
| `host_port` | Read or write words, through the 4 SPI pins | Loom `spi_host.py` | A | A | A |
| `pads` | Input levels, pulses, random phase | Loom `rtl_bench.py` | A | M | M |
| `reg_port` | Register read or write (`cfg_*`, `h_*`) | Our own code | A | — | — |
| `fifo_port` | Push, pop, stop | Our own code | A | — | — |
| `flag_port` | Set, clear | Our own code | A | — | — |
| `pin_write` | Level or direction write from one writer | Our own code | A | — | — |
| `thread_slot` | Signals of the stages F, X and W for one Thread | Our own code | A | M | M |
| `lane_trace`, `thread_trace` | One completed or stalled instruction | Loom retire record | M | M | M |
| `uart`, `spi`, `i2c`, `jtag` | Frames and faults | cocotbext packages | — | A | A |
| `usb`, `can`, `swd`, `ps2` | Frames and faults. They only drive | Loom `protomodels` | — | A | A |
| `eth10` | Frames with jitter and clock error | Our transmitter from IEEE 802.3 | A | A | A |
| `spacewire` | Characters and link faults | `spacewire-light-verification` | — | A | — |
| `updi` | Frames | pymcuprog, as an example | — | A | — |
| `signal` | Edges with jitter, drift and pulses. It adds these errors also to other agents | Our own code | A | A | A |
| `market` | ITCH message, order, reply | `lib/market/`, with the `spi` and `uart` agents | — | — | A |

The `eth10` transmitter must not use code from the receiver model. It is thus in `test/verif/lib/agents/eth10/` and not in `golden/`.

In Levels 2 and 3, `thread_slot` and the trace agents give information for debug only. They are not available at gate level.

## 4. Level 1 benches

Each table uses the same rows. "Formal" lists the checks that a proof does better than a simulation.

### lane_sm

| Part | Contents |
|---|---|
| DUT | One PIO Lane |
| Agents | `fifo_port` (TX, RX), `flag_port`, `pads` (input vector), `lane_trace`. A small memory model supplies the instructions |
| Transactions | Program of 1 to 32 words, configuration, pin change, Host instruction |
| Sequences | One instruction for each approved row. Each stall cause. Autopush and autopull thresholds. Wrap. EXEC. Random programs |
| Reference | `results/lane_sm.csv`, then the `lane_sm` model |
| Compare | Pin writes, flags, FIFO signals and the trace ports in each clock |
| Coverage | Instruction × source × destination, stall × delay × side-set, threshold × FIFO level |
| Formal | Shift counts from 0 to 32. A stalled cycle does not change X, Y and PC |
| Testpoints | LANE-01 to 05, 08, 09, 11, 13, 15, 20 |

For LANE-20, the same sequences run on fpga_pio and mini_kraken through their Adapters. They must fail on bugs N1 to N10.

### lane_pair

| Part | Contents |
|---|---|
| DUT | Two Lanes with memory, FIFOs and registers |
| Agents | `reg_port`, `fifo_port` (2), `flag_port`, `pads` (input vector), `lane_trace` (2) |
| Transactions | RP2040 register access in halves, push, pop, program load |
| Sequences | Reset values of each register. Join changes with data in the FIFO. Two dividers with one restart. Load one Lane while the other runs |
| Reference | Register table of the datasheet, then the `lane_pair` model |
| Compare | Register read values, the two Lane traces, FIFO levels |
| Coverage | Register × access type, join setting × FIFO level, divisor |
| Formal | FIFO safety: the level is always from 0 to the depth, and the order of the words does not change |
| Testpoints | LANE-06, 07, 21 |

Also run LANE-21 at gate level, because the FIFO uses latches.

### lane_feeder

| Part | Contents |
|---|---|
| DUT | `lane_feeder` with two simple FIFOs |
| Agents | `thread_slot`, `fifo_port` (Host side and Lane side) |
| Transactions | `LPUSH`, `LPOP`, Host push, Host pop, change of Feeder |
| Sequences | Each Feeder with each Lane. Access from a Thread that is not the Feeder. Full and empty FIFO |
| Reference | A queue for each FIFO, and the rules of spec section 7.7 |
| Compare | Order and value of the words, halves, error pulses |
| Coverage | Feeder × writer × FIFO level |
| Formal | No push into a full FIFO. No access without permission |
| Testpoints | LANE-17. The continuous SPI part of LANE-17 needs the full chip |

### shared_flags

| Part | Contents |
|---|---|
| DUT | `shared_flags` |
| Agents | `flag_port` (Thread, two Lanes, Host) |
| Transactions | Set or clear from one writer |
| Sequences | All combinations of writers for one flag in one clock |
| Reference | The two rules of spec section 3.7, as a table |
| Compare | `flags` and `flags_x` in each clock |
| Coverage | Writer × set or clear, for pairs of writers |
| Formal | The two rules, for all inputs. A proof can replace most of this bench |
| Testpoints | LANE-14. Relative flag numbers are in `lane_sm` |

### evt_unit

| Part | Contents |
|---|---|
| DUT | One Event Unit. The same bench runs on the SystemVerilog and the Hardcaml version |
| Agents | `reg_port`, `pads` (input vector), `thread_slot` |
| Transactions | Matcher setup, pin change, `ARM`, `DISARM`, slot, Thread reset |
| Sequences | I²C START and STOP, level and edge in one clock, pulse of one clock, two Matchers in one clock, fire during `ARM` |
| Reference | Manual timing diagrams, then the `event_unit` model |
| Compare | `redirect`, `vector`, `evt_time` and the three state bits |
| Coverage | Edge type × level result, slot phase × fire clock, pending Matchers |
| Formal | EVT-01, 04 and 05 for all inputs |
| Testpoints | EVT-01, 04, 05, 11 |

### pin_owner with loom_pins

| Part | Contents |
|---|---|
| DUT | `pin_owner`, `loom_pins` and `loom_sync` |
| Agents | `reg_port`, `pin_write` (Threads, staged writes, two Lanes, Fault release), `pads` |
| Transactions | Level or direction write, owner change, run bit change |
| Sequences | Each owner code with each writer. Owner change while the owner runs. Two writers in one clock. Open drain |
| Reference | Owner table of spec section 3.5, then the `pins` model |
| Compare | Pads, output enables, violation flags, lock error |
| Coverage | Owner code × writer × pin type, pairs of writers |
| Formal | LANE-12, SAFE-01 and SAFE-02. An open-drain pin never drives high |
| Testpoints | LANE-12, SAFE-01, SAFE-02 |

### thread_fault

| Part | Contents |
|---|---|
| DUT | `thread_fault` with `pin_owner` |
| Agents | `thread_slot`, `reg_port`, `pin_write` |
| Transactions | Missed deadline of one Thread, reset, idle level |
| Sequences | Fault for each owner code. Two Faults in adjacent clocks. Fault while a different Thread writes its pin |
| Reference | Effect table of spec section 10.2 |
| Compare | Pins, output enables, Fault bits, `st_cancel` |
| Coverage | Thread × owner code × pin type |
| Formal | SAFE-04: no pin of a different owner changes |
| Testpoints | SAFE-04 |

### load_check

| Part | Contents |
|---|---|
| DUT | `load_check` |
| Agents | `reg_port`, and a local agent for memory writes |
| Transactions | `LOAD_BEGIN`, one word, expected CRC, start |
| Sequences | Correct load. One incorrect bit in the address, the data or the CRC. Write after `LOAD_OK`. Start without a load |
| Reference | Python `zlib.crc32` |
| Compare | `load_ok`, `err` |
| Coverage | Position of the incorrect bit, start time |
| Formal | SAFE-08: each Host write clears `LOAD_OK` |
| Testpoints | SAFE-07, SAFE-08 |

### eth_rx

| Part | Contents |
|---|---|
| DUT | Ethernet receiver |
| Agents | `eth10`, and a local agent for the three CSRs |
| Transactions | Frame with length, jitter, clock error, phase and duty cycle. CSR read |
| Sequences | 64 to 1518 bytes at each sample phase. Uniform and two-level jitter. Incorrect CRC. Link pulse. Slow reader |
| Reference | The sent frame and CRC-32. For the clock-by-clock compare, the `eth_rx` model |
| Compare | Words, end word, overflow. Report the lost frames |
| Coverage | Frame length, phase, jitter type, FIFO level |
| Formal | ERX-07: round trip without jitter |
| Testpoints | ERX-01 to 07 |

### host_port

| Part | Contents |
|---|---|
| DUT | `loom_spi_host` with `loom_host_ctl` |
| Agents | `host_port`, `reg_port` as a responder |
| Transactions | Read and write in each address space, with any number of words |
| Sequences | Refactored `test_host` and `test_irq`. SCK at clk/8 and slower. Chip select that rises in a byte. Address space 6 |
| Reference | Loom `HOST_PROTOCOL.md`, and the address map |
| Compare | Read values, commit clock (edge E+4), `HOST_IRQ` |
| Coverage | Address space × access type × number of words, each interrupt cause |
| Formal | `SPI-1*` from Loom |
| Testpoints | `HOST-*`, `SPI-1*`, `IRQ-*` |

### loom_core

| Part | Contents |
|---|---|
| DUT | `loom_core` with its submodules, the Event Units and `shared_flags` |
| Agents | `thread_trace`, `thread_slot` (monitor), `pads` (input vector), `fifo_port`. A memory model supplies the Programs |
| Transactions | Thread Program, pin change, FIFO access, Host debug access |
| Sequences | Random Programs from Loom `loomgen`, with our new instructions. Corner cases E1 to E14, without E10. `WAITD` at the deadline and one tick later |
| Reference | `results/threads.csv`, then the Thread model |
| Compare | Instruction results in each slot, full state after each 500 clocks |
| Coverage | Instruction × Thread × stall, wait result, redirect × active wait, slot phase |
| Formal | `SCHED-*`, `ISO-1`, `WAIT-*` from Loom. EVT-02 and EVT-03 |
| Testpoints | EVT-02, 03, 06, 07, 09, SAFE-03, SAFE-05 |

### loom_imem

| Part | Contents |
|---|---|
| DUT | `loom_imem` with `imem_mbist` and the SRAM model |
| Agents | `reg_port`, and a local agent for the memory port |
| Transactions | Read, write, start of the memory test |
| Sequences | Refactored `test_mem`. Stuck-at, transition and coupling faults in the SRAM model |
| Reference | A simple array. March C− has 10 operations for each word |
| Compare | Read data, test result, number of clocks |
| Coverage | Fault type × address |
| Formal | — |
| Testpoints | `L1-IMEM`, `MBIST-*` |

### Full chip (co-simulation)

| Part | Contents |
|---|---|
| DUT | Full chip |
| Agents | `host_port`, `pads`, `lane_trace` (2), `thread_trace` |
| Transactions | Programs for Threads and Lanes, configuration, Host traffic |
| Sequences | Random Programs with a Feeder, shared flags and different owners. Load one Lane while all other Programs run |
| Reference | Chip model |
| Compare | Pads in each clock, instruction results, full state after each 500 clocks |
| Coverage | Feeder × Lane state, owner code, flag between a Lane and a Thread |
| Testpoints | LANE-10, LANE-16 |

### Workload E: reaction

| Part | Contents |
|---|---|
| DUT | Full chip, Loom, and the TI PRU simulator through the `pru` Adapter |
| Agents | `host_port`, `signal`, `pads` (monitor) |
| Transactions | One pin event with a clock number |
| Sequences | Each clock phase. Random times. 0, 8, 32 and 128 instructions of other work |
| Reference | Limits in spec section 5.2 |
| Compare | Clocks from the input edge to the output edge |
| Coverage | Method × slot phase × amount of other work |
| Testpoints | None of its own. EVT-06 and LANE-10 have the same limits |

### Compatibility Build

The Compatibility Build has its own run of the Loom suite without changes. This run checks EVT-08 and SAFE-09.

## 5. Level 2 benches

All protocols use one environment. A protocol folder adds only its Program list, its sequences and its Judge limits.

```
 protocol sequence ──► protocol agent ──► pins ──► chip with one Program
 Host sequence ──────► Adapter ─────────► Host Port        │
                                                           ▼
 sent frames ──► compare ◄── Judge ◄── pin capture ◄── pads monitor
                    ▲
                    └── second observer: bus model monitor, sigrok
```

| Part | Contents |
|---|---|
| DUT | Full chip, the chip model or the Stand-in DUT, through the [Adapter](methodology.md#2-adapter-contract) |
| Scoreboard | Three inputs: the sent frames, the Judge and the second observer. If the Judge and the observer disagree, a person examines the trace |
| Transmit test | The chip sends. The Judge checks the time and the frame |
| Receive test | The agent sends. The Host reads the data, and the Scoreboard compares the bytes |
| Fault test | The agent adds one fault from [levels.md](levels.md#3-level-2-protocol). The specified result must occur, and the next frame must be correct |

| Folder | Agent | Judge | Second observer | Testpoints |
|---|---|---|---|---|
| `uart` | `uart` | TSE | sigrok | Order 1 |
| `spi` | `spi` | TSE | sigrok | Order 1, and continuous SPI of LANE-17 |
| `i2c` | `i2c` | TSE | sigrok | EVT-10 |
| `pio_examples` | `uart`, `spi`, `i2c`, `pads` | TSE, also for Manchester. For WS2812, sigrok | sigrok, and the recorded RP2040 run for I²C | LANE-18 |
| `usb_ls` | `usb` | TSE | sigrok | SAFE-06 |
| `eth10` | `eth10` | TSE | None | ERX-08 |
| `spacewire` | `spacewire` | Our own | None | Unplanned Protocol |
| `updi` | `updi` | Our own | sigrok UART, frames only | Unplanned Protocol |
| `drawn` | Set after the draw | sigrok | Test from the specification | Drawn Protocols |
| `jtag` | `jtag` | TSE | sigrok | Order 4 |
| `swd`, `ps2`, `can` | Loom models, drive only | TSE | sigrok | Order 4 |

| Workload | Agents | Sequences | Scoreboard |
|---|---|---|---|
| `workload_f` Edge capture | `signal`, `host_port` | Edges with decreasing distance, bursts, trigger before and in a burst | Signal from the recorded times against the sent signal. Each loss must have a flag |
| `workload_g` Margin | The protocol agent with `signal` | One disturbance increases in steps, 10 seeds for each step | Judge result for each step. It stores the first failure |

`pio_examples` runs the official RP2040 programs without changes. The other folders run our own Programs. SAFE-06 applies to all folders: each test also makes sure that no Fault bit is 1.

## 6. Level 3 benches

A Level 3 environment contains many Level 2 agents and one **virtual sequencer**. The virtual sequencer starts sequences on different agents at a given clock.

| Folder | Agents | Virtual sequence | Scoreboard |
|---|---|---|---|
| `host_workflow` | `host_port`, `uart` | Reset, load, configure, loopback, load again | Data, and the pin traces of the other Programs |
| `concurrent` | `host_port`, `uart`, `spi`, `i2c` and one more | Each Program alone, then all together | Each edge on the same clock in the two runs |
| `workload_a` | `host_port`, `spi`, `uart`, `i2c` | Bursts with random gaps | Latency, lost frames, overflow |
| `workload_b` | The same | Four events in one clock window | All frames complete |
| `workload_c` | The same | One fault while the traffic continues | Specified result, or recovery after a reset |
| `workload_d` | `host_port`, `market`, `i2c`, `eth10` (optional) | ITCH messages with bursts and gaps. Feed handler, tick-to-trade and relay modes | Python decision, reference order book, Oracle, Spec |
| `workload_h` | `host_port`, `market` | The seven scenarios in [market-engine.md](market-engine.md#6-workload-h-closed-trading-loop). The exchange is a responder | Inventory at the exchange against the engine, duplicate orders, time of the emergency stop |
| `workload_i` | `pads` | Inputs from a record | Each pin in each clock against the record |
| `workload_j` | `host_port`, `uart`, `spi`, `i2c` | Traffic without the monitor Thread, then with it | Time line of the Thread against the Monitors. Equal pin traces in the two runs |

The scoreboards write the metrics JSON for the [Scorecard](scorecard.md) and for the dashboard.

## 7. Refactor of the Loom tests

The Loom tests always drive the full chip through its pads. Loom thus has no block benches. We keep two copies:

- **Frozen copy:** `third_party/loom` at `bd6dc4d`, without changes. It runs on the Stand-in DUT and on the Compatibility Build (EVT-08, SAFE-09).
- **Refactored tests:** in `test/verif/`, with the parts of section 1. They run on our chip.

| Order | Loom file | New position |
|---|---|---|
| 1 | `spi_host.py` | `lib/agents/host_port/` and `lib/agents/pads/` |
| 1 | `rtl_bench.py` | `adapters/loom/` and `lib/agents/pads/` |
| 2 | `test_cosim.py` (1,439 lines) | `level1/cosim/`: Monitor, sequences, Scoreboard and environment in separate files |
| 2 | `cosim_coverage.py`, `_m2.py`, `_etx.py` | `lib/coverage/` |
| 3 | `test_host.py`, `test_irq.py` | `level1/block/host_port/` |
| 3 | `test_pins.py` | `level1/block/pin_owner/` |
| 3 | `test_fifo.py`, `test_setpd.py`, `test_timing.py`, `test_ctrl.py` | `level1/block/loom_core/` |
| 3 | `test_mem.py` | `level1/block/loom_imem/` and `level1/block/loom_core/` |
| 4 | `test_alu.py`, `test_be.py`, `test_etx.py`, `etx_ref.py` | `level1/threads/`, because these functions do not change |
| 5 | `test_uart.py`, `test_fw.py`, and `tools/tests/test_fw_*.py` for the protocols in our scope | `level2/<protocol>/` |
| — | `test_flops.py`, and the firmware tests of the other protocols | Frozen copy only |

**Procedure for one file**

1. Run the Loom file on the Stand-in DUT. Record the passed tests and the mutants that it finds.
2. Move the signal changes to a Driver, the checks to a Scoreboard, and the cases to sequences.
3. Keep each expected value and its reference to `SEMANTICS.md`. Do not calculate a new value from the RTL.
4. Run the new tests on the Stand-in DUT.
5. Use the same mutants again. **The new tests must find each mutant that the Loom file found.**
6. Change the copied file header: keep the Loom copyright, and write that we changed the file.

## 8. Order, dates and cut order

The dates are proposals. They follow the dates of the [model](../golden-model/golden-model.md#5-build-plan). If the RTL of a block is late, run its bench on the stub and, where possible, on the Stand-in DUT.

| Date | Result |
|---|---|
| Dec 10 | Base classes. `clock_reset`, `host_port` and `pads` operate on the Stand-in DUT. The Loom co-simulation runs without changes |
| Dec 14 | Co-simulation in the new structure (refactor order 2) |
| Dec 16 | `lane_sm`, also on the two Negative DUTs if their Adapters are available |
| Dec 18 | `lane_pair`, `lane_feeder`, `shared_flags`. Record format and market feed |
| Dec 21 | `pin_owner`, `evt_unit` |
| Dec 23 | `loom_core` with our changes, `eth_rx`. Market engine without the chip |
| Dec 27 | Full chip co-simulation, `host_port`, `thread_fault`, `load_check` |
| Dec 30 | Level 2 for protocol orders 1 and 2. Workloads D, E and H on the chip model. First version of the [Emulator](../emulator/emulator.md#9-schedule-and-cut-order) |
| Jan 5 | Workloads F, G and I. Refactor orders 3 and 4, and `loom_imem` |
| Jan 8 | Level 3 on the RTL, also Workload J. Unplanned Protocols |

**Cut order.** If the work is late, remove the items in this order:

1. The refactor of the directed Loom tests (orders 3 and 4). The frozen copy still runs on the Compatibility Build.
2. The block map page and the timing diagrams.
3. The benches of `evt_unit` and `load_check`. Their formal proofs and the chip co-simulation stay.
4. The Compare view of the Emulator, then its RTL engine.
5. Workload J, then Workload G.

Do not remove the benches of the Lanes, the chip co-simulation or Level 2.
