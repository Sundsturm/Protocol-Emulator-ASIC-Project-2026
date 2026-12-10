# Verification method

This file gives the methods that all Verification Levels use.

| If you want to know | Read |
|---|---|
| What each level must show, and the Workloads | [levels.md](levels.md) |
| How a bench is built, and what each bench checks | [organization.md](organization.md) |
| Which source is correct | [golden-model.md](golden-model/golden-model.md) |
| Which tools we use | [tooling.md](tooling.md) |

The method has the name Deterministic Adversarial Protocol Verification (DAPV). Its source is [testbench-ideas.md](js-lite/testbench-ideas.md). In this file, "DUT" means the Stand-in DUT or our fork.

**Contents**

1. [Rules for a neutral comparison](#1-rules-for-a-neutral-comparison)
2. [Adapter contract](#2-adapter-contract)
3. [Trace comparison](#3-trace-comparison)
4. [Mutation tests](#4-mutation-tests)
5. [Formal proofs](#5-formal-proofs)
6. [Timing corners and variation](#6-timing-corners-and-variation)
7. [Simulators and coverage](#7-simulators-and-coverage)
8. [Memory test and self-test](#8-memory-test-and-self-test)

## 1. Rules for a neutral comparison

These rules apply to our chip and to each design that we run, in Levels 2 and 3.

1. Use only the pins for a pass or fail result. Do not use internal signals.
2. Keep the Adapters small. A second person makes sure that an Adapter contains no protocol logic.
3. Report the results of the own tests of a design. Do not give points for them.
4. Record the seeds, tool versions and container image in each metrics file.
5. Measure the Mutation Score of our own tests also. A low score shows that our tests are weak.

## 2. Adapter contract

Each DUT has one FuseSoC `.core` file and one small Python class. The chip model uses the same class interface, so each scenario can run on the model and on the RTL. An environment of Level 2 or Level 3 can use only these calls:

| Call | Function | Not permitted |
|---|---|---|
| `load(program_name, pin_map)` | Assembles the Program with the assembler of the DUT. Loads it through the Host Port pins. Sets the pin map | A change to the RTL, or direct memory access |
| `run(cycles \| until=event)` | Starts the Threads and Lanes, and advances the clock | A change to the timing, or input signals |
| `capture()` | Returns each Protocol Pin change and its clock number | A filter or an interpretation |
| `teardown()` | Stops the run. Saves the waveform, the version and the seeds | — |

Only the Drivers of the agents supply input signals. Keep the Programs of a DUT adjacent to its Adapter. Record the time that each Program needs.

The benches of one block do not use an Adapter. They connect directly to the ports of the block.

## 3. Trace comparison

1. Generate a Workload from a constant seed.
2. `capture()` gives a list of pin, value and clock. Save it as JSON with a hash. Keep the FST waveform in CI.
3. Commit the reference trace of each scenario.
4. For each pull request, run the scenarios again and compare the traces.
5. If a trace is different, CI fails. The [first-difference report](tooling.md#visual-tools) shows the position. A reviewer must then accept the new trace.

## 4. Mutation tests

- Use mcy with a constant number of mutants and a constant seed. Its formal step removes the equivalent mutants.
- The Mutation Score is the number of detected mutants divided by the number of all non-equivalent mutants.
- Measure the score of our tests on our RTL. For a different design, use its self-reported score.
- For our chip, record the test or property that found each mutant.
- Include these timing mutants: timer error of one, and missing synchronizer.
- Include these data mutants: shift counter error of one, and exchanged FIFO full and empty.
- Include these control mutants: incorrect priority, pin write from a non-owner, and incorrect reset.

Mutation tests change only the RTL. The [Shared Bug test](golden-model/golden-model.md#step-3-shared-bug-test) finds the bugs that they cannot find.

## 5. Formal proofs

We prove these time contracts on our chip with SymbiYosys:

1. **Deadline:** a pin change for clock T occurs at T plus the documented output delay.
2. **Independence:** a blocked Thread or Lane does not stop a different one. Documented shared resources are the exception.
3. **FIFO safety:** the number of words is always from 0 to the FIFO depth.
4. **Pin ownership:** only the Pin Owner changes the value or direction of a pin.
5. **Limited reaction time:** the chip reacts to a valid event in a given number of clocks. State the resource and priority assumptions.

The Event Unit has more properties ([spec.md section 13.2](../spec.md#132-event-unit)). [organization.md](organization.md#4-level-1-benches) lists the proofs of each block. If a proof has a depth limit, give the limit.

## 6. Timing corners and variation

These are the digital equivalents of PVT corners and Monte Carlo simulation.

| Analog method | Digital equivalent |
|---|---|
| Process, voltage and temperature corners | Static timing at `fast_1p32V_m40C`, `typ_1p20V_25C` and `slow_1p08V_125C` |
| Corner simulation | Gate-level simulation with SDF in Icarus at the slow and typical corners, with the MarcosAsh `gl_sdf` scripts |
| Monte Carlo mismatch | Many seeds for each Workload. Report p50, p99 and the maximum |
| Supply and clock variation | The same Program at 40, 50 and 60 MHz. Low-speed USB and CAN at 500 kbit/s do not fit at 40 MHz |
| Noise | Random phase of asynchronous inputs, and pulses of less than one clock (Workload C) |
| Power-on variation | Reset at a random clock. Flip-flops without an initial value at gate level |

**Limits.** LibreLane writes SDF and calculates the timing, but it does not simulate. Verilator has no SDF function. Icarus uses only a part of SDF, so give this limit with each result.

## 7. Simulators and coverage

**Simulators.** Verilator with FST waveforms is the primary simulator. Icarus does the gate-level simulation with SDF. It also does the second run for the determinism check.

**Coverage** (`make coverage`)

- Functional coverage uses SystemVerilog covergroups in a module that we bind to the DUT. Start the groups from our testpoints. Coverage lists of other designs, for example Loom L2-COV, are examples.
- The groups contain instruction × thread × stall, wait result, protocol mode × divider, and Workload condition × FIFO level.
- The limit for instruction bins is 100%. We report the cross bins, but they have no limit.
- Code coverage contains lines, branches, toggles and expressions.
- PyVSC or cocotb-coverage supplies random inputs only.

## 8. Memory test and self-test

- **Memory test:** a March C− engine tests the Instruction Memory when the Host starts it. The source is TSE `src/tse_selftest.sv`, which we change from 512×32 to 512×16.
- **Check of the memory test:** add stuck-at, transition and coupling faults to the SRAM model. The engine must find each fault. The number of clocks must agree with March C− (10 operations for each word).
- **Self-test Program:** a loopback Program drives the Protocol Pins and reads them. It runs in simulation and on the silicon.
- Logic BIST and scan are not in the scope.
