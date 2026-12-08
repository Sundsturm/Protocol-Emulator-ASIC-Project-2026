# level1

Level 1 asks: does each block and each instruction operate correctly in each clock?

| Folder | Contents |
|---|---|
| `block/<name>/` | One bench for each Contract Block |
| `threads/` | Refactored Loom tests for functions that we do not change |
| `cosim/` | Thread and chip co-simulation |
| `workload_e/` | Reaction time of each method, also of the TI PRU |

[organization.md](../../../docs/verification/organization.md#4-level-1-benches) gives the plan of each bench.
