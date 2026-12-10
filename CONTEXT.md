# Protocol Emulator ASIC

A programmable I/O chip for the Jane Street × Tiny Tapeout Protocol Emulator competition. A Host loads Programs, and the Programs make the chip use UART, SPI, I²C and other protocols.

## System

**Host**:
The RP2350 microcontroller on the Tiny Tapeout demo board. It supplies the clock, loads Programs and moves data.
_Avoid_: CPU, MCU, controller (confusion with the protocol Controller)

**Host Port**:
The connection between the chip and the Host. It is not a protocol that the chip emulates.
_Avoid_: config bus, loader, SPI (confusion with the emulated SPI)

**Protocol Pin**:
A chip pin that Programs can read or drive. The Host Port pins and the interrupt pin are not Protocol Pins.
_Avoid_: GPIO, I/O (these words include the Host Port pins)

## Execution

**Thread**:
An execution context that makes decisions: frames, checks and replies. It has its own program counter and registers. Its architecture is not selected (ADR 0010).
_Avoid_: State Machine, core, engine, CPU

**PIO Lane**:
An execution context that runs RP2040 PIO instructions and can act on pins in each clock.
_Avoid_: State Machine (for our chip), channel, engine, "lane" for a TSE lane

**State Machine (SM)**:
The RP2040 name for a PIO execution context. Use it only for the RP2040 or a different PIO design.
_Avoid_: State Machine for a Thread or for our PIO Lane

**Lane Feeder**:
The Thread, or the Host, that the Host permits to exchange data with a PIO Lane.
_Avoid_: lane owner (confusion with Pin Owner), DMA

**Instruction Memory**:
The shared storage of the Threads. It contains their Programs and data.
_Avoid_: imem (in text), ROM, program memory

**Lane Memory**:
The small shared storage of the PIO Lanes. It contains their Programs.
_Avoid_: PIO RAM, Instruction Memory (that is the storage of the Threads)

**Program**:
A sequence of instructions that makes a Thread or a PIO Lane do a protocol role. One protocol can have a Program for each.
_Avoid_: firmware, microcode, script

**Shared Flag**:
A bit that Threads, PIO Lanes and the Host can all see. They use it to signal each other.
_Avoid_: semaphore, IRQ flag (in text about our chip), SFLAG

**Timing Contract**:
The documented and constant clock cost of each instruction, of the input synchronizer and of a Matcher.
_Avoid_: latency spec, timing model

**Fault**:
The state of a Thread that missed a deadline. The Thread stops and releases its pins.
_Avoid_: crash, error, exception

**Load Check**:
The check that prevents the start of a Thread until the loaded Programs are correct.
_Avoid_: signature, certificate, boot check

## Pin reaction

**Event Unit**:
The block of each Thread that monitors Protocol Pins in each clock. When an armed Matcher fires, it redirects the Thread to a vector.
_Avoid_: interrupt controller, IRQ unit

**Matcher**:
One condition in an Event Unit, with its own vector. The condition is a set of steady pin levels and an edge on one pin.
_Avoid_: trigger, comparator, watchpoint

**Edge Timestamp**:
The time of a pin event, which the Event Unit records without the help of the Program.
_Avoid_: capture, event time, stamp

**Pin Owner**:
The Thread, the PIO Lane or the group that the Host permits to drive a Protocol Pin. All Threads and Lanes can read all pins.
_Avoid_: pin priority, pin assignment

## Architecture selection

**Critical Loop**:
One of the five short protocol tasks that each architecture option must do. We count its clocks and its code.
_Avoid_: kernel, benchmark, hot loop

**Helper**:
A small hardware block that does one bit task for a Thread, for example CRC or bit stuffing. For tests, write "test helper".
_Avoid_: accelerator, assist, coprocessor

## Protocols

**Controller**:
The protocol role that starts transfers. If the protocol has a clock, the Controller drives it.
_Avoid_: master

**Target**:
The protocol role that replies to a Controller.
_Avoid_: slave, peripheral, device

**Unplanned Protocol**:
A protocol that no compared design, also ours, was built or tested for.
_Avoid_: new protocol, custom protocol, stretch protocol

**Drawn Protocol**:
A protocol that a public random value selects after the RTL freeze, and for which we have no Program at that time.
_Avoid_: random protocol, held-out protocol, Unplanned Protocol

## Verification

**Verification Level**:
One layer of our tests: Level 1 Instruction (blocks and instructions), Level 2 Protocol (one protocol at the pins) or Level 3 System (the Host, many protocols and an application).
_Avoid_: tier (that word is for the source prompt and the old Candidate selection), stage, ISA level, Pin level, Application level

