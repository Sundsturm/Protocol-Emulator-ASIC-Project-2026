# Rules for AI sessions

Read [ADR 0010](docs/adr/0010-own-architecture.md) before you work on the architecture, the ISA or the RTL.

1. **Do not design the chip from Loom.** Do not take RTL, instructions, encodings or behaviour from `thomasgilbert481/tt_um_loom`. "Loom does it this way" is not a reason.
2. **Permitted use of Loom:** performance numbers, known bugs, and helpers for tests. Record each helper in [sources.md](docs/sources.md).
3. **Some documents still describe Threads from Loom.** They have the label "On hold". Do not implement or extend these parts.
4. **The Thread architecture is not selected.** The lead option is RV32E. Compare options with the critical loops in [architecture-options.md](docs/architecture-options.md).
5. **The PIO Lanes are selected.** The RP2040 datasheet defines them.
6. **Use published documents first:** protocol specifications, datasheets, the RISC-V specification and papers. Claims in other contest repositories need a check.
7. **If you write RTL, do not read `test/golden/`.** If you wrote the model of a block, do not write its RTL.
8. **Do not fill in the column "Answer" in [open-questions.md](docs/open-questions.md).** A person does this. When a person asks for a review, fill in "Review".
9. Write documents in Simplified Technical English, with the terms in [CONTEXT.md](CONTEXT.md). Put dates and owners of the work only in Linear.
