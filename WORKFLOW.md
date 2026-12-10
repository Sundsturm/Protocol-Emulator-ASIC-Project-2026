# Workflow

This file tells each role how to do its work. It applies to people and to AI sessions. [TOOLING.md](TOOLING.md) gives the tool and the command for each task. [CONTEXT.md](CONTEXT.md) gives the meaning of each term.

## 1. Rules for all roles

1. Find a published source before you write code or text. Use protocol specifications, datasheets, the RISC-V specification and papers first.
2. Use any reference that helps. Loom, TSE, MarcosAsh, BIO, the RP2040 PIO, the TI PRU and OpenTitan are all references. No reference is the default.
3. Treat a self-reported number or an AI-written repository as a claim. Check it at its source.
4. Record each part that you take from a different design in [docs/sources.md](docs/sources.md). Keep its license and credit.
5. Write documents in ASD-STE100 Simplified Technical English.
6. Put dates, owners and risks in Linear only. Documents contain the design.
7. If you are not sure, add a question to [docs/open-questions.md](docs/open-questions.md) or ask a person. Do not fill in the "Answer" column. A person does this.

### Who can read and who can write

| Area | All roles can read | Only these roles can change |
|---|---|---|
| `test/golden/` (Behavioural Models and Expected Results) | Yes | Verification. [CODEOWNERS](.github/CODEOWNERS) asks for DV review |
| `test/verif/` (benches) | Yes | Verification |
| `src/rtl/` | Yes | Core RTL |
| `isa/` | Yes | ISA/Toolchain |
| `docs/spec.md` | Yes | The owner of the section. Verification and Core RTL review each change |

**Write wall.** If you are not in Verification and a model or a result is wrong, do not change it. Open a GitHub issue with the `golden-change` template. Verification decides and makes the change.

**Author rule.** If you wrote the Behavioural Model of a block, do not write the RTL of that block. This keeps two independent readings of the specification. It applies to people and to AI sessions.

## 2. Issue flow

All roles use this flow.

