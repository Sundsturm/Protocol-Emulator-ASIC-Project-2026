# Chip specification

This file is the only specification of the chip. It contains the architecture, the requirements and the contract of each new block.

**Status, Dec 8, 2026:** proposed design. No block of our own is built. The Threads are on hold until the decision in [ADR 0010](adr/0010-own-architecture.md). The RTL and ISA owners must review sections 7 to 10 before the ISA freeze.

[CONTEXT.md](../CONTEXT.md) defines the capitalised terms. [architecture.html](architecture.html) shows the design as an interactive page. If the page and this file differ, this file is correct.

**Contents**

1. [Sources](#1-sources)
2. [Contest limits](#2-contest-limits)
3. [Architecture](#3-architecture)
4. [Protocol requirements](#4-protocol-requirements)
5. [System requirements](#5-system-requirements)
6. [Blocks from Loom](#6-blocks-from-loom)
7. [PIO Lane](#7-pio-lane)
8. [Event Unit](#8-event-unit)
9. [Ethernet receiver](#9-ethernet-receiver)
10. [Safety functions](#10-safety-functions)
11. [Gaps in the Loom specification](#11-gaps-in-the-loom-specification)
12. [Comparison](#12-comparison)
13. [Testpoints](#13-testpoints)
14. [Sign-off](#14-sign-off)

## 1. Sources

The Thread architecture is not selected. [ADR 0010](adr/0010-own-architecture.md) stopped the use of Loom for the chip, and [architecture-options.md](architecture-options.md) compares the options.

**On hold:** each row below that names Loom, and the Thread rows. These rows describe the old design, with Loom at `bd6dc4d`. Do not implement them. Sections 7 (PIO Lane) and 9.1 to 9.2 (receiver line and clock) do not depend on the Threads.

If two sources disagree, use the authority order in [golden-model.md](verification/golden-model/golden-model.md#1-authority-order).

| Subject | Normative source |
|---|---|
| Protocols at the pins | The published protocol specifications |
| PIO Lane | RP2040 datasheet RP-008371-DS-2, chapter 3 ("DS" in this file), then section 7 |
| Event Unit, Pin Owner, Lane Feeder, safety functions | This file |
| Ethernet receiver | IEEE 802.3 clause 14 for the line, then section 9 |
| Threads, waits, FIFOs, bit engines, Ethernet serializer | Loom `docs/SEMANTICS.md` |
| Thread instructions and encodings | [isa/threads.yaml](../isa/threads.yaml): Loom 0.5.0 (64 instructions) and 5 new instructions ([isa.md](isa/isa.md)) |
| Host Port | Loom `docs/HOST_PROTOCOL.md`, plus section 7.10 |
| Module ports | Loom `docs/INTERFACES.md` |
| Edge cases from the Loom build | Loom `docs/spec-questions/*.md` (12 logs) |
| Loom check IDs, which start our testplan | Loom `docs/VERIFICATION.md` |
| Tested Loom rates | Loom `firmware/README.md` |

Loom also has a Behavioural Model, `tools/loomsim`. It is not a source of truth. `tools/loomisa` is the code generator for the instruction set.

## 2. Contest limits

Sources: the [Jane Street page](https://blog.janestreet.com/protocol-emulator-asic-competition/) and the [Tiny Tapeout page](https://tinytapeout.com/competitions/jane-street-tt-protocol-emulator/).

| Subject | Limit |
|---|---|
| Deadline | Jan 18, 2027, 11:59 pm AoE |
| Process | IHP 130 nm SG13 CMOS5L, March 2027 shuttle |
| Area | 8x4 tiles maximum, approximately 1.0 mm². Use approximately 1,000 cells per tile as a budget |
| Pins | 8 inputs, 8 outputs, 8 bidirectional pins, clock and reset. Digital only |
| Board voltage | 3.3 V. Pull-up resistors go on a Pmod |
| Clock | No target. The RP2350 supplies the clock, and 60 MHz is confirmed |
| Pads | Estimates only: approximately 10 ns round trip, and 66 MHz maximum output rate. TSE estimates a worst case of 24 ns ([section 7.8](#78-spi-at-4-clocks-per-bit)) |
| Power | The design loses its state when the board deselects it. The Host must then load the Programs again |
| Reset | Flip-flops do not start at 0. Use `rst_n` |
| SRAM | IHP macros are permitted |
| CI time | GitHub stops a job after 6 hours. Local hardening is permitted ([section 5.5](#55-build-time)) |

**Protocols.** The contest tells entrants to start with UART, SPI and I²C. It gives no fixed speed. Good targets are common UART rates, SPI modes 0–3, and I²C at 100 and 400 kHz. Low-speed USB and 10 Mbit Ethernet are stretch goals. The contest also names JTAG, SWD, PS/2 and CAN.

**Judgement.** There are no fixed weights. The judges look at these subjects in this order:

1. Flexibility: can the chip run protocols that it was not designed for?
2. The protocols shown.
3. Unique functions of the architecture.
4. The design and verification method.

The write-up has a large effect on the result. The organisers plan to make approximately four designs.

**Deliverables**

- A public repository with RTL, tests, and a GDS and precheck that pass.
- Documents for the architecture and the instruction set.
- An assembler and an example Program for each protocol.
- A verification write-up that also tells how we used AI tools.

## 3. Architecture

### 3.1 Concept

Jane Street names the RP2040 PIO and the TI PRU as inspiration. We combine the two ideas.

- **PIO Lanes** move bits. They can change pins in each clock, and they run RP2040 programs.
- **Threads** make decisions. They have an ALU, branches and memory. They build frames and calculate CRCs.
- **Event Units** redirect a Thread when a pin pattern occurs. The Thread does not have to wait for the pattern.
- **The Host** loads Programs. It also selects the owner of each pin and the Feeder of each Lane.
- **Safety functions** protect the bus. A bad load does not start, and a Thread that misses a deadline releases its pins.

### 3.2 Block diagram

```
              Host (RP2350)
                   │ SPI, SCK ≤ clk/8        ▲ HOST_IRQ
                   ▼                         │
        ┌───────────────────────────────────────────────┐
        │ Host Port: load, configure, data, debug       │
        └──┬──────────────┬──────────────────┬──────────┘
           ▼              ▼                  ▼
   Instruction Memory   Thread FIFOs      Lane Memory
     512×16 SRAM          4×16               32×16
           │              │                  │
   ┌───────▼──────────────▼───┐  Feeder  ┌───▼──────────────────┐
   │ 4 Threads (Loom)         │◄────────►│ 2 PIO Lanes (new)    │
   │  ALU, timers, waits,     │ 4×32     │  RP2040 PIO ISA      │
   │  bit engines, CRC        │ FIFOs    │  1 instruction/clock │
   │  Event Unit each (new)   │          │                      │
   └───────┬──────────────────┘          └───┬──────────────────┘
           │        ▲  Shared Flags (8)  ▲   │
           │        └────────────────────┘   │
           │   ┌── Ethernet serializer (Loom)│
           ▼   ▼   and receiver (new)        ▼
        ┌───────────────────────────────────────────────┐
        │ Pin Owner · open drain · synchronizers        │
        └───────────────────────────────────────────────┘
          19 Protocol Pins (8 bidirectional, 5 in, 6 out)
```

### 3.3 Main values

| Item | Threads | PIO Lanes |
|---|---|---|
| Quantity | 4, on one shared pipeline | 2, independent |
| Instruction rate, each | 1 in 4 clocks (15 MIPS at 60 MHz) | 1 in each clock |
| Data width | 16 bits | 32 bits |
| Program storage | Instruction Memory, 512 × 16 SRAM | Lane Memory, 32 × 16 latches |
| FIFOs, each | 4 × 16 in each direction | 4 × 32 in each direction, or 8 × 32 in one |
| Rate control | Tick timer, 16.8 bits | Clock divider, 16.8 bits |
| Pin reaction | Waits and the Event Unit | `WAIT` and `JMP PIN` |
| Edge time | Timestamp in the Event Unit, exact to one tick | Cycle counts |
| Input synchronizer | Always used | Used, with a bypass for each pin |
| Load a Program while other Programs run | No. All Threads must stop | Yes |

The chip has one clock domain. The Host Port samples SCK and does not use it as a clock.

### 3.4 Pins

| Pad | Use | Pin number |
|---|---|---|
| `uio[7:0]` | Bidirectional Protocol Pins, with open drain | 0–7 |
| `ui[3:0]`, `ui[7]` | Input Protocol Pins | 8–11, 12 |
| `uo[5:0]` | Output Protocol Pins | 16–21 |
| `ui[4]`, `ui[5]`, `ui[6]`, `uo[7]` | Host Port: CS_n, SCK, MOSI, MISO | — |
| `uo[6]` | `HOST_IRQ` | — |

Pin numbers 13 and 14 give the status of the Ethernet serializer. The serializer drives `uo[1:0]` while it is busy. The Ethernet receiver reads `ui[0]` (pin number 8), and pin number 15 gives its status. Put I²C lines on the bidirectional pins.

**FIFO status.** Pin numbers 22 to 27 give the status of FIFOs to a Thread:

| Number | Name | 1 means |
|---|---|---|
| 22, 24 | `L0_TX_NF`, `L1_TX_NF` | The TX FIFO of Lane 0 or 1 has space |
| 23, 25 | `L0_RX_NE`, `L1_RX_NE` | The RX FIFO of Lane 0 or 1 contains a word |
| 26 | `OUTQ_NF` | The output FIFO of this Thread has space |
| 27 | `INQ_NE` | The input FIFO of this Thread contains a word |

- `JP` tests a FIFO in one slot and does not stall. `WAITP` waits for a FIFO, with a timeout.
- Only `JP` and `WAITP` see these numbers. For all other instructions and for Lanes, they read 0.
- A write to these numbers has no effect. Numbers 28 to 31 read 0.

### 3.5 Pin Owner

The Host gives each output-capable pin an owner. A write from a different Thread or Lane has no effect. All Threads and Lanes can read all pins ([ADR 0002](adr/0002-host-assigned-pin-ownership.md)).

Each owner field has 4 bits:

| Code | Owner |
|---|---|
| 0–3 | Thread 0–3 |
| 4, 5 | Lane 0, Lane 1 |
| 6 | The two Lanes together. If they write at the same time, Lane 1 wins, as on the RP2040 |
| 7 | All Threads together. The last write wins, as on Loom |
| 8 | No owner. This is the reset value |
| 9–15 | Reserved. They operate as code 8 |

Code 6 is necessary because some RP2040 programs share a pin between two State Machines. Code 7 is necessary for the Loom CAN Program. Thread 0 sends the frame, and Thread 1 sends the ACK on the same pin.

**Owner lock.** The Host cannot change the owner of a pin while the present owner runs. The chip ignores the write and sets an error bit. For codes 6 and 7, the lock is active while one of the owners runs.

**Violation flags.** Each Thread and each Lane has one violation flag. The flag becomes 1 if a write tries to change the level or the direction of a pin that the writer does not own. The pin does not change. The flag stays 1 until the Host clears it, and it can cause `HOST_IRQ`. A write to an input-only pin does not set the flag.

### 3.6 Lane Feeder

The Host gives each Lane one Feeder. Only the Feeder can write to the TX FIFO and read from the RX FIFO of that Lane.

| Feeder | Use | Limit |
|---|---|---|
| A Thread | Full-speed data, CRC, frames, fast replies | One slot in 4 clocks |
| The Host | An RP2040 program without a Thread | 7.5 Mbit/s at 60 MHz, before the command overhead |

A Thread is fast enough for SPI at full speed. At 4 clocks per bit, a 16-bit word takes 64 clocks, which is 16 slots. One write and one read use 2 slots.

### 3.7 Shared Flags

Threads, Lanes and the Host use 8 Shared Flags to signal each other. The RP2040 IRQ flags and the Loom `SFLAGS` are one register.

The loader must prevent the use of one flag by two Programs that are not related. The Loom proof of Thread isolation needs this rule as an assumption.

**Simultaneous changes (proposal, open question 56).** In Loom, only one Thread acts in each clock. A Lane and a Thread can change one flag in the same clock. Use these rules:

1. Between Threads and Lanes, set wins over clear. This is the RP2040 rule.
2. The Host changes only the flags that no Thread and no Lane changes in that clock. This is the Loom rule.

## 4. Protocol requirements

If there is not sufficient time, remove protocols from the highest order number first.

| Order | Protocol | Runs on | Target | At 60 MHz | Loom Program, tested at 50 MHz |
|---|---|---|---|---|---|
| 1 | UART TX, RX | Lane | 8 clocks per bit | 7.5 Mbaud | `uart_tx_fifo` 1.5625 Mbaud, `uart_rx` 781 kbaud |
| 1 | SPI Controller, modes 0–3 | Lane | 4 clocks per bit | 15 MHz | `spi_master` 781 kHz |
| 1 | SPI Target, modes 0–3 | Thread | 128 clocks per bit | 469 kHz | `spi_slave` 390 kHz |
| 1 | I²C Controller | Thread | 100 and 400 kHz | 400 kHz | `i2c_master` 100 and 390.6 kHz |
| 1 | I²C Target, with clock stretching | Thread and Event Unit | 100 and 400 kHz | 400 kHz | `i2c_slave_eeprom` 100 and 400 kHz |
| 2 | Low-speed USB device | Thread | 1.5 Mbit/s | 40 clocks per bit | `usb_ls_device` 1.5 Mbit/s |
| 2 | 10BASE-T transmit | Ethernet serializer and Thread | 10 Mbit/s | 3 clocks per half-bit | `eth_tx`, for a 40 MHz clock |
| 2 | 10BASE-T receive | Ethernet receiver and Thread | 10 Mbit/s | 12 samples per bit | None at `bd6dc4d` |
| 3 | Two Drawn Protocols | Set after the draw | Set after the draw | — | Not known |
| 3 | SpaceWire | Lane and Thread | Set with the Program | — | None |
| 3 | UPDI, the one-wire AVR interface | Thread and Event Unit | Set with the Program | — | None |
| 4 | JTAG, SWD | Thread | 64 clocks per bit | 938 kHz | `jtag_master`, `swd_master` 781 kHz |
| 4 | PS/2 host | Thread | 10–16.7 kHz | 16.7 kHz | `ps2_host` 10 and 16.7 kHz |
| 4 | CAN | Thread | 125 and 500 kbit/s | 500 kbit/s | `can_loopback` 125 and 500 kbit/s |

No rate in the target column is tested on our chip. A Thread must use the same number of clocks per bit as the Loom Program, or fewer. If a Lane does not operate, the Loom Program is the backup.

**More requirements**

- UART: 9600 to 921600 baud, with a rate error of 2% or less. The Program sets the data bits, parity and stop bits.
- SPI Controller: MSB or LSB first, 1 to 32 bits in each word.
- I²C: 7-bit addresses, ACK and NACK, repeated START.
- Four protocols at the same time: each pin edge occurs on the same clock as when the Program runs alone. The Loom test is `test_fw_four_at_once`.
- Manchester at 12 clocks per bit on a Lane (5 Mbit/s at 60 MHz) is an RP2040 compatibility example.

**Not in the commitment**

- SPI Target on a Lane is possible. We must measure its rate.
- I²C 10-bit addresses and Fast-mode Plus are not in the scope.

**Drawn Protocols.** We selected SpaceWire and UPDI ourselves. After the RTL freeze, a public random value selects two more protocols that sigrok can decode. We publish the method before the draw. We publish all results, also the failures. [levels.md](verification/levels.md#drawn-protocols) gives the procedure.

**Workload D.** Market data enters through SPI Target. At 390 kHz, a 36-byte ITCH Add Order takes approximately 0.75 ms. The latency measurement starts at the last bit, so it does not include this time.

## 5. System requirements

### 5.1 Clock

The chip must close timing at **60 MHz in all corners** ([ADR 0007](adr/0007-60-mhz-all-corners.md)). The fallback is 40 MHz in all corners and 60 MHz in the typical corner. We decide this before the RTL freeze.

**Cut order, if the chip must be smaller:**

1. Remove the Ethernet receiver.
2. Change to the fallback clock.
3. Remove the Event Units.
4. Remove the second PIO Lane.
5. Remove the last PIO Lane.

The receiver needs 60 MHz. It is the first item, so it does not need a 40 MHz version.

In the fallback, low-speed USB and CAN at 500 kbit/s do not fit at 40 MHz. Their Programs need a minimum of 49.5 MHz and 50 MHz.

### 5.2 Pin reaction

The values are clocks from the edge that first samples a pin change to the earliest change of an output pin.

| Method | Clocks | Must the Program wait for the pin? |
|---|---|---|
| Lane `WAIT`, synchronizer bypassed | 2 | Yes |
| Lane `WAIT`, synchronized | 4 | Yes |
| Thread with Event Unit | 6–9, maximum 13 during a memory access | **No** |
| Thread with Loom edge wait | 7–10 | Yes |

We measured the Loom value on `loomsim` at all four slot phases. The other values come from this specification.

The Event Unit is only 1 clock faster than a wait. Its advantage is that the Thread can do other work. It also samples the pins in each clock, and Loom `WAITE` samples them in each fourth clock.

### 5.3 Other targets

| Target | Value | Measurement |
|---|---|---|
| Continuous SPI from a Thread | 4 clocks per bit, with no gap between 16-bit words | Level 2, `LANE-17` |
| Host FIFO throughput | Measure at SCK = clk/8 (7.5 MHz), in words per second | Level 3, Workload A |
| `HOST_IRQ` delay | Measure from the cause to the pin, in clocks | Level 1 |
| Determinism | The same seed gives the same pin trace on the two simulators | All levels |
| Workload D | Constant processing latency for each message | [market-engine.md](emulator/market-engine.md#5-workload-d-tick-to-trade-and-relay) |

### 5.4 Area

The last complete Loom build uses **48.3%** of the 8x4 area. This value comes from the sign-off file of the build (`19a5513`), not from the Loom documents.

We synthesised blocks of other designs with Yosys and the IHP cell library. One point is 1% of the area in the sign-off file, which is approximately 12,100 µm². The low value is the synthesis result. The high value adds 39%, which is the increase that an earlier Loom build had after layout.

| Addition | Source of the value | Added points |
|---|---|---|
| 2 Lanes with flip-flops | fpga_pio with 2 State Machines, 227,000 µm² | 19–26 |
| Latches for Lane Memory and FIFOs | 1,024 bits, with the cell areas from TSE | −3 to −4 |
| Event Units | Estimate from 360 flip-flops | 2–4 |
| Edge timestamps | Estimate from 64 flip-flops | 0.5 |
| Ethernet receiver | MarcosAsh `frame_rx`, 13,000 µm², and an estimate for the FIFO | 1.5–2.5 |
| Safety functions | Estimate | 0.7–1.2 |

The estimated total is **69–78%**. The compared contest design with the highest utilisation is MarcosAsh at 66.6%. Our total is thus a risk.

- fpga_pio is only a stand-in. It does not have all functions of our Lane, and it has unnecessary registers for 32 pins.
- One Lane uses 11–15 points. The fourth item in the cut order thus saves 8–11 points.

**Latches.** Lane Memory and the Lane FIFOs use latches. TSE measured 27.6 µm² for a latch bit and 71.2 µm² for a flip-flop.

- **Lane Memory:** only the Host writes it. A write can take 3 clocks. The write signals come from flip-flops, as in TSE.
- **Lane FIFOs:** a word must be available in the next clock (section 7.7). Each FIFO has one write register, and a clock gate opens one row of latches. AstraPIO uses this structure.
- If the trial shows a timing or gate-level problem, use flip-flops for the FIFOs only.

The trial synthesis replaces these estimates with values for our own RTL.

### 5.5 Build time

The last two Loom builds used 5 h 09 min and 5 h 18 min of the 6-hour GitHub limit. TSE used 2 h 12 min with a similar area. The wires are the cause: Loom has 2.9 m of wire, and TSE has 1.5 m.

Our chip adds blocks to Loom. A build on GitHub is thus possibly too long. Use this order:

1. GitHub, if the build completes in 5 hours or less.
2. The IIC-OSIC-TOOLS image on a local computer.
3. A university server.

Make a trial build in step 2, also if GitHub is sufficient. The local flow must have the same LibreLane and PDK versions as the Tiny Tapeout action.

## 6. Blocks from Loom

> **On hold.** This section describes the old Threads. [ADR 0010](adr/0010-own-architecture.md) stopped the use of Loom for the chip. Do not implement or extend this part.

Section numbers refer to the Loom documents at `bd6dc4d`. "SEM" is `SEMANTICS.md`, "ARCH" is `ARCHITECTURE.md` and "HOST" is `HOST_PROTOCOL.md`. Testpoint prefixes that start with L are Loom check IDs. The column "Level" gives the [Verification Level](verification/levels.md). [rtl-organization.md](rtl/rtl-organization.md) gives the RTL files and ports.

| Block | Function and behaviour | Source | Our change | Level | Testpoints |
|---|---|---|---|---|---|
| `tt_um_loom`, `loom_top` | Connects the pads and selects the user of the Instruction Memory port. `CAPS` shows the build options | ARCH §3, §14 | Top name, `info.yaml` | 1, 3 | `TOP-*` |
| `loom_sync` | Two flip-flops on each input | ARCH §7, SEM §6.3 | Adds a bypass path for Lanes only | 1, formal | `L1-PINS`, `PIN-*` |
| `loom_spi_host` | SPI mode 0, MSB first, SCK ≤ clk/8. Keep CS low for 4 clocks before the first edge and after the last. If CS rises in a byte, the block ignores that byte | HOST, ARCH §10 | None | 1, 3, formal | `L1-SPI`, `SPI-1*` |
| `loom_host_ctl` | Command byte, 16-bit address, 16-bit words, automatic address increment. A read has one dummy byte. A write commits at edge E+4 | HOST, SEM §7 | Adds address space 6 for Lanes, the Pin Owner, Feeder and Matcher registers, and the Load Check | 1, 3 | `HOST-*` |
| `loom_core` | 4-Thread pipeline with the stages F, D, X and W. Thread state changes only in its own W stage | SEM §1–3, §5 | Event Unit redirect in F. Fault on a missed deadline. Timing changes for 60 MHz | 1, formal | `L2-*`, `SCHED-*`, `ISO-1`, `EVT-*` |
| `loom_decode` | Generated from `isa/threads.yaml`. A reserved word operates as `NOP` and sets `BADOP` | `isa/threads.yaml` | Adds `ARM`, `DISARM` and Lane FIFO access. Bits 2:0 of `CSRR` and `CSRW` must be 0 | 1, formal | `L0-GEN`, `ISA-*` |
| `loom_regfile` | 8 registers of 16 bits for each Thread | ARCH §14 | None | 1 | `L1-REGF` |
| `loom_alu` | 16-bit ALU, shifter, `REV`, `PAR`, `SWAP` | SEM §6.1 | None | 1 | `L1-ALU`, `L2-DIR` |
| `loom_timer` | Fractional tick for each Thread. The mean period is exact to one clock | SEM §4, §6.4 | None | 1, formal | `L1-TIMER-*`, `TIMER-*` |
| Waits | `WAITD`, `WAITP`, `WAITE`, `WAITS`, `WAITB`, `DLY`. The condition or the timeout ends a wait, never the two together | SEM §6.4 | A redirect stops a wait that is not complete | 1, formal | `WAIT-*`, `L2-COV` |
| Deadline pin write | `SETP pin, v, D` changes the pin on the exact deadline clock | SEM §6.10 | None | 1, 2 | `L2-DEADLINE` |
| `loom_fifo` | `PUSH` stalls on a full FIFO, and `POP` stalls on an empty FIFO | SEM §6.7 | Depth 8 if Workload D needs it (open question 20) | 1, formal | `L1-FIFO`, `FIFO-*` |
| `SFLAGS`, `HOST_IRQ` | `WAITS` waits for a flag and clears it in one operation. `HOST_IRQ` is the OR of the enabled causes | SEM §6.5, §6.8 | One register for Threads and Lanes | 1 | `IRQ-*` |
| `loom_be` | Bit engine for each Thread: shift, CRC, NRZI, Manchester, USB and CAN bit stuffing. The automatic mode is not built | SEM §6.9, §6.9.1 | None | 1, 2 | `L1-BE-*` |
| `loom_etx` | 10BASE-T transmit serializer with CRC-32 | SEM §6.12 | None | 1, 2, formal | `ETX-*` |
| `loom_pins` | Pin numbers, pin groups and output enables. An open-drain pin never drives high | SEM §6.3, ARCH §3.1 | Pin Owner, Lane writes, inversion | 1, formal | `L1-PINS`, `PIN-*` |
| `loom_imem` | 512 × 16 SRAM with one port. A read takes 1 clock. The Host can write only when all Threads are stopped | SEM §6.11, ARCH §12 | March C− memory test, from TSE | 1 | `L1-IMEM`, `MBIST-*` |

**New blocks**

| Block | Contract | Level | Testpoints |
|---|---|---|---|
| PIO Lanes and Lane Memory | Section 7 | 1, 2, formal | `LANE-*` |
| Lane Feeder | Sections 3.6 and 7.7 | 1, 2 | `LANE-17` |
| Event Units | Section 8 | 1, 2, formal | `EVT-*` |
| Pin Owner | Section 3.5 | 1, formal | `LANE-12`, `SAFE-*` |
| Ethernet receiver | Section 9 | 1, 2, formal | `ERX-*` |
| Safety functions | Section 10 | 1, 2, formal | `SAFE-*` |

**Compatibility Build.** The build parameter `LOOM_COMPAT` removes Pin Owner and all safety functions, and gives the Loom values of `CAPS` and `VERSION`. The complete Loom test suite must pass on this build without changes. We do not submit this build.

## 7. PIO Lane

A PIO Lane behaves as an RP2040 State Machine, with the deviations in section 7.11 ([ADR 0006](adr/0006-pio-lanes-beside-loom-threads.md)). The datasheet is normative. If this section disagrees with the datasheet and section 7.11 does not list the difference, this section is incorrect.

The author of the model and the author of the RTL use only the datasheet and this file. Neither author reads the code of the other. Put questions in [open-questions.md](open-questions.md), and then put the answers in this file.

### 7.1 Configuration

| Item | Value | DS |
|---|---|---|
| Lanes | 2, with the numbers 0 and 1 | 3.1 |
| Lane Memory | 32 × 16 bits, with one read port for each Lane | 3.2.7 |
| Registers | X, Y, ISR and OSR have 32 bits. PC has 5 bits | 3.2.3 |
| Shift counters | Input and output, 0 to 32, with saturation | 3.2.3.3 |
| FIFOs | TX and RX, 4 × 32 each. The two can join as one FIFO of 8 | 3.5.3 |
| Clock divider | 16-bit integer and 8-bit fraction | 3.5.5 |
| Flags | The 8 Shared Flags | 3.2.6 |
| Instructions | PIO version 0: JMP, WAIT, IN, OUT, PUSH, PULL, MOV, IRQ, SET | 3.4 |

The RP2350 additions (PIO version 1) are not in the scope.

### 7.2 Time

- A **clock** is a period of the system clock. A **machine cycle** is a clock in which the divider enables the Lane.
- Each instruction takes one machine cycle and its delay, unless it stalls (DS 3.2.2).
- An instruction in clock *n* reads the Lane state from the start of clock *n*. Its results are visible from clock *n*+1.
- The delay starts after the instruction completes. If the instruction stalls, the delay starts after the stall (DS 3.2.4).
- Side-set occurs in the first machine cycle of the instruction, also when the instruction stalls (DS 3.5.1).

| Pin path | Rule |
|---|---|
| Output | A write in clock *n* changes the pin at the edge that ends clock *n* |
| Input, synchronized | An instruction in clock *n* sees the pad 2 edges before the start of clock *n* |
| Input, bypassed | An instruction in clock *n* sees the pad at the edge that starts clock *n* |

A Lane thus sees its own output after 4 clocks with the synchronizer, and after 2 clocks with the bypass (DS 3.5.6.1). The RTL can divide the registers differently if these three rules stay true.

### 7.3 Instructions

DS 3.4.2 to 3.4.10 give the encodings and operations. Make sure that these details are correct:

| Instruction | Rule |
|---|---|
| JMP | `X--` and `Y--` always decrement. The test uses the value before the decrement. The delay applies to taken and not-taken jumps |
| JMP `!OSRE` | Compares the output shift count with `PULL_THRESH`. It does not compare the count with 32 |
| WAIT | `GPIO` uses the absolute pin number. `PIN` adds `IN_BASE`, modulo 32. `WAIT 1 IRQ` clears the flag when it completes |
| IN | Uses the least significant bits of the source. A count of 0 means 32. The shift direction does not change the bit order |
| OUT | Writes 0 to the unused upper bits. `OUT ISR` also sets the input shift count. `OUT EXEC` ignores its own delay |
| PUSH | If the FIFO is full, a non-blocking PUSH clears the ISR and sets `RXSTALL` |
| PULL | If the FIFO is empty, a non-blocking PULL copies X to the OSR. With autopull, PULL has no effect while the OSR is full |
| MOV | `MOV ISR` and `MOV OSR` clear the related shift count. `MOV EXEC` ignores its own delay. `STATUS` is all ones or all zeros |
| IRQ | With `WAIT`, the Lane stops until the flag is clear. If one clock sets and clears a flag, the flag is set |
| SET | `SET X` and `SET Y` clear the upper 27 bits |

The datasheet does not define reserved encodings. Our Lane runs them as a one-cycle no-op and sets an error bit.

### 7.4 Program counter

After each instruction from Lane Memory (DS 3.5.2):

1. If the instruction is a taken JMP, `OUT PC` or `MOV PC`, go to the target.
2. If the PC is equal to `WRAP_TOP`, go to `WRAP_BOTTOM`.
3. If neither condition is true, add 1 to the PC, modulo 32.

An instruction from EXEC or from the Host does not increment the PC.

### 7.5 Autopush and autopull

The pseudocode in DS 3.5.4.1 and 3.5.4.2 is normative. We add one rule: a stalled machine cycle does not change a shift register or a counter. Autopull is the exception, because it can fill the OSR during a stall.

- One cycle can shift out the last bits and fill the OSR again.
- One cycle cannot fill an empty OSR and also use it. `OUT` with an empty OSR stalls for one cycle or more.
- Autopull can fill the OSR in each cycle that is not an `OUT`.
- With autopull, the result of `MOV` from the OSR is undefined. Tests must not use it.

### 7.6 Clock divider

- The divisor is `INT` + `FRAC`/256, from 1 to 65536. If `INT` is 0, the divisor is 65536 and `FRAC` must be 0.
- A period has `INT` clocks. When the sum of `FRAC` goes past 256, that period has one more clock (DS 3.5.5).
- The divider also operates while the Lane is disabled. `CLKDIV_RESTART` sets its phase to 0.
- If one Host write restarts two dividers with equal divisors, the two Lanes stay synchronized.

### 7.7 Pins, flags and FIFOs

**Pins**

- Lanes use the pin numbers in section 3.4. Pin ranges continue from 31 to 0, as on the RP2040.
- A level write to an input pin has no effect. A direction write to an output pin has no effect.
- A number without a pin reads 0.
- The Host can invert the output level and the output enable of each Lane pin. The official SPI and I²C examples need these inversions.
- The Host can bypass the synchronizer for each input pin. The bypass is off after reset. Use it only for inputs that follow a clock from our chip.

**Flags**

- A relative flag number adds the Lane number to the two low bits, modulo 4 (DS 3.4.9).

**FIFOs**

- If a Thread or the Host is not the Feeder, the Lane ignores its access and sets an error bit.
- A word that enters a FIFO in clock *n* is available from clock *n*+1.
- A change of Feeder keeps the FIFO data. A change of the join setting deletes the data (DS 3.5.3).
- A Thread stalls on a full TX FIFO or an empty RX FIFO, as it does on its own FIFOs.

**Data between a 16-bit Thread and a 32-bit Lane**

| Instruction | Proposed encoding | Effect |
|---|---|---|
| `LPUSH ra, rb, l` | `1110 0010 laaa 0bbb` | Writes one word to the TX FIFO of Lane `l`. Bits 31:16 are `ra`, and bits 15:0 are `rb` |
| `LPOP rd, l, h` | `1110 0011 lddd 000h` | Removes a word from the RX FIFO of Lane `l`. If `h` is 0, `rd` gets bits 15:0. If `h` is 1, `rd` gets bits 31:16 |
| `LPEEK rd, l, h` | `1110 0011 lddd 001h` | The same as `LPOP`, but the word stays in the FIFO |

- Each instruction takes one slot if it does not stall.
- **16-bit data:** use `LPUSH r0, r0, l`. The RP2040 also copies narrow writes into the two halves. The official SPI and I²C drivers use this function, so their programs operate with the two shift directions.
- **32-bit data:** use `LPUSH` with two registers. To read 32 bits, use `LPEEK` for one half and then `LPOP` for the other half. The official WS2812 program needs 24 bits in one word.
- **A Thread that is not the Feeder** does not stall. `LPOP` and `LPEEK` write 0.
- To avoid a stall, test the FIFO status first ([section 3.4](#34-pins)).

### 7.8 SPI at 4 clocks per bit

This is the official program for mode 0:

```
out pins, 1  side 0 [1]   ; clocks 0, 1: SCK low, new MOSI bit
in  pins, 1  side 1 [1]   ; clocks 2, 3: SCK high, sample MISO
```

| Edge | Event |
|---|---|
| 1 (end of clock 0) | SCK falls, and the device starts to change MISO |
| 2 (start of clock 2) | The Lane samples MISO, with the bypass on |
| 3 (end of clock 2) | SCK rises |
| 5 (end of clock 4) | SCK falls again, 4 clocks after edge 1 |

**This program needs the bypass.** With the synchronizer, the Lane samples MISO at edge 0 and reads the previous bit.

**The time for the external device is short.** One clock at 60 MHz is 16.7 ns. Two estimates are available for the delay of the pads and the multiplexer, and no silicon confirms them:

- Tiny Tapeout: approximately 10 ns round trip.
- TSE: a maximum of 19.7 ns for an output and 4.5 ns for an input, thus 24.2 ns in the worst case.

With the TSE value, the official program fails at 60 MHz also with a device that has no delay. We plan four Programs with 4 clocks per bit:

| Program | From SCK fall to sample | Time for the device, 10 ns pads | Time for the device, 24.2 ns pads | Bypass | Use |
|---|---|---|---|---|---|
| Official | 1 clock, 16.7 ns | 6.7 ns | None | Yes | Shows the compatibility |
| Relaxed: `out side 0 [1]`, `nop side 1`, `in side 1` | 2 clocks, 33.3 ns | 23.3 ns | 9.1 ns | Yes | Devices with a short delay |
| Late: `out side 0`, `in side 0`, `nop side 1 [1]` | 2 clocks, 33.3 ns | 23.3 ns | 9.1 ns | **No** | A chip without the bypass |
| Previous bit: the official instructions, with the synchronizer on | 3 clocks, 50 ns | 40 ns | 25.8 ns | **No** | **Real devices** |

In the last two Programs, each `in` reads the previous bit. A frame thus needs one more sample, and the Feeder discards the first one. The "previous bit" Program samples at edge 0. The previous SCK fall was at edge −3.

Modes 2 and 3 use the same Programs with an inverted SCK. The official program for CPHA = 1 also has a limit of one clock. Its relaxed version is not written.

### 7.9 UART at 8 clocks per bit

In the official transmitter, a data bit has two instructions. `out pins, 1` takes 1 clock, and `jmp x-- bitloop [6]` takes 7 clocks. The start bit and the stop bit also take 8 clocks.

For 115200 baud at 60 MHz, the divisor is 65 + 27/256. The rate error is less than 0.01%.

### 7.10 Host registers

Proposal: use address space 6 of the Host Port. Loom does not use this space. The register at RP2040 byte offset *B* (DS 3.7) has two word addresses:

- Address *B*/2 contains bits 15:0.
- Address *B*/2 + 1 contains bits 31:16.

Rules:

- A write to the low half keeps the value. A write to the high half commits the 32 bits in one clock.
- `SMx_INSTR` (0x0D8, 0x0F0) and the Lane Memory registers (0x048–0x0C4) have 16 bits. They commit on the low half.
- In a FIFO transfer of many words, the address alternates between the two halves.
- The registers of State Machines 2 and 3 read 0 and ignore writes.
- Our own registers start at byte offset 0x180.
- RP2040 register values stay the same, so values from the Pico SDK are applicable.

The Host can write Lane Memory while Lanes and Threads operate. It can thus load one Lane and not stop the other Programs.

**Reset values:** the Lanes are disabled and the PC is 0. The input shift count is 0 and the output shift count is 32. The FIFOs are empty, and bypass and inversion are off. Reset does not clear Lane Memory. DS 3.7 gives the other reset values.

### 7.11 Deviations from the RP2040

This list must be complete. A difference that is not in this list is a defect.

| # | RP2040 | Our chip | Effect on programs |
|---|---|---|---|
| D1 | 4 State Machines in a block | 2 Lanes | A program that needs 3 or more does not fit |
| D2 | 30 GPIOs, each in two directions | 19 pins: 8 bidirectional, 5 in, 6 out | Change the pin numbers and the `WAIT GPIO` operands |
| D3 | The State Machine with the highest number wins a pin | Pin Owner. Code 6 gives the RP2040 rule | None after the Host sets the owners |
| D4 | Registers on a 32-bit bus | 16-bit halves through the Host Port | Host code only |
| D5 | A CPU or DMA fills the FIFOs | The Lane Feeder. There is no DMA | Host code or a Thread Program |
| D6 | The GPIO logic sets the inversion | Lane registers set the inversion | Host code only |
| D7 | Only the PIO block uses the flags | Threads share the flags | Use different flag numbers |
| D8 | Reserved encodings are undefined | No-op and an error bit | None for valid programs |
| D9 | Lane Memory is write-only | The Host can also read it | None |
| D10 | Flags 0–3 and FIFO status drive two interrupt lines | One `HOST_IRQ` with a mask | Host code only |
| D11 | Pull resistors, drive strength and Schmitt inputs are adjustable | Not available | Put pull-up resistors on the Pmod |

### 7.12 Unclear points in the datasheet

We selected an interpretation for each point. Only a real RP2040 or RP2350 can confirm it (open question 42).

| # | Question | Our interpretation |
|---|---|---|
| U1 | If `IN` stalls on autopush, which cycle supplies the pin values? | The cycle in which `IN` completes |
| U2 | Does side-set drive the pins again in each stalled cycle? | No, only in the first cycle. This is important only if the other Lane writes the same pin |
| U3 | When does a Lane see a flag from the other Lane? | In the next clock |
| U4 | When does a new divisor have an effect? | At the next period |
| U5 | When does an enabled Lane run its first instruction? | In the next clock that its divider enables |

## 8. Event Unit

Each Thread has one Event Unit with two Matchers ([ADR 0001](adr/0001-n-state-machines-with-event-unit.md)). When an armed Matcher fires, the Thread stops its current work and continues at the vector of the Matcher.

Some protocol events can occur at any time. An example is an I²C START or STOP in a byte. The Event Unit also records edge times.

A Matcher does not measure a duration. It thus does not find a UART break. It is also not reliable for a USB end-of-packet, because USB 2.0 permits a short SE0 in a usual low-speed transition (section 7.1.4). The Programs find these two events with samples at bit times.

A build parameter can remove the Event Units. PIO Lanes do not have Event Units.

Clock numbers follow Loom SEM §1–2. A slot starts in clock *k* with the fetch. The instruction operates in clock *k*+2 and commits at edge *k*+4.

### 8.1 State

| For each Matcher | Bits | Set by |
|---|---:|---|
| Level mask: the pins that must be steady | 13 | Host |
| Level value: the necessary levels | 13 | Host |
| Edge pin, and edge type (rise, fall or the two) | 4 + 2 | Host |
| Vector: an address in Instruction Memory | 9 | Host |
| `ARMED` | 1 | Instruction |
| `PENDING` | 1 | Hardware |

Each Thread also has one `ENABLED` bit and one 16-bit `EVT_TIME` register. Reset clears `ARMED`, `PENDING`, `ENABLED` and `EVT_TIME`. If a Program does not arm a Matcher, the Thread behaves as a Loom Thread.

### 8.2 Conditions to fire

In each clock, the Matcher compares the synchronized pins with their values from the previous clock. The Matcher fires if all these conditions are true:

1. The Matcher is `ARMED`.
2. Each pin in the level mask has the necessary value in the two clocks.
3. The edge pin changed in the selected direction.

`PENDING` becomes 1 at the next edge. Condition 2 separates an I²C START from data. In a START, SDA falls while SCL stays high.

**Edge Timestamp.** When a Matcher fires and no Matcher of the Thread is `PENDING`, `EVT_TIME` gets the value of `NOW` in that clock. If the second Matcher fires later, `EVT_TIME` does not change. The register thus keeps the time of the first event until the redirect. A new event after the redirect replaces the value, so read the register early in the handler.

- The Program reads `EVT_TIME` in CSR 0x1E. A write has no effect.
- `NOW` counts ticks. For a resolution of one clock, set the tick to one clock. The range is then 65,536 clocks (1.09 ms at 60 MHz).
- The delay from the pin to the timestamp is constant, so the difference of two timestamps is exact.

A Thread acts only in each fourth clock. Without this register, it cannot measure an edge more accurately than 4 clocks. Examples of use are automatic baud rate, LIN, infrared and pulse width.

### 8.3 Redirect

**A redirect occurs only at the start of a slot.** The previous instruction is complete at that time, and the next instruction has not started.

In fetch clock *k* of a valid slot, the Thread takes the redirect if all these conditions are true:

1. `ENABLED` is 1.
2. One or two Matchers are `PENDING`.
3. No memory access is in progress (`MEM_PEND` is 0).

| State | Effect of the redirect |
|---|---|
| Fetch address | The vector replaces the PC |
| `WAIT_ACTIVE` | Clear. The Thread does not complete the wait |
| `PENDING` of the taken Matcher | Clear |
| `ARMED` | No change. A new event during the handler becomes `PENDING` |
| `ENABLED` | Clear. No second redirect occurs until the handler permits it |
| Call depth | Clear, because the Program does not return |
| Registers, flags, timer, deadline, bit engine, FIFOs, staged pin write | No change |

If the two Matchers are pending, the Thread takes Matcher 0. Matcher 1 stays `PENDING`.

The hardware does not save the address of the stopped instruction. A redirect starts the protocol again at a known point. The work that the Thread did before the redirect cannot continue.

### 8.4 Instructions

Loom does not use the opcode classes `1110` and `1111`. Proposal:

| Instruction | Encoding | Effect |
|---|---|---|
| `ARM m` | `1110 0000 0000 00mm` | For each Matcher in mask `m`, set `ARMED`. Set `ENABLED`. Do not change `PENDING` |
| `DISARM m` | `1110 0001 0000 00mm` | For each Matcher in mask `m`, clear `ARMED` and `PENDING`. If `m` is 0, clear only `ENABLED` |

- `ARM 0` sets only `ENABLED`. `DISARM 0` stops redirects and keeps all events. Use the two to protect a short sequence.
- `ARM` does not delete an event. To delete an old event, run `DISARM m` and then `ARM m`.
- Each instruction takes one slot and does not change the ALU flags.

If an armed Matcher fires at the edge at which `ARM` commits, the event stays. If it fires at the edge at which `DISARM` commits for it, `DISARM` has priority.

### 8.5 Latency

*e* is the edge at which the first synchronizer flip-flop samples the pin change.

| Step | Time |
|---|---|
| The Matcher sees the change | Clock *e*+1 |
| `PENDING` is visible | Clock *e*+2 |
| The Thread fetches from the vector | Clock *e*+2 to *e*+5, as a function of the slot phase |
| The first handler instruction changes a pin | 4 clocks after the fetch |

The result is 6 to 9 clocks. A memory access in progress adds 4 clocks, so the maximum is 13.

This limit applies only if the Thread runs, `ENABLED` is 1, and Matcher 1 does not wait for Matcher 0.

**Timing risk.** The redirect adds a multiplexer before the SRAM address. If this path limits the clock, put a register in the decision path. The latency then increases by 4 clocks in one of the four slot phases.

### 8.6 Corner cases

| # | Case | Necessary behaviour |
|---|---|---|
| E1 | A Matcher fires during `WAITD`, `WAITP`, `WAITE`, `WAITS`, `WAITB` or `DLY` | The wait stops. If `WAITS` is not complete, it does not clear its flag |
| E2 | A wait completes in the slot in which the Matcher fires | The wait commits. The redirect occurs at the next slot |
| E3 | A Matcher fires while `PUSH`, `POP`, `LPUSH`, `LPOP` or `LPEEK` stalls | The FIFO does not change |
| E4 | A Matcher fires during the second half of `LD` or `ST` | The memory access completes first. Then the redirect occurs |
| E5 | A `SETP ... D` waits for its deadline | The pin write stays staged, and a `SETD` in the handler can start it at an incorrect time. A handler that starts the protocol again must first run `SETP 31, 0, D`. This replaces the staged write with a write to a number without a pin |
| E6 | A Matcher fires while the Thread is stopped | `PENDING` becomes 1. The redirect occurs at the first slot after the start |
| E7 | The Host steps a Thread that has a pending event | The step runs the first handler instruction |
| E8 | The Thread writes a pin that its own Matcher monitors | The Matcher sees the change as it sees all other changes |
| E9 | The Host resets the Thread | `ARMED`, `PENDING` and `ENABLED` become 0 |
| E10 | The Host changes the setup of an armed Matcher | Not permitted. Stop the Thread first |
| E11 | A pulse has a length of one clock | The Matcher sees the pulse if the synchronizer sampled it |
| E12 | The level pin and the edge pin change in the same clock | The Matcher does not fire, because the level was not steady |
| E13 | The handler runs `WAITD` with the old deadline | This is a missed deadline (section 10.2). The handler must run `SETD` first |
| E14 | The two Matchers fire in the same clock | `EVT_TIME` gets this time one time. The Thread takes Matcher 0 |
| E15 | Matcher 1 fires, and then Matcher 0 fires before the redirect | The Thread takes Matcher 0 first, so the order is lost. Run `ARM` before the next event is possible. For I²C in fast mode, this is 600 ns (36 clocks) after a START |
| E16 | The taken Matcher fires again before the handler runs `ARM` | `PENDING` becomes 1. After `ARM`, the Thread starts the handler again |

### 8.7 Example: I²C Target

SCL is pin 0 and SDA is pin 1.

| Matcher | Level | Edge | Vector |
|---|---|---|---|
| 0: START | SCL high | SDA falls | `on_start` |
| 1: STOP | SCL high | SDA rises | `on_stop` |

The Thread is in a byte and waits in `WAITP` for SCL to go low. The Controller sends a repeated START.

1. SDA falls while SCL is high. The synchronizer samples the change at edge *e*.
2. In clock *e*+1, the Matcher fires.
3. Between clocks *e*+2 and *e*+5, the wait stops and the Thread fetches from `on_start`.
4. `on_start` clears its bit counter, runs `ARM 1|2`, and waits for the first address bit.

At 60 MHz, the first handler instruction commits in 9 clocks (150 ns) or less. In fast mode, the Controller holds the START for a minimum of 600 ns.

For a data bit, SDA changes only while SCL is low. The Matchers do not fire.

## 9. Ethernet receiver

The receiver decodes 10BASE-T frames and gives them to a Thread as 16-bit words ([ADR 0008](adr/0008-ethernet-receiver-at-60-mhz.md)). A build parameter can remove it.

The structure comes from MarcosAsh (`manchester_rx`, `frame_rx` at `7089bdd`, Apache-2.0). We add the gain schedule, a method that Loom uses in its own receiver. We write the block in SystemVerilog.

### 9.1 Line and samples

- The input is `ui[0]`. The board supplies a logic level from the data pair: 1 for a positive signal and 0 for an idle line.
- The board needs a transformer, a termination and a line receiver with squelch (open question 25).
- The block samples the pin on the two clock edges, with two flip-flops for each edge. At 60 MHz, a bit of 100 ns has **12 samples**.
- The clock high time must be 45% to 55% of the period.
- The path from the falling-edge flip-flop to the rising edge has only 8.3 ns. The timing analysis must include this path.

### 9.2 Clock recovery

The second half of a Manchester bit contains its value. The block finds the transition in the middle of each bit, the **centre**. `POS` is the distance from the last centre, in 1/256 of a sample.

| State | Rule |
|---|---|
| Idle | The first transition is a centre. Go to Hunt |
| Hunt, Frame | A transition is a centre if `POS` is 9 samples or more. Ignore all earlier transitions |
| Hunt | When the last 8 bits are the start-of-frame delimiter (0xD5), go to Frame |
| Hunt, Frame | If no centre occurs for 18 samples, the carrier is lost. Go to Idle |

At each centre, the error *e* is `POS` − 12 samples. The new `POS` is *e* − *e* × gain. Then `POS` continues to count the samples. The gain decreases while the block locks to the preamble:

| Centres after the first one | 1–2 | 3–6 | 7–14 | 15–30 | 31–62 | 63 and more |
|---|---|---|---|---|---|---|
| Gain | 1/2 | 1/4 | 1/8 | 1/16 | 1/32 | 1/64 |

The preamble has transitions only at the centres. A large gain is thus safe there. A small gain in the data prevents that jitter moves the recovered clock.

### 9.3 Data for the Thread

After the delimiter, the block collects 16 bits for each word, with the first bit in bit 0. It calculates the CRC-32 of the frame. The words go into a FIFO of 4 × 16 bits.

| CSR | Name | Contents |
|---|---|---|
| 0x1B | `ERX_CTRL` | Enable |
| 0x1C | `ERX_STAT` | FIFO level, frame active, overflow, and `END`: the oldest word is an end word |
| 0x1D | `ERX_DATA` | The oldest word. A read removes it. If the FIFO is empty, a read gives 0 and changes nothing |

The block adds one end word after each frame. The end word gives the CRC result, an odd number of bytes, and an overflow. Read `END` before `ERX_DATA` to identify it. Each FIFO word thus has a 17th bit. Pin number 15 is 1 while the FIFO contains a word, so a Thread can use `WAITP`.

A word arrives every 96 clocks, which is 24 slots. If the Thread is late and the FIFO is full, the block discards the word and sets the overflow bit.

The three CSR numbers are the same as in the Loom receiver (ISA 0.6.0). The bit fields are different. Fix them before the ISA freeze.

### 9.4 Jitter

IEEE 802.3 permits ±13.5 ns of jitter on each transition at the receiver. We simulated the algorithm of section 9.2 with a C model, not with RTL. The clock error was ±200 ppm, and the duty cycle was 45, 50 and 55%. The line lost a maximum of 16 preamble bits.

| Design | Jitter of ±13.5 ns | Lost frames of 64 bytes | Lost frames of 1518 bytes |
|---|---|---|---|
| MarcosAsh, 40 MHz, constant gain 1/8 | Uniform | 495 of 25,000 | 733 of 2,500 |
| **This section, 60 MHz** | **Uniform** | **0 of 100,000** | **0 of 10,000** |
| MarcosAsh, 40 MHz, constant gain 1/8 | Two levels | 16,969 of 25,000 | 1,858 of 2,500 |
| **This section, 60 MHz** | **Two levels** | **606 of 100,000** | **447 of 10,000** |

"Two levels" is the worst case: each transition moves by exactly +13.5 or −13.5 ns. With uniform jitter, the block also lost no frame at ±15 ns.

**Permitted claim:** "receives 10BASE-T frames in simulation with uniform jitter of ±13.5 ns". Do not write "IEEE 802.3 compliant". The source and the commands are in [evidence](evidence/README.md).

## 10. Safety functions

All safety functions are active after reset ([ADR 0009](adr/0009-safety-functions-on-after-reset.md)). The Host cannot switch them off.

### 10.1 Pin protection

Section 3.5 defines Pin Owner, the owner lock and the violation flags. After reset, no Thread and no Lane owns a pin. The Host must set the owners before it starts a Program.

### 10.2 Missed deadline

A `WAITD` misses its deadline if `NOW` is already past the new deadline when the instruction first operates. If `NOW` is equal to the deadline, the instruction is on time. A timeout of `WAITP`, `WAITE`, `WAITS` or `WAITB` is not a missed deadline.

A missed deadline causes a **Fault** of the Thread. All these effects occur at the commit of the `WAITD`:

| State | Effect |
|---|---|
| Fault bit of the Thread | Set. It can cause `HOST_IRQ` |
| Thread | Stops. The PC keeps the address of the `WAITD` |
| Staged pin write (`SETP ... D`) | Cancelled |
| Each bidirectional pin of the Thread | The output enable becomes 0 |
| Each output-only pin of the Thread | Goes to its idle level |
| Pins with owner code 7 | The same effect. The other Threads can then write them again |
| Other Threads and Lanes | No change |

- The Host sets one **idle level** for each output-only pin. The reset value is 1, which is correct for UART TX and for an SPI chip select.
- To start the Thread again, the Host must reset it. The reset clears the Fault bit.
- PIO Lanes do not have deadlines and do not have this function.

A Program must run `SETD` before its first `WAITD`, and after each wait without a limit. Loom gives the same rule, but it does not enforce it.

**Check of the Loom Programs.** We counted the deadline waits in 12 Loom test files for the protocols in our scope. `loomsim` ran approximately 29,000 deadline waits in 131 tests, and no wait was late. Change the tick for 60 MHz first, then do this check again.

### 10.3 Load Check

The chip refuses to start a Thread if the Instruction Memory load is not correct.

1. The Host writes `LOAD_BEGIN`. The chip clears `LOAD_OK` and sets the CRC register to its start value.
2. The Host writes the Programs. Each write adds 4 bytes to the CRC: address low, address high, data low, data high.
3. The Host writes the expected CRC-32 to `LOAD_CRC`. If the values are equal, `LOAD_OK` becomes 1.

| Case | Necessary behaviour |
|---|---|
| The Host starts or steps a Thread while `LOAD_OK` is 0 | The Thread does not start. The chip sets an error bit |
| The Host writes Instruction Memory after `LOAD_OK` is 1 | `LOAD_OK` becomes 0 |
| A Thread writes data with `ST` | `LOAD_OK` does not change |
| Reset, or the board deselects the design | `LOAD_OK` is 0. The Host must load again |

The CRC is CRC-32 as in IEEE 802.3. Python `zlib.crc32` gives the same value.

The check does not include Lane Memory. The Host loads a Lane with the RP2040 registers, and these have no CRC. The Host can read Lane Memory again (deviation D9).

## 11. Gaps in the Loom specification

Use this list as requirements for the new Threads. It is not a description of our chip.

| Gap | Our solution |
|---|---|
| No workload requirements | Sections 4 and 5 |
| No value for Host throughput and interrupt delay | Measure the two values on the Stand-in DUT first |
| Only a convention controls which Thread uses a pin | Pin Owner, owner lock and violation flags |
| The clock is 50 MHz in `info.yaml`, but the build closes at 22 ns (45 MHz) in all corners | Section 5.1 and [ADR 0007](adr/0007-60-mhz-all-corners.md) |
| A Thread that is late continues and can drive a pin at an incorrect time | Fault on a missed deadline |
| The Host gets no information about a bad load | Load Check |
| Only a convention controls the Ethernet registers and the memory areas of each Thread | Testbench assumptions, with a check in Level 2 |
| The Host can load Threads only when all Threads are stopped | Use Lanes for this function. For Threads, see open question 48 |
| 10BASE-T does not operate at 50 MHz, and `bd6dc4d` cannot receive | 60 MHz gives 3 clocks per half-bit. Section 9 adds a receiver |
| At least 33 Programs set their own tick for a fixed clock | Change and test `usb_ls_device`, `ps2_host` and `eth_tx` for 60 MHz |
| Coverage bins are only in code (`test/cosim_coverage*.py`) | Our covergroups and testplan |
| Some documents are out of date: the README shows 26 Programs (there are 184), and `VERIFICATION.md` lists CI jobs that do not exist | Run each claim again. For encodings, use `isa.yaml` and not ARCH §11.2 |
| No pad timing | Gate-level simulation with SDF, and the SPI limits in section 7.8 |
| No statement about Instruction Memory after power-on | Read the memory after reset in a directed test, and record the result |

## 12. Comparison

| | RP2040 PIO | TI PRU (AM335x) | Loom | Our chip |
|---|---|---|---|---|
| Execution | 2 blocks of 4 State Machines [R1] | 2 RISC cores, 32 bits [T1] | 4 Threads | 4 Threads and 2 PIO Lanes |
| Instructions per clock, each | 1 [R2] | 1, but memory reads take longer [T2] | 1 in 4 clocks | Thread: 1 in 4 clocks. Lane: 1 |
| Program storage | 32 instructions in each block [R3] | 8 KB for each core [T1] | 512 × 16 | 512 × 16 and 32 × 16 |
| Arithmetic | Decrement, compare, invert, bit-reverse [R4] | Full ALU and multiply [T1] | 16-bit ALU, CRC, bit stuffing | The same as Loom |
| Data supply | CPU or DMA on the same chip [R5] | The core or the Arm CPU | The Host or the Thread | A Thread or the Host, for each Lane |
| Timing method | Count cycles [R2] | Count cycles. Memory outside the PRU is not deterministic [T2] | Deadlines in the instructions | Deadlines in Threads, cycle counts in Lanes |
| Pin wait | `WAIT` blocks [R4] | `WBS` and `WBC` poll [T3] | Waits block, with a timeout | The same, and the Event Unit does not block |
| Two writers on one pin | The highest number wins [R6] | Not compared | The last write wins | Pin Owner prevents it |
| Edge time | Count cycles in a loop | eCAP: 4 registers of 32 bits [T5] | Not available | One register of 16 bits for each Thread |
| SPI Controller, clocks per bit | 4 [E1] | Not compared | 64, tested | 4, target |

**Our differences**

1. A programmable processor is adjacent to the fast pin logic. On the RP2040, the main CPU does this work.
2. A Thread can react to a pin without a wait. The PIO and the first PRU generation (PRU-ICSS) cannot do this. The newer PRU_ICSSG has a Task Manager.
3. Pin Owner prevents pin conflicts. The RP2040 uses a priority rule.
4. The hardware refuses a bad load, and it releases the pins after a missed deadline.

**PRU functions**

| PRU function | Our chip |
|---|---|
| Direct pin registers | Yes: pin instructions |
| Shift-in and shift-out modes [T1] | Yes: PIO Lanes |
| 16-bit parallel capture [T1] | Partial: a Lane reads a maximum of 13 input pins together |
| CRC16/32 accelerator, on some devices [T1] | Partial: 16 bits for each Thread. CRC-32 only in the Ethernet serializer |
| Hardware loop | No. Lanes have a wrap without a cycle cost, and Threads have `DJNZ` |
| Multiply | No. No protocol in the scope needs it |
| Start-bit detection in the shift-in mode [T4] | Yes: `WAIT` in a Lane, or a Matcher |
| Two shadow registers for continuous shift-out [T4] | Yes: the Lane FIFO has 4 words |
| eCAP, on the same AM335x chip [T5] | **New: edge timestamp** (section 8.2) |
| Task Manager, PRU_ICSSG only [T1] | Different: Event Unit. We have not read the TI reference manual |
| Industrial Ethernet timer [T1] | Different: Thread timers and deadline pin writes |

**Sources**

- RP2040 datasheet: [R1] §3.1, [R2] §3.2.2 and §3.5.5, [R3] §3.2.7, [R4] §3.4, [R5] §3.2.3.5, [R6] §3.5.6.1.
- TI: [T1] SPRAC90G, [T2] SPRACE8A §2, [T3] SPRUIJ2. [T4] The AM263Px guide "PRU-ICSSM IO modes". The AM335x can have small differences. [T5] The AM335x block diagram shows three eCAP units. Other TI eCAP documents give the registers.
- [E1] `raspberrypi/pico-examples`, `pio/spi/spi.pio` at `0d62f75baf`.
- Loom: `SEMANTICS.md`, `AREA.md` and `firmware/README.md` at `bd6dc4d`.

## 13. Testpoints

Each testpoint becomes an entry in `test/verif/testplan/`. [blocks.yaml](../test/verif/blocks.yaml) gives the bench that decides each testpoint.

### 13.1 PIO Lane

| ID | Check | Reference |
|---|---|---|
| LANE-01 | Each instruction with each source, destination and condition | pioemu where it is applicable, and manual results |
| LANE-02 | Delay and side-set for each `SIDESET_COUNT`, with and without `SIDE_EN` and `SIDE_PINDIR` | Manual results |
| LANE-03 | Each cause of a stall, with and without delay and side-set | DS 3.2.4 |
| LANE-04 | Autopush and autopull at thresholds 1, 8, 16, 31 and 32, with an empty, partially full and full FIFO | DS 3.5.4 |
| LANE-05 | OSR fill in the cycle of the last shift. No fill and use in one cycle | DS 3.5.4.2 |
| LANE-06 | FIFO join in the two directions. A change deletes the data | DS 3.5.3 |
| LANE-07 | Divisors 1, 2, 2.5, 65 + 27/256 and 65536. The mean rate is exact, and two Lanes stay synchronized | DS 3.5.5 |
| LANE-08 | Wrap with a taken JMP and a not-taken JMP at `WRAP_TOP` | DS 3.5.2 |
| LANE-09 | `OUT EXEC`, `MOV EXEC` and Host instructions, also when they stall | DS 3.5.7 |
| LANE-10 | A Lane sees its own output after exactly 2 and 4 clocks | DS 3.5.6.1 |
| LANE-11 | Side-set has priority over `OUT` and `SET`. With owner code 6, Lane 1 has priority over Lane 0 | DS 3.2.5 |
| LANE-12 | A pin changes only when its owner writes it | Formal |
| LANE-13 | Sticky output and inline output enable | DS 3.7 `EXECCTRL` |
| LANE-14 | Flags: set, clear, wait, relative numbers, and set with clear. Also changes by a Thread, a Lane and the Host in one clock | DS 3.4.9, section 3.7 |
| LANE-15 | `SM_RESTART` clears only the listed state. It keeps PC, OSR, X and Y | DS 3.7 `CTRL` |
| LANE-16 | Load one Lane while the other Lane and all Threads run. Their pin traces do not change | Section 7.10 |
| LANE-17 | Only the Feeder moves data. `LPUSH` writes the two halves. `LPOP` and `LPEEK` give each half, and only `LPOP` removes the word. The FIFO status pins are correct. A Thread supplies continuous SPI at full speed | Sections 3.6, 5.3 and 7.7 |
| LANE-18 | Official `pico-examples` programs without changes: SPI modes 0–3, UART TX and RX, I²C, Manchester, WS2812 | Judges and external bus models. For I²C also the [recorded RP2040 run](verification/golden-model/golden-model.md#62-recorded-rp2040-run) |
| LANE-19 | Each point in section 7.12 | Real RP2040 or RP2350 |
| LANE-20 | The Lane tests fail on the two [Negative DUTs](verification/golden-model/golden-model.md#9-negative-duts) | fpga_pio, mini_kraken |
| LANE-21 | A push is available in the next clock with the latch FIFO, also at gate level | Section 5.4 |

**LANE-18 and I²C.** The official I²C program does not obey the I²C specification at 100 kHz. It holds START for 10 cycles, which is 3.125 µs. The minimum is 4.0 µs. The I²C Judge must report this error. We calculated the value from the source, and MarcosAsh measured it on an RP2040 ([pico-examples issue 796](https://github.com/raspberrypi/pico-examples/issues/796)). Run the program two times: without changes, with this error as the expected result, and with the correction, without errors.

### 13.2 Event Unit

Each testpoint is a formal property and a directed test. EVT-10 is only a directed test.

| ID | Check |
|---|---|
| EVT-01 | A Matcher fires if, and only if, the conditions in section 8.2 are true |
| EVT-02 | A redirect occurs only at the start of a valid slot |
| EVT-03 | The state changes agree with section 8.3. No other state changes |
| EVT-04 | A second redirect does not occur without `ARM` |
| EVT-05 | Matcher 0 has priority, and the event of Matcher 1 is not lost |
| EVT-06 | The latency is 6–9 clocks, or a maximum of 13 with a memory access, at all four slot phases |
| EVT-07 | Corner cases E1 to E16, but not E10 |
| EVT-08 | Withdrawn ([ADR 0010](adr/0010-own-architecture.md)). Our chip does not have to pass the Loom tests |
| EVT-09 | The Event Unit of one Thread does not change a different Thread |
| EVT-10 | I²C Target operates correctly with START and STOP at each bit position |
| EVT-11 | `EVT_TIME` agrees with section 8.2 at all four slot phases. The difference of two timestamps is exact to one tick |

### 13.3 Ethernet receiver

| ID | Check | Reference |
|---|---|---|
| ERX-01 | A frame of 64 to 1518 bytes arrives without errors, at each sample phase | Transmitter model from IEEE 802.3 |
| ERX-02 | No frame is lost with uniform jitter of ±13.5 ns, ±200 ppm and a duty cycle of 45 to 55% | Section 9.4. Minimum 25,000 frames |
| ERX-03 | Measure the loss with two-level jitter, and report it | Section 9.4 |
| ERX-04 | A frame with a bad CRC gives a bad result in the end word | Published CRC-32 values |
| ERX-05 | A link pulse, noise or a short carrier does not give a frame | IEEE 802.3 clause 14 |
| ERX-06 | A full FIFO sets the overflow bit. The next frame is correct | Section 9.3 |
| ERX-07 | Round trip without jitter: the words are equal to the sent frame | Formal, with the MarcosAsh proof as an example |
| ERX-08 | `eth_tx` sends to the receiver on the same chip | Level 2 |

### 13.4 Safety functions

| ID | Check | Reference |
|---|---|---|
| SAFE-01 | The Host cannot change an owner while the present owner runs | Formal |
| SAFE-02 | A violation sets only the flag of the writer, and the pin does not change | Formal |
| SAFE-03 | A `WAITD` at the deadline does not cause a Fault. A `WAITD` one tick later does | Directed, at all four slot phases |
| SAFE-04 | After a Fault, the pins of the Thread have their idle state, and no other pin changes | Formal |
| SAFE-05 | A Fault cancels a staged pin write | Directed |
| SAFE-06 | No Program in our scope causes a Fault at 60 MHz | All protocol tests |
| SAFE-07 | One incorrect bit in an address, a data word or the CRC prevents the start | Directed and random |
| SAFE-08 | A Host write after a correct load clears `LOAD_OK` | Formal |
| SAFE-09 | Withdrawn ([ADR 0010](adr/0010-own-architecture.md)). Our chip does not have to pass the Loom tests | — |

## 14. Sign-off

1. **One build.** All results come from the build that we submit.
2. **Model comparison.** Random Programs run on the RTL and on the Behavioural Model. In each clock, the test compares the pins and the instruction results. A small set runs for each pull request, and a large set runs each night.
3. **Shared Bug test.** A check that does not use a Behavioural Model must find each Shared Bug ([golden-model.md](verification/golden-model/golden-model.md#step-3-shared-bug-test)).
4. **Protocol tests.** Each example Program runs against an independent bus model. A subset also runs at gate level.
5. **Formal proofs.** The proofs include the Timing Contract, the Event Unit, pin ownership and the safety functions. They also include the reset state and the independence of a Lane load. If a proof has a depth limit, give the limit.
6. **Event Unit equivalence.** If we use the Hardcaml version, prove that the SystemVerilog and Hardcaml versions are equivalent ([ADR 0004](adr/0004-hardcaml-dual-implementation-of-event-unit.md)).
7. **Coverage.** The tests must run each instruction. The report also shows the combinations of instructions, stalls and Matchers.
8. **Physical design.** GDS, precheck and gate-level simulation must pass. The chip must agree with the clock target in section 5.1.