**Contract Block**:
An RTL block whose behaviour at its ports is defined in the specification. It has its own Bench. The files inside it do not.
_Avoid_: unit, module (a module is one RTL file)

**Bench**:
The complete test setup for one Contract Block, one protocol or one system scenario.
_Avoid_: harness, test environment (the Environment is only a part of a Bench)

**Agent**:
The Sequencer, the Driver and the Monitor for one interface.
_Avoid_: VIP, BFM (for the full Agent), "agent" for an AI session

**Sequencer**:
The part of an Agent that gives planned actions to the Driver, one after the other.
_Avoid_: generator, stimulus

**Driver**:
The part of an Agent that converts an action to signal changes.
_Avoid_: BFM, stimulus

**Monitor**:
The part of an Agent that reads signals and never drives them.
_Avoid_: observer (a second observer is a different decoder, for example sigrok), probe

**Scoreboard**:
The part of a Bench that compares the expected result with the values of the Monitor. In Levels 2 and 3, it uses a Judge.
_Avoid_: checker, Scorecard (that is the comparison of designs)

**Environment**:
The part of a Bench that contains the Agents, the Scoreboard and the coverage.
_Avoid_: setup, framework

**Emulator**:
Our interactive program that runs the chip model, the RTL or a recorded trace and shows the state in a browser. The chip itself is not the Emulator.
_Avoid_: Playground (old name), simulator (that is Verilator or Icarus), demo

**Engine**:
The part of the Emulator that calculates the next clock: Model, RTL, Replay or PRU.
_Avoid_: backend, core

**Market Engine**:
The Python trading system around the chip: exchange, order book, strategy and risk checks.
_Avoid_: trading bot, HFT system

**Fast Path**:
The part of the trading decision that the chip makes alone: read a message, compare it with a limit and send an order.
_Avoid_: strategy (that is in the Market Engine)

**Candidate**:
A design that we examined as a possible start for our chip. Now each Candidate is one reference among many.
_Avoid_: competitor, reference design

**Baseline**:
An old term from ADR 0005. Our chip has no Baseline (ADR 0010). Do not use this term in new text.
_Avoid_: base, template

**Stand-in DUT**:
An open design, without changes, that the bench owner selects to test a bench until our RTL is available. It does not define our chip.
_Avoid_: reference design, mock

**Compatibility Build**:
A removed plan: a version of our chip that could pass the tests of a different design (ADR 0010).
_Avoid_: compatibility mode, debug build

**Negative DUT**:
A design with known bugs on which our tests must fail. It shows that the tests find these bugs.
_Avoid_: bad reference, broken design

**Behavioural Model**:
An executable model of the chip specification that operates clock by clock. Its author does not read the RTL. The Golden Reference has priority over it.
_Avoid_: emulator, simulator (in text), golden model

**Expected Result**:
The result of one small test, which a person calculates from the source document before the Behavioural Model runs.
_Avoid_: golden vector, reference output, snapshot

**Shared Bug**:
An error that is in the specification, the Behavioural Model and the RTL at the same time. A comparison of the model with the RTL cannot find it.
_Avoid_: common-mode failure, spec bug

**Adapter**:
The small layer for each design that loads a Program, runs it and records the pins. It contains no protocol logic.
_Avoid_: wrapper, harness, shim

**Testpoint**:
One planned check in the testplan, with its tests, its Verification Level and its section of the specification.
_Avoid_: test case, requirement

**Judge**:
An independent checker that uses only the pins to decide if a protocol transfer is correct.
_Avoid_: Scoreboard (a Scoreboard can use a Judge), checker, oracle

**Golden Reference**:
The set of published specifications, external models, Judges and recordings of real hardware that measures each design. The authors of a design do not write it, so it does not include our Behavioural Models.
_Avoid_: golden model, ground truth

**Workload**:
A repeatable pattern of pin traffic with a seed. It measures latency, interference and recovery.
_Avoid_: benchmark, test vector, stimulus

**Scorecard**:
The frozen weights and formulas that convert measured results into an estimate of the judges' view. Our chip and each design that we run have measured values. Other designs have self-reported values.
_Avoid_: ranking, leaderboard

**Tick-to-Trade Latency**:
The time from the last bit of a market-data message to the order of the chip. Processing latency ends at the first edge of the order. Total latency ends at the last bit.
_Avoid_: response time, round-trip time

**Oracle**:
An ideal trader without delay. We compare the results of the chip with it.
_Avoid_: ideal model, perfect trader

**Mutation Score**:
The part of all added, non-equivalent bugs that a test suite detects.
_Avoid_: coverage, kill rate
