# Tools

This file gives the versions, the setup and the trial results of the verification tools. [TOOLING.md](../../TOOLING.md) gives the tool and the command for each task of each role.

Use this order when you select a tool:

1. A tool that this repository already has.
2. A tool in IIC-OSIC-TOOLS.
3. A pip package or an Apache-2.0 project.
4. A [reference request](#reference-requests).
5. Our own code.

## Setup

We use the IIC-OSIC-TOOLS image **2026.09** (`hpretl/iic-osic-tools:2026.09`). The image has no root access. Do these steps in the container:

1. Run `scripts/setup_venv.sh`. This step makes `.venv` with the Python packages of `test/verif/requirements.lock`.
2. Run `scripts/setup_tools.sh`. This step installs the other tools into `/foss/designs/.local`.
3. Add `/foss/designs/.local/bin` to `PATH`. `/foss/designs/.bashrc` does this.
4. Run `scripts/check_tools.sh --check`. Each tool must run, and each version must agree with `test/verif/tools.lock`.

To change a version:

1. Change `test/verif/requirements.in` or the version table in `scripts/setup_tools.sh`.
2. Run `scripts/setup_venv.sh --update` or `scripts/setup_tools.sh <tool>`.
3. Run `scripts/check_tools.sh`. This step writes `tools.lock` again.
4. Commit the two lock files with the change.

`/foss/designs` is on the host disk, so `/foss/designs/.local` stays after a rebuild of the container. Do not install tools in `~/.local`. A rebuild deletes that folder.

### Status, Dec 9, 2026

The setup of PER2-9 is complete. All 14 tool trials have a result (see [Trial results](#trial-results)).

| Part | Status |
|---|---|
| Container tools, venv, local tools | `scripts/check_tools.sh --check` passes. No difference to `tools.lock` |
| OxCaml and `pio_check` | Not installed. Not necessary now. The build stops with "out of memory" in a WSL with 7.6 GB |
| Verilator FST | Does not build in the image (`lz4.h` is missing). Use VCD |
| Tool trials | 14 of 14 have a result: 6 Pass, 8 Pass with a workaround, 0 Fail |
| CI `gds`, `gl_test`, `precheck` | Pass. `info.yaml` has a title, an author, a description and the pinout of [spec.md](../spec.md#34-pins), section 3.4 |
| CI `docs` | Failed because the pinout and the sections of `docs/info.md` were empty. They are filled on Dec 9 |
| CI `viewer` | Fails: "Ensure GitHub Pages has been enabled". An owner of the repository must enable GitHub Pages, with "GitHub Actions" as the source |
| CI `test` | Passes on the template design |

**Open work:**

- The top module is still the template `tt_um_example`. The planned name is `tt_um_protocol_emulator`. The top module and `pe_top` are not stubs yet. When they exist, `info.yaml`, `test/Makefile` and `test/tb.v` change, and the template test stops.
- Do the speed trial (#18) again with the Model engine.
- Give the limit of Icarus with each gate-level result: no setup, hold or width checks (#15).

## Tools and versions

The two lock files contain the exact versions. This table gives the main versions only.

| Source | Meaning |
|---|---|
| Image | IIC-OSIC-TOOLS 2026.09 |
| venv | `test/verif/requirements.lock`, installed by `scripts/setup_venv.sh` |
| Local | `scripts/setup_tools.sh`, installed into `/foss/designs/.local` |
| Pin | Not installed yet. Select a version and record it |

| Tool | Version | Source | Use |
|---|---|---|---|
| cocotb | 2.1.0 | Image, venv | Testbench. `test/requirements.txt` also uses 2.1.0 |
| pyuvm | 5.0.0 | Image, venv | Base of each [bench](organization.md#1-parts-of-a-bench). Trial #7: Pass |
| Verilator | 5.052 | Image | **Primary simulator**, VCD waveforms, code coverage, covergroups. FST does not build in the image, because `lz4.h` is missing |
| Icarus Verilog | 14.0 (devel) | Image | Gate-level simulation with SDF, determinism check |
| Yosys with slang | 0.69, slang 11.0 | Image | Area, SystemVerilog input |
| SymbiYosys, eqy, mcy | 0.69 | Image | Formal proofs, equivalence, mutation |
| EBMC | 6.2 | Local (BSD) | Second model checker. It reads SystemVerilog and checks the SymbiYosys proofs |
| LibreLane | 3.1.0.dev3 | Image | Hardening. Tiny Tapeout needs 3.1.0.dev4 or later for `ihp-sg13cmos5l` ([question 54](../open-questions.md)) |
| OpenSTA, OpenROAD | 3.1.0, 26Q3 | Image | Timing corners |
| Surfer | 0.7.0 | Image | Waveforms |
| GTKWave, fst2vcd | 4.0.0 (prealpha) | Image | Conversion for sigrok and vcdvcd |
| covered | 20090802 | Image (GPL-2, tool only) | Second view of line and toggle coverage |
| Verible | v0.0-4294 | Image | Format and lint |
| svlint | 0.9.5 | Local (MIT) | Lint rules in CI |
| Python | 3.12.3 | Image | All scripts |
| PyVSC | 1.1.0 | venv | Random inputs. Trial #9: Pass |
| cocotb-coverage | 2.0 | venv | Alternative to PyVSC |
| cocotbext-uart, cocotbext-i2c | 0.1.4, 0.1.2 | venv (MIT) | Bus models |
| cocotbext-spi | 0.6.2 | venv (MIT) | Bus model, modes 0–3 |
| cocotbext-jtag | 0.4.0 | venv (MIT) | Bus model |
| FuseSoC | 2.4.7 | Image, venv | One `.core` file for each DUT. Trial #10: Pass with a workaround |
| pyvcd, vcdvcd | 0.5.2, 2.6.0 | venv | Trace files |
| WaveDrom | 2.0.3.post3 | venv | Timing diagrams. Trial #19: Pass |
| testplanner | `4c190dd` | venv (Apache-2.0) | Testplan report |
| info-process | `58cb48a` | venv (Apache-2.0) | Coverage data for Coverview |
| Coverview | `e02e77f` | Local (Apache-2.0) | Coverage dashboard. Built with Node.js 26.14.0 |
| Allure | 2.46.2 | Local (Apache-2.0) | Result history. It needs Java 17 from the image. Trial #11: Pass with a workaround |
| sigrok-cli, libsigrokdecode | 0.8.0-git-5df4311 | Local AppImage (GPL-3, tool only) | Second observer. sigrok has only nightly builds, so `tools.lock` records the SHA-256 |
| itch-book | 0.2.1 | venv (MIT) | Reference order book |
| fastapi, uvicorn, websockets | 0.166.0, 0.56.0, 17.4 | venv (MIT, BSD-3) | Emulator server and WebSocket. Trial #18: Pass with a workaround |
| pioemu | `df98f77f0a` | venv (Apache-2.0) | Check of the PIO Lane model. The pip name is `rp2040-pio-emulator`. Trial #14: Pass with a workaround |
| pioasm | 2.3.1 | Local, pico-sdk-tools (BSD-3) | Assembler for PIO Lane Programs |
| pio_check | `7089bdd` | `MarcosAsh/protocol-emulator`, `pio/` (Apache-2.0) | Static timing of PIO Programs. Not installed: it needs OxCaml 5.2.0+ox, and we do not need it now (Dec 9). The OxCaml build stops with "out of memory" in a WSL with 7.6 GB |
| pico-examples | `0d62f75baf` | `raspberrypi/pico-examples` (BSD-3) | Official PIO programs |
| rp2040js | `a4068f7b65` | `wokwi/rp2040js` (MIT) | Check of PIO results. It is not cycle-accurate |
| pru-simulator | `e9dc9b8a67` | `TexasInstruments/pru-simulator` (BSD-3) | [PRU benchmark](golden-model/golden-model.md#10-ti-pru-benchmark) |

pio_check, pico-examples, rp2040js and pru-simulator are source copies. They go into `third_party/` (PER2-19).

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

| Display | Question | Type | Tool |
|---|---|---|---|
| [Emulator](../emulator/emulator.md) | What does the chip do in this clock? | Live, interactive | FastAPI, WebSocket, our own UI |
| Trading replay | What did the trading system do in this run? | Static page | FINOS Perspective |
| [DV dashboard](#dv-dashboard) | What is tested, and what is missing? | Static pages from CI | testplanner, Coverview, Scorecard page |
| [Block map](#visual-tools) | Which file, bench and result belong to this block? | Static page from CI | `blocks.yaml` |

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

## Folders and commands

[organization.md](organization.md#2-folders-and-files) gives the folders of `test/verif/`. The other folders are:

- `src/rtl/` contains our RTL and the stubs of the new blocks, with one folder for each block. The Adapter selects the fork or the Stand-in DUT.
- `test/` contains the tests that Tiny Tapeout runs at gate level. `test/verif/` contains our benches.
- `test/golden/` contains the Behavioural Models. `emulator/` contains the Emulator.
- `isa/` contains the instruction and register tables. `isa/tools/` contains the generator and the assembler. `isa/programs/` contains our Programs ([isa.md](../isa/isa.md)).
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

[sources.md](../sources.md#5-verification) lists all reused code, with the source, the license and the decision.

## Our own code

The unit is lines of Python, unless the table gives a different unit.

| Part | Size | Reason |
|---|---:|---|
| Golden frame: clock rule, trace, comparison | 250 | Our blocks must change together |
| PIO Lane pair model | 700 | No emulator has two State Machines, IRQ, the divider and the synchronizer |
| Pins, Event Unit, Host registers, safety functions and chip layer | 700 | Only our specification defines them |
| Ethernet receiver model and transmitter | 350 | No known tool at the bit level |
| Expected results and Shared Bug changes | 400 (and 250 CSV rows) | They must not come from a model |
| Adapters for Loom and our chip | 180 | The Host interface is specific |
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

Stop each trial at the time limit. Each trial has a GitHub sub-issue of #1. The files of each trial are in [`docs/evidence/trials/`](../evidence/trials/). The details are in [Trial results](#trial-results).

| Trial | Issue | Limit | Question | Alternative | Result |
|---|---|---|---|---|---|
| Allure | #11 | 1 h | Can Allure read the cocotb results? | JUnit files and a simple HTML table | **Pass with a workaround** |
| PyVSC | #9 | 1 h | Does PyVSC operate with cocotb 2.1? | cocotb-coverage 2.0 and Python `random` | **Pass** |
| FuseSoC | #10 | 1 h | Does `fusesoc run` start cocotb in the image? | cocotb Makefiles | **Pass with a workaround** |
| TSE Judges | #12 | 2 h | Do the Judges operate on Loom pin traces without changes? | Our own small checkers | **Pass** |
| Covergroups | #8 | 2 h | Do bound covergroups compile with Loom, and are they in the `.info` file? | cocotb-coverage in the testplan report | **Pass with a workaround** |
| Dashboard | #13 | 2 h | Do testplanner and info-process operate on our first results? | `genhtml` | **Pass with a workaround** |
| pioemu | #14 | 2 h | Does pioemu run the official UART and SPI programs? | Manual results until a Pico is available | **Pass with a workaround** |
| PRU simulator | #16 | 1 h | It runs a poll loop and does not include the input delay ([evidence](../evidence/README.md#ti-pru-reaction)). Does it also run in the IIC-OSIC-TOOLS container? | Run it on Windows and copy the results | **Pass** |
| `order-matching` | #17 | 1 h | Does it give an event for each accept, fill and cancel, with a constant result for each seed? | Our own small matching code | **Pass with a workaround** |
| Emulator speed | #18 | 2 h | How many clocks each second does the Model engine show through WebSocket? | Send only changed values, and update the screen 20 times each second | **Pass with a workaround** (stand-in engine) |
| WaveDrom | #19 | 1 h | Does it draw a result row with 20 clocks and 10 signals clearly? | Our own small SVG script | **Pass** |
| Surfer transactions | #20 | 2 h | Can Surfer show text from our Monitors adjacent to the pins? Which file format is necessary? | Text signals in an additional VCD file | **Pass** |
| pyuvm | #7 | 2 h | Does one small bench operate with cocotb 2.1 in Verilator and Icarus? | Our own base classes with the same part names | **Pass** |
| Icarus SDF | #15 | 2 h | Which SDF parts does Icarus ignore? | Give the limit with the results | **Pass with a workaround** |

### Trial results

A result has one of these values:

- **Pass:** the tool does what the question asks. We use it.
- **Pass with a workaround:** the tool operates, but only with a change that the text gives.
- **Fail:** we use the alternative.
- **Open:** not done yet. The reason is in the text, if the trial is blocked.

All trials ran in IIC-OSIC-TOOLS 2026.09, with the packages of `requirements.lock`.

#### pyuvm (#7): Pass

pyuvm 5.0.0 operates with cocotb 2.1.0 in Verilator 5.052 and in Icarus 14.0.

- **Bench:** [`trials/pyuvm/`](../evidence/trials/pyuvm/). The DUT is an 8-bit adder with a register. The bench has the parts of [organization.md section 1](organization.md#1-parts-of-a-bench): sequence, Sequencer, Driver, passive Monitor, Scoreboard with analysis FIFOs, Environment and test.
- **Result:** 50 random items with seed 1. All sums are correct in the two simulators.
- **Negative check:** we added an error to a copy of the adder (+1 if `a[0]` and `b[0]` are 1). The Scoreboard stops the test: `199+221: expected 420, got 421`.
- **Notes:** each DUT needs a `timescale`. Without it, Icarus uses a precision of 1 s and refuses a 10 ns clock. Build Verilator with `-j 1` while a different large job runs. The container has 7 GB of memory.

#### PyVSC (#9): Pass

PyVSC 1.1.0 operates with cocotb 2.1.0 in Icarus 14.0 and in Verilator 5.052.

- **Test:** [`trials/pyvsc/`](../evidence/trials/pyvsc/). The DUT is the adder of the pyuvm trial. A `randobj` gives 200 items with a `dist` constraint and a sum constraint. A covergroup has two coverpoints and a cross.
- **Result:** all 200 sums are correct. The cross coverage is 100 %. Seed 1 gives the same first item `(225, 22)` in the two simulators and in each run.
- **Notes:** set the seed on each object with `obj.set_randstate(vsc.RandState.mkFromSeed(seed))`. PyVSC has no global seed. Write each weight of `vsc.dist` as `vsc.weight((low, high), w)`. One `randomize()` takes approximately 2 ms. For Workloads with many items, measure the time.

#### FuseSoC (#10): Pass with a workaround

FuseSoC 2.4.7 starts the pyuvm bench in Icarus and in Verilator. Set `GPI_USERS` before `fusesoc run`.

- **Core:** [`trials/fusesoc/adder.core`](../evidence/trials/fusesoc/adder.core). It uses the edalize `sim` flow with `cocotb_module`. [`run.sh`](../evidence/trials/fusesoc/run.sh) starts the two targets.
- **Result:** the pyuvm test passes in the two simulators.
- **Workaround:** edalize 0.6.8 sets `LIBPYTHON_LOC`, but not `GPI_USERS`. cocotb 2.x needs `GPI_USERS`. Without it, the simulation stops with `No GPI_USERS specified`. `run.sh` sets `GPI_USERS="$(cocotb-config --libpython);$(cocotb-config --pygpi-entry-point)"`.
- **Notes:** for Icarus, set `iverilog_options: ["-g2012"]`. Without it, Icarus does not read SystemVerilog. The cocotb test module must be in `PYTHONPATH`.
- **Problem found:** the image sets `PYTHONPATH`. Thus the image packages hid the packages of `.venv`, for example pyvcd 0.4.2 and not 0.5.2. `scripts/setup_venv.sh` now puts `.venv` first, and `scripts/check_tools.sh` checks the location of each locked package.

#### Allure (#11): Pass with a workaround

Allure 2.46.2 reads the cocotb `results.xml` files without a plugin, because they are JUnit files. Add the simulator name to each result first.

- **Files:** [`trials/allure/`](../evidence/trials/allure/). [`run.sh`](../evidence/trials/allure/run.sh) runs the pyuvm trial and makes a report.
- **Result:** we gave Allure three results: the pyuvm test in Icarus, in Verilator, and in the copy with an added error. The report shows 2 passed and 1 failed test, with the message `199+221: expected 420, got 421`. After two runs, the history trend shows two points.
- **Workaround:** cocotb gives the same name to the test in each simulator. Allure then shows three equal names, `test_adder.AdderTest`. [`tag_results.py`](../evidence/trials/allure/tag_results.py) writes the simulator name into the suite and the class name. The report then has one suite for each simulator.
- **Limit:** Allure gives no `historyId` to JUnit results. The report thus shows the trend of the full run, but no history for each test. If we need the history of each test, use `allure-pytest` or write Allure JSON results.
- **Notes:** Allure needs Java. It uses approximately 1 GB of memory, so do not run it during a large build.

#### order-matching (#17): Pass with a workaround

order-matching 0.12.0 (MIT) gives a correct event for each fill, and the same seed gives the same result. It gives no event for an accept or a cancel. A small wrapper must make these events.

- **Script:** [`trials/order_matching/trial.py`](../evidence/trials/order_matching/trial.py). Buy 10 at 100, buy 5 at 101, then sell 8 at 100. Then cancel the first buy, and sell 4 at 100.
- **Fills:** the sell fills 5 at 101 against the better buy first, then 3 at 100. This is price-time priority at the price of the book order.
- **Cancel:** the cancel is correct. The last sell does not fill against the cancelled order, and it stays in the book.
- **Seed:** seed 1 gives the same events, also the same `trade_id`, in each run. Seed 2 gives the same fills with different `trade_id` values.
- **Workaround:** `place()` and `cancel_order()` return `None`, so there is no accept event and no cancel event. The Market Engine wrapper must write an accept event when it calls `place()`, and a cancel event when it calls `cancel_order()`. The wrapper has approximately 30 lines.
- **Package problem:** the core module imports polars and pandera, but the package gives them only in the `[polars]` extra. `requirements.in` thus has `order-matching[polars]==0.12.0`.

#### WaveDrom (#19): Pass

The pip package wavedrom 2.0.3.post3 draws a result row with 20 clocks and 10 signals clearly. It needs no Node.js.

- **Script:** [`trials/wavedrom/trial.py`](../evidence/trials/wavedrom/trial.py). It draws an example row: a Host FIFO push, a PIO Lane that sends the UART byte 0x55, and a pin and a Shared Flag. It writes `out/result_row.svg`.
- **Result:** the clock numbers are on the top. Each bus value is easy to read. The three signal groups (Host, Lane 0, Pins) have labels. The width is approximately 940 pixels with `hscale: 1`.
- **Notes:** each `wave` string must have exactly one character for each clock. The script checks this length, because WaveDrom does not give an error for a short string. Make each SVG from the result table with a script. Do not write the JSON by hand.

#### pioemu (#14): Pass with a workaround

pioemu at `df98f77f0a` runs the official SPI program without a change. It runs the official UART program only with a patch for the optional side-set.

- **Script:** [`trials/pioemu/`](../evidence/trials/pioemu/). `fetch.sh` gets `uart_tx.pio` and `spi.pio` from pico-examples at `0d62f75baf`. pioasm 2.3.1 assembles them. `trial.py` decodes the pins.
- **SPI (`spi_cpha0`):** correct. MOSI sends 0xA5 and 0x3C at the rising edges of SCK. With MISO connected to MOSI, the RX FIFO receives 0xA5 and 0x3C. One bit takes 4 clocks.
- **UART (`uart_tx`):** wrong without a patch. The output is 0x00 and 0x00, not 0x55 and 0xA3. The program uses `.side_set 1 opt`. pioemu always applies the side-set field, also when its enable bit is 0. Thus each `out pins, 1` is followed by side-set 0 on the same pin. With a 6-line patch that applies side-set only when the enable bit is 1, the output is correct: 0x55 and 0xA3, each with a stop bit. This is upstream issue NathanY3G/rp2040-pio-emulator#194. The fix is in PR #192, which is not merged.
- **Workaround:** use the patch in `trial.py` (`optional_side_set_patch`) until PR #192 is merged. Then change the pin in `requirements.in`.
- **Other limits** (pioemu README): it has no `IRQ` instruction and no IN pin base (IN pins start at GPIO 0). It runs one State Machine, not a PIO block. Thus pioemu can check one Lane, but it cannot check the Lane pair model. This agrees with the [size estimate](#our-own-code) for our own PIO Lane pair model.
- **Notes:** pioemu gives one state for each instruction, not for each clock. A delay adds clocks to `state.clock`. To get pins for each clock, repeat each value for the clocks of its instruction. The function for `input_source` must have type hints, or pioemu calls it with the clock number.

#### Dashboard (#13): Pass with a workaround

testplanner, info-process and Coverview operate on the results of the pyuvm bench. cocotb 2.x needs a small change to its results for testplanner.

- **Files:** [`trials/dashboard/`](../evidence/trials/dashboard/). [`run.sh`](../evidence/trials/dashboard/run.sh) does all steps. [`testplan.hjson`](../evidence/trials/dashboard/testplan.hjson) has two testpoints: `sum` with the pyuvm test, and `reset` without a test.
- **Testplan report:** testpoint `sum` shows AdderTest with 1 of 1 runs passing. Testpoint `reset` shows "No Tests Implemented". The implementation progress is 50 %.
- **Coverage:** upstream Verilator 5.052 is sufficient. i3c-core uses a fork of Verilator from antmicro for condition coverage. We do not need it for line, branch and toggle coverage. Coverview shows line 1 of 1, branch 7 of 7 and toggle 57 of 58, with the branch and the commit.
- **Workaround 1:** cocotb 2.x writes the simulation time as `<property>` elements. `cocotbxml-to-hjson` at `4c190dd` reads the cocotb 1.x attribute `sim_time_ns`, and stops with `KeyError: 'sim_time_ns'`. [`cocotb2_xml_fix.py`](../evidence/trials/dashboard/cocotb2_xml_fix.py) adds the attribute.
- **Workaround 2:** testplanner writes the results page only if `-osum` is also given. Without `-osum`, the page has 0 bytes and the exit code is 0.
- **Notes:** in the file map (`--testplan-file-map`), `source` and `cocotb_xml` are regular expressions for the full path, not globs. Give `-i` to `cocotbxml-to-hjson` as an absolute path. `info-process pack` needs `--config`, and each `.info` name must be `coverage_<type>_<dataset>.info`. `embed.py` of Coverview changes `dist/index.html`, so run it on a copy.

#### PRU simulator (#16): Pass

The TI PRU simulator at `e9dc9b8` runs in the container with Python 3.12.3. It gives the same results as on Windows.

- **Files:** [`trials/pru/run.sh`](../evidence/trials/pru/run.sh). It gets the simulator into `out/` and runs [`pru_reaction.py`](../evidence/pru_reaction.py).
- **Result:** `WBS`, then `SET`: 2 to 2 clocks. `QBBC` poll loop, then `SET`: 2 to 2 clocks. Poll loop with 8 `ADD` instructions: 2 to 10 clocks. These are the values of the [TI PRU reaction](../evidence/README.md#ti-pru-reaction) table.
- **Upstream tests:** 3103 pass and 2 are expected failures (xfail). 18 fail and 11 have collection errors. All 29 stop with `No module named 'fastapi'`: they are tests of the web UI and the MCP server.
- **Note:** the simulator core needs only the Python standard library. Do not add fastapi and mcp to our venv, because we do not use the web UI.

#### Surfer transactions (#20): Pass

Surfer 0.7.0 shows the text of a Monitor adjacent to the pins, in the same wave file. No special format is necessary: a bit vector with the ASCII format is sufficient.

- **Files:** [`trials/surfer/`](../evidence/trials/surfer/). [`run.sh`](../evidence/trials/surfer/run.sh) makes both wave files. `./run.sh --shot` also saves screenshots.
- **Method A (use this):** the bench has an input `mon_text` with 96 bits (12 characters). The cocotb Monitor writes the text as ASCII bytes, aligned to the right. Verilator writes `mon_text` with the pins into `dump.vcd`. In Surfer, set the format of `mon_text` to `ASCII` ([`view_ascii.sucl`](../evidence/trials/surfer/view_ascii.sucl)). Surfer shows "START", "0x50 W", "ACK", "0xA5", "ACK" and "STOP" at the correct edges of `scl` and `sda`. Spaces are correct. Surfer shows the NUL bytes as nothing.
- **Method B:** pyvcd writes a VCD `string` variable ([`make_vcd.py`](../evidence/trials/surfer/make_vcd.py)). Surfer shows it as text without a format change. pyvcd writes a space as `\x20`, so use text without spaces. Use method B only for a file that also holds the pins: Surfer 0.7.0 shows one file at a time (`switch_file`), so a second VCD with only the text is not adjacent to the pins.
- **FTR:** Surfer 0.7.0 reads FTR transaction streams (`stream_add`). We did not use FTR: Surfer shows one file at a time, and we found no Python tool that writes FTR. The only writer that we found is LWTR4SC, for SystemC.
- **Image problem:** `--trace-fst` of Verilator 5.052 does not build in the 2026.09 image, because `lz4.h` is not installed. Use `--trace` (VCD). cocotb `waves=True` adds `--trace`.
- **Notes:** the command file must use the scope name of the VCD (`text_tb`, not `TOP.text_tb`). Surfer sorts the variables by name, so `item_focus a` selects `mon_text`. `shot.sh` starts Xvfb, so other windows do not cover Surfer in the screenshot.

#### TSE Judges (#12): Pass

The TSE Judges at `97104e6` operate on Loom pin traces without changes. Each case needs only a manifest line: the pin names (`--map`), the rate and, if necessary, a start time (`--from`).

- **Files:** [`trials/loom/`](../evidence/trials/loom/). [`fetch.sh`](../evidence/trials/loom/fetch.sh) gets Loom `bd6dc4d` and TSE `97104e6` into `out/`. [`judges.sh`](../evidence/trials/loom/judges.sh) runs three Loom firmware tests in Icarus with `WAVES=1`, then the Judges. The cases are in [`judges/manifest.txt`](../evidence/trials/loom/judges/manifest.txt).
- **Result:**

| Case | Loom test | Judge | Frames | Result |
|---|---|---|---:|---|
| UART TX, 1.5625 Mbaud | `test_uart_tx_sends_a_host_pushed_string` | `uart` | 14 ("Hello, Loom!\r\n") | Pass |
| SPI controller, mode 0 | `test_reads_the_jedec_id_in_mode_0` | `spi` | 2 (empty selection, then `9F` with ID `EF 40 16`) | Pass |
| I²C controller, 390.6 kHz | `test_write_then_random_read_back` | `i2c` | 2 (write, then read with a repeated start) | Pass |

- **Finding:** Loom pins are 0 after reset. OUT0 (UART TX) stays 0 until the firmware sets it to 1 at 232 µs, after the host port loads the program. A UART receiver sees a break. The SPI CS_n also makes an empty selection. Loom calls this FW-6. [`judges/reset.txt`](../evidence/trials/loom/judges/reset.txt) judges the full UART trace and must fail. For our chip, set the reset level of each pin.
- **Notes:**
  - Use the full path of a pin (`tb.uo_out[0]`). The Loom trace has all signals, and `uo_out` alone is ambiguous.
  - For I²C, map `tb.uio_in`. It is the bus level: the chip drive, or the bench drive with the pull-ups.
  - The Loom bench leaves the I²C bus X at 0 ns, so that case starts at 1 µs.
  - The Judges read VCD only. Icarus writes FST, so `fst2vcd` changes each file. One VCD is 24 MB to 67 MB.

#### Covergroups (#8): Pass with a workaround

Bound covergroups compile with Loom in Verilator 5.052, and their bins are in the `.info` file. A covergroup that is bound to a module with many instances gives wrong data.

- **Files:** [`trials/covergroups/`](../evidence/trials/covergroups/). [`loom_cov.sv`](../evidence/trials/covergroups/loom_cov.sv) has two covergroups from the Loom L2-COV list, with `bind`. [`run.sh`](../evidence/trials/covergroups/run.sh) builds Loom `bd6dc4d` with `--coverage --timing`, runs the UART TX firmware test, and writes `coverage_covergroup.info`. The build takes 45 s and approximately 2 GB.
- **core_cg (correct):** bound to `thread_core`, one instance. Instruction group (`ir[15:12]`) × thread. 1396 samples: 8 of 16 groups, thread 0 only, because the UART program uses one Thread. The `.info` file has the bins as `BRDA` records.
- **fifo_cg (wrong):** bound to `thread_fifo`, 8 instances in a generate loop. All bins are 0, but `count` changes 14 times. With constant bins in place of `DEPTH`, `empty` has exactly 16 samples each clock, and `mid` is never hit. `option.per_instance` does not change the result.
- **Workaround:** bind each covergroup to a module with one instance. For the FIFOs of each Thread, bind to the parent and read each FIFO by its path, or use cocotb-coverage.
- **Notes:** in the `.info` file, the `DA` count of a covergroup line is the largest bin, not the sum. Verilator names the automatic bins `auto_<value>`.

#### Icarus SDF (#15): Pass with a workaround

Icarus 14.0 (devel) applies the delays of an SDF file, but it ignores all timing checks. It needs three settings and a changed copy of the IHP cell models.

- **Files:** [`trials/sdf/`](../evidence/trials/sdf/). [`run.sh`](../evidence/trials/sdf/run.sh) downloads the `tt_submission` artifact of the last green `gds.yaml` run. The artifact has the netlist and the SPEF, but no SDF, so OpenSTA writes the SDF. Part A uses the CI netlist of `tt_um_example` (an 8-bit adder, no flip-flops). Part B uses the registered adder of the pyuvm trial, mapped to `sg13cmos5l` cells by Yosys, for the timing checks.
- **Result:**

| SDF part | Icarus | Evidence |
|---|---|---|
| `IOPATH`, also with `COND` | Used | Part A: carry path 0.786 ns (OpenSTA: 0.790 ns). Part B: clock to Q 0.140 ns (SDF: 0.143 ns). Without SDF: 0 ns |
| `INTERCONNECT` | Used, only with `-ginterconnect` | 16 errors in part A: entries from the tie cell `L_LO` to the constant `uio_out` pins. 18 errors in part B: entries from ports `a` and `b` to cell pins `A` and `B`. The same port to pin `A1` is used. The values are 0 in these entries |
| `TIMINGCHECK` (`SETUP`, `HOLD`, `RECOVERY`, `REMOVAL`, `WIDTH`) | Ignored: "TIMINGCHECK not supported" | Part B: input `a` changes 0.05 ns before the clock edge (setup 0.12 ns). There is no X and no message |
| `$setuphold`, `$recrem`, `$width` in the cell models | Ignored: "Timing checks are not supported" | 108 warnings at compile time. The delayed signals become copies of the original signals |
| Triples `(min::max)` without a typical value | Not used with the default `-Ttyp` | Compile with `-Tmax` or `-Tmin` |

- **Workaround:** compile with `-gspecify -ginterconnect -Tmax`. Use a copy of `sg13cmos5l_stdcell.v` without the 68 `ifnone` edge paths ([`strip_ifnone.awk`](../evidence/trials/sdf/strip_ifnone.awk)), because Icarus stops with "sorry: ifnone with an edge-sensitive path is not supported".
- **Limit for our results:** a gate-level run in Icarus checks delays, but not setup, hold or pulse width. OpenSTA checks these. Write this limit with each gate-level result.
- **Notes:** the PDK in the image (`c271a7e`) has the same typical liberty file as the CI PDK (`e73adb4`). The GDS workflow on GitHub stopped before Dec 9, because `info.yaml` had no title, author or description.

#### Emulator speed (#18): Pass with a workaround (stand-in engine)

The Model engine does not exist on Dec 9. The TI PRU simulator is the stand-in engine. The result shows the limit of the server and the WebSocket. Do the trial again with the Model engine.

- **Files:** [`trials/ws_speed/`](../evidence/trials/ws_speed/). [`engine.py`](../evidence/trials/ws_speed/engine.py) puts the engine calls `load`, `step` and `observe` of the [Emulator](../emulator/emulator.md) on the PRU simulator. [`server.py`](../evidence/trials/ws_speed/server.py) is a FastAPI WebSocket. It sends `state` messages with the clock, the engine label and the changed values only. [`run.sh`](../evidence/trials/ws_speed/run.sh) runs [`bench.py`](../evidence/trials/ws_speed/bench.py), 3 s for each case, on one machine (no network).
- **Packages:** fastapi 0.166.0, uvicorn 0.56.0 and websockets 17.4 are now in `requirements.in`.
- **Result** (the program changes R30 each 3 clocks; `observe` reads 33 values):

| Batch (clocks) | Engine alone (clocks/s) | WebSocket (clocks/s) | Messages/s | Bytes/message | WebSocket, 20 Hz (clocks/s) |
|---:|---:|---:|---:|---:|---:|
| 1 | 84,368 | 24,050 | 24,050 | 96 | 144,801 |
| 10 | 137,208 | 73,836 | 7,384 | 116 | 148,482 |
| 100 | 148,898 | 128,360 | 1,284 | 117 | 141,774 |
| 1000 | 144,305 | 145,919 | 146 | 117 | 148,097 |

- **Finding:** with one message for each batch, the WebSocket limit is approximately 24,000 messages each second. With batches of 100 clocks or more, or with 20 messages each second, the WebSocket is not the limit: the engine is. At 20 Hz, the clocks each second are equal to the engine alone.
- **Use:** send at most 20 `state` messages each second, with the changed values only (the alternative of the trial). The speed then depends only on the engine.
- **Limit:** we did not measure the time to draw the screen in a browser.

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
