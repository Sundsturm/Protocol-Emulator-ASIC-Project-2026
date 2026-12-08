# Tools

Use this order when you select a tool:

1. A tool that this repository already has.
2. A tool in IIC-OSIC-TOOLS.
3. A pip package or an Apache-2.0 project.
4. A [reference request](#reference-requests).
5. Our own code.

## Tools and versions

"Image" means the IIC-OSIC-TOOLS image 2026.11. "Pin" means that we must select and record a version.

| Tool | Version | Source | Use |
|---|---|---|---|
| cocotb | 2.1.0 | Image | Testbench |
| pyuvm | 5.0.0 | Image | Base of each [bench](organization.md#1-parts-of-a-bench) |
| Verilator | 5.054 | Image | **Primary simulator**, FST waveforms, code coverage, covergroups |
| Icarus Verilog | Image | Image | Gate-level simulation with SDF, determinism check |
| Yosys with slang | 0.71 | Image | Area, SystemVerilog input |
| SymbiYosys, eqy, mcy | Image | Image | Formal proofs, equivalence, mutation |
| LibreLane, OpenSTA | Image | Image | Hardening, timing corners |
| Surfer | Image | Image | Waveforms |
| fst2vcd | Image | GTKWave | Conversion for sigrok and vcdvcd |
| Python | Image | Image | All scripts |
| PyVSC | Pin | pip | Random inputs |
| cocotb-coverage | 2.0 | pip | Alternative to PyVSC |
| cocotbext-uart, cocotbext-i2c | Pin | pip (MIT) | Bus models |
| cocotbext-spi | Pin | pip (MIT) | Bus model, modes 0–3 |
| cocotbext-jtag | 0.4.0 | pip (MIT) | Bus model |
| FuseSoC | 2.4.6 | pip | One `.core` file for each DUT |
| pyvcd, vcdvcd | Pin | pip | Trace files |
| WaveDrom | Pin | npm or pip | Timing diagrams |
| testplanner | Pin a commit | `antmicro/testplanner` | Testplan report |
| info-process | Pin a commit | `antmicro/info-process` | Coverage data for Coverview |
| Coverview | Pin a commit | `antmicro/coverview` | Coverage dashboard |
| Allure | Pin | CLI | Result history |
| sigrok-cli, libsigrokdecode | Pin | Package (GPL-3, tool only) | Second observer |
| itch-book | 0.2.1 | pip (MIT) | Reference order book |
| pioemu | `df98f77f0a` | pip (Apache-2.0) | Check of the PIO Lane model |
| pioasm | Pin | pico-sdk (BSD-3) | Assembler for PIO Lane Programs |
| pio_check | `7089bdd` | `MarcosAsh/protocol-emulator`, `pio/` (Apache-2.0) | Static timing of PIO Programs. It needs OCaml 5.2 (OxCaml) |
| pico-examples | `0d62f75baf` | `raspberrypi/pico-examples` (BSD-3) | Official PIO programs |
| rp2040js | `a4068f7b65` | `wokwi/rp2040js` (MIT) | Check of PIO results. It is not cycle-accurate |
| pru-simulator | `e9dc9b8a67` | `TexasInstruments/pru-simulator` (BSD-3) | [PRU benchmark](../golden-model/golden-model.md#10-ti-pru-benchmark) |

For coverage, run Verilator with `--coverage`. Then run `verilator_coverage --write-info --filter-type {line,branch,toggle,expr,covergroup}`.

### pyuvm and uvmdvgen

We selected **pyuvm** on Dec 7. `uvmdvgen` from OpenTitan generates a SystemVerilog UVM environment.

| | pyuvm with cocotb | uvmdvgen |
|---|---|---|
| Installation | `pip install`. It can use the Loom cocotb tests | OpenTitan `dv_lib` and its configuration files |
| Simulators | Verilator and Icarus, also at gate level | Verilator 5.052 or later. Not Icarus |
| Our code | Short Python code | Generated code, but we write the drivers, monitors and scoreboards |
| Python models | Direct use | DPI or a new model |
| Industry use | Increases | Standard |
| Risk in 5 weeks | Low | High |

We also use the OpenTitan testplan format through testplanner. Use SystemVerilog UVM only if pyuvm cannot do a necessary check.

## Dashboards and displays

| Display | Question | Type | Tool | Date |
|---|---|---|---|---|
| [Emulator](../emulator/emulator.md) | What does the chip do in this clock? | Live, interactive | FastAPI, WebSocket, our own UI | Dec 30 |
| Trading replay | What did the trading system do in this run? | Static page | FINOS Perspective | Dec 30 |
| [DV dashboard](#dv-dashboard) | What is tested, and what is missing? | Static pages from CI | testplanner, Coverview, Scorecard page | Jan 8 |
| [Block map](#visual-tools) | Which file, bench and result belong to this block? | Static page from CI | `blocks.yaml` | Jan 8 |

## DV dashboard

We copy the flow of `chipsalliance/i3c-core`:

```
cocotb results ──► testplanner ──► testplan report
Verilator .dat ──► .info ──► info-process ──► Coverview
metrics JSON ──► Scorecard page
```

- `cocotbxml-to-hjson` converts the cocotb results for testplanner.
- `info-process` has the steps `transform`, `merge --test-list` and `pack`. The example is `scripts/process_code_coverage.sh` in i3c-core.
- Coverview and testplanner have no common data format. The Coverview setting `testplan_link` opens the testplan report.

## Visual tools

These four tools show results to a person. They do not decide a pass or fail result. The folder is `test/verif/viz/`.

| Tool | Input | Output | Used for |
|---|---|---|---|
| **First-difference report** | Two traces from the comparison | One HTML page: clock, block, signal, the two values, the instruction, and a timing diagram of approximately 20 clocks | Debug of Level 1, trace comparison in CI |
| **Timing diagrams** | A row of a result table | One SVG diagram. If the result is empty, the diagram shows only the inputs | Approval of Expected Results, diagrams in the documents |
| **Transaction view** | Transactions from the Monitors | Text adjacent to the pins in Surfer, for example "START, 0x50, ACK" or "out pins, 1" | Debug of Levels 2 and 3 |
| **Block map page** | `test/verif/blocks.yaml`, test results, coverage | One static page. A click on a block shows its RTL, bench, testpoints, coverage and last result | Dashboard, write-up |

The block map and the report show names of model files, but never model code.

The [cut order](organization.md#8-order-dates-and-cut-order) removes the block map and the timing diagrams first. The first-difference report and the transaction view stay.

## Folders and commands

[organization.md](organization.md#2-folders-and-files) gives the folders of `test/verif/`. The other folders are:

- `src/rtl/` contains our fork and the stubs of the new blocks, with one folder for each block. The Adapter selects the fork or the Stand-in DUT.
- `test/` contains the tests that Tiny Tapeout runs at gate level. `test/verif/` contains our benches.
- `golden/` contains the Behavioural Models. `emulator/` contains the Emulator.
- `firmware/` contains our Programs.
- `third_party/` contains read-only copies: `loom` at `bd6dc4d` and `pru-simulator` at `e9dc9b8`. They are planned.

The commands are planned. The first benches add them.

| Command | Function |
|---|---|
| `make block BLOCK=lane_sm` | One block bench |
| `make level1` | All block benches, the co-simulation and Workload E |
| `make level2 PROTOCOL=uart` | One protocol. Without `PROTOCOL`, all protocols and Workloads F and G |
| `make workload W=d SEED=1` | One Workload |
| `make emulator` | Starts the server and opens the Emulator |
| `make level3` | Host workflow, concurrent protocols, Workloads A to D and H to J |
| `make golden` | Tests of the Behavioural Models |
| `make sigrok` | sigrok decode of saved waveforms |
| `make coverage` | Code and functional coverage for Coverview |
| `make testplan` | Testplan report, and a check of `blocks.yaml` |
| `make diff A=<trace> B=<trace>` | First-difference report |
| `make dashboard` | All pages for GitHub Pages |

## Reused code

| Part | Source | License | Use |
|---|---|---|---|
| RTL, assembler, Host tools, co-simulation, formal proofs | Loom | Apache-2.0 | Baseline and Stand-in DUT |
| Behavioural Model for Threads | Loom `tools/loomsim` | Apache-2.0 | Level 1, after the [audit](../golden-model/golden-model.md#72-audit-of-loomsim) |
| First testpoints | Loom `docs/VERIFICATION.md` | Apache-2.0 | `test/verif/testplan/` |
| Programs for stretch protocols | Loom `firmware/` | Apache-2.0 | Level 2 |
| Test helpers, co-simulation and directed tests | Loom `test/` | Apache-2.0 | [Refactored](organization.md#7-refactor-of-the-loom-tests) into our benches. The frozen copy stays |
| Random Thread Programs | Loom `tools/loomgen` | Apache-2.0 | Sequences for `loom_core` and the full chip |
| Judges | TSE | Apache-2.0 | Layer G2, after a check with the protocol specifications |
| March C− memory test | TSE `src/tse_selftest.sv` | Apache-2.0 | Instruction Memory |
| Gate-level jobs with SDF | MarcosAsh `gl_sdf` | Apache-2.0 | Corner simulation |
| SpaceWire link partner | `Talha-Dmr/spacewire-light-verification` at `eb00dd6` | MIT | Layer G1. It has parity, credit and fault checks |
| Recorded RP2040 run | MarcosAsh `test/board/start_hold_pio` at `7089bdd` | Apache-2.0 | Layer G4, check of the PIO Lane model |
| Receiver proof | MarcosAsh `formal/frame_roundtrip.sv` | Apache-2.0 | Example for `ERX-07` |
| Negative DUTs | fpga_pio, mini_kraken | BSD-2, Apache-2.0 | [Test of our Lane tests](../golden-model/golden-model.md#9-negative-duts) |
| Mutation configuration | Loom, MarcosAsh | Apache-2.0 | Examples for mcy |
| Formal style | Loom, TSE, riscv-formal | Apache-2.0, ISC | Examples for our contracts |
| Dashboard flow | `chipsalliance/i3c-core` | Apache-2.0 | Makefile, scripts and CI |
| Gate-level test in CI | tt-gds-action `gl_test` | Apache-2.0 | Each push |
| Silicon tests | tt-micropython-firmware | Apache-2.0 | cocotb tests on the chip |
| ITCH decoder and XML layout | Essenceia/TotalView_ITCH_5.0_C_lib | CC BY-NC 4.0 | Workload D |
| OUCH library | Essenceia/OUCH_5.0_C_lib | CC BY-NC 4.0 (`nasdaq_ouch.xml` is MIT) | Workload D |
| ITCH file replay | Essenceia/NASDAQ_server_C_lib | CC BY-NC 4.0 | Demo only |
| Trading replay page | FINOS Perspective 5.11 | Apache-2.0 | Static display |
| PRU core, device contract, server pattern | TexasInstruments/pru-simulator at `e9dc9b8` | BSD-3 | [Emulator](../emulator/emulator.md#7-what-we-take-from-the-ti-simulator), Workload E |
| Matching engine | `order-matching` (khrapovs/OrderBookMatchingEngine) | MIT | Exchange, after a trial |
| Python in the browser | Pyodide | MPL-2.0 | Emulator (stretch) |
| Timing diagram | Surfer web build | EUPL-1.2 | Alternative to our own timing panel |
| Observer, server and browser patterns | rp2040pio-docs, soundpaint/rp2040pio, MarcosAsh `playground/` | Pattern only | No copied code |
| Latency method | Essenceia/low-latency-ethernet, adilsondias-engineer/fpga-trading-systems | MIT, Apache-2.0 | References for the write-up |

**Essenceia libraries.** Our project is non-commercial, so we can use them. Keep them in a separate folder with their license and the name of the author. They are test tools and are not in the chip.

## Our own code

The unit is lines of Python, unless the table gives a different unit.

| Part | Size | Reason |
|---|---:|---|
| Golden frame: clock rule, trace, comparison | 250 | Our blocks must change together |
| PIO Lane pair model | 700 | No emulator has two State Machines, IRQ, the divider and the synchronizer |
| Pins, Event Unit, Host registers, safety functions and chip layer | 700 | Only our specification defines them |
| Ethernet receiver model and transmitter | 350 | No known tool at the bit level |
| Expected results and Shared Bug changes | 400 (and 250 CSV rows) | They must not come from a model |
| Adapters for Loom and our fork | 180 | The Host interface is specific |
| Shared library: base classes, agents, scoreboards | 900 | It connects the bus models, Adapters, Judges and models |
| 12 block benches | 1,800 (and 400 SystemVerilog) | Loom has no block benches |
| Level 2 and Level 3 environments | 600 | Specific to our protocols and Workloads |
| Visual tools | 500 (150 are HTML and JS) | They use our trace and manifest formats |
| Workload A, B and C generator | 300 | No known tool |
| Judges for SpaceWire and UPDI | 300 | No known tool |
| Judge connection | 150 | Depends on the tool trial |
| Metrics collector | 150 | Specific to the Scorecard |
| Workload D: packer, library wrappers, references, export | 550 | Specific to the application |
| Dashboard scripts | 60 | Copied from i3c-core and changed |
| Scorecard page | 200 (HTML and JS) | Specific to the Scorecard |
| Covergroup module | 150 (SystemVerilog) | Specific to our ISA |
| Testplan | 300 (Hjson) | Content |
| Workload D Program | 150 (words) | Specific to our ISA |
| Emulator | 2,200 (1,200 are HTML and JS) | Specific to our chip |
| Market Engine: exchange interface, feed, book, strategy, risk checks | 700 | Specific to Workloads D and H |
| Workloads E, F, G, I, J | 600 | Specific to our chip |

## Tool trials

Do these trials in the first week. Stop each trial at the time limit.

| Trial | Limit | Question | Alternative |
|---|---|---|---|
| Allure | 1 h | Can Allure read the cocotb results? | JUnit files and a simple HTML table |
| PyVSC | 1 h | Does PyVSC operate with cocotb 2.1? | cocotb-coverage 2.0 and Python `random` |
| FuseSoC | 1 h | Does `fusesoc run` start cocotb in the image? | cocotb Makefiles |
| TSE Judges | 2 h | Do the Judges operate on Loom pin traces without changes? | Our own small checkers |
| Covergroups | 2 h | Do bound covergroups compile with Loom, and are they in the `.info` file? | cocotb-coverage in the testplan report |
| Dashboard | 2 h | Do testplanner and info-process operate on our first results? | `genhtml` |
| pioemu | 2 h | Does pioemu run the official UART and SPI programs? | Manual results until a Pico is available |
| PRU simulator | Done on Dec 8 | It runs a poll loop. It does not include the input delay ([evidence](../evidence/README.md#ti-pru-reaction)) | — |
| `order-matching` | 1 h | Does it give an event for each accept, fill and cancel, with a constant result for each seed? | Our own small matching code |
| Emulator speed | 2 h | How many clocks each second does the Model engine show through WebSocket? | Send only changed values, and update the screen 20 times each second |
| WaveDrom | 1 h | Does it draw a result row with 20 clocks and 10 signals clearly? | Our own small SVG script |
| Surfer transactions | 2 h | Can Surfer show text from our Monitors adjacent to the pins? Which file format is necessary? | Text signals in an additional VCD file |
| pyuvm | 2 h | Does one small bench operate with cocotb 2.1 in Verilator and Icarus? | Our own base classes with the same part names |
| Icarus SDF | 2 h | Which SDF parts does Icarus ignore? | Give the limit with the results |

## Reference requests

Find an existing project for each item before we write code.

1. A traffic generator for cocotb with seeds, bursts and time stamps.
2. A tool that compares two VCD files and shows the first difference.
3. A second observer for SpaceWire and UPDI in Python or sigrok.
4. An example of a cocotb and pyuvm scoreboard for UART, SPI or I²C.
5. A small NASDAQ ITCH 5.0 sample and its conditions of use.
6. A static FINOS Perspective page that replays a file.
7. Open-source tools for tick-to-trade latency or slippage.
8. cocotb models for 10BASE-T, USB low-speed, SWD, PS/2 and CAN. A search on Dec 8 found none.
9. An I²C arbitration model for cocotb.
10. An open-source browser simulator with pin and timing displays.
11. An example of a Surfer web build that a different program controls.
12. A Pyodide example with a cycle-level hardware model.

13. Recordings of official PIO programs on a real RP2040 or RP2350, for UART, SPI and two State Machines.

Closed requests: the March C− test is in TSE, and the order book is itch-book. The SpaceWire bus model is `Talha-Dmr/spacewire-light-verification`, and the JTAG bus model is cocotbext-jtag.
