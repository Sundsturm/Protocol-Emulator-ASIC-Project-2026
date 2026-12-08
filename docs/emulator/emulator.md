# Emulator

The Emulator is an interactive program that runs our chip and shows its state. A user loads a Program, connects devices to the pins, and steps forward and back. The same screen can show a trading scenario.

**Status, Dec 8, 2026:** planned. The folder is `emulator/`. A small version is committed for Dec 30.

**Contents**

1. [Purpose](#1-purpose)
2. [Structure](#2-structure)
3. [Engines](#3-engines)
4. [Devices](#4-devices)
5. [Views](#5-views)
6. [Server and messages](#6-server-and-messages)
7. [What we take from the TI simulator](#7-what-we-take-from-the-ti-simulator)
8. [Emulator and tests](#8-emulator-and-tests)
9. [Schedule and cut order](#9-schedule-and-cut-order)

## 1. Purpose

| User | Use |
|---|---|
| Author of a Program | Writes a Program before the RTL is available, and finds timing errors |
| Verification | Shows a failed test clock by clock |
| Judge of the contest | Sees the chip operate in a system without hardware |
| Team | Compares our chip with the TI PRU on the same events |

The chip is a "protocol emulator". In our documents, **Emulator** with a capital letter is always this program, and not the chip.

## 2. Structure

```
 UI in the browser      Chip view · Trading view · Compare view
        │  JSON over WebSocket
 Server (Python)        sessions · run control · step-back · record
        │
        ├── Engine      model │ RTL │ replay │ PRU
        ├── Devices     UART · SPI · I²C · 10BASE-T · signal generator
        └── Market      exchange · order book · strategy · risk checks
                        (test/verif/lib/market/, the same code as Level 3)
```

| Folder | Contents |
|---|---|
| `emulator/engines/` | One file for each engine, and the common interface |
| `emulator/server/` | WebSocket server, sessions, run control |
| `emulator/ui/` | Browser code |

## 3. Engines

All engines have the same calls. The UI thus does not depend on the engine.

| Call | Function |
|---|---|
| `load(programs, setup)` | Loads the Programs and the Host configuration |
| `step(clocks)` | Advances the simulation |
| `run(until)` | Runs to a clock, a breakpoint or an event |
| `back(clocks)` | Goes back to an earlier clock |
| `poke(item, value)` | Changes a pin, a register or a FIFO. The record shows each change |
| `observe()` | Returns the pins, the directions and the visible state |
| `snapshot()`, `restore()` | Saves and restores the full state |

| Engine | Source | Label on the screen | Interactive |
|---|---|---|---|
| **Model** | Chip model in `golden/`, through [`predict`](../golden-model/golden-model-organization.md#3-connection-to-a-bench) | "Model: agreed with RTL at `<SHA>`", or "Model: not compared" | Yes |
| **RTL** | Our RTL in Verilator | "RTL at `<SHA>`" | Yes, but `back` runs again from a snapshot or from the start |
| **Replay** | Recorded RTL or gate-level traces | "Replay, recorded at `<SHA>`" | Forward and back only |
| **PRU** | TI PRU simulator at `e9dc9b8` | "TI PRU simulator" | Yes. Compare view only |

**Labels are mandatory.** Do not show a model as the chip. Co-simulation compares the model with the RTL in each clock, but a [Shared Bug](../golden-model/golden-model.md#step-3-shared-bug-test) can be in the two.

No engine shows metastability or pad timing. Static timing and gate-level simulation check these subjects.

**Closed model.** RTL authors can use the Model engine. They see pins, registers and FIFO values, but not the model code.

## 4. Devices

A device connects to the pins. Each device has these operations, as the TI `DeviceModel` does:

| Operation | Function |
|---|---|
| `tick(clock, pins)` | Gets the pin levels. Returns the pins that the device drives, and their levels |
| `events()` | Decoded frames, for example "0x55 received" |
| `faults()` | Protocol errors that the device found |
| `reset()`, `snapshot()`, `restore()` | State control, also for step-back |

- Open-drain pins use a wired AND. If two devices drive one push-pull pin to different levels, the screen shows a fault.
- The devices use the frame code of the [Level 2 agents](../verification/organization.md#3-shared-agents) where possible.
- The first devices are a UART terminal, an SPI flash, an I²C EEPROM and a signal generator.

## 5. Views

### Chip view

| Panel | Contents |
|---|---|
| Programs | Source text with the current line of each Thread and Lane, breakpoints |
| Threads and Lanes | State, PC, registers, cause of a stall, Feeder |
| Shared parts | FIFO levels, Shared Flags, Pin Owner, Fault and violation flags |
| Timing | Pins in each clock, with decoded frames and instructions below them |
| Devices | Connected devices, their events and faults |

### Trading view

| Panel | Contents |
|---|---|
| Feed | ITCH messages with their type and sequence number. Gaps have a mark |
| Order book | Price levels, best bid and ask |
| Orders | Order, reply and fill, with the latency of each stage |
| Position | Inventory, limits and risk state, emergency stop |
| Latency | Distribution with p50, p95, p99, p99.9 and maximum |

Workloads [D and H](../verification/market-engine.md) supply the data.

### Compare view

[Workload E](../verification/levels.md#workload-e-reaction) runs the same pin events on our chip and on the PRU. The view shows the two time lines and the two latency distributions, in clocks and in nanoseconds.

### Rules for the UI

1. The engine label and the clock number are always visible.
2. Step, step back, run and stop have a button and a key.
3. One selected clock applies to all panels. A click on a frame, an order or an edge selects its clock.
4. Do not use colour alone to show a state.
5. The UI operates in a light and a dark theme, and on a narrow screen.

## 6. Server and messages

The server uses FastAPI and WebSocket. One browser tab has one session. The simulation is a separate process, so a slow engine does not stop the UI.

| Direction | Message | Contents |
|---|---|---|
| UI to server | `load`, `step`, `run`, `stop`, `back`, `poke`, `attach`, `detach` | The calls of sections 3 and 4 |
| Server to UI | `state` | Clock, engine label, changed values only |
| Server to UI | `pins` | Pin changes for a range of clocks |
| Server to UI | `event` | Frame, fault, order, reply, Fault of a Thread |
| Server to UI | `stopped` | Reason: breakpoint, event, end or error |

**Record.** A session can be saved as one file: Programs, setup, seed, pokes and pin trace. The Replay engine and [Workload I](../verification/levels.md#workload-i-replay) read this file.

**Step-back.** The server saves a snapshot after each 1,000 clocks and keeps all inputs. To go back, the engine restores the last snapshot and runs forward again.

## 7. What we take from the TI simulator

The source is [TexasInstruments/pru-simulator](https://github.com/TexasInstruments/pru-simulator) at `e9dc9b8`, BSD-3-Clause. It is a PRU simulator with a browser dashboard.

| Part | Decision |
|---|---|
| WebSocket server, execution actions | Use the pattern |
| `DeviceModel` and `DeviceBus` | Use the contract. We can copy code if we keep the license text |
| Step-back, signal graph, breakpoints, scenarios | Use the function, with our own code |
| PRU core | Use without changes, as the PRU engine |
| Dashboard page (approximately 7,200 lines) | Do not use. It depends on PRU registers and memory, and we want a simpler UI |
| MCP server | Not in the scope |

**Limits of the PRU engine.** The [TI capability list](https://github.com/TexasInstruments/pru-simulator/blob/main/docs/device_capabilities.md) and the README show what is simulated:

| Simulated | Not simulated |
|---|---|
| PRU instructions, direct pins, CRC16/32, MAC, IEP timer, peripheral interface | Interrupt controller, eCAP, UART, 16-bit parallel capture, shift-in, shift-out, Task Manager |

A comparison can thus use only instructions and direct pins. We cannot compare our Event Unit with the PRU Task Manager. The simulator also has [no delay for an input synchronizer](../evidence/README.md#ti-pru-reaction). Give these limits adjacent to each result.

## 8. Emulator and tests

The Emulator shows and explores. **It never decides a pass or fail result.**

- If a user finds an error, save the session. The saved file becomes a Level 3 test.
- If a Level 3 test fails, open its trace in the Replay engine.
- The exchange, the order book and the devices are the same code in the Emulator and in Level 3. An error that is in the shared code can be in the two. For this reason, Level 3 also uses Judges and itch-book.

## 9. Schedule and cut order

| Date | Result |
|---|---|
| Dec 8 | [UI prototype](../../emulator/ui/prototype/index.html) with sample data |
| Dec 18 | Engine interface and server, with one PIO Lane from the model |
| Dec 30 | **Committed:** Model engine, Chip view, UART, SPI and I²C devices, Trading view with Workloads D and H |
| Jan 8 | RTL engine, Replay engine, PRU engine and Compare view |
| Jan 15 | Stretch: Replay in the browser without a server, then the model in Pyodide |

If the work is late, remove the items in this order: model in Pyodide, browser replay, Compare view, RTL engine. Keep the Model engine with the Chip view.

The Emulator must not delay the tape-out. It needs an owner who is not the verification lead ([question 64](../open-questions.md)).
