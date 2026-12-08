# Other designs

We examined seven designs on Dec 4, 2026, and again on Dec 7 and 8. The second examination used three types of evidence:

- **CI file:** the sign-off file that the Tiny Tapeout flow writes. The author does not write this file.
- **Our test:** a test or a synthesis that we ran. [evidence](evidence/README.md) gives the commands.
- **Claim:** a statement of the author that we did not check.

Loom is the Baseline ([ADR 0005](adr/0005-transplant-a-baseline.md)). This file also supplies data for the [Scorecard](verification/scorecard.md).

## Did the contest designs reach their specifications?

All four designs use Apache-2.0, 8x4 tiles and IHP SG13 CMOS5L. Each has a CI run in which GDS, precheck and gate-level test pass.

| Design | Declared clock | Slow corner, CI file | Utilisation, CI file | GDS job | Answer |
|---|---|---|---|---|---|
| Loom | 50 MHz | 47.8 MHz, built for 45 MHz | 48.3% | 5 h 18 min | **Almost.** It does not close 50 MHz in the slow corner |
| TSE | 60 MHz | 66.4 MHz | 44.0% | 2 h 12 min | **Yes.** The best timing of the four designs |
| MarcosAsh | 48 MHz | 56.3 MHz | 66.6% | 2 h 33 min | **Yes.** See the power-grid note |
| Rishadd | 40 MHz | 42.1 MHz | 65.3% | 3 h 39 min | **Yes, at 40 MHz.** See the power-grid note |

The frequency is calculated from the period and the slack. It is correct only for that layout.

**Power grid.** The CI files show 11,918 power-grid violations for MarcosAsh and 17,338 for Rishadd. The two flows ignore them. MarcosAsh says that a different check finds all supply shapes connected. Loom and TSE have no violations. Use the power connections of Loom or TSE for our SRAM.

### Architecture and tests

The test numbers in this table are claims.

| Design | HDL | Architecture | Memory | Protocols | Verification |
|---|---|---|---|---|---|
| Loom | Verilog | 4 threads, own ISA with 64 instructions, deadline pin writes, bit engines | 512×16 SRAM | 184 Programs (the README shows 26) | Co-simulation, 10 formal groups, mutation score 99.9% |
| TSE | SystemVerilog | 2 lanes, own 16-bit ISA, CRC, stuffing and clock recovery, event unit | 512×32 SRAM | 27 specifications. UART, SPI and I²C in the two roles | 44 cocotb and 547 pytest tests, 19 formal proofs, independent Judges |
| MarcosAsh | Hardcaml | 2 PIO-like cores, own 16-bit ISA, deadline timer, translator for RP2040 programs | 3 × 512×16 SRAM | 72 library firmwares. Receivers for 10BASE-T and full-speed USB | Approximately 820 expect and 240 cocotb tests, 35 formal proofs, mutation 126/128, gate-level tests with SDF in CI |
| Rishadd | Verilog | 2 engines, own 32-bit ISA, logic analyser | 2 × 512×32 SRAM, two ports | 13 protocol groups | 72 local suites, 9 formal proofs, FPGA |

No contest design runs RP2040 instructions directly. MarcosAsh translates them.

### Loom

