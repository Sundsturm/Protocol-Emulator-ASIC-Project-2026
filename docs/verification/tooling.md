# Tooling

Order of preference: what this repo already has → what IIC-OSIC-TOOLS ships → an existing pip package or Apache-2.0 project → a reference request to the user → our own code, last.

## Pinned stack

| Tool | Version | From | Use |
|---|---|---|---|
| IIC-OSIC-TOOLS | 2026.11 | Container image | Everything below unless marked pip |
| cocotb | 2.1.0 | IIC-OSIC-TOOLS | Testbench runtime |
| pyuvm | 5.0.0 | IIC-OSIC-TOOLS | Structure: sequences, scoreboards |
| PyVSC | to pin | pip | Constrained random + functional coverage |
| cocotb-coverage | 2.0 | pip | Coverage fallback if PyVSC fails on cocotb 2.1 |
| cocotbext-uart, cocotbext-i2c | to pin | pip (Forencich, MIT) | G1 BFMs |
| cocotbext-spi | to pin | pip (schang412, MIT) | G1 BFM, modes 0–3 |
| Icarus Verilog | image version | IIC-OSIC-TOOLS | SDF gate-level sim; second simulator for the determinism cross-check |
| Verilator | 5.054 | IIC-OSIC-TOOLS | **Primary simulator**, FST waveforms, line/toggle coverage; ships UVM 2020-3.2 as the SV-UVM fallback |
| Yosys + slang | 0.71 | IIC-OSIC-TOOLS | Synthesis area, SystemVerilog front end for TSE |
| SymbiYosys, eqy, mcy | image version | IIC-OSIC-TOOLS | Formal, equivalence, mutation |
| LibreLane + OpenSTA | image version | IIC-OSIC-TOOLS | Re-harden the Baseline; STA corners |
| FuseSoC | 2.4.6 | pip | One `.core` per Candidate; runs cocotb through Edalize |
| pyvcd, vcdvcd | to pin | pip | Write and diff traces |
| Allure | to pin | CLI | Trend history from JUnit XML |
| Surfer | image version | IIC-OSIC-TOOLS | Waveform viewing |
| pioemu | to pin | pip (Apache-2.0) | ISA golden for RP2040-ISA designs only |
| sigrok-cli + libsigrokdecode | to pin | distro package (GPL-3, tool only) | G3 cross-check decoder on waveforms (`make sigrok`) |
| fst2vcd | image version | GTKWave tools | Convert Verilator FST to VCD for sigrok and vcdvcd |
| itch-book | 0.2.1 | pip (MIT) | Workload D golden order book (BBO, L2, L3) |
| Python | the IIC-OSIC-TOOLS image's version | IIC-OSIC-TOOLS | Pinned with the image, not separately |

SV-UVM is added only if pyuvm cannot express a needed check. cocotb samples in its ReadOnly phase, so clocking blocks are not needed.

## Repo layout and entry points (decided Dec 5)

Loom's layout is kept as transplanted, so `test/` stays where Tiny Tapeout's `gl_test` expects cocotb tests and `firmware/` keeps the Programs. Our harness goes in a new `verif/` folder. A top-level Makefile wraps FuseSoC:

| Target | Runs |
|---|---|
| `make isa` | ISA level: Loom cosim + observer layer |
| `make pin` | Pin level: scenarios and Workloads A/B/C |
| `make app` | Application level: Workload D, both modes |
| `make sigrok` | G3 decoder cross-check on saved waveforms |
| `make coverage` | Functional + Verilator line/toggle coverage report |
| `make dashboard` | Metrics JSON → Markdown summary, radar page, Perspective replay page |

## Reuse map

