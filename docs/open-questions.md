# Open questions

The question numbers do not change. When a question has an answer, put the answer in the related document. Then move the question to [Closed](#closed).

## Necessary for the ISA freeze on Dec 10

| # | Question | Effect | Due |
|---|---|---|---|
| 43 | Who writes the PIO Lane RTL, the Event Unit RTL, the Ethernet receiver RTL and the safety functions? The author of the Lane model cannot write the Lane RTL. | Four new blocks have no owner. The freeze is on Jan 8. | **Dec 9** |
| 48 | Must the Host load one Thread while other Threads run? Loom does not permit this. Lanes do. | The Host workflow test needs this function. A test on a Lane is possibly sufficient. | Dec 10 |
| 53 | Are the proposed encodings and registers correct? They are `LPUSH`, `LPOP`, the receiver CSRs (0x1B–0x1D), `EVT_TIME` (0x1E) and the load check registers. | After the freeze, only CSR 0x1F is free. | Dec 10 |
| 56 | Which change wins if a Thread, a Lane and the Host change one Shared Flag in the same clock? Loom and the RP2040 have different rules. We recommend the [two rules in the specification](spec.md#37-shared-flags). | A wrong rule can lose a signal between a Lane and a Thread. | Dec 10 |
| 57 | Can we get IEEE 802.3 clauses 7 and 14? The IEEE GET program possibly gives them for free. | Without them, the Ethernet values are second-hand. | Dec 18 |
| 52 | Is the `ARM` rule of the Event Unit correct? A redirect prevents all other redirects until the handler runs `ARM`. The hardware does not save a return address. | This rule is difficult to change after the freeze. Examine it on paper with I²C Target, UART break and USB end-of-packet. | Dec 10 |
| 58 | Does each RTL owner accept the [proposed files and ports](rtl/rtl-organization.md), and the [register addresses](rtl/rtl-organization.md#10-local-register-addresses)? The specification names the registers of Pin Owner, Matchers, Feeder, inversion, idle levels and Load Check, but gives no addresses. | Benches, models and RTL use these ports. | Dec 10 |
| 59 | Must Pin Owner also protect the open-drain mask? In Loom, a Thread can write `OD_MASK` for all bidirectional pins. The specification filters only level and direction writes. We recommend that a write changes only the mask bits of owned pins. | A Thread can change the pad of a pin that it does not own. This is against [ADR 0002](adr/0002-host-assigned-pin-ownership.md). | Dec 10 |
| 60 | Can a Lane and a Thread take one Shared Flag together? A Thread tests the flag in stage X and clears it two edges later. Loom has a forward path between Threads, but a Lane does not see it. Question 56 is only about changes in the same clock. We recommend the forward path also for Lanes, and priority for the Thread in the same clock. | Two waiters can continue after one signal. | Dec 10 |
| 61 | Where does the Lane pin inversion operate: at the write, or at the pad? Does `OD_MASK` operate before or after it? The RP2040 inverts at the pad. | The pin level is different before the first write of the Lane. The official I²C example uses the inversion. | Dec 10 |
| 62 | Which Feeder does a Lane have after reset? What does `LPOP` write if the Thread is not the Feeder? We recommend the Host, and 0. | The model cannot give a result for these two cases. | Dec 10 |
| 63 | Can the Host read Lane Memory while the Lanes run? [Deviation D9](spec.md#711-deviations-from-the-rp2040) permits a read, but the memory has one read port for each Lane. We recommend a read only while one Lane is disabled, through the port of that Lane. | A third read port uses more area. | Dec 12 |

## Architecture and physical design

| # | Question | Effect | Due |
|---|---|---|---|
| 18 | Can the chip close 60 MHz in all corners? The slowest path of the last Loom build is 20.9 ns. 60 MHz permits 16.7 ns. | Controls all rates and the Ethernet receiver. [ADR 0007](adr/0007-60-mhz-all-corners.md) gives the fallback. | Measure on Dec 10, decide on Dec 23 |
| 46 | What is the real area of two Lanes with latches? The estimate is 16–22 points, and 69–78% for the full chip. | No compared contest design has more than 66.6%. | Dec 12 |
| 54 | Can IIC-OSIC-TOOLS build the chip on the local computer? WSL has 7 GB of memory and 16 threads now. Does the image have the LibreLane and PDK versions of the Tiny Tapeout action? | If not, we need a university server. The GitHub limit is 6 hours, and Loom uses 5 h 18 min. | Dec 12 |
| 7 | When does the chip run on the PYNQ-Z1? The plan is Loom first by Dec 18, then one Lane by Dec 30. The Arm cores of the PYNQ-Z1 or a Pico can be the Host. | It finds Host and timing errors before the tape-out. MarcosAsh and Rishadd already show an FPGA. | Dec 18, Dec 30 |
| 42 | Who can get a Pico or a Pico 2? No board is available on Dec 8. A logic analyser is available. | Only a real board can confirm the [unclear points](spec.md#712-unclear-points-in-the-datasheet). Until then, we have one [recorded run](golden-model/golden-model.md#62-recorded-rp2040-run). | Before Jan 8 |
| 51 | What is the real pad delay, and which SPI devices operate at 15 MHz? Tiny Tapeout estimates 10 ns, and TSE estimates 24.2 ns in the worst case. | Controls the [SPI Program](spec.md#78-spi-at-4-clocks-per-bit) of the demo and the rate that we publish. | Dec 18 |
| 25 | Which parts does 10BASE-T need? Transmit needs a line driver, a transformer and an oscillator with ±100 ppm. Receive needs a transformer, a termination and a line receiver with squelch. | Until we have an answer, 10BASE-T is a simulation only. | Dec 18 |
| 49 | If the clock is 40 MHz, do we write new Programs for low-speed USB and CAN at 500 kbit/s? | Without new Programs, these two protocols operate only in the typical corner. | Dec 23 |

## Verification

| # | Question | Effect | Due |
|---|---|---|---|
| 38 | Which Loom claims are correct? Some Loom documents are out of date. | We use only values that we measured (PER2-19). | Dec 8 |
| 23 | Do Loom and its SRAM model build with Verilator? Loom uses Icarus. | Verilator is our primary simulator. | Dec 10 |
| 17 | What is the correct Workload size? The plan is 1 million clocks and 10 seeds. | Larger Workloads need more time. Decide after the first run (PER2-22). | Dec 10 |
| 8 | Which CI jobs run for each pull request, and which run each night? | All Workloads, seeds and simulators together can use more than the free CI time. | Dec 10 |
| 5 | Do these tools operate as planned: cocotb with Allure, PyVSC with cocotb 2.1, TSE Judges on other designs, Icarus with SDF? | Each tool has a test and an alternative in [tooling.md](verification/tooling.md#tool-trials). | Dec 10 |
| 4 | What is the scope of the formal proofs, and who is the owner? | Loom has 10 proof groups. Our time contracts are new. | Dec 12 |
| 36 | Do SystemVerilog covergroups in Verilator 5.054 operate with Loom? | The dashboard uses them. The alternative is cocotb-coverage. | Dec 12 |
| 27 | Who supplies an external bus model for SWD, PS/2, CAN and low-speed USB? A search on Dec 8 found none for cocotb. | We use the Loom bus models to drive the pins, and TSE Judges and sigrok to check them ([list](golden-model/golden-model.md#21-references-for-each-protocol)). | Dec 30 |
| 29 | Which of the 184 Loom Programs do we test? | We must give all other Programs the label "from Loom, not tested by us". | Dec 18 |
| 10 | Who finds the missing references in [tooling.md](verification/tooling.md#reference-requests)? | Each reference decreases our own code. | Continuous |

## Workloads and Emulator

| # | Question | Effect | Due |
|---|---|---|---|
| 20 | Can the Program read a 36-byte ITCH message through a FIFO of 8 bytes? | Controls the Program design and the FIFO depth. | Dec 23 |
| 26 | Can itch-book update the order book after each message? | If not, we write a small order book. | Dec 23 |
| 30 | Does page 3 of the Essenceia profile contain an order book? | Necessary only if question 26 has a negative answer. | Low priority |
| 19 | Does the full OUCH 5.0 order fit? It uses approximately 100 of the 512 words. | If not, the chip sends a short frame. | Dec 30 |
| 22 | What are the conditions of use for the NASDAQ sample data? | Controls if we can put a sample in the repository. | Before the demo |
| 31 | Do our Behavioural Models run in Pyodide? | Controls the stretch version without a server. | Jan 15 |
| 32 | How do the Essenceia libraries and itch-book run in a browser? | The stretch version has no server. | Jan 15 |
| 33 | How does the RTL simulation send data to the Emulator and receive step commands? | The [RTL engine](emulator/emulator.md#3-engines) needs this. | Jan 5 |
| 34 | How large are the recorded traces, and where do we host them? | Static pages have size limits. | Jan 12 |
| 64 | Who owns the [Emulator](emulator/emulator.md)? The verification lead already has the golden model and 12 block benches. | Without a second person, the version of Dec 30 is not realistic. | Dec 10 |
| 65 | What is the shortest distance between two edges in [Workload F](verification/levels.md#workload-f-edge-capture)? We estimate 17 to 20 clocks: the redirect, then one read, one `PUSH` and one `ARM`. The Host reads one word in 128 clocks or more. | Controls the claim "logic analyser". A long burst needs the data memory. | Dec 30 |
| 66 | Which matching library do we use for the exchange? `order-matching` is MIT, has cancel orders, and changed in September 2026. LightMatchingEngine is MIT, but its last change was in January 2022. | If no library gives events for each order, we write a small one. | Dec 12 |
| 67 | Does the Fast Path fit together with UART replies and the marker pin? The Threads share 512 words. | If not, the Host reads the replies only in the testbench. | Dec 23 |

## Team

| # | Question | Effect | Due |
|---|---|---|---|
| 3 | Who has each role, and who owns the Adapters? The roles are in [README.md](README.md#roles). | The first role division was for a different plan. | Dec 9 |
| 55 | Which public random value and which list do we use for the [Drawn Protocols](verification/levels.md#drawn-protocols)? Publish them before the draw. | A method that we select after the draw proves nothing. | Jan 5 |
| 9 | Does the team accept the new dates? Linear shows them from Dec 8. | Unassigned issues have new dates and new work. | Dec 9 |

## Closed

| # | Subject | Answer |
|---|---|---|
| 1 | Our own contribution | PIO Lanes, Event Units, Pin Owner, Ethernet receiver and safety functions ([spec.md section 12](spec.md#12-comparison)) |
| 2 | ADRs 0001–0004 after the selection of Loom | Amended on Dec 7. ADR 0001 is partly replaced |
| 6 | Self-reported sign-off | We harden Loom ourselves on Dec 10. See question 18 |
| 11 | Points for RP2040 compatibility | No points. It stays a badge |
| 12 | Programs for the Candidates | Not necessary, because the comparison stopped. We write SpaceWire and UPDI only for our chip, in approximately 4 hours each |
| 13 | Unplanned Protocols | SpaceWire and UPDI. A search did not find them in Loom, TSE, MarcosAsh and Rishadd. UPDI replaced MIPI RFFE on Dec 8, because the RFFE specification is only for MIPI members |
| 14 | sigrok as a second observer | Yes, as a tool only |
| 15 | PRU research | The comparison is in [spec.md section 12](spec.md#12-comparison). One benchmark is planned. We have not read the TI reference manual |
| 16 | Rubrics for Readability and Differentiation | Not necessary. That view of the Scorecard is not in use |
| 21 | Event Unit in Loom | Loom has none. We add one for each Thread |
| 28 | Protocol order | [spec.md section 4](spec.md#4-protocol-requirements). I²C with many Controllers is a stretch test. UART at 3 Mbit/s is a measurement only |
| 35 | Cut order for the Emulator | [emulator.md section 9](emulator/emulator.md#9-schedule-and-cut-order) |
| 37 | Coverview has no testplan view | Accepted. Coverview links to the testplanner report |
| 39 | Block for the Hardcaml experiment | The Event Unit |
| 40 | Workload requirements | [spec.md sections 4 and 5](spec.md#4-protocol-requirements). We measure Host throughput and interrupt delay first |
| 41 | FPGA board | PYNQ-Z1. An AMD RFSoC board is the alternative. The fit of the full chip is not tested |
| 44 | Lane words from a 16-bit Thread | Copy the 16 bits into the two halves ([spec.md section 7.7](spec.md#77-pins-flags-and-fifos)) |
| 45 | RP2040 IRQ flags and Loom `SFLAGS` | One register ([spec.md section 3.7](spec.md#37-shared-flags)) |
| 47 | 10BASE-T receive on a Lane | No. A separate block receives the frames ([ADR 0008](adr/0008-ethernet-receiver-at-60-mhz.md)) |
| 50 | Pin Owner for CAN | Owner code 7, all Threads ([spec.md section 3.5](spec.md#35-pin-owner)) |
| 24 | sigrok decoders | UART, SPI, I²C, CAN, USB, JTAG, SWD and PS/2 have a decoder. 10BASE-T and SpaceWire do not. The UART decoder reads UPDI frames |
