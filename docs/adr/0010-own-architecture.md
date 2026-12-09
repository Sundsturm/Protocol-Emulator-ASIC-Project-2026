---
status: accepted Dec 8, 2026, for the role of Loom. The Thread architecture is a lead option, and this ADR gets the final decision
---

# Our own architecture, and Loom only for numbers

Loom is no longer the Baseline of the chip. We design the Threads from published sources and from our own critical loops. This ADR supersedes [ADR 0005](0005-transplant-a-baseline.md).

## Reasons

1. **Loom became the default answer.** ADR 0005, the specification and the Program list pointed to it. AI sessions then copied its choices and did not compare them.
2. **The instruction set is too large for our scope.** We have 69 Thread instructions. The 9 Loom Programs in our scope do not use 7 of the 64 Loom instructions. 35 instructions cover 92% of their words ([measurement](../evidence/README.md#instructions-in-our-scope)).
3. **No external source defines the Loom instructions.** A model and an RTL from the same text can contain the same error. This occurred two times in Loom.
4. **The change is cheap now.** The repository has one generated RTL file from Loom and 20 stubs of our own.

## Role of Loom

| Use | Permitted? |
|---|---|
| Performance numbers: clock, area, clocks per bit, reaction | Yes |
| Known bugs, as a list of errors to avoid | Yes |
| Bus models and test helpers that only drive or record pins | Yes, if we have no better tool. Record them in [sources.md](../sources.md) |
| Stand-in DUT for our benches | Yes, until our RTL is available |
| RTL, instructions, encodings, behaviour or Programs in the chip | **No** |
| A Loom result as the proof that our chip is correct | **No** |

We remove the Compatibility Build, because our chip does not have to pass the Loom tests.

## Lead option for the Threads

**RV32E, the small RISC-V base instruction set with 16 registers.** Pins, FIFOs and deadlines are our own registers or instructions. The start point is 2 Threads with registers in latches.

- RISC-V has a public specification, reference models, test suites and compilers. [Question 79](../open-questions.md) must confirm their support for RV32E.
- Nordic and Baochip use small RISC-V cores for programmable I/O.
- The PIO Lanes stay ([ADR 0006](0006-pio-lanes-beside-loom-threads.md)). They move bits, and the Threads make decisions.

[architecture-options.md](../architecture-options.md) compares this option with two others. If RV32E fails a necessary loop, we first add one hardware helper. If it fails again, we use our own lean instruction set. We do not return to the Loom core.

## Number of instructions and area

The RP2040 PIO has 9 instructions, but this does not make it small. Each instruction does many operations in one clock, and the CPU of the RP2040 makes the decisions.

| Design on one FPGA family | Cells |
|---|---:|
| PIO clone | 39,087 |
| BIO, four RV32E cores | 14,597 |

The source is the [article of the BIO author](https://www.bunniestudios.com/blog/2026/bio-the-bao-i-o-coprocessor/). The author did not optimise the PIO clone for area.

Our target is thus small state, one clear function for each instruction, and an external reference. A low number of instructions is not a target alone.

## Considered options

- **Keep Loom as the Baseline.** Rejected for the four reasons above.
- **Keep the Loom core as an emergency fallback.** Rejected. It keeps the specification, the model and the tools of two designs in the repository.
- **A different contest design as the Baseline.** Rejected. It gives the same problem with a different name.

## Consequences

- **We lose finished work:** the Thread RTL, its model and tests, and the start points of 9 Programs. USB and CAN have the highest risk.
- **The ISA freeze waits** for the decision about the Threads. Work on the PIO Lanes continues.
- **On hold:** `isa/threads.yaml`, the Thread assembler, `loom_decode.v`, and the Thread parts of `spec.md`, `rtl-organization.md` and the verification documents. The decision replaces or removes them.
- **The credit stays** while a file with Loom text is in the repository.

## Final decision

Write the selected option, its numbers and the date here. The [checklist](../architecture-options.md#5-conditions-for-the-decision) must be complete.
