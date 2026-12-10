# Scorecard

> **Dec 10:** the measured rows are our chip and each design that the owner runs. Other designs are self-reported. The amendments of Dec 5 and Dec 7 below are history: they name Loom as the Baseline, and ADR 0010 removed the Baseline.

**Frozen on Dec 4, 2026, before any Tier-2 run.** Changing a weight or a formula after Tier 2 starts needs a new dated section below that says why, and every score must be recomputed under both versions. This pre-registration is what keeps the scorecard from bending toward a favourite.

Every run produces one metrics JSON per repo. Two views are computed from the same JSON.

## Judge view: "how would the competition judges see this design?"

Applies to all 7 repos and to our own chip. Weights follow the competition's stated priorities: flexibility first, then demonstrated protocols, then how it was built and verified.

| Axis | Weight | Score (0–100) |
|---|---:|---|
| Flexibility | 30 | 50 × (Unplanned Protocols passed ÷ 2) + 30 × (required-matrix cells passed ÷ 5) + 20 × (max protocols passing at once in Workload B ÷ 4, capped at 1) |
| Conformance | 20 | 100 × (Judge checks passed ÷ Judge checks run) over the required matrix at RTL |
| Verification truthfulness | 20 | 100 × Mutation Score of **the repo's own test suite** on its own RTL (mcy) |
| Robustness / determinism | 15 | 40 × determinism + 30 × Workload A/B pass + 30 × Workload C pass (each a 0–1 fraction, defined below) |
| Signoff / PPA | 15 | 40 × GDS+precheck pass + 30 × GL pass + 30 × min(1, slow-corner fmax ÷ 50 MHz) |

**Required matrix** (5 cells): UART TX+RX at 115200 baud · SPI Controller modes 0–3 · I²C Controller 100/400 kHz · I²C Target 100/400 kHz with clock stretching · Host workflow (load, run, hot-reload).

**Determinism** = 1 if the same seed gives a bit-identical pin trace across 3 runs and across Icarus and Verilator; 0.5 if identical within one simulator only; 0 otherwise.

**Workload A/B pass** = fraction of Workload A and B runs with no missed edge, no FIFO overflow, and p99 latency within the Candidate's own documented bound.

**Workload C pass** = fraction of adversarial cases where the design either handles the fault per spec or recovers after reset, with no hang.

**RP2040 compatibility** (runs unmodified RP2040 PIO Programs natively or through a translator) is a **badge, not points**. It adds no points (closed question 11).

## Baseline fitness: "how good a starting point is this for us?"

Applies to the 3 Candidates only.

| Axis | Weight | Score (0–100) |
|---|---:|---|
| Readability | 20 | Mean of two reviewers' independent 0–100 rubric scores (ISA doc clarity, module size, naming, comments). Reviewers score before seeing each other's numbers. |
| Headroom | 20 | 40 × free area fraction + 40 × min(1, slow-corner slack margin at 50 MHz) + 20 × free Instruction Memory fraction |
| Phase-1 delta ease | 20 | 100 − 10 × (estimated person-days to apply ADRs 0001–0004 as deltas), floor 0 |
| Suite reuse | 15 | 100 × (their test files that run unchanged in our pinned stack ÷ their total test files) |
| Differentiation | 15 | Rubric 0–100: room left for capability that is distinctly ours (see open question 1) |
| Signoff | 10 | Same formula as Judge-view Signoff / PPA |

## Total and tie rule

`total = Σ (weight × axis score) ÷ 100`, so each view ranges 0–100.

If two totals are within 1.0 point, the one with the higher **Verification truthfulness** wins. This applies to both views.

## Self-reported data

- **Signoff for all repos is self-reported** (we do not re-run their GDS CI). It is shown with a "self-reported" tag. The chosen Baseline is re-hardened by us on Dec 10 before its Headroom number is trusted.
- **Rishadd, AstraPIO, mini_kraken and fpga_pio appear in the Judge view only**, filled from their own claims and labelled **"self-reported, not re-run"**. On the radar page they are drawn dashed.
- An axis we could not measure is shown as **n/a**, never as 0, and the total is marked incomplete.
- Each repo's own test pass rate is **reported, not scored** (neutrality rule 3). It is not the same as Verification truthfulness, which measures whether those tests catch injected bugs.

## Amendment, Dec 5, 2026: provisional Baseline

This does not change any weight or formula. Loom was picked as the **provisional Baseline** on Dec 5 (ADR 0005). Tier 2 still runs on all three Candidates. Loom is replaced only if another Candidate's **Baseline-fitness total beats Loom's by more than 5.0 points**. The Judge view is unaffected.

Workload D (the order-book application) runs on our chip only and is **not scored** here.

**Unplanned Protocols named, Dec 5:** SpaceWire and MIPI RFFE. SENT and TM1637 were dropped because Loom already ships Programs for both. The choice was made before any Tier-2 run, so pre-registration holds. The Flexibility formula is unchanged.

## Amendment, Dec 7, 2026: Scorecard becomes part of our suite

Weights and formulas are unchanged. What changes is who is scored and how:

- **Tier 2 is dropped.** Loom is settled as the Baseline (ADR 0005). The Baseline-fitness view is retired and kept above as history; it was never computed.
- **Judge view, measured rows:** our chip and Loom. Both are run through the same suite, with the same seeds, tool versions and Adapter contract. Loom is run first, as the stand-in DUT, and becomes the reference row.
- **Judge view, self-reported rows:** TSE, MarcosAsh, Rishadd, AstraPIO, mini_kraken (and fpga_pio where it has data). These are filled from their own claims, labelled "self-reported, not re-run" and drawn dashed. They are never mixed into a measured total.
- **Where it shows:** on the DV dashboard, beside the testplanner report and Coverview ([tooling.md](tooling.md#dv-dashboard)). It is regenerated on every main push from `metrics/<dut>.json`.
- **Verification truthfulness for our chip** = the Mutation Score of our suite on our RTL. For Loom, it is the Mutation Score of Loom's own suite (99.9% self-reported, re-run by us where time allows).

## Amendment, Dec 8, 2026: sign-off from CI files, UPDI and Drawn Protocols

Weights and formulas are unchanged.

- **Sign-off of the other designs** now comes from the files that the Tiny Tapeout flow writes in CI. Label these values "CI file, not re-run". [evidence](../evidence/README.md#sign-off-files) lists the runs.
- **UPDI replaces MIPI RFFE** as the second Unplanned Protocol. The RFFE specification is only for members of the MIPI Alliance, so no published source can judge the result. Loom, TSE, MarcosAsh and Rishadd do not have UPDI. We made this change before any scored run.
- **Drawn Protocols are not scored.** The Flexibility formula uses SpaceWire and UPDI only. We report the two Drawn Protocols separately.
- **Measured rows:** our chip uses the submitted build, not the Compatibility Build.

## Outputs

- `metrics/<repo>.json`: raw axis inputs, the SHA, tool versions and seeds.
- Radar page: one polygon per repo per view.
- JUnit XML per run, for Allure trends.

Golden metrics are committed and change only through an approved PR.
