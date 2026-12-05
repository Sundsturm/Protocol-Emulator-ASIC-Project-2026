# A static Timing Contract and always-synchronized inputs

Every instruction has a fixed, documented cycle cost, held in the machine-readable ISA table. Every Protocol Pin input goes through a two-flip-flop synchronizer with no bypass, and that latency is part of the Timing Contract. We did not require "every instruction is one cycle" (the RP2040 rule) because it would force a combinational Instruction Memory read and rule out an SRAM macro. A static per-opcode cost keeps timing fully deterministic, lets the assembler compute it, and is provable with SymbiYosys. We did not offer an RP2040-style synchronizer bypass because it brings metastability risk, unconstrained input paths in static timing analysis, and more gate-level sim cases, all to gain a slightly faster SPI sample point.

## Considered options

- **Strictly one cycle per instruction.** Simplest for programmers, but it ties the ISA to flip-flop Instruction Memory.
- **Timer-scheduled pin changes (XMOS-style timed ports).** Decouples timing from instruction count, but the area and spec cost is too high for the Jan 8, 2027 freeze.
- **Synchronizer bypass per State Machine.** Rejected for the reasons above.

## Consequences

- SPI Controller Programs sample MISO two cycles later. Committed SPI SCK is capped at clk/4.
- If flip-flop Instruction Memory wins the Dec 11 experiment, every cost may end up as 1. The contract wording still holds.