- **Our test:** 3,528 software tests pass.
- **CI file:** 808 cocotb tests pass on its newest branch.
- **Wires are the problem.** The layout has 2.9 m of wire, and TSE has 1.5 m.
- **New work:** the branch `erx` adds an Ethernet receiver. It has no layout yet. The author decides on Dec 20.
- [Limits of its model](golden-model/golden-model.md#71-limits-of-loomsim).

### TSE (Sameerakhatoon)

- **Our test:** 701 software tests pass.
- The README lists its own limits clearly, and the sign-off values agree with the CI file.
- **Limits:** no USB device, no full CAN node, no 10BASE-T receive. Its SPI Target reaches 3.3 MHz.
- No lane runs a protocol at gate level.
- It has no change since Nov 10.

### MarcosAsh

- **Hardware:** 42 recorded runs on an FPGA board, with 34 passes (claim). The records include the bitstream hash.
- **An external result:** it found an error in the official RP2040 I²C program. We calculated the same value from the source. The issue is open, and Raspberry Pi has not replied.
- **AI:** the author says that agents wrote much of the code, and lists what each check did not find.
- The on-chip timing check needs 85,600 µm² (our test).
- The playground runs the timing check in a browser. We have not tested the playground.

### Rishadd

The first version of this file said that the design has only simple tests. This is true for CI, which runs 3 tests. The repository contains more:

- The full chip runs on a DE0-Nano FPGA at 40 MHz (claim, with records). No external protocol device was connected.
- 71 of 72 local test suites pass (claim).
- 9 formal proofs for pin ownership and memory (claim).

## PIO designs

| Design | License | ISA | State Machines | Memory | Data width | Target | Our test |
|---|---|---|---|---|---|---|---|
| fpga_pio | BSD-2 | RP2040, not complete | 4 | 32×16 | 32 bits | FPGA | **7 of 7 checks fail** |
| mini_kraken | Apache-2.0 | RP2040, reduced | 1 | 8×16 | 8 bits | 1x2 tiles, sg13g2 | **4 of 4 checks fail** |
| AstraPIO | Apache-2.0 | Own, 10 bits | 1 and a timed engine | 16×10 latches | 8 bits | 1x2 tiles, sg13g2, 50 MHz | Not tested |

- **fpga_pio** is human work from 2022 and 2023, and its author says that it is not complete. It runs simple programs such as UART transmit. It is not a correct RP2040 reference.
- **mini_kraken** says that AI did much of the work. Its 9 tests pass, but they do not test the details of the instructions.
- **AstraPIO** has documents in French. One engine runs short programs. A second engine receives a pulse stream, for example for WS2812 LEDs, replaces the first 1 to 24 bits and sends the stream again. The author says that the IHP26b shuttle accepted it.

[golden-model.md](golden-model/golden-model.md#9-negative-duts) lists the bugs. They show which details of the datasheet an implementer misses.

## Blocks and ideas

### Adopted

| Part | Source | Use | Decision |
|---|---|---|---|
| Full design and Programs | Loom | Baseline | [ADR 0005](adr/0005-transplant-a-baseline.md) |
| 10BASE-T receiver structure | MarcosAsh | Ethernet receiver | [ADR 0008](adr/0008-ethernet-receiver-at-60-mhz.md) |
| Gain schedule of the receiver | Loom `erx` | Ethernet receiver | ADR 0008 |
| Edge timestamp | TI eCAP, TSE, MarcosAsh | Event Unit | [ADR 0001](adr/0001-n-state-machines-with-event-unit.md) |
| Owner lock and violation flags | Rishadd | Pin Owner | [ADR 0002](adr/0002-host-assigned-pin-ownership.md) |
| Pin release on a missed deadline | MarcosAsh | Safety functions | [ADR 0009](adr/0009-safety-functions-on-after-reset.md) |
| Idle level of each output | TSE | Safety functions | ADR 0009 |
| CRC-32 check of a load | TSE | Safety functions | ADR 0009 |
| Latch memory | TSE, AstraPIO | Lane Memory and Lane FIFOs | [ADR 0006](adr/0006-pio-lanes-beside-loom-threads.md) |
| March C− memory test | TSE | Instruction Memory | [methodology.md](verification/methodology.md#8-memory-test-and-self-test) |
| Layout settings for three corners | TSE `config.json`, `tse.sdc` | Work for 60 MHz | [ADR 0007](adr/0007-60-mhz-all-corners.md) |
| Judges | TSE | Protocol tests | [tooling.md](verification/tooling.md) |
| Recording of an official PIO program on a real RP2040 | MarcosAsh | Check of the PIO Lane model | [golden-model.md](golden-model/golden-model.md#62-recorded-rp2040-run) |
| Gate-level tests with SDF | MarcosAsh | Corner simulation | tooling.md |
| Static timing of PIO programs | MarcosAsh `pio_check` | Check of Lane Programs | tooling.md |
| Public draw of protocols | MarcosAsh | Proof of flexibility | [levels.md](verification/levels.md#drawn-protocols) |
| Pico as the Host of an FPGA | Rishadd | PYNQ-Z1 test | [Open question 7](open-questions.md) |
| Wrong PIO details | fpga_pio, mini_kraken | Negative DUTs | [golden-model.md](golden-model/golden-model.md#9-negative-duts) |

### Rejected

| Part | Source | Reason |
|---|---|---|
| On-chip timing check of each Program | MarcosAsh | 85,600 µm², which is 7 points or more |
| On-chip logic analyser | Rishadd | 1.4 points and a second SRAM of 3.8 points. It is not a protocol function |
| Response rules | TSE | Overlap with the Event Unit |
| Pin crossbar | TSE, Rishadd | More than 2 points. The pin instructions already select pins |
| Adjustable sample delay | TSE | A Lane can sample at a different clock |
| Configurable clock recovery | TSE | It does not receive 10BASE-T in TSE. Low-speed USB operates without it in Loom |
| Full-speed USB receiver | MarcosAsh | Not in our scope |
| Pulse stream engine | AstraPIO | Only for one type of signal. A Lane can send WS2812 |
| Compiler from a timing specification | TSE | Very good idea, but too much work before Jan 18 |

### Other blocks of the TI AM335x

The AM335x is a large processor. We compared each group in its block diagram with our limits: 8x4 tiles, 24 pins and digital logic only.

| Block | Decision |
|---|---|
| PRU-ICSS | The idea is in our design: Threads for decisions and Lanes for bits ([comparison](spec.md#12-comparison)) |
| eCAP | **Adopted** as the edge timestamp |
| eDMA | Not necessary. The Lane Feeder moves the data |
| Timers, eHRPWM | Threads and Lanes have timers and dividers. A Lane can make PWM |
| eQEP | A Lane Program can do this. It is not in our scope |
| Watchdog | Partly: a missed deadline stops the Thread |
| UART, SPI, I²C, CAN, USB, Ethernet MAC, McASP | Not adopted. They are constant protocol blocks, and the contest asks for programmable protocols |
| Cortex-A8, graphics, display, DDR, crypto, ADC | Not possible or not related |

## License duties

| License | Duty |
|---|---|
| Apache-2.0 | Keep `LICENSE`, `NOTICE` and the copyright headers. Mark each file that we change. Name the author in `info.yaml`, the README and the write-up |
| BSD-2-Clause | Keep the copyright notice and the license text in the source and the documents |
| MIT | If we copy the code into our repository, keep the copyright notice |

## Versions

| Repository | Version that we examined |
|---|---|
| [thomasgilbert481/tt_um_loom](https://github.com/thomasgilbert481/tt_um_loom) | `bd6dc4d`, and branch `erx` at `73faa1f` |
| [Sameerakhatoon/Jane-Street-Protocol-Emulator-ASIC-Competition](https://github.com/Sameerakhatoon/Jane-Street-Protocol-Emulator-ASIC-Competition) ("TSE") | `97104e6` |
| [MarcosAsh/protocol-emulator](https://github.com/MarcosAsh/protocol-emulator) | `7089bdd`. The local copy is `368ac5d` |
| [Rishadd/protocol_emulator](https://github.com/Rishadd/protocol_emulator) | `ab665d6` |
| [fvannel/AstraPIO](https://github.com/fvannel/AstraPIO) | `2e645a4` |
| [matztron/tto_mini_kraken_IHP26b](https://github.com/matztron/tto_mini_kraken_IHP26b) | `abb5d50` |
| [lawrie/fpga_pio](https://github.com/lawrie/fpga_pio) | `f38be97` |

Local copies of the first three are in `D:\James\Knowledge Base\test-protocol\`.

## Loom acceptance

Record the results of the Loom test suite here.

| Check | Necessary? | Result |
|---|---|---|
| The version is recorded, and `LICENSE` is present | Yes | `bd6dc4d`, present |
| The Loom tests run with our tools | Yes | Software: 3,528 passed, 1 skipped. RTL: not done |
| The assembler builds a UART TX Program | Yes | Yes, in the software tests |
| cocotb can load a Program through the Host Port | Yes | Not done by us |
| Yosys gives an area value that we can repeat | Recommended | 334,397 µm² without the SRAM |
| The CI status of this version is recorded | Recommended | The RTL is equal to `19a5513`. All jobs of run 46313190860 passed |
| The formal proofs run | Recommended | Not done |
| mcy can change the RTL without changes to the Loom code | Recommended | Not done |
