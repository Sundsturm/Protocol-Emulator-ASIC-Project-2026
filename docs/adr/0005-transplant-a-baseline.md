---
status: superseded by ADR 0010 on Dec 8, 2026. History: accepted Dec 7, provisional since Dec 5. ADR 0007 supersedes the clock target. Amended Dec 8 with our checks, and for the source of each RTL block
---

# Loom is the Baseline, and each block can use a better source

We start from a contest design that already passes GDS, precheck and gate-level CI. This decreases the risk before the deadline of Jan 18, 2027. It also gives more time for verification and for our own functions.

The Baseline is **Loom** (`thomasgilbert481/tt_um_loom` at `bd6dc4d`, Apache-2.0). Loom has these advantages:

- A small Verilog design.
- A cycle-exact specification (`SEMANTICS.md`) and a machine-readable ISA (`isa.yaml`).
- A Behavioural Model, an assembler and Host tools.
- The most complete verification of the designs that we examined.
- Deadline pin writes.

Loom has three roles:

1. **Specification.** We use its functions and behaviour. [spec.md](../spec.md) lists our changes.
2. **Stand-in DUT.** Our tests run on the Loom RTL until our RTL is available.
3. **Default RTL source** for the Threads, the Host Port, the Instruction Memory and the Ethernet transmitter.

We also use parts and ideas of other designs. [sources.md](../sources.md) lists each part and its source.

**Our own functions** are Event Units (ADR 0001), Pin Owner (ADR 0002) and PIO Lanes (ADR 0006). We also add the Ethernet receiver (ADR 0008) and the safety functions (ADR 0009).

## Source of each RTL block

Our specification and [ports](../rtl/rtl-organization.md) are the contract. The owner of a block selects its source: Loom, TSE, MarcosAsh, Rishadd, a different open design or own code. The result must have the specified behaviour and pass our bench.

Loom is the default for the Threads, because our instruction set, assembler and USB and CAN Programs use its behaviour.

**We do not repeat long runs of other designs.** Their sign-off files already give the clock, the area and the build time ([evidence](../evidence/README.md#sign-off-files)). We build only our own chip. We also do not run the formal proofs and the mutation tests of Loom on the Loom RTL.

## Check on Dec 8

We examined the designs again with the sign-off files from CI and with our own tests. **Loom stays the Baseline**, but some of its values are worse than its documents show:

| Item | Loom documents | Our check |
|---|---|---|
| Clock | 50 MHz | The last build closes at 22 ns (45 MHz) in all corners |
| Utilisation | 42.1% | 48.3% |
| Build time | 4 h 04 min in the README | 5 h 09 min and 5 h 18 min, of a maximum of 6 h |
| Software tests | 1,905 in the README | 3,528 passed and 1 skipped on our computer |

TSE reaches 60 MHz in all corners in 2 h 12 min. Its physical design is thus better than that of Loom. We keep Loom because it has a cycle-exact specification, more protocol tests at gate level, and Programs for USB and CAN. TSE cannot run a USB device or a full CAN node.

Loom continues to change on its branch `erx`. We do not follow this branch.

## Considered options

- **A design from zero.** Rejected. All RTL, tools and sign-off work become critical for the schedule.
- **Only ideas and tests from other designs.** Rejected. Most of the schedule risk stays.
- **A neutral comparison of three Candidates first.** Stopped on Dec 7. Loom had a clear advantage, and the time is more useful for our own chip.
- **TSE as the Baseline.** Rejected. It has no change since Nov 10 and no protocol test at gate level.
- **MarcosAsh as the Baseline.** Rejected. It has approximately ten times more code and changes daily.

## Consequences

- **License:** keep each `LICENSE` and `NOTICE`. Mark each changed file. Name the authors of Loom, TSE and MarcosAsh in `info.yaml`, the README and the write-up.
- **Judges can see the design as a fork.** The write-up must show our own functions clearly.
- **Loom claims are partly verified.** We ran its software tests and 219 of its RTL tests ([result](../evidence/README.md#loom-rtl-tests)). We do not plan to run its formal proofs or its layout.
- **`loomsim` is not a source of truth.** We audit it first ([golden-model.md](../verification/golden-model/golden-model.md)).
- **ISA v1** is the Loom `isa.yaml` 0.5.0 and our new instructions, with the changes of the [review](../isa/isa-review.md). The table is [isa/threads.yaml](../../isa/threads.yaml).
