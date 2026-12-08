# Verification

This folder contains the verification plan for the chip. Start with [levels.md](levels.md). [spec.md](../spec.md) tells what the chip must do. [golden-model.md](../golden-model/golden-model.md) contains all golden references and the plan for the chip model. The schedule is in the [project README](../README.md#schedule).

## Index

| File | Contents |
|---|---|
| [levels.md](levels.md) | The three Verification Levels: scope, references, start and end conditions, Workloads A to J |
| [organization.md](organization.md) | Parts of a bench, folders, shared agents, plan of each bench, refactor of the Loom tests, dates |
| [methodology.md](methodology.md) | Methods for all levels: neutral rules, Adapter, trace comparison, mutation, formal proofs, timing corners, coverage, memory test |
| [tooling.md](tooling.md) | Tools and versions, dashboard, make targets, reused code, our own code, tool trials |
| [scorecard.md](scorecard.md) | Weights and formulas for the comparison with other designs. They are frozen |
| [prompt-coverage.md](prompt-coverage.md) | Map from the three tiers of the source prompt to our three Verification Levels |
| [market-engine.md](market-engine.md) | Trading system around the chip: exchange, order book, strategy, risk checks, Workloads D and H |
| [js-lite-coverage.md](js-lite-coverage.md) | Position of each js-lite idea in our plan |
| [emulator.md](../emulator/emulator.md) | Interactive program that runs the chip in a browser |
| [js-lite/testbench-ideas.md](js-lite/testbench-ideas.md), [testbench-ideas-more.md](js-lite/testbench-ideas-more.md) | Source ideas for the Workloads, without changes |

## Principles

- **Verification does not wait for our RTL.** The tests run on the Stand-in DUT (Loom at `bd6dc4d`) until our fork is available. The Adapter then selects our fork.
- **We write little code.** First use a known tool or an Apache-2.0 project. If no tool is available, add a [reference request](tooling.md#reference-requests).
- **Each testpoint has a source.** The testplan in `test/verif/testplan/` refers to a section of `spec.md`.

## Data flow

```
 Protocol specifications · RP2040 datasheet · Loom SEMANTICS
        │
        ▼
 spec.md ──► testplan (Hjson) ◄── cocotb results              ┐
        │                                                     │
 Judges and external bus models                               │  DV dashboard
        │                                                     │  (GitHub Pages):
 Level 2 and 3 environments (protocols, Workloads)            │  testplanner
        │  uses only the Adapter contract                     │  Coverview
        ▼                                                     │  Scorecard
 Adapter ──► Stand-in DUT (now) or our fork (later)           │
        │                 ▲                                   │
        ▼                 │ Behavioural Models (Level 1)      │
 Pin traces · coverage · metrics ─────────────────────────────┘
```

## Status

This folder is a plan. The folders in [test/verif/](../../test/verif/README.md) exist, but there is no test code of our own yet. We ran the software tests of Loom and TSE ([evidence](../evidence/README.md)).
