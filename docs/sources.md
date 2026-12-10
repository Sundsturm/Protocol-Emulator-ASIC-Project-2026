# Sources and credit

This file is the only record of what we take from other designs and what we make. It covers the instruction sets, the RTL, the verification, the Programs and the layout.

[candidates.md](candidates.md) contains the checks of the other designs. [tooling.md](verification/tooling.md) contains the tools and their versions.

**Contents**

1. [Dependence on Loom](#1-dependence-on-loom)
2. [How to use this file](#2-how-to-use-this-file)
3. [Instruction sets](#3-instruction-sets)
4. [RTL](#4-rtl)
5. [Verification](#5-verification)
6. [Programs](#6-programs)
7. [Layout](#7-layout)
8. [Credit](#8-credit)
9. [Versions](#9-versions)

## 1. Dependence on Loom

**The Threads depend on Loom. The PIO Lanes do not.** We measured these values on Dec 8, 2026, against Loom at `bd6dc4d`.

| Part | From Loom | Not from Loom |
|---|---|---|
| Thread instructions | 64 of 69, with the same encodings | 5: `ARM`, `DISARM`, `LPUSH`, `LPOP`, `LPEEK` |
| Thread CSRs | 27 of 31 | 4 |
| Behaviour of the Threads and the Host Port | Almost all. The text is in the Loom repository and not in ours | Events, Faults, Lane access, Load Check |
| Assembler and generator | 97% of 3,182 lines are equal to Loom lines | Register generator, Program manager |
| PIO Lane instructions | None | RP2040 datasheet |
| RTL files in [blocks.yaml](../test/verif/blocks.yaml) | 15 of 36. One of them is the generated decoder | 20 of our own, 1 from TSE |
| RTL files in the repository | 1, the generated decoder | 20 stubs without behaviour |
| Programs | 9 of 23 start from a Loom Program | 14. One is a draft, and all other Programs are stubs |
| Thread model | Nothing. The reference is not selected ([golden-model.md section 7](verification/golden-model/golden-model.md#7-thread-block)) | All model blocks (planned) |

**These parts are on hold.** [ADR 0010](adr/0010-own-architecture.md) stopped the use of Loom for the chip. The table shows what the decision about the Threads must replace or remove.

Keep the credit in this file and in the file headers while a file contains Loom text.

## 2. How to use this file

The owner of a part selects its source. The column "Recommended" is only a start point. [Linear](https://linear.app/orpheus016/project/jane-street-asic-160d89a77b40) gives the owners.

1. Examine the sources in the row. The links in [section 9](#9-versions) give the repositories.
2. Select one source, or write your own code.
3. Write the decision in the row: the source, the date and your initials.
4. If you copy code, obey [section 8](#8-credit).
5. Make sure that the part passes our bench. A test result of the source is not sufficient.

The column "Type" has one of these values:

| Type | Meaning |
|---|---|
| **Copy** | The file contains code or text from a different design |
| **Idea** | We write the code. A different design or document gives the method |
| **Own** | We found no source in the designs that we examined |

The decision is **open** if no ADR and no owner selected a source.

## 3. Instruction sets

| Part | Sources that are available | Recommended | Type | Decision |
|---|---|---|---|---|
| Thread instruction set | RISC-V specification, RV32E; TI PRU (SPRUIJ2); XMOS XS1; FlexPRET; TSE `isa/tse_isa.yaml`; MarcosAsh `src/isa.ml` | RV32E, with our own pin and time functions | Document | Open, [ADR 0010](adr/0010-own-architecture.md) |
| Exact time in a Thread | FlexPRET; BIO "quantum"; XMOS XS1 | Compare them ([question 73](open-questions.md#architecture-references)) | Idea | Open |
| Pins and FIFOs as registers | BIO; TI PRU; Nordic VPR | Compare them ([question 74](open-questions.md#architecture-references)) | Idea | Open |
| Events in a Thread | XMOS XS1 events; Propeller 2 events; TI Task Manager | Own rules. The connection to the Thread is open | Idea | Own, [ADR 0001](adr/0001-n-state-machines-with-event-unit.md) |
| Lane access from a Thread | BIO blocking registers; our `LPUSH`, `LPOP`, `LPEEK` | Select it with the Threads | Idea | Open |
| Edge Timestamp | TI eCAP; TSE `tse_event_unit.sv`; MarcosAsh `edge_stamps.ml` | Own register with the eCAP method | Idea | Own, ADR 0001 |
| PIO Lane instructions | RP2040 datasheet, chapter 3 | Datasheet, without changes | Copy of the encodings | Datasheet, [ADR 0006](adr/0006-pio-lanes-beside-loom-threads.md) |
| Assembler of the Threads | GNU or LLVM tools for RISC-V; TSE `tools/tseasm` as an example | GNU or LLVM tools, if we select RV32E | Tool | Open |
| Assembler of the Lanes | `pioasm` from the Pico SDK | `pioasm` | Tool | `pioasm` |
| One table for decoder, assembler and reference | `riscv-opcodes`; TSE `tools/gen_isa.py` | Select it with the Threads | Tool, idea | Open |
| Table of the Host registers | TSE `isa/tse_regs.yaml` | Own table with the TSE method | Idea | Own, `isa/registers.yaml` |
| Host setup in the Program file | MarcosAsh `program_config.ml` | Own directives | Idea | Open, [question 68](open-questions.md) |
| Static timing check | MarcosAsh `pio/` and `kernel.ml`; TSE `tools/tsec` | MarcosAsh `pio_check` for Lanes. Open for Threads | Tool | Open ([I5](isa/isa-improvements.md#i5-check-the-timing-of-each-program)) |

## 4. RTL

fpga_pio and mini_kraken are not in this table. They fail our checks from the RP2040 datasheet, so we use them only as Negative DUTs.

| Block | Sources that are available | Recommended | Type | Decision |
|---|---|---|---|---|
| Thread pipeline | PicoRV32; TinyQV; SERV; FazyRV; FlexPRET; BIO RTL | Own, or one small RISC-V core that we change | Open | Open, [ADR 0010](adr/0010-own-architecture.md) |
| ALU, registers, timer | A part of the selected core; TSE `tse_cfg_bank.sv` for latches | Select them with the Threads | Open | Open |
| Helpers: CRC, stuffing, line codes | TSE `tse_crc.sv`, `tse_stuffer.sv`, `tse_codec.sv`; Rishadd `crc_unit.v`, `line_coder.v` | TSE, only if a Critical Loop needs the Helper | Copy | Open, [question 78](open-questions.md#architecture-references) |
| Thread FIFO | Rishadd `fifo.v`; MarcosAsh `host_fifo.ml` | Own | Own | Open |
| Host Port | TSE `tse_host_spi.sv`, `tse_loader.sv`; Rishadd `spi_slave.v`, `mgmt.v` | TSE, with registered decode | Copy | Open |
| Instruction Memory | TSE `tse_sram_512x32.sv`; MarcosAsh `sram_macro.ml` | TSE, if we select 512×32 | Copy | Open, [question 77](open-questions.md#architecture-references) |
| Memory slots for the Host | TSE `tse_slot_arb.sv` | Own, with the TSE method | Idea | Open ([I4](isa/isa-improvements.md#i4-load-a-thread-while-other-threads-run)) |
| Memory test | TSE `tse_selftest.sv` | TSE | Copy | TSE |
| PIO Lanes | RP2040 datasheet. AstraPIO `pio_fifo.v` for latch FIFOs | Own | Own code | Own, ADR 0006 |
| Latch storage for settings | TSE `tse_cfg_bank.sv` | TSE | Copy | Open ([R4](rtl/rtl-improvements.md#r4-put-the-host-settings-in-latches)) |
| Lane Feeder, Shared Flags | None. The flag rules come from the RP2040 and Loom | Own | Own | Own |
| Event Unit | TSE `tse_event_unit.sv` has a different function | Own | Own | Own, ADR 0001 |
| Pin Owner | Rishadd `pin_mgr.v`, for the lock and the flags | Own | Idea | Own, [ADR 0002](adr/0002-host-assigned-pin-ownership.md) |
| Pins and synchronizers | TSE `tse_xbar.sv`, `tse_sync.sv`; RP2040 datasheet | Own | Idea | Open |
| Pin release after a missed deadline | MarcosAsh `fail_safe` proof and engine | Own | Idea | Own, [ADR 0009](adr/0009-safety-functions-on-after-reset.md) |
| Idle level of each output | TSE `tse_xbar.sv` | Own | Idea | Own, ADR 0009 |
| Load Check | TSE `tse_loader.sv`, CRC-32 | Own | Idea | Own, ADR 0009 |
| Ethernet transmitter | IEEE 802.3; a Lane; TSE `tse_codec.sv` and `tse_crc.sv` | Compare a Lane with a small block | Open | Open |
| Ethernet receiver | MarcosAsh `frame_rx.ml`; Loom branch `erx`; TSE `tse_dpll.sv` | Own, with the MarcosAsh structure. Calculate the gain schedule again, because it came from Loom | Idea | Own, [ADR 0008](adr/0008-ethernet-receiver-at-60-mhz.md) |

## 5. Verification

A design must not be the judge of its own behaviour. Thus no row uses a Loom result as the final decision about a protocol.

### 5.1 References and models

| Part | Sources that are available | Recommended | Type | Decision |
|---|---|---|---|---|
| Protocol rules | NXP UM10204, USB 2.0, Bosch CAN 2.0, ECSS-E-ST-50-12C, IEEE 802.3 and others | Published specifications | Document | [Authority order](verification/golden-model/golden-model.md#1-authority-order) |
| Bus models | cocotbext-uart, -i2c, -spi, -jtag (MIT); `Talha-Dmr/spacewire-light-verification` (MIT) | These packages | Tool | [List](verification/golden-model/golden-model.md#21-references-for-each-protocol) |
| Bus models for SWD, PS/2, CAN and USB | Loom `tools/protomodels` | Loom, only to drive the pins | Copy | [Question 27](open-questions.md) |
| Judges | TSE `verif/judges` (Apache-2.0) | TSE. First compare each limit with the specification | Copy | TSE |
| Judges for SpaceWire and UPDI | None | Own | Own | Own |
| Second observer | sigrok decoders (GPL-3) | sigrok, as a tool only | Tool | sigrok |
| PIO Lane model | Datasheet. Checks: pioemu (Apache-2.0), rp2040js (MIT) | Own | Own | Own |
| Recording of a real RP2040 | MarcosAsh `test/board/start_hold_pio` | MarcosAsh | Copy | MarcosAsh |
| Thread model | sail-riscv; Spike; riscv-arch-test; riscv-formal | The official RISC-V tools, if we select RV32E | Tool | Open, [question 79](open-questions.md#architecture-references) |
| Models of the other blocks | Only `spec.md` | Own | Own | Own |
| Expected Results | Datasheets and specifications | A person calculates them | Own | Own |
| Negative DUTs | fpga_pio (BSD-2), mini_kraken (Apache-2.0) | The two designs | Copy | [List](verification/golden-model/golden-model.md#9-negative-duts) |
| PRU benchmark | TexasInstruments/pru-simulator (BSD-3) | TI | Copy | TI |

### 5.2 Benches and methods

| Part | Sources that are available | Recommended | Type | Decision |
|---|---|---|---|---|
| Block benches | None in Loom. TSE `verif/blocks` gives examples | Own | Own | Own |
| Test helpers that drive or record pins | Loom `test/`; TSE `verif/` | Own. Use a Loom helper only if no better tool is available | Copy | Open |
| First testpoints | `spec.md`; protocol specifications | Own | Own | Own |
| Random Thread Programs | riscv-dv and other RISC-V generators | Select it with the Threads | Tool | Open |
| Formal proofs | Loom `formal/`; TSE `formal/`; Rishadd `formal/pin_mgr.sby`; riscv-formal (ISC) | Examples only. Write the contracts from `spec.md` | Idea | [Question 4](open-questions.md) |
| Receiver proof | MarcosAsh `formal/frame_roundtrip.sv` | MarcosAsh, as an example for `ERX-07` | Idea | Open |
| Mutation setup | Loom; MarcosAsh | Examples for mcy | Idea | Open |
| Gate-level tests with SDF | MarcosAsh `gl_sdf`; TSE `verif/glsdf` | MarcosAsh | Copy | MarcosAsh |
| Gate-level test in CI | tt-gds-action `gl_test` (Apache-2.0) | Tiny Tapeout | Tool | Tiny Tapeout |
| Silicon tests | tt-micropython-firmware (Apache-2.0) | Tiny Tapeout | Tool | Tiny Tapeout |
| Public draw of protocols | MarcosAsh `docs/flexibility.md` | Own [procedure](verification/levels.md#drawn-protocols) | Idea | [Question 55](open-questions.md) |
| FPGA test with a Pico as the Host | Rishadd `host/` | Own | Idea | [Question 7](open-questions.md) |
| DV dashboard | `chipsalliance/i3c-core` (Apache-2.0) | i3c-core | Copy | i3c-core |

### 5.3 Emulator and market application

| Part | Source | License | Type |
|---|---|---|---|
| PRU core, device contract, server pattern | [TexasInstruments/pru-simulator](emulator/emulator.md#7-what-we-take-from-the-ti-simulator) | BSD-3 | Copy |
| Observer, server and browser patterns | rp2040pio-docs, soundpaint/rp2040pio, MarcosAsh `playground/` | — | Idea |
| ITCH decoder and XML layout | Essenceia/TotalView_ITCH_5.0_C_lib | CC BY-NC 4.0 | Copy |
| OUCH library | Essenceia/OUCH_5.0_C_lib | CC BY-NC 4.0. `nasdaq_ouch.xml` is MIT | Copy |
| ITCH file replay, demo only | Essenceia/NASDAQ_server_C_lib | CC BY-NC 4.0 | Copy |
| Matching engine, after a trial | `order-matching` (khrapovs/OrderBookMatchingEngine) | MIT | Tool |
| Trading replay page | FINOS Perspective 5.11 | Apache-2.0 | Tool |
| Python in the browser (stretch) | Pyodide | MPL-2.0 | Tool |
| Timing diagram, alternative to our own panel | Surfer web build | EUPL-1.2 | Tool |
| Latency method | Essenceia/low-latency-ethernet, adilsondias-engineer/fpga-trading-systems | MIT, Apache-2.0 | Idea |
| Market Engine, Emulator UI, Workloads | Own | — | Own |

**Essenceia libraries.** Our project is non-commercial, so we can use them. Keep them in a separate folder with their license and the name of the author. They are test tools and are not in the chip.

## 6. Programs

[programs.yaml](../isa/programs/programs.yaml) gives the start point and the status of each Program.

| Programs | Start point | Type |
|---|---|---|
| `uart_tx`, `uart_rx` | `raspberrypi/pico-examples` (BSD-3) | Copy |
| `spi_controller` | Our [specification](spec.md#78-spi-at-4-clocks-per-bit). It has a draft | Own |
| `spi_target`, `i2c_controller`, `i2c_target`, `usb_ls_device`, `eth_tx`, `jtag_controller`, `swd_controller`, `ps2_host`, `can_node` | Protocol specifications. On hold until the Threads are selected | Own |
| `eth_rx`, `spacewire_*`, `updi`, market and Workload Programs | Protocol specifications and `spec.md` | Own |

## 7. Layout

| Part | Sources that are available | Recommended | Type | Decision |
|---|---|---|---|---|
| Timing and repair settings | TSE `src/config.json`; MarcosAsh `src/config.json`; Loom `src/config.json` | TSE | Copy | Open ([R3](rtl/rtl-improvements.md#r3-use-the-tse-layout-settings-in-the-first-build)) |
| Constraint file | TSE `src/tse.sdc` | TSE, without its SRAM false path | Copy | Open |
| Power connections of the SRAM | Loom `src/pdn_cfg.tcl`; TSE `src/pdn_cfg.tcl` | Loom. It also has one 512×16 macro | Copy | Open |

Do not use the power connections of MarcosAsh or Rishadd. Their CI files show [power-grid violations](candidates.md#did-the-contest-designs-reach-their-specifications).

## 8. Credit

| License | Duty |
|---|---|
| Apache-2.0 | Keep `LICENSE`, `NOTICE` and the copyright headers. Mark each file that we change. Name the author in `info.yaml`, the README and the write-up |
| BSD-2-Clause, BSD-3-Clause | Keep the copyright notice and the license text in the source and the documents |
| MIT | If we copy the code into our repository, keep the copyright notice |

**For each copied file**

1. Put the repository, the commit, the original path and the license in the header.
2. If you change the file, write "Changed by us" in the header.
3. Put the license text in the same folder, as in `isa/tools/LICENSE.loom`.
4. Keep this header if you rename or divide the file.

**For the write-up.** The contest asks how we used AI tools. In each commit, name the AI tool if it wrote a part of the change. The owner of the part is responsible for the result.

**Work that is not done**

- `README.md` is still a template. `info.yaml` has a title, an author and a description (Dec 9), but `top_module` and `source_files` are still the template values.

## 9. Versions

We used the versions of the contest and PIO designs for all checks and measurements. We only read the RISC-V designs.

| Name | Repository | Version | License | Newer commits on Dec 8 |
|---|---|---|---|---|
| Loom | [thomasgilbert481/tt_um_loom](https://github.com/thomasgilbert481/tt_um_loom) | `bd6dc4d`, and branch `erx` at `73faa1f` | Apache-2.0 | Yes: `0de5295`. `erx` has no completed layout |
| TSE | [Sameerakhatoon/Jane-Street-Protocol-Emulator-ASIC-Competition](https://github.com/Sameerakhatoon/Jane-Street-Protocol-Emulator-ASIC-Competition) | `97104e6` | Apache-2.0 | No |
| MarcosAsh | [MarcosAsh/protocol-emulator](https://github.com/MarcosAsh/protocol-emulator) | `7089bdd`. The local copy is `368ac5d` | Apache-2.0 | Yes: `25bb7c7` |
| Rishadd | [Rishadd/protocol_emulator](https://github.com/Rishadd/protocol_emulator) | `ab665d6` | Apache-2.0 | No |
| AstraPIO | [fvannel/AstraPIO](https://github.com/fvannel/AstraPIO) | `2e645a4` | Apache-2.0 | No |
| mini_kraken | [matztron/tto_mini_kraken_IHP26b](https://github.com/matztron/tto_mini_kraken_IHP26b) | `abb5d50` | Apache-2.0 | No |
| fpga_pio | [lawrie/fpga_pio](https://github.com/lawrie/fpga_pio) | `f38be97` | BSD-2 | No |
| BIO | [Article](https://www.bunniestudios.com/blog/2026/bio-the-bao-i-o-coprocessor/), [RTL](https://github.com/baochip/baochip-1x/tree/main/rtl/modules/bio_bdma/rtl) | Article read Dec 8 | To confirm | — |
| FlexPRET | [pretis/flexpret](https://github.com/pretis/flexpret) | README read Dec 8 | BSD-3 | — |
| SERV, FazyRV | [olofk/serv](https://github.com/olofk/serv), [meiniKi/FazyRV](https://github.com/meiniKi/FazyRV) | READMEs read Dec 8 | ISC, MIT for `rtl/` | — |
| RP2040 | Datasheet RP-008371-DS-2 | Chapter 3 | Document | — |
| TI Sitara AM335x, PRU | SPRUIJ2, SPRAC90G, SPRACE8A | [List](spec.md#12-comparison) | Documents | — |

Local copies of Loom, TSE and MarcosAsh are in `D:\James\Knowledge Base\test-protocol\`.