1. Read the parent issue in [Linear](https://linear.app/orpheus016/project/jane-street-asic-160d89a77b40/issues).
2. Make one Linear sub-issue into one GitHub issue. Link the two issues.
3. Divide the GitHub issue into GitHub sub-issues. Each sub-issue is one commit.
4. Make a branch. Use the branch name that Linear gives for the sub-issue.
5. Do one GitHub sub-issue in each commit. Write "Closes #N" in the commit message.
6. Open a pull request. Link the GitHub issue and the Linear sub-issue.
7. Set the Linear sub-issue to "In Review" when the pull request is ready.
8. A person sets the Linear parent to "Done" when all sub-issues are done and the pull request is merged.

**Spontaneous improvement.** If you find work that no issue has, write a Linear issue or sub-issue first. Then do steps 2 to 8.

## 3. Core RTL

**Input:** [spec.md](docs/spec.md), [rtl-organization.md](docs/rtl/rtl-organization.md), the source documents, the Behavioural Model and the Expected Results.

1. Select the block from [rtl-organization.md section 11](docs/rtl/rtl-organization.md#11-build-order).
2. Read the section of `spec.md` and its source documents.
3. Read the Behavioural Model and the Expected Results if they help you. Do not change them.
4. Find the best reference design for the block. List the options in `docs/sources.md` and select one.
5. Write the RTL in the folder of the block. Keep the ports of the stub.
6. Run the lint and the block bench (see [TOOLING.md](TOOLING.md#core-rtl)).
7. If the bench fails, read the first-difference report.
8. If you think that the model or a result is wrong, open a `golden-change` issue. Do not change the RTL to agree with a wrong model.
9. When the block passes, add the file to `info.yaml` and `test/Makefile`.
10. Run the synthesis for area. Record the cells in the pull request.

**Done when:** the block bench passes, lint has no errors and the area is in the pull request.

## 4. ISA/Toolchain

**Input:** [ADR 0010](docs/adr/0010-own-architecture.md), [architecture-options.md](docs/architecture-options.md), the RISC-V specification and the RP2040 datasheet.

1. Change the encoding table in `spec.md` first. The specification has priority.
2. Change `isa/threads.yaml` or `isa/registers.yaml`.
3. Run the check and the generator. Do not edit a generated file.
4. Run the ISA tests.
5. If a Program uses the changed instruction, assemble the Program again and run its check.
6. Tell Verification which model blocks the change affects. Write this in the pull request.

**Done when:** the ISA tests pass and the generated files agree with the tables.

## 5. Host/Integration

**Input:** [spec.md section 6](docs/spec.md), [emulator.md](docs/emulator/emulator.md), [market-engine.md](docs/emulator/market-engine.md).

1. Write the Host software against the Host Port registers in `isa/registers.yaml`.
2. Write Emulator engines with the interface `load`, `step` and `observe`.
3. Send at most 20 state messages each second from the Emulator server.
4. Test each engine with a recorded trace before you connect it to the RTL.
5. For the Market Engine, use the reference order book (itch-book) as the check.

**Done when:** the Emulator shows the engine, and the Level 3 Host workflow bench passes.

## 6. PD/PPA

**Input:** `info.yaml`, the `gds` workflow, [rtl-improvements.md](docs/rtl/rtl-improvements.md).

1. Push to a branch. The `gds` workflow hardens the design.
2. Read the area, the timing and the precheck result in the workflow summary.
3. Run OpenSTA for each corner. Record the worst slack.
4. Run the gate-level test. Write the Icarus limit with each result: Icarus ignores setup, hold and width checks.
5. Record area and timing in the table of the Linear issue.

**Done when:** `gds`, `precheck` and `gl_test` pass, and the timing at 60 MHz has positive slack in all corners.

## 7. Verification

Verification has three tasks. One person or session can do more than one task, but the author rule applies.

| Task | Writes | Can be AI? |
|---|---|---|
| Model author | Behavioural Models in `test/golden/` | Yes |
| Result author | Expected Results in `test/golden/results/` | Yes, from the source document only. Never from model output |
| Bench author | Benches, agents, Judges and tools in `test/verif/` | Yes |

A person checks each result before the work goes to "In Review" (section 7.4).

### 7.1 Model block

1. Read the source document and the section of `spec.md`.
2. If the text has two meanings, add a question to `docs/open-questions.md`.
3. Prepare the rows of the result table. Write the source section for each row.
4. Write the model block.
5. Compare the model with the approved rows. If they disagree, read the source again.
6. Run the external check, for example pioemu for a Lane.
7. Set the model status in `test/verif/blocks.yaml` to `confirmed`.

Only step 6 makes a block complete. The full procedure is in [golden-model-organization.md](docs/verification/golden-model/golden-model-organization.md#7-work-procedure-for-one-block).

### 7.2 Bench

1. Read the plan of the bench in [organization.md](docs/verification/organization.md).
2. Use a known bus model or tool first. Write your own code last.
3. Connect the bench to the DUT through the Adapter.
4. Run the bench on a Stand-in DUT or a stub until our RTL is available. The bench owner selects the Stand-in DUT.
5. Add each test to the testpoint in `test/verif/testplan/`.
6. Run the negative check: the bench must fail on a Negative DUT or on an added bug.

### 7.3 golden-change request

1. Read the request. Find the source section that it gives.
2. Calculate the result from the source document.
3. If the request is correct, change the model or the row. Write the source in the commit.
4. If the request is not correct, reply with the source section and close the issue.

### 7.4 Manual check by a person

A person does these checks before the Linear sub-issue goes to "In Review". AI can prepare each report, but a person reads it.

| Check | When | Tool |
|---|---|---|
| Expected Results | Each new or changed row | Timing diagram of the row, source document |
| First-difference report | Each new fail | `make diff`, Surfer |
| Negative check | Each new bench | Negative DUT or added bug |
| Testplan and coverage | Each pull request | `make testplan`, `make coverage`, Coverview |
| Mutation Score | Each block bench, before sign-off | mcy |
| Formal proofs | Each changed property | SymbiYosys, EBMC |
| Second observer | Each Level 2 protocol | sigrok-cli |
| Gate level | Each GDS that changes timing | Icarus with SDF, OpenSTA |

The person writes the result and the name in the pull request.

## 8. Setup

1. Use the IIC-OSIC-TOOLS image 2026.09.
2. Run `scripts/setup_venv.sh`, then `scripts/setup_tools.sh`.
3. Run `scripts/check_tools.sh --check`. It must pass.
4. To change a version, follow [docs/verification/tooling.md](docs/verification/tooling.md#setup). Commit the two lock files with the change.

## 9. Write-up

**Input:** all documents, the dashboard and the measured results.

1. Write `docs/info.md` for the Tiny Tapeout datasheet.
2. Use only measured numbers. Give the source of each number.
3. Write what is ours and what comes from a different design. Use `docs/sources.md`.

**Done when:** the `docs` workflow passes.
