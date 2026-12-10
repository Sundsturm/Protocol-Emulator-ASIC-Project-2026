# Other designs

We examined seven designs on Dec 4, 2026, and again on Dec 7 and 8. The second examination used three types of evidence:

- **CI file:** the sign-off file that the Tiny Tapeout flow writes. The author does not write this file.
- **Our test:** a test or a synthesis that we ran. [evidence](evidence/README.md) gives the commands.
- **Claim:** a statement of the author that we did not check.

No design is the Baseline of our chip ([ADR 0010](adr/0010-own-architecture.md)). We use these designs for numbers and ideas. This file also supplies data for the [Scorecard](verification/scorecard.md). [sources.md](sources.md#9-versions) gives the versions.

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
- [Limits of its model](verification/golden-model/golden-model.md#71-reference-for-the-thread-model).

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

## Where our chip must be better

We have no measured value for our chip, because no block is built. We can thus claim no row of this table today. The column "Target" comes from [spec.md](spec.md) or from a proposal.

| Subject | Best of the other designs | Target | If we reach it |
|---|---|---|---|
| Clock in the slow corner | TSE, 66.4 MHz (CI file) | 60 MHz | **Sufficient.** More clock gives no new protocol |
| RP2040 programs without changes | None. MarcosAsh translates them | Official programs run on a Lane | **Better** |
| Fast pins and decisions on one chip | No design has RP2040 lanes adjacent to processors | Lanes, Threads and Events | **Different** |
| Protection of pins | Rishadd: owner lock. MarcosAsh: release on a missed deadline | The two functions together, and a Load Check | **Better** |
| Independent references | TSE: own Judges | Datasheets, external bus models, TSE Judges and sigrok | **Better** |
| 10BASE-T receive | MarcosAsh, at 40 or 50 MHz (claim) | At 60 MHz | Equal |
| SPI Target | TSE, 3.3 MHz (claim) | 469 kHz. [Proposal I6](isa/isa-improvements.md#i6-move-spi-target-to-a-lane): 3.75 MHz | Worse without I6 |
| Timing proof of a Program | MarcosAsh, on the chip | Check in the tools, and a Fault | Worse |
| Program memory | TSE 512×32, MarcosAsh 3 × 512×16 | 512×16 and 32×16 | Worse |
| Number of Programs | Loom, 184 | 23 | Worse. Each of our Programs must pass an external check |
| Drawn or sealed protocols | MarcosAsh, 14 (claim) | 2, and 2 that we selected | Worse |
| Test on real hardware | MarcosAsh, 42 runs on an FPGA. Rishadd, full chip on an FPGA (claims) | PYNQ-Z1 | Equal |

**Priority:** first 60 MHz and the Lanes, then the external checks, then the FPGA. The [RTL note](rtl/rtl-improvements.md) and the [ISA note](isa/isa-improvements.md) give the work.

## PIO designs

| Design | License | ISA | State Machines | Memory | Data width | Target | Our test |
|---|---|---|---|---|---|---|---|
| fpga_pio | BSD-2 | RP2040, not complete | 4 | 32×16 | 32 bits | FPGA | **7 of 7 checks fail** |
| mini_kraken | Apache-2.0 | RP2040, reduced | 1 | 8×16 | 8 bits | 1x2 tiles, sg13g2 | **4 of 4 checks fail** |
| AstraPIO | Apache-2.0 | Own, 10 bits | 1 and a timed engine | 16×10 latches | 8 bits | 1x2 tiles, sg13g2, 50 MHz | Not tested |

- **fpga_pio** is human work from 2022 and 2023, and its author says that it is not complete. It runs simple programs such as UART transmit. It is not a correct RP2040 reference.
- **mini_kraken** says that AI did much of the work. Its 9 tests pass, but they do not test the details of the instructions.
- **AstraPIO** has documents in French. One engine runs short programs. A second engine receives a pulse stream, for example for WS2812 LEDs, replaces the first 1 to 24 bits and sends the stream again. The author says that the IHP26b shuttle accepted it.

[golden-model.md](verification/golden-model/golden-model.md#9-negative-duts) lists the bugs. They show which details of the datasheet an implementer misses.

## Blocks and ideas

[sources.md](sources.md) lists each part that we use, with its source and the decision. This section gives the parts that we do not use.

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

## Loom acceptance

Record the results of the Loom test suite here.

| Check | Necessary? | Result |
|---|---|---|
| The version is recorded, and `LICENSE` is present | Yes | `bd6dc4d`, present |
| The Loom tests run with our tools | Yes | Software: 3,528 passed, 1 skipped. RTL: 219 passed, 0 failed ([list](evidence/README.md#loom-rtl-tests)) |
| The assembler builds a UART TX Program | Yes | Yes, in the software tests |
| cocotb can load a Program through the Host Port | Yes | Yes, in the RTL tests |
| Yosys gives an area value that we can repeat | Recommended | 334,397 µm² without the SRAM |
| The CI status of this version is recorded | Recommended | The RTL is equal to `19a5513`. All jobs of run 46313190860 passed |
| The formal proofs run | Recommended | Not done |
| mcy can change the RTL without changes to the Loom code | Recommended | Not done |
