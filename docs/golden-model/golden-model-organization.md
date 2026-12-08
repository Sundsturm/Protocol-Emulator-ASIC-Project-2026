# Golden model organization

This file tells where each part of the model goes, how the parts connect, and in which order we write them. [golden-model.md](golden-model.md) tells which source is correct and who approves the results.

**Status, Dec 8, 2026:** the folders exist. They contain no model code.

**Contents**

1. [Files](#1-files)
2. [Interface of a model block](#2-interface-of-a-model-block)
3. [Connection to a bench](#3-connection-to-a-bench)
4. [Model blocks and RTL blocks](#4-model-blocks-and-rtl-blocks)
5. [Expected Results](#5-expected-results)
6. [Steps and files](#6-steps-and-files)
7. [Work procedure for one block](#7-work-procedure-for-one-block)
8. [Commands](#8-commands)

## 1. Files

```
golden/                 CLOSED to RTL authors and their AI sessions
├─ frame/                     step 1
│  ├─ clock.py                read, resolve, change; random block order
│  ├─ trace.py                one record for each clock
│  ├─ compare.py              first difference between two traces
│  ├─ results.py              reads and checks the result tables
│  └─ predict.py              the only entry for a bench
├─ blocks/                    one file for each block
│  ├─ lane_isa.py             PIO instruction fields
│  ├─ lane_sm.py              one PIO Lane
│  ├─ lane_pair.py            two Lanes, Lane Memory, FIFOs
│  ├─ lane_regs.py            RP2040 registers
│  ├─ feeder.py               Lane Feeder
│  ├─ flags.py                Shared Flags
│  ├─ pins.py                 synchronizers, Pin Owner, open drain
│  ├─ event_unit.py           Matchers, redirect, Edge Timestamp
│  ├─ fault.py                missed deadline, pin release
│  ├─ load_check.py           CRC of the load
│  ├─ host_regs.py            registers of the Host Port
│  └─ eth_rx.py               Ethernet receiver
├─ threads/                   loomsim in its new structure
│  └─ pipeline, timer, waits, bit_engine, fifos, memory, host, dispatch
├─ chip/
│  └─ chip.py                 connects all blocks, resolves the requests
├─ results/                   Expected Results, one CSV file for each block
├─ audit/                     loomsim labels, Shared Bugs S1 to S10
└─ tests/                     one test file for each file above
```

If a file has more than approximately 400 lines, divide it. `frame/` must not import a block. A block must not import a different block, because only `chip.py` connects blocks. `lane_pair.py` is the exception: it contains two `lane_sm` objects.

## 2. Interface of a model block

Each block has the same five operations. They implement the [clock rule](golden-model.md#32-clock-rule).

| Operation | Function | Not permitted |
|---|---|---|
| `reset()` | Sets the reset values of the specification | Values that the specification does not give. Use "unknown" for them |
| `read(view)` | Reads the old state of the chip and returns the requests of the block | A change of state |
| `change(grants)` | Applies the permitted requests. The new state is visible in the next clock | A read of the state of a different block |
| `outputs()` | Returns the port values of the block in this clock | Internal values |
| `snapshot()` | Returns the named state for the trace | — |

A **request** names the item, the value and the writer. Examples are a pin write from Lane 1 and a flag set from Thread 2. `chip.py` applies [the rules for simultaneous requests](golden-model.md#33-simultaneous-requests).

**Unknown values.** Some values are undefined, for example `MOV` from the OSR with autopull. The model returns "unknown", and the comparison ignores the bit. Each such case needs a reference to the source document.

**Parameters.** The model uses the same build parameters as the RTL. They remove the Event Units, the receiver or one Lane.

## 3. Connection to a bench

A [Scoreboard](../verification/organization.md#1-parts-of-a-bench) uses the model only through `predict.py`:

```
Monitor ── input values of clock n ──► predict ──► expected outputs of clock n
   │                                                        │
   └──────── output values of clock n ──────────────► compare, in each clock
```

| Call | Function |
|---|---|
| `open(block, parameters)` | Makes one model block, or the full chip |
| `step(inputs)` | Advances one clock. Returns the expected outputs and the `snapshot` |
| `close()` | Returns the trace and its hash |

- **One block:** the inputs come from the Monitor. They replace the other blocks.
- **Full chip:** the inputs are only the pads and the reset. All other values come from the model.
- The call gives the Monitor values to the model. It never gives the Driver values, because a Driver bug is then also in the expected result.

RTL authors can run each bench. The report shows the clock, the signal, the expected value and the received value. It does not show model code.

## 4. Model blocks and RTL blocks

The model and the RTL have the same block limits, because `spec.md` defines these limits. **Inside a block, do not copy the structure of the RTL.** A model with the same structure tends to have the same bugs.

| Contract Block in the RTL | Model file | Source of truth | Expected Results |
|---|---|---|---|
| `lane_sm` | `lane_isa.py`, `lane_sm.py` | RP2040 datasheet, pioemu, recorded run | `results/lane_sm.csv` |
| `lane_pair` | `lane_pair.py`, `lane_regs.py` | RP2040 datasheet | `results/lane_pair.csv` |
| `lane_feeder` | `feeder.py` | spec.md | `results/feeder.csv` |
| `shared_flags` | `flags.py` | RP2040 datasheet, spec.md | `results/flags.csv` |
| `evt_unit` | `event_unit.py` | spec.md, UM10204 | `results/event_unit.csv` |
| `pin_owner` with `loom_pins` | `pins.py` | spec.md, UM10204 | `results/pins.csv` |
| `thread_fault` | `fault.py` | spec.md | `results/fault.csv` |
| `load_check` | `load_check.py` | `zlib.crc32`, spec.md | `results/load_check.csv` |
| `eth_rx` | `eth_rx.py` | IEEE 802.3, spec.md | `results/eth_rx.csv` |
| `loom_core` | `threads/` | Audited `SEMANTICS.md` | `results/threads.csv` |
| `loom_spi_host` with `loom_host_ctl` | `host_regs.py` | `HOST_PROTOCOL.md`, spec.md | `results/host.csv` |
| `loom_imem` with `imem_mbist` | `threads/memory` | A simple array, March C− | `results/memory.csv` |
| Full chip | `chip.py` | All of the above | — |

The model has one `lane_sm.py` for the four RTL files of a Lane. The RTL divides by hardware function, and the model divides by datasheet chapter.

## 5. Expected Results

[golden-model.md section 4](golden-model.md#4-expected-results) gives the columns and the rules. This section gives the procedure.

1. Claude adds rows with an ID, a testpoint, a start state and a source section. The result column is empty.
2. The [timing diagram tool](../verification/tooling.md#visual-tools) draws the inputs of each row.
3. James calculates the result with the source document open. James then adds the result, the name and the date.
4. `results.py` refuses a table if a completed row has no source or no approval.
5. Run the model and compare it with the approved rows.

A bench can use the same rows as directed tests. A row then checks the model and the RTL separately.

## 6. Steps and files

The steps, dates and confirmations are in the [build plan](golden-model.md#5-build-plan). This table shows the files of each step and the bench that can start after it.

| Step | Linear | Files | Bench that can start |
|---|---|---|---|
| 1 | PER2-69 | `frame/` | Shared library, on the Stand-in DUT |
| 2 | PER2-70 | `results/lane_sm.csv`, `results/lane_pair.csv` | — |
| 3 | PER2-71 | `lane_isa.py`, `lane_sm.py` | `lane_sm` |
| 4 | PER2-72 | `lane_pair.py`, `lane_regs.py`, `feeder.py`, `flags.py` | `lane_pair`, `lane_feeder`, `shared_flags` |
| 5 | PER2-73 | `tests/` for the official PIO programs | Level 2: UART, SPI and I²C on a Lane |
| 6 | PER2-74 | `audit/`, `results/threads.csv` | `loom_core`, without our changes |
| 7 | PER2-75 | `pins.py`, `event_unit.py` | `pin_owner`, `evt_unit` |
| 8 | PER2-76 | `eth_rx.py`, and the transmitter in `test/verif/lib/agents/eth10/` | `eth_rx` |
| 9 | PER2-77 | `threads/` | `loom_core`, with our changes |
| 10 | PER2-78 | `chip.py`, `host_regs.py`, `fault.py`, `load_check.py` | `thread_fault`, `load_check`, Host Port, full chip |
| 11 | PER2-79 | `audit/` S8 to S10, and Adapters in `test/verif/adapters/` | `lane_sm` on the Negative DUTs |
| 12 | PER2-80 | Judges in `test/verif/judges/` | Level 2: the other protocols |
| 13 | PER2-81 | Recordings in `results/` | Comparison with a real Pico |

The build plan does not name `feeder.py`, `flags.py`, `host_regs.py`, `fault.py` and `load_check.py`. The positions in this table are our proposal.

## 7. Work procedure for one block

1. Read the source document and the related section of `spec.md`. Do not read the RTL.
2. If the text has two possible meanings, add a question to [open-questions.md](../open-questions.md).
3. Prepare the rows of the result table.
4. Write the model block while James completes the rows.
5. Compare the model with the rows. If a row and the model disagree, read the source again.
6. Run the external check of the build plan, for example pioemu.
7. Change the status of the block in [blocks.yaml](../../test/verif/blocks.yaml) to `confirmed`.

Only step 6 makes a block complete.

## 8. Commands

These commands are planned. Step 1 adds them.

| Command | Function |
|---|---|
| `make golden` | Runs all tests in `golden/tests/` |
| `make golden BLOCK=lane_sm` | Runs the tests of one block and compares its result table |
| `make golden-order SEEDS=100` | Runs the blocks in a random order. The trace must not change |
| `make results` | Checks the source and the approval of each row |
