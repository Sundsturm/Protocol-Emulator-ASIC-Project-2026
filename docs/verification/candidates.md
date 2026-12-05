# Candidates and surveyed repos

Survey taken Dec 4, 2026, from each repo's README, docs, tests and CI pages. Unless marked "CI", numbers are **the repo's own claims** and are unverified.

## Eligibility

| Repo | Role in this evaluation |
|---|---|
| thomasgilbert481/tt_um_loom | **Candidate** (pilot, first Adapter) |
| Sameerakhatoon/Jane-Street-Protocol-Emulator-ASIC-Competition ("TSE") | **Candidate** (its Judges are the starting Judge layer) |
| MarcosAsh/protocol-emulator | **Candidate** |
| Rishadd/protocol_emulator | Judge view only, self-reported, not re-run |
| fvannel/AstraPIO | Judge view only, self-reported, not re-run |
| matztron/tto_mini_kraken_IHP26b | Judge view only, self-reported, not re-run |
| lawrie/fpga_pio | Judge view only, self-reported, not re-run |

Local clones: `D:\James\Knowledge Base\test-protocol\` (the user mirrors them as `thomas-loom-protocol-emulator`, `TSE-protocol-emulator`, `marcos-protocol-emulator`). The harness points at upstream SHAs; mirrors are a convenience only.

## Competition entries (all Apache-2.0, all 8x4 tiles on IHP SG13 CMOS5L, all with a passing gds + precheck + gl_test CI run)

| Repo | HDL | Architecture | Instruction Memory | Protocols with tests | Verification (self-reported unless CI) | Red flags |
|---|---|---|---|---|---|---|
| Loom | Verilog | 4-thread barrel, custom ~60-op ISA, deadline-latched pin writes, bit engines | 1× IHP 512×16 SRAM | 26 Programs, 7 written after the hardware was frozen | 134+ cocotb, lockstep cosim, 10 sby incl. thread isolation, mutation 99.9%, all CI green | Slow corner about 43 MHz, below our 50 MHz must-close |
| TSE | SystemVerilog | 2 lanes, custom 16-bit ISA, CRC/stuffer/NRZI/DPLL helpers, crossbar, event unit | 512×32 SRAM | 27 specs; UART, SPI modes 0–3 both roles, I²C both roles | 44 cocotb + 547 pytest, Hypothesis lockstep, 19 sby with planted bugs, independent protocol Judges, local SDF GL | Stalled since Nov 10; no protocol driven at GL yet |
| MarcosAsh | Hardcaml → Verilog | 2 PIO-like cores, custom 16-bit ISA, deadline timer, on-chip timing-certificate kernel, RP2040 PIO → own-ISA translator | 3× IHP 512×16 SRAM | About 30, incl. UART, SPI, I²C, USB, CAN, JTAG | About 820 expect tests, about 240 cocotb, 35 sby, mutation 126/128, SDF GL replay jobs in CI (slow/typ), FPGA 34/42 | 2,397 commits (about 30 a day); its own agent audit found 76 issues; claims drift between docs |
| Rishadd | Verilog | 2 engines, custom 32-bit ISA | 512×32 two-port SRAM | Many claimed; local tests 71/72 | CI runs only 3 trivial cocotb tests | 17k PDN violations not judged; open TODOs |

None of the strong entries uses the RP2040 PIO instruction encoding. MarcosAsh reaches RP2040 Programs through a translator.

## Tiny Tapeout PIO designs and the RP2040 reference

| Repo | License | ISA | State Machines | Instruction Memory | Datapath | Host load | TT / PDK | CI | Tests |
|---|---|---|---|---|---|---|---|---|---|
| lawrie/fpga_pio | BSD-2 | RP2040 binary | 4 | 32×16 | 32-bit, FIFO 4×32 | Parallel bus / `$readmemh` | FPGA only | None | 10 Icarus testbenches, not self-checking |
| fvannel/AstraPIO | Apache-2.0 | Custom 10-bit | 1 + timed engine | 16×10 latches | 8-bit accumulator | SPI mode 0 + C driver | 1x2 tiles, sg13g2, 50 MHz | test/docs pass; precheck pass committed | 29 cocotb + differential vs reference (1,988 traces) + GL WS2812 |
| matztron/mini_kraken | Apache-2.0 | RP2040 encoding, cut down | 1 | 8×16 | 8-bit | Pin config mode | 1x2 tiles, sg13g2 | gds+precheck+gl pass, Sep 21, 2026 | 9 cocotb; uses pico-sdk pioasm; MicroPython SDK |

Known fpga_pio bugs: IRQ tied off, OUT/SET wider than 5 pins broken, no FIFO join, `MOV STATUS` unfinished.

## Pinned SHAs

Filled at clone time. Every score in the scorecard cites the SHA it was measured at.

| Repo | Upstream URL | SHA | Date recorded |
|---|---|---|---|
| Loom | https://github.com/thomasgilbert481/tt_um_loom | _to fill_ | |
| TSE | https://github.com/Sameerakhatoon/Jane-Street-Protocol-Emulator-ASIC-Competition | _to fill_ | |
| MarcosAsh | https://github.com/MarcosAsh/protocol-emulator | _to fill_ | |
| Rishadd | https://github.com/Rishadd/protocol_emulator | _to fill_ | |
| AstraPIO | https://github.com/fvannel/AstraPIO | _to fill_ | |
| mini_kraken | https://github.com/matztron/tto_mini_kraken_IHP26b | _to fill_ | |
| fpga_pio | https://github.com/lawrie/fpga_pio | _to fill_ | |

## License and attribution duties when we transplant

| License | What we must do |
|---|---|
| Apache-2.0 | Keep the `LICENSE` file; keep any `NOTICE` file and carry its text into ours; keep copyright headers; add a prominent "modified by" note to every file we change. Credit the original author in `info.yaml`, the README and the write-up. |
| BSD-2-Clause | Keep the copyright notice and license text in source and in docs. |
| MIT (cocotbext BFMs) | Keep the copyright notice if we vendor the code; not needed for a pip dependency. |

## Tier-1 checklist (Dec 4–6, Candidates only)

Tick each box per Candidate. A Candidate that fails a **must** item is dropped before Tier 2, and the reason is recorded here.

| Item | Must? | Loom | TSE | MarcosAsh |
|---|---|---|---|---|
| Cloned at a recorded SHA; LICENSE (and NOTICE, if any) present | must | | | |
| Its own sim tests run in our pinned stack (pass count reported, not scored) | must | | | |
| Its assembler builds a UART TX Program | must | | | |
| A Program can be loaded from cocotb through the design's own Host interface in under 1 day of Adapter work | must | | | |
| Yosys synthesis gives an area number we can reproduce | should | | | |
| Its own CI status at that SHA recorded (self-reported) | should | | | |
| Its own sby proofs run (count passed reported) | should | | | |
| mcy can mutate the RTL top without changes to their code | should | | | |