| Piece | Source | License | How it is used |
|---|---|---|---|
| Protocol Judges | TSE repo | Apache-2.0 | Starting G2 Judge layer, re-reviewed against specs |
| Lockstep cosim pattern | Loom, TSE (Hypothesis) | Apache-2.0 | Model for our RTL-vs-ISA-model differential test |
| SDF GL replay CI jobs | MarcosAsh `gl_sdf` | Apache-2.0 | Corner GL sim for the Baseline and our chip |
| Mutation setup | Loom, MarcosAsh | Apache-2.0 | Example mcy configs |
| Formal property style | Loom (thread isolation), TSE (planted bugs), riscv-formal (trace + generic checks) | Apache-2.0 / ISC | Pattern for our temporal contracts |
| UART/SPI/I²C BFMs | cocotbext packages | MIT | G1 stimulus and monitors |
| ISA golden model + every-cycle cosim | Loom `tools/loomisa`, `test/test_cosim.py` | Apache-2.0 | ISA level, plus our observer layer |
| Stretch-protocol Programs (10BASE-T, USB-LS, JTAG, SWD, PS/2, CAN) | Loom `firmware/` | Apache-2.0 | Verified by our Pin level |
| Observer architecture | rp2040pio-docs emulator | — | Pattern only, for the ISA-level observer layer |
| Golden order book | itch-book | MIT | Workload D |
| Testplan and coverage structure | OpenTitan DV (hjson testplans) | Apache-2.0 | Method reference only; nothing imported |
| GL test in CI | tt-gds-action `gl_test` | Apache-2.0 | Zero-delay GL on every push |
| Silicon tests | tt-micropython-firmware | Apache-2.0 | Runs cocotb v2 tests on the chip via the RP2350 (March) |
| Baseline RTL, assembler, host tools, cosim, formal | Loom (thomasgilbert481/tt_um_loom) | Apache-2.0 | The provisional Baseline (ADR 0005) |
| March C− MBIST | TSE `src/tse_selftest.sv` | Apache-2.0 | Adapted to Loom's SRAM |
| ITCH 5.0 decoder, message layout XML | Essenceia/TotalView_ITCH_5.0_C_lib | CC BY-NC 4.0 | Workload D: decode check via ctypes; XML drives our generic ITCH packer |
| OUCH 5.0 encode/decode | Essenceia/OUCH_5.0_C_lib | CC BY-NC 4.0 (its `nasdaq_ouch.xml` is MIT) | Workload D: decode the chip's orders; expand short frames in fallback mode |
| ITCH day-file → MoldUDP64 replay | Essenceia/NASDAQ_server_C_lib | CC BY-NC 4.0 | Later, demo only: real-data replay |
| Live and replay dashboard | FINOS Perspective 5.11 (`perspective-python` + browser WASM) | Apache-2.0 | Workload D dashboard |
| ITCH/MoldUDP64/OUCH method | Essenceia/low-latency-ethernet (MIT), adilsondias-engineer/fpga-trading-systems (Apache-2.0) | — | Cited as references in the write-up |
| Playground: Python in the browser | Pyodide | MPL-2.0 | Web Model mode runs Loom's golden model and the scenario peers ([playground.md](playground.md)) |
| Playground: live timing diagram | Surfer web build + Waveform Control Protocol | EUPL-1.2 | Pins and timing panel |
| Playground: trading panel | FINOS Perspective | Apache-2.0 | Same as the Workload D dashboard |
| Playground: server + viewers pattern | soundpaint/rp2040pio | GPL-2 (pattern only, no code copied) | Simulation server with separate Code, FIFO, GPIO and timing viewers |
| Playground: browser playground pattern | MarcosAsh `playground/` | Apache-2.0 (pattern only) | Static GitHub Pages hosting of a model compiled for the browser |

**Essenceia licence handling** (project decision, Dec 5): we use the CC BY-NC 4.0 libraries because this project is non-commercial. They stay in their own folder, with their `LICENSE.md` and the author's credit kept. They are test-side tools and are never compiled into the chip.

## Custom code we expect to write

Estimates are lines of Python unless stated. Each item has been checked against the reuse map, and nothing found covers it.

