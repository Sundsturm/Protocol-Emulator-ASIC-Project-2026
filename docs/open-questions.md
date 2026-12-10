# Open questions

The question numbers do not change. When a question has an answer, put the answer in the related document. Then move the question to [Closed](#closed).

Questions about owners, dates and team work (3, 9, 10, 43 and 64) are in [Linear](https://linear.app/orpheus016/project/jane-street-asic-160d89a77b40).

## Architecture references

These questions select the Threads ([ADR 0010](adr/0010-own-architecture.md)). Start with 79, 73 and 76. Their answers can reject the lead option.

**Procedure**

1. Examine the recommended references, or find a better one.
2. Write the **Answer**: a link, the page or section, and one sentence with the result. More than one reference is permitted.
3. Ask for a review. The reviewer reads the source and writes **Review**: *use*, *use in part* or *reject*, with the reason.
4. Put each accepted reference in [sources.md](sources.md). Put its numbers in [architecture-options.md](architecture-options.md).

A good reference has a measured area or clock value, a public document, and an author who does not depend on Loom. Silicon is better than an FPGA, and an FPGA is better than a simulation.

| # | Question | Start with these references | What to look for | Answer | Review |
|---|---|---|---|---|---|
| 72 | **Which RISC-V profile do we use?** RV32E, with or without compressed instructions? Can we remove instructions? Should we even use RSIC-V or perhaps there are better alternatives suited for our workload? | [RISC-V specification](https://github.com/riscv/riscv-isa-manual), [TinyQV](https://github.com/MichaelBell/tinyQV), [PicoRV32](https://github.com/YosysHQ/picorv32), [instruction subsets, arXiv 2505.04567](https://arxiv.org/pdf/2505.04567) | Area, clocks for each instruction, code size. Do compilers and tests still operate if we remove instructions? | | |
| 73 | **How does a Thread act at an exact time?** | [thesis EECS-2015-181](https://www2.eecs.berkeley.edu/Pubs/TechRpts/2015/EECS-2015-181.pdf) section 3.3, [FlexPRET](https://github.com/pretis/flexpret), [BIO article](https://www.bunniestudios.com/blog/2026/bio-the-bao-i-o-coprocessor/) ("quantum"), [XMOS XS1](https://www.xmos.com/download/The-XMOS-XS1-Architecture) (timers, timed ports) | Is the time absolute or relative? What occurs if the Thread is late? How many state bits are necessary? | | |
| 74 | **How do instructions read and write pins and FIFOs?** | [BIO article](https://www.bunniestudios.com/blog/2026/bio-the-bao-i-o-coprocessor/) (registers x16 to x31), [TI PRU, SPRUIJ2](https://www.ti.com/lit/pdf/spruij2) (R30, R31), [Nordic VPR](https://docs.nordicsemi.com/r/bundle/ps_nrf54l15/page/vpr.html) | Instructions for one pin change. Does a FIFO access stop the Thread? Does the method stay compatible with the compiler? | | |
| 75 | **How does a Thread react to a pin without a poll loop?** | [XMOS XS1](https://www.xmos.com/download/The-XMOS-XS1-Architecture) (events), [Propeller 2](https://p2docs.github.io/mirror/p2silicon.html) (events), [thesis EECS-2015-181](https://www2.eecs.berkeley.edu/Pubs/TechRpts/2015/EECS-2015-181.pdf)  section 3.3.2, our [Event Unit](spec.md#8-event-unit) | Clocks from pin to first instruction. Is a return address saved? What occurs with two events together? | | |
| 76 | **How many Threads do we need, and where are their registers?** | [FlexPRET](https://github.com/pretis/flexpret), [TinyQV](https://github.com/MichaelBell/tinyQV), [SERV](https://github.com/olofk/serv), [FazyRV](https://github.com/meiniKi/FazyRV), TSE `tse_cfg_bank.sv` | Area of latch, flip-flop and SRAM registers. Instructions per clock for each Thread. Which protocols must run together? | | |
| 77 | **Is a 512×32 memory sufficient for USB and CAN?** | IHP SRAM files in the PDK, TSE `tse_sram_512x32.sv`, [BIO article](https://www.bunniestudios.com/blog/2026/bio-the-bao-i-o-coprocessor/) (4 KiB for each core), a small open-source USB device for RISC-V | Code size of a USB device and a CAN node on RV32E, with and without compressed instructions | | |
| 78 | **Which bit work needs a Helper?** CRC, bit stuffing, NRZI, Manchester | TSE `tse_crc.sv`, `tse_stuffer.sv` and `tse_codec.sv`, [NXP FlexIO, AN12174](https://www.nxp.com/docs/en/application-note/AN12174.pdf), [Propeller 2](https://p2docs.github.io/mirror/p2silicon.html) (smart pins), TI PRU CRC | Can a Lane do it? Clocks per bit without the Helper. Area of the Helper | | |
| 79 | **Which official tests support RV32E and more than one Thread?** | [sail-riscv](https://github.com/riscv/sail-riscv), [riscv-formal](https://github.com/YosysHQ/riscv-formal), [riscv-arch-test](https://github.com/riscv-non-isa/riscv-arch-test), [Spike](https://github.com/riscv-software-src/riscv-isa-sim) | Support for RV32E, for our own instructions, and for a pipeline that changes the Thread in each clock. **This is the main reason for RV32E, so a negative answer changes the lead option** | | |
| 80 | **How do we make the PIO Lanes smaller?** | [BIO article](https://www.bunniestudios.com/blog/2026/bio-the-bao-i-o-coprocessor/) (the pin shifters use more area than the State Machine), [PIO clone of the same author](https://github.com/buncram/cram-soc/tree/cram/deps/pio), RP2040 datasheet section 3.5 | Which shifters can be smaller with 19 pins? Does the clone pass our [7 datasheet checks](evidence/README.md)? Also read the remark about patents in the article | | |

## Necessary for the ISA freeze

| # | Question | Effect | Answer |
|---|---|---|---|
| 48 | Must the Host load one Thread while other Threads run? Loom does not permit this. Lanes do. | The Host workflow test needs this function. A test on a Lane is possibly sufficient. [Proposal I4](isa/isa-improvements.md#i4-load-a-thread-while-other-threads-run) uses the memory slot of a stopped Thread. | |
| 53 | Do the owners approve the encodings and registers of the [ISA review](isa/isa-review.md#decisions)? [instructions.md](isa/instructions.md) shows them. The load check registers are in [registers.md](isa/registers.md). | All other work on the Threads uses them. | On hold: the Thread part waits for questions 72 to 79. The load check registers continue |
| 56 | Which change wins if a Thread, a Lane and the Host change one Shared Flag in the same clock? Loom and the RP2040 have different rules. We recommend the [two rules in the specification](spec.md#37-shared-flags). | A wrong rule can lose a signal between a Lane and a Thread. | |
| 57 | Can we get IEEE 802.3 clauses 7 and 14? The IEEE GET program possibly gives them for free. | Without them, the Ethernet values are second-hand. | |
| 58 | Does each RTL owner accept the [proposed files and ports](rtl/rtl-organization.md), and the [register addresses](rtl/rtl-organization.md#10-local-register-addresses)? The specification names the registers of Pin Owner, Matchers, Feeder, inversion, idle levels and Load Check, but gives no addresses. | Benches, models and RTL use these ports. | |
| 68 | Where is the Host setup of a Program: the Pin Owners, Matchers, Feeder and tick? Now only the comments contain it. We recommend directives in the source that the assembler writes into the image. MarcosAsh stores these settings with each Program. | Without this, each test and the driver repeat the setup by hand. [ADR 0009](adr/0009-safety-functions-on-after-reset.md) needs the owners and the CRC for each load. | |
| 59 | Must Pin Owner also protect the open-drain mask? In Loom, a Thread can write `OD_MASK` for all bidirectional pins. The specification filters only level and direction writes. We recommend that a write changes only the mask bits of owned pins. | A Thread can change the pad of a pin that it does not own. This is against [ADR 0002](adr/0002-host-assigned-pin-ownership.md). | |
| 60 | Can a Lane and a Thread take one Shared Flag together? A Thread tests the flag in stage X and clears it two edges later. Loom has a forward path between Threads, but a Lane does not see it. Question 56 is only about changes in the same clock. We recommend the forward path also for Lanes, and priority for the Thread in the same clock. | Two waiters can continue after one signal. | |
| 61 | Where does the Lane pin inversion operate: at the write, or at the pad? Does `OD_MASK` operate before or after it? The RP2040 inverts at the pad. | The pin level is different before the first write of the Lane. The official I²C example uses the inversion. | |
| 62 | Which Feeder does a Lane have after reset? We recommend the Host. | The model cannot give a result for this case. | |
| 63 | Can the Host read Lane Memory while the Lanes run? [Deviation D9](spec.md#711-deviations-from-the-rp2040) permits a read, but the memory has one read port for each Lane. We recommend a read only while one Lane is disabled, through the port of that Lane. | A third read port uses more area. | |
| 69 | Must a Matcher ignore short pulses? I²C fast mode needs a filter of 50 ns, which is 3 clocks. The filter adds approximately 47 flip-flops and 3 clocks of delay (estimate). We recommend one filter bit for each Matcher, if the trial synthesis permits it. | Without a filter, one pulse can stop an I²C transfer. | |

## Architecture and physical design

| # | Question | Effect |
|---|---|---|
| 18 | Can the chip close 60 MHz in all corners? The slowest path of the last Loom build is 20.9 ns. 60 MHz permits 16.7 ns. | Controls all rates and the Ethernet receiver. [ADR 0007](adr/0007-60-mhz-all-corners.md) gives the fallback. |
| 46 | What is the real area of two Lanes with latches? The estimate is 16–22 points, and 69–78% for the full chip. | No compared contest design has more than 66.6%. |
| 54 | Can IIC-OSIC-TOOLS build the chip on the local computer? WSL has 7 GB of memory and 16 threads now. Does the image have the LibreLane and PDK versions of the Tiny Tapeout action? | If not, we need a university server. The GitHub limit is 6 hours, and Loom uses 5 h 18 min. |
| 7 | Does the chip run on the PYNQ-Z1? The plan is a small known design first, then one Lane. The Arm cores of the PYNQ-Z1 or a Pico can be the Host. | It finds Host and timing errors before the tape-out. MarcosAsh and Rishadd already show an FPGA. |
| 42 | Who can get a Pico or a Pico 2? No board is available on Dec 8. A logic analyser is available. | Only a real board can confirm the [unclear points](spec.md#712-unclear-points-in-the-datasheet). Until then, we have one [recorded run](verification/golden-model/golden-model.md#62-recorded-rp2040-run). |
| 51 | What is the real pad delay, and which SPI devices operate at 15 MHz? Tiny Tapeout estimates 10 ns, and TSE estimates 24.2 ns in the worst case. | Controls the [SPI Program](spec.md#78-spi-at-4-clocks-per-bit) of the demo and the rate that we publish. |
| 25 | Which parts does 10BASE-T need? Transmit needs a line driver, a transformer and an oscillator with ±100 ppm. Receive needs a transformer, a termination and a line receiver with squelch. | Until we have an answer, 10BASE-T is a simulation only. |
| 49 | If the clock is 40 MHz, do we write new Programs for low-speed USB and CAN at 500 kbit/s? | Without new Programs, these two protocols operate only in the typical corner. |
| 71 | Does the RTL owner accept the [RTL proposals](rtl/rtl-improvements.md#2-changes) R2 to R6? | They are the plan for question 18. |

## Verification

| # | Question | Effect |
|---|---|---|
| 23 | Do Loom and its SRAM model build with Verilator? Loom uses Icarus. | Verilator is our primary simulator. |
| 17 | What is the correct Workload size? The plan is 1 million clocks and 10 seeds. | Larger Workloads need more time. Decide after the first run. |
| 8 | Which CI jobs run for each pull request, and which run each night? | All Workloads, seeds and simulators together can use more than the free CI time. |
| 5 | Do these tools operate as planned: cocotb with Allure, PyVSC with cocotb 2.1, TSE Judges on other designs, Icarus with SDF? | Each tool has a test and an alternative in [tooling.md](verification/tooling.md#tool-trials). |
| 4 | What is the scope of the formal proofs? | Loom has 10 proof groups. Our time contracts are new. |
| 36 | Do SystemVerilog covergroups in Verilator 5.052 operate with Loom? | The dashboard uses them. The alternative is cocotb-coverage. |
| 27 | Who supplies an external bus model for SWD, PS/2, CAN and low-speed USB? A search on Dec 8 found none for cocotb. | We use the Loom bus models to drive the pins, and TSE Judges and sigrok to check them ([list](verification/golden-model/golden-model.md#21-references-for-each-protocol)). |
| 55 | Which public random value and which list do we use for the [Drawn Protocols](verification/levels.md#drawn-protocols)? Publish them before the draw. | A method that we select after the draw proves nothing. |

## Workloads and Emulator

| # | Question | Effect |
|---|---|---|
| 20 | Can the Program read a 36-byte ITCH message through a FIFO of 8 bytes? | Controls the Program design and the FIFO depth. |
| 26 | Can itch-book update the order book after each message? | If not, we write a small order book. |
| 30 | Does page 3 of the Essenceia profile contain an order book? | Necessary only if question 26 has a negative answer. |
| 19 | Does the full OUCH 5.0 order fit? It uses approximately 100 of the 512 words. | If not, the chip sends a short frame. |
| 22 | What are the conditions of use for the NASDAQ sample data? | Controls if we can put a sample in the repository. |
| 31 | Do our Behavioural Models run in Pyodide? | Controls the stretch version without a server. |
| 32 | How do the Essenceia libraries and itch-book run in a browser? | The stretch version has no server. |
| 33 | How does the RTL simulation send data to the Emulator and receive step commands? | The [RTL engine](emulator/emulator.md#3-engines) needs this. |
| 34 | How large are the recorded traces, and where do we host them? | Static pages have size limits. |
| 65 | What is the shortest distance between two edges in [Workload F](verification/levels.md#workload-f-edge-capture)? We estimate 17 to 20 clocks: the redirect, then one read, one `PUSH` and one `ARM`. The Host reads one word in 128 clocks or more. | Controls the claim "logic analyser". A long burst needs the data memory. |
| 66 | Which matching library do we use for the exchange? `order-matching` is MIT, has cancel orders, and changed in September 2026. LightMatchingEngine is MIT, but its last change was in January 2022. | If no library gives events for each order, we write a small one. |
| 67 | Does the Fast Path fit together with UART replies and the marker pin? The Threads share 512 words. | If not, the Host reads the replies only in the testbench. |

## Closed

| # | Subject | Answer |
|---|---|---|
| 29 | Loom Programs to test | None. We do not use Loom Programs in our chip ([ADR 0010](adr/0010-own-architecture.md)) |
| 38 | Correct Loom claims | Not necessary. We use only the numbers in [evidence](evidence/README.md) |
| 70 | Proposals I1 to I3 for the Loom instruction set | Withdrawn ([list](isa/isa-improvements.md#withdrawn)) |
| 1 | Our own contribution | PIO Lanes, Event Units, Pin Owner, Ethernet receiver and safety functions ([spec.md section 12](spec.md#12-comparison)) |
| 2 | ADRs 0001–0004 after the selection of Loom | Amended on Dec 7. ADR 0001 is partly replaced |
| 6 | Self-reported sign-off | We use the CI sign-off files. We build only our own chip. See question 18 |
| 11 | Points for RP2040 compatibility | No points. It stays a badge |
| 12 | Programs for the Candidates | Not necessary, because the comparison stopped. We write SpaceWire and UPDI only for our chip, in approximately 4 hours each |
| 13 | Unplanned Protocols | SpaceWire and UPDI. A search did not find them in Loom, TSE, MarcosAsh and Rishadd. UPDI replaced MIPI RFFE on Dec 8, because the RFFE specification is only for MIPI members |
| 14 | sigrok as a second observer | Yes, as a tool only |
| 15 | PRU research | The comparison is in [spec.md section 12](spec.md#12-comparison). One benchmark is planned. We have not read the TI reference manual |
| 16 | Rubrics for Readability and Differentiation | Not necessary. That view of the Scorecard is not in use |
| 21 | Event Unit in Loom | Loom has none. We add one for each Thread |
| 28 | Protocol order | [spec.md section 4](spec.md#4-protocol-requirements). I²C with many Controllers is a stretch test. UART at 3 Mbit/s is a measurement only |
| 35 | Cut order for the Emulator | Remove the model in Pyodide first, then the browser replay, the Compare view and the RTL engine |
| 37 | Coverview has no testplan view | Accepted. Coverview links to the testplanner report |
| 39 | Block for the Hardcaml experiment | The Event Unit |
| 40 | Workload requirements | [spec.md sections 4 and 5](spec.md#4-protocol-requirements). We measure Host throughput and interrupt delay first |
| 41 | FPGA board | PYNQ-Z1. An AMD RFSoC board is the alternative. The fit of the full chip is not tested |
| 44 | Lane words from a 16-bit Thread | Copy the 16 bits into the two halves ([spec.md section 7.7](spec.md#77-pins-flags-and-fifos)) |
| 45 | RP2040 IRQ flags and Loom `SFLAGS` | One register ([spec.md section 3.7](spec.md#37-shared-flags)) |
| 47 | 10BASE-T receive on a Lane | No. A separate block receives the frames ([ADR 0008](adr/0008-ethernet-receiver-at-60-mhz.md)) |
| 50 | Pin Owner for CAN | Owner code 7, all Threads ([spec.md section 3.5](spec.md#35-pin-owner)) |
| 52 | `ARM` rule of the Event Unit | Changed. `ARM` keeps pending events, and the hardware does not save a return address ([review](isa/isa-review.md)) |
| 24 | sigrok decoders | UART, SPI, I²C, CAN, USB, JTAG, SWD and PS/2 have a decoder. 10BASE-T and SpaceWire do not. The UART decoder reads UPDI frames |
