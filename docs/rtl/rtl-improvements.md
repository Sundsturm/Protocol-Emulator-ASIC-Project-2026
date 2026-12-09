# RTL improvements

This note gives the RTL and layout changes that we need for 60 MHz in all corners. [ADR 0010](../adr/0010-own-architecture.md) stopped the use of Loom RTL, so this note applies to the RTL that we write. Each change is a proposal until the RTL owner accepts it.

[rtl-organization.md](rtl-organization.md) gives the files and ports. [sources.md](../sources.md#4-rtl) gives the sources that are available for each block.

**Contents**

1. [Why TSE is faster](#1-why-tse-is-faster)
2. [Changes](#2-changes)
3. [Order of the work](#3-order-of-the-work)

## 1. Why TSE is faster

TSE closes 60 MHz in all corners with a slack of 1.61 ns. Loom closes 45 MHz with a slack of 1.08 ns ([CI files](../evidence/README.md#sign-off-files)). The two designs use the same process and the same tile size.

### Structure

| Subject | Loom | TSE | Effect |
|---|---|---|---|
| State of the processors | 4 Threads share one pipeline. Each stage selects the state of one Thread | 2 lanes, each with its own state | The Loom selects have long wires and a high fanout |
| Settings | Flip-flops | Latches | A TSE latch bit uses 39% of the area of a flip-flop bit |
| Wire in the layout | 2.9 m | 1.5 m | Loom needs 5 h 18 min for the build. TSE needs 2 h 12 min |

The Loom file `AREA.md` names the two slowest path groups of an earlier build. In the two groups, one register drives many cells through weak buffers. The logic depth is not the main problem.

### Layout settings

| Setting | Loom | MarcosAsh | TSE | Our file now |
|---|---|---|---|---|
| `CLOCK_PERIOD`, ns | 22 | 20 | 16.67 | 20 |
| `PNR_CORNERS` | Default | Default | Fast, typical and slow | Default |
| `RUN_POST_GRT_DESIGN_REPAIR` | On | On | On | Default |
| `RUN_POST_GRT_RESIZER_TIMING` | Off: the build took more than 6 h | On | On | Default |
| `MAX_FANOUT_CONSTRAINT` | Default | Default | 8 | Default |
| `DESIGN_REPAIR_MAX_WIRE_LENGTH`, µm | Default | 500 | 400 | Default |
| `PL_RESIZER_SETUP_SLACK_MARGIN`, ns | Default | Default | 1.5 | Default |
| Own constraint file | No | No | Yes | No |

We did not measure the effect of each setting. Loom could not use timing repair after routing because of its build time. The long wires thus cause two problems: slow paths, and no time to repair them.

## 2. Changes

| # | Change | Purpose | Type of evidence |
|---|---|---|---|
| R1 | Withdrawn: a change to the Loom pipeline. **Rule to keep:** do not select the state of many Threads with one encoded number | Clock | Loom values |
| [R2](#r2-decode-host-accesses-one-clock-earlier) | Decode Host accesses one clock earlier | Clock | Loom did a part of this, and its slack became better |
| [R3](#r3-use-the-tse-layout-settings-in-the-first-build) | TSE layout settings | Clock | TSE closes 60 MHz with them |
| [R4](#r4-put-the-host-settings-in-latches) | Host settings in latches | Area, approximately 1.7 points | Estimate |
| [R5](#r5-add-a-constraint-file) | Constraint file | Correct sign-off | TSE file |
| [R6](#r6-build-more-than-one-time) | More than one build | Confidence | Loom data |
| R7 | Withdrawn: a division of the Loom pipeline file | — | — |

### R2. Decode Host accesses one clock earlier

Put the decoded register select of the Host into flip-flops before the write. The Host Port has sufficient time, because two Host words are a minimum of 128 clocks apart.

Use the same rule for our new blocks. `pin_owner`, `evt_unit`, `thread_fault` and `lane_regs` get a registered select, and no block decodes the full Host address.

**Check:** the write must commit at the clock that the specification gives. Change the specification and the model together.

### R3. Use the TSE layout settings in the first build

1. Copy the TSE column of the table above into `src/config.json`.
2. Make sure that the LibreLane version of our template has the same setting names. Some names in our file are newer than in TSE.
3. Build our RTL after R2, with `pin_owner`, `shared_flags` and one Lane.
4. Record the slack in each corner, the wire length and the build time.

Do not copy the SRAM positions or the placement obstructions of TSE. They apply to its floorplan. Examine them again if we select a 512×32 memory.

The first build of our own RTL gives the first real value for [question 18](../open-questions.md).

### R4. Put the Host settings in latches

The present rule permits latches only in `lane_mem` and `lane_fifo`. We propose them also for settings that only the Host writes.

| Settings | Bits | Saving (estimate) |
|---|---:|---:|
| Matchers: 2 in each of 4 Threads, 41 bits each | 328 | 12,000 µm², 1.0 point |
| Lanes: divider, EXEC, shift and pin control, 103 bits each | 206 | 8,000 µm², 0.7 points |

The estimate uses the TSE values of 27.6 µm² for a latch bit and 71.2 µm² for a flip-flop bit. It subtracts one enable flip-flop for each 16-bit word.

- **Matchers are safe to change.** The Host must stop the Thread before it changes a Matcher ([case E10](../spec.md#86-corner-cases)).
- **Lanes need a check.** The Host can change a Lane setting while the Lane runs. The two halves of a 32-bit value must change together.
- **Do not use latches for the Thread CSRs.** Four Threads can write in four consecutive clocks, so each Thread needs its own write register. The estimated saving is then less than 0.5 points.

Use the write sequence of `tse_cfg_bank.sv`: data first, then an enable from a flip-flop, then hold the data for one clock.

**Check:** run the gate-level test with SDF in all corners.

### R5. Add a constraint file

Start from `tse.sdc`. Keep these parts:

1. The driving cell and the load of the Tiny Tapeout pads.
2. The margin of 1 ns for paths between the two clock edges. Our `eth_rx_sample` uses the two edges.
3. The smaller hold uncertainty. First confirm the reason with the layout owner.

Remove the false path at the SRAM. Its proof applies only to TSE.

### R6. Build more than one time

Two Loom layouts with almost equal RTL had a slack of −1.14 ns and −3.05 ns. Loom says that placement causes this difference. One build with a small positive slack is thus not a safe result.

Before the RTL freeze, build the same RTL three times with different placement densities. Use the worst slack for the decision about the [fallback](../adr/0007-60-mhz-all-corners.md).

## 3. Order of the work

| Step | Work | Decision after the step |
|---|---|---|
| 1 | `pin_owner` and `shared_flags`, with R2 and R5 | Does each block agree with its bench? |
| 2 | The first layout with R3 and one Lane | Does the slow corner close at 16.7 ns? |
| 3 | Trial synthesis of one Lane, with R4 | Is the full chip at 70% or less? |
| 4 | All blocks in the [build order](rtl-organization.md#11-build-order) | Does each block keep the slack? |
| 5 | R6 | 60 MHz or the fallback |

Steps 1 and 3 do not need each other. Two persons can do them at the same time.