| Item | Size | Why it cannot be reused |
|---|---:|---|
| Adapter × 3 (FuseSoC `.core` + Python) | ~150 each | Each Candidate's Host interface is different |
| Scenario runner | ~300 | Glues BFMs, Workloads and Adapters |
| Judge glue (if TSE Judges need wrapping) | ~150 | Depends on the generality spike |
| Unplanned Protocol checkers (SpaceWire, MIPI RFFE) | ~150 each | None known; reference request below may remove this |
| Workload A/B/C generator | ~300 | None known; reference request below may remove this |
| Metrics collector → JSON | ~150 | Specific to our scorecard |
| Radar page | ~200 HTML/JS | Specific to our scorecard; uses an off-the-shelf chart library |
| Scenario Programs in each Candidate's ISA | per Candidate | Must be in their ISA by definition |
| Workload D: generic ITCH packer from Essenceia's XML | ~150 | Essenceia has no encoder |
| Workload D: ctypes wrappers for Essenceia ITCH/OUCH | ~100 | Glue only |
| Workload D: Oracle/Spec models, slippage (itch-book is the book) | ~100 | Specific to our metrics |
| Workload D: dashboard data export + Perspective page | ~200 | Layout only; Perspective does the grid and charts |
| Workload D: tick-to-trade Program in Loom's ISA | ~150 words | Ours by definition |
| Playground (stretch, Jan 8–15): server, record schema, panels, Pyodide bootstrap | ~900 incl. ~400 HTML/JS | Specific to our chip and scenario; Perspective and Surfer do the heavy views |

Expected total: about 2,550 lines plus the Programs (more if stretch-protocol monitors must be written, open question 27), and about 900 more for the playground stretch.

## Spikes (time-boxed, before Tier 2)

| Spike | Box | Question | Fallback |
|---|---|---|---|
| cocotb → Allure | 1 h | Does Allure read cocotb's JUnit XML with usable history? | JUnit + a plain HTML trend table |
| PyVSC on cocotb 2.1 | 1 h | Does PyVSC install and randomize inside cocotb 2.1? | cocotb-coverage 2.0 + Python `random` with pinned seeds |
| TSE Judge generality | 2 h | Do TSE's Judges work on a pin trace from another design without changes? | Thin checkers of our own, reviewed against G0 |
| FuseSoC + cocotb in the container | 1 h | Does `fusesoc run` drive cocotb through Edalize in IIC-OSIC-TOOLS? | Plain cocotb Makefiles per Candidate |
| Icarus SDF accuracy | 2 h | Which SDF constructs from LibreLane does Icarus ignore? | Report GL results with the caveat |

## Reference requests for the user

Please look for existing projects for each of these before we write anything:

1. ~~March C− memory BIST~~ **Resolved Dec 5:** TSE's `src/tse_selftest.sv` already has one.
2. **Workload or traffic generator** for cocotb that produces seeded bursty traffic with timestamps, or any generic "event schedule" library we could feed into the BFMs.
3. **VCD trace-diff tool** that compares two VCDs by signal and cycle and reports the first divergence (beyond vcdvcd).
4. **SpaceWire and MIPI RFFE reference models or decoders** in Python, or confirmation that libsigrokdecode has decoders for them (replaces the earlier SENT/TM1637 request: Loom already ships both).
5. **A cocotb + pyuvm protocol scoreboard example** for UART, SPI or I²C that we can copy the structure from.
6. **A small public NASDAQ ITCH 5.0 sample slice and its terms of use**, for the real-data demo (NASDAQ publishes sample day files; we need to know if a cut can be committed or must be downloaded at run time).
7. **A FINOS Perspective example of a static, server-free replay page** (WASM in the browser, loading a file), to copy for the replay dashboard.
8. ~~Python order-book library~~ **Resolved Dec 5:** itch-book (MIT) is the golden book, pending the per-message update spike (open question 26).
9. **Any open-source "tick-to-trade" latency or slippage analysis tooling** (Python notebooks, dashboards) whose metric definitions we could align with, so our numbers read the way trading engineers expect.
10. **cocotb bus models or monitors for the stretch protocols**: 10BASE-T (line level, Manchester), USB low-speed, JTAG, SWD, PS/2, CAN, SpaceWire, MIPI RFFE. cocotbext-eth covers MII/GMII, not the 10BASE-T line. If none exist, sigrok decoders become the monitors (open question 27).
11. **An I²C multi-controller arbitration model** for cocotb (cocotbext-i2c models one Controller), for the arbitration-loss case in Workload C.
12. **Existing browser-based chip or microcontroller simulators with pin and timing panels** (Wokwi-style, open source) whose UI we could reuse for the playground instead of writing panels.
13. **A Surfer web-build embedding example** that drives the waveform live through the Waveform Control Protocol (WCP).
14. **A Pyodide example that runs a cycle-level hardware model with a live UI**, to copy the bootstrap and the update loop.
