# Tooling

This file tells you which tool to use for each task. [WORKFLOW.md](WORKFLOW.md) gives the steps of each role. [docs/verification/tooling.md](docs/verification/tooling.md) gives the exact versions, the setup and the tool trial results.

Run all commands from the root of the repository, in the IIC-OSIC-TOOLS 2026.09 container, with `.venv` active.

**Status column:**

- **Ready:** the command runs now.
- **Planned:** the first bench or the first model adds the command. Until then, the command does not exist.

## Selection order

1. A tool that this repository already has.
2. A tool in IIC-OSIC-TOOLS.
3. A pip package or an open-source project.
4. A reference request in [docs/verification/tooling.md](docs/verification/tooling.md#reference-requests).
5. Our own code.

## All roles

| Task | Tool | Command or place | Status |
|---|---|---|---|
| Find the issue | Linear | [Jane Street ASIC project](https://linear.app/orpheus016/project/jane-street-asic-160d89a77b40/issues) | Ready |
| Make a GitHub issue or sub-issue | GitHub CLI | `gh issue create`, then `gh api -X POST repos/{owner}/{repo}/issues/<parent>/sub_issues -F sub_issue_id=<id>` | Ready |
| Ask Verification for a model or result change | GitHub issue template | New issue → `golden-change` | Ready |
| Open a pull request | GitHub CLI | `gh pr create` | Ready |
| Check that the tools agree with the lock files | Shell script | `scripts/check_tools.sh --check` | Ready |
| Look up a term | Glossary | [CONTEXT.md](CONTEXT.md) | Ready |
| Find the source and credit of a part | Source record | [docs/sources.md](docs/sources.md) | Ready |
| Read a waveform | Surfer | `surfer dump.vcd` | Ready |
| Draw a timing diagram | WaveDrom | Python package `wavedrom` | Ready |

## Core RTL

| Task | Tool | Command or place | Status |
|---|---|---|---|
| Format and lint | Verible, svlint | `verible-verilog-format --inplace <file>`, `verible-verilog-lint <file>`, `svlint <file>` | Ready |
| Check that SystemVerilog parses | Yosys with slang | `yosys -m slang -p "read_slang <files>; hierarchy -top <top>"` | Ready |
| Area of one block | Yosys | `yosys -m slang -p "read_slang <files>; synth -top <top>; stat"` | Ready |
| Run one block bench | cocotb, pyuvm, Verilator | `make block BLOCK=<name>` | Planned |
| Debug a fail | First-difference report, Surfer | `make diff A=<trace> B=<trace>` | Planned |
| Read the model and the results | Text editor | `test/golden/` (read only for this role) | Ready |
| Template top test | cocotb, Icarus | `cd test && make` | Ready |

## ISA/Toolchain

| Task | Tool | Command | Status |
|---|---|---|---|
| Check the instruction and register tables | `isa.tools.isa` | `python -m isa.tools.isa check` | Ready |
| Write the generated files | `isa.tools.isa` | `python -m isa.tools.isa gen` | Ready |
| List, make or check Programs | `isa.tools.programs` | `python -m isa.tools.programs list`, `new`, `check` | Ready |
| Assemble a Thread Program | `isa.tools.asm` | `python -m isa.tools.asm <file>.thr --listing` | Ready |
| Assemble a Lane Program | pioasm | `pioasm <file>.pio` | Ready |
| Run all ISA tests | pytest | `python -m pytest isa/tools/tests` | Ready |
| Profile instruction use | Evidence script | `python docs/evidence/isa_profile.py` | Ready |

## Host/Integration

| Task | Tool | Command or place | Status |
|---|---|---|---|
| Host register map | Generated reference | [docs/isa/registers.md](docs/isa/registers.md) | Ready |
| Emulator server | FastAPI, uvicorn, websockets | `make emulator` | Planned |
| Emulator UI prototype | Browser | Open `emulator/ui/prototype/index.html` | Ready |
| Reference order book | itch-book | Python package `itch-book` | Ready |
| Order matching | order-matching | Python package `order_matching`, with the wrapper of trial #17 | Ready |
| PRU stand-in engine | TI pru-simulator | `docs/evidence/trials/pru/run.sh` | Ready |

## PD/PPA

| Task | Tool | Command or place | Status |
|---|---|---|---|
| Harden the design | LibreLane in CI | Push. The `gds` workflow runs | Ready |
| Precheck | Tiny Tapeout precheck in CI | `gds` workflow, job `precheck` | Ready |
| Gate-level test | cocotb, Icarus in CI | `gds` workflow, job `gl_test` | Ready |
| Timing in each corner | OpenSTA, OpenROAD | `sta` with the SPEF of the `tt_submission` artifact | Ready |
| Gate level with SDF delays | Icarus | `-gspecify -ginterconnect -Tmax`. See `docs/evidence/trials/sdf/run.sh` | Ready |
| FPGA bitstream | `fpga` workflow | Push. The workflow runs | Ready |

## Verification

| Task | Tool | Command | Status |
|---|---|---|---|
| Bench framework | cocotb 2.1, pyuvm 5.0 | `test/verif/lib/` | Planned |
| Random inputs and functional coverage | PyVSC, cocotb-coverage | Python packages | Ready |
| Bus models | cocotbext-uart, -spi, -i2c, -jtag | Python packages | Ready |
| One core file for each DUT | FuseSoC | `fusesoc run`. Set `GPI_USERS` first (trial #10) | Ready |
| Model tests | pytest | `make golden`, `make golden BLOCK=<name>` | Planned |
| Check Expected Result rows | `results.py` | `make results` | Planned |
| Check a Lane model | pioemu, rp2040js | Python package `rp2040-pio-emulator` | Ready |
| Official PIO programs | pico-examples | `docs/evidence/trials/pioemu/fetch.sh` | Ready |
| Level 1, 2, 3 | Our benches | `make level1`, `make level2 PROTOCOL=<p>`, `make level3` | Planned |
| One Workload | Our benches | `make workload W=<x> SEED=<n>` | Planned |
| Protocol Judge | TSE Judges | `docs/evidence/trials/loom/judges.sh` shows the use | Ready |
| Second observer | sigrok-cli | `make sigrok` | Planned |
| Code coverage | Verilator | `--coverage`, then `verilator_coverage --write-info` | Ready |
| Coverage dashboard | info-process, Coverview | `make coverage` | Planned |
| Testplan report | testplanner | `make testplan` | Planned |
| Result history | Allure | `allure generate`, with the simulator name in each result (trial #11) | Ready |
| Formal proofs | SymbiYosys, EBMC | `sby -f <file>.sby`, `ebmc <file>.sv` | Ready |
| Equivalence | eqy | `eqy -f <file>.eqy` | Ready |
| Mutation Score | mcy | `mcy init`, `mcy run` in `test/verif/mutation/` | Ready |
| Second line and toggle coverage | covered | `covered score` | Ready |
| Trace files | pyvcd, vcdvcd | Python packages | Ready |
| All dashboard pages | testplanner, Coverview, Scorecard | `make dashboard` | Planned |

## Setup

| Task | Command | Status |
|---|---|---|
| Make `.venv` | `scripts/setup_venv.sh` | Ready |
| Update `.venv` after a change to `requirements.in` | `scripts/setup_venv.sh --update` | Ready |
| Install the local tools | `scripts/setup_tools.sh`, or `scripts/setup_tools.sh <tool>` | Ready |
| Write `tools.lock` again | `scripts/check_tools.sh` | Ready |
| Editor extensions | `.vscode/extensions.json` | Ready |

## Write-up

| Task | Tool | Command or place | Status |
|---|---|---|---|
| Tiny Tapeout datasheet | `docs` workflow | Edit `docs/info.md`, then push | Ready |
| Diagrams | draw.io, WaveDrom | `drawio-skill` (AI), Python package `wavedrom` | Ready |
| Architecture view | Browser | Open `docs/architecture.html` | Ready |

## AI sessions

AI sessions use the same tools as people. These skills and connectors make the work faster. Use the skill that agrees with the task.

| Task | Skill or connector |
|---|---|
| Read or change Linear issues | Linear connector (`linear-server`). Run `whoami` first: the workspace must be orpheus016 |
| GitHub issues, pull requests and CI | `gh` CLI |
| Stress-test a plan or a decision | `mattpocock-skills:grilling` |
| Plan a new feature or block | `superpowers:brainstorming`, then `superpowers:writing-plans` |
| Write a model or a bench test first | `superpowers:test-driven-development` |
| Find the cause of a fail | `superpowers:systematic-debugging` |
| Review a change before the pull request | `code-review`, `superpowers:requesting-code-review` |
| Check the work before you say it is done | `superpowers:verification-before-completion` |
| Terms and ADRs | `mattpocock-skills:domain-modeling` |
| Write a document | `writing-skills:asd-ste100`, then `writing-skills:de-ai` |
| Draw a diagram | `drawio-skill` |
| Find references on the web | `anthropic-skills:deep-research` |

**Limits for AI sessions:**

- Do not change `test/golden/` unless the session does Verification work.
- If the session wrote the model of a block, it does not write the RTL of that block.
- Do not fill in the "Answer" column of `docs/open-questions.md`.
- Do not use a model output as an Expected Result.
