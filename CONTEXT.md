# Protocol Emulator ASIC

A programmable I/O chip for the Jane Street × Tiny Tapeout Protocol Emulator competition. A Host loads Programs that make the chip speak UART, SPI, I²C and protocols it was never designed for.

## System

**Host**:
The RP2350 microcontroller on the Tiny Tapeout demo board that clocks the chip, loads Programs and moves data.
_Avoid_: CPU, MCU, controller (collides with protocol Controller)

**Host Port**:
The chip's dedicated link to the Host, used for loading, configuration, data and debug. It is not a protocol the chip emulates.
_Avoid_: config bus, loader, SPI (ambiguous with the emulated SPI)

**Protocol Pin**:
A chip pin that Programs may read or drive; every pin not reserved for the Host Port or the IRQ line.
_Avoid_: GPIO, I/O (too broad: includes Host Port pins)

## Execution

**State Machine (SM)**:
One independent execution context with its own program counter and registers. Several share one Instruction Memory.
_Avoid_: core, engine, thread, CPU

**Instruction Memory**:
The storage shared by all State Machines that holds the loaded Programs.
_Avoid_: imem (in prose), ROM, program memory

**Program**:
A sequence of instructions loaded by the Host that makes a State Machine perform a protocol role.
_Avoid_: firmware, microcode, script

**Timing Contract**:
The documented, fixed cycle cost of every instruction, of input synchronization and of a Matcher firing. Programs rely on it for protocol timing.
_Avoid_: latency spec, timing model

## Pin reaction

**Event Unit**:
The per-State-Machine block that watches Protocol Pins and redirects that State Machine to a vector when an armed Matcher fires.
_Avoid_: interrupt controller, IRQ unit

**Matcher**:
One armed condition inside an Event Unit — steady levels on chosen pins plus an edge on one pin — with its own vector. Each State Machine has two.
_Avoid_: trigger, comparator, watchpoint

**Pin Owner**:
The single State Machine the Host has allowed to drive a given Protocol Pin. Any State Machine may read any pin.
_Avoid_: pin priority, pin assignment

## Protocols

**Controller**:
The protocol role that initiates transfers and drives the clock where the protocol has one.
_Avoid_: master

**Target**:
The protocol role that responds to a Controller.
_Avoid_: slave, peripheral, device

**Unplanned Protocol**:
A protocol that none of the judged designs, ours included, was built or tested for. Writing a Program for it shows post-fabrication flexibility.
_Avoid_: new protocol, custom protocol, stretch protocol

## Verification

**Verification Level**:
One layer of our verification suite: the ISA level (instruction-by-instruction equivalence with a golden model), the Pin level (protocol behaviour at the pins), or the Application level (an end-to-end application under stress).
_Avoid_: tier (reserved for the steps of choosing a Baseline), stage

**Playground**:
An interactive end-to-end simulator of our chip that shows its internal state and a trading scenario side by side. Every view is labelled as either the RTL or the golden model.
_Avoid_: emulator (in prose), sandbox, demo

**Candidate**:
An existing open design that is judged as a possible starting point for our chip.
_Avoid_: competitor, reference design

**Baseline**:
The one Candidate chosen to be transplanted into this repo. Our changes are described as deltas on it.
_Avoid_: base, fork, template

**Adapter**:
The thin per-Candidate layer that loads a Program, runs it, captures the pin trace and tears down. It holds no protocol logic.
_Avoid_: wrapper, harness, shim

**Judge**:
An independent checker that decides from pin activity alone whether a protocol transfer meets its specification.
_Avoid_: scoreboard (in prose), checker, oracle

**Golden Reference**:
The layered, cross-checked set of specifications, third-party models and Judges that every design is measured against. No layer is written by the authors of the design it judges.
_Avoid_: golden model, ground truth

**Workload**:
A seeded, repeatable pattern of pin traffic applied to a design to measure latency, interference and recovery.
_Avoid_: benchmark, test vector, stimulus

**Scorecard**:
The pre-registered weights and formulas that turn measured results into two views: how competition judges would see a design, and how fit it is as a Baseline.
_Avoid_: ranking, leaderboard

**Tick-to-Trade Latency**:
The time from the last bit of a triggering market-data message entering the chip to the chip's order leaving it. It has two named parts: processing latency (to the first edge of the order) and total latency (to the last bit of the order).
_Avoid_: response time, round-trip time

**Oracle**:
An idealised zero-latency participant that acts the instant a triggering message ends. The chip's results are compared against it and against the chip's own Timing Contract.
_Avoid_: ideal model, perfect trader

**Mutation Score**:
The fraction of deliberately injected, non-equivalent bugs that a test suite detects.
_Avoid_: coverage, kill rate
