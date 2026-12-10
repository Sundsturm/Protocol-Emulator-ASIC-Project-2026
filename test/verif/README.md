# test/verif

This folder contains our verification code. On Dec 8, 2026, it contains only the structure.

| Folder | Contents | Plan |
|---|---|---|
| [blocks.yaml](blocks.yaml) | Map from each bench to its specification, RTL, model and testpoints | [rtl-organization.md](../../docs/rtl/rtl-organization.md) |
| [lib/](lib/README.md) | Shared pyuvm base classes, agents, scoreboards and coverage | [organization.md](../../docs/verification/organization.md#3-shared-agents) |
| [level1/](level1/README.md) | Block benches, co-simulation, Workload E | [levels.md](../../docs/verification/levels.md#2-level-1-instruction) |
| [level2/](level2/README.md) | One protocol at a time, Workloads F and G | [levels.md](../../docs/verification/levels.md#3-level-2-protocol) |
| [level3/](level3/README.md) | Host workflow, concurrent protocols, Workloads A to D and H to J | [levels.md](../../docs/verification/levels.md#4-level-3-system) |
| [adapters/](adapters/README.md) | One Adapter for each design | [methodology.md](../../docs/verification/methodology.md#2-adapter-contract) |
| [judges/](judges/README.md) | Independent checkers of the pins | [golden-model.md](../../docs/verification/golden-model/golden-model.md#2-golden-reference-layers) |
| [testplan/](testplan/README.md) | Testplan in Hjson | [spec.md](../../docs/spec.md#13-testpoints) |
| [formal/](formal/README.md) | Properties and proofs | [methodology.md](../../docs/verification/methodology.md#5-formal-proofs) |
| [mutation/](mutation/README.md) | mcy configuration | [methodology.md](../../docs/verification/methodology.md#4-mutation-tests) |
| [gate/](gate/README.md) | Gate-level and SDF runs | [methodology.md](../../docs/verification/methodology.md#6-timing-corners-and-variation) |
| [viz/](viz/README.md) | Visual tools | [tooling.md](../../docs/verification/tooling.md#visual-tools) |

The Behavioural Models and the Expected Results are in [test/golden/](../golden/README.md). All roles can read them. Only Verification changes them ([WORKFLOW.md](../../WORKFLOW.md#who-can-read-and-who-can-write)).
