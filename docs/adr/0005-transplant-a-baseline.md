---
status: accepted, provisional (Loom picked Dec 5, 2026; Tier 2 can overturn it by Dec 9 under the rule below)
---

# Build on a transplanted Baseline, provisionally Loom

We take one existing Apache-2.0 competition entry as our Baseline. We copy its RTL, tests and assembler into this repo and build our chip as deltas on it. Starting from a design that already passes GDS, precheck and gate-level CI removes most of the risk in the time left before the Jan 18, 2027 deadline. It also frees effort for verification and for a capability that is distinctly ours.

**The provisional Baseline is Loom** (thomasgilbert481/tt_um_loom), picked on Dec 5 so verification can start before we have RTL of our own. Loom has the smallest clean Verilog, a machine-readable ISA, a Python assembler and host tools, the most disciplined existing verification, and deadline-latched pin writes. We add three pieces from TSE (Sameerakhatoon, Apache-2.0) on top: its protocol Judges, its Python golden-model pattern, and its March C− self-test (`tse_selftest.sv`).

**Override rule.** Tier 2 (Dec 7–9) still scores all three Candidates with the frozen Scorecard (`docs/verification/scorecard.md`). Loom is replaced only if another Candidate beats it by **more than 5 points** in the Baseline-fitness view.

**Clock target.** Loom's self-reported slow corner is about 43 MHz. We re-harden it ourselves on Dec 10. If 50 MHz does not close, the must-close target becomes Loom's measured clock, provided it is at least 40 MHz and every committed protocol target still holds: UART 921600 baud, I²C 400 kHz, and SPI at clk/4. Closing timing then becomes an improvement task, not a blocker.

ADRs 0001–0004 were written for a from-scratch build. They are now read as **proposed deltas** on Loom, and each one is kept, changed or superseded explicitly.

## Considered options

- **Build from scratch (Phase-1 Candidate A).** Full ownership and novelty, but all RTL, tooling and signoff work lands on the critical path.
- **Use only ideas and test infrastructure from other entries, not their RTL.** Less novelty risk, but most of the schedule risk remains.
- **Keep the pick neutral until Dec 9.** Rejected so that harness and Workload D development can target one design now. The override rule keeps Tier 2 meaningful.
- **TSE or MarcosAsh as the Baseline.** TSE has stalled since Nov 10 and has driven no protocol at gate level. MarcosAsh has about ten times the code and changes daily.

## Consequences

- **Licensing:** we keep each `LICENSE` and `NOTICE`, mark every changed file, and credit Loom's and TSE's authors in `info.yaml`, the README and the write-up.
- **Novelty risk:** judges may see the result as a fork. What is distinctly ours is open question 1 in `docs/verification/open-questions.md`.
- **Trust:** Loom's signoff numbers are self-reported until the Dec 10 re-harden.
- **ISA:** ISA v1, frozen on Dec 10, becomes the Loom ISA plus deltas.
- **ADR 0001 flips:** Loom is a 4-thread barrel design with SRAM Instruction Memory, which is Phase-1 Candidate B.
- **ADR 0004** must be restated against Loom's Verilog Event Unit equivalent, if Loom has one.
- **MBIST:** comes from TSE's March C− engine, adapted to Loom's SRAM, instead of being written from scratch.
