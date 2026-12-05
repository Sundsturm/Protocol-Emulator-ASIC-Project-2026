# Verification and Baseline selection

This folder sets the plan for two jobs that share one harness:

1. **Pick a Baseline** (Dec 4–9, 2026). Judge three Candidate designs from earlier competition entries with a neutral suite, then transplant the winner into this repo.
2. **Verify our own chip** (Dec 10 onward). Reuse that harness, its Judges and Workloads on the transplanted Baseline plus our changes.

We code as little as possible. Every piece is reused from a trusted tool or an existing Apache-2.0 project first. Where nothing suitable is known, [tooling.md](tooling.md) lists a reference request instead of a plan to write it ourselves.

Terms such as Candidate, Baseline, Adapter, Judge and Workload are defined in [CONTEXT.md](../../CONTEXT.md).

Two words are kept apart. **Tier** (1, 2) is a step in choosing the Baseline. **Verification Level** (ISA, Pin, Application) is a layer of the suite that runs on our chip ([methodology.md §0](methodology.md#0-verification-levels-and-scope)).

## Timeline

| Date | Step | Output |
|---|---|---|
| Dec 5 | **Provisional Baseline: Loom** (+ TSE Judges, golden-model pattern, March C− self-test). Harness and Workload D work target Loom from now on | ADR 0005 accepted, provisional |
| Dec 4–6 | **Tier 1**: clone each Candidate at a fixed SHA, run its own sim tests locally, synthesize for area, check its assembler builds a UART TX Program | Tier-1 checklist filled in [candidates.md](candidates.md) |
| Dec 7–9 | **Tier 2**: the neutral suite on each Candidate (pilot order Loom → TSE → MarcosAsh) | Scorecard JSON + radar page |
| Dec 9 | **Baseline confirmed**: Loom stays unless another Candidate beats it by more than 5 points on Baseline fitness ([scorecard.md](scorecard.md)) | ADR 0005 final |
| Dec 10 | Transplant Baseline + harness; re-harden it ourselves (50 MHz, or at least 40 MHz); Phase-1 ADRs re-read as deltas | ISA v1 = Baseline ISA + deltas |
| Dec 10 → | Harness runs on our chip in CI; MBIST and self-test Program added | Regression baselines committed |
| Dec 18 / 23, Jan 8 | **Workload D** (order-book application) stages: Python-model replay dashboard → tick-to-trade on Loom RTL → live dashboard and slippage analytics | See [methodology.md §6a](methodology.md#6a-workload-d-order-book-application-our-chip-only-not-scored) |

## How the parts fit

```
 Protocol specs (UART, SPI, I²C, 2 Unplanned Protocols)
        │  define, before any Candidate is touched
        ▼
 Judges + third-party BFMs ──── Golden Reference (cross-checked)
        │
 Scenario runner (Host workflow · Workloads A/B/C · Unplanned Protocols)
        │  talks only through the Adapter contract
        ▼
 Adapter per Candidate (FuseSoC .core + thin Python: load · run · capture · teardown)
        │
 Candidate RTL at a fixed SHA
        │
        ▼
 Pin traces + metrics JSON ──► JUnit/Allure trends ──► radar page (Judge view, Baseline fitness)
```

## Index

| File | What it holds |
|---|---|
| [scorecard.md](scorecard.md) | Frozen weights, metric definitions, tie rule, how self-reported data is shown |
| [candidates.md](candidates.md) | The 7 surveyed repos, license duties, SHAs, eligibility, Tier-1 checklist |
| [methodology.md](methodology.md) | Golden Reference layers, neutrality rules, Adapter contract, digital PVT and Monte Carlo analogues, Workloads, mutation, trace replay, temporal contracts, MBIST, Tier-2 scope |
| [tooling.md](tooling.md) | Pinned tool stack, reuse map, the small amount of custom code, spikes, reference requests |
| [open-questions.md](open-questions.md) | What is missing or not yet discussed, with status and answers |
| [prompt-coverage.md](prompt-coverage.md) | How the "three-tier framework" prompt maps onto these docs |
| [playground.md](playground.md) | Interactive end-to-end simulator: emulator panels + trading panel, RTL and Model modes (stretch) |
| [js-lite/testbench-ideas.md](js-lite/testbench-ideas.md) | Source ideas for the JS-style Workloads (kept as written) |

## Status

Plan only. No harness code, submodules or CI exist yet. Nothing here has been run.
