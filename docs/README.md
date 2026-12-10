# Project documents

Start with [spec.md](spec.md). It is the only specification of the chip. Its Thread parts are on hold ([ADR 0010](adr/0010-own-architecture.md)).

## Index

| File | Contents |
|---|---|
| [spec.md](spec.md) | Architecture, requirements, PIO Lane, Event Unit, Ethernet receiver, safety functions, testpoints, sign-off |
| [architecture.html](architecture.html) | Interactive view of the proposed architecture. Open it in a browser |
| [architecture-options.md](architecture-options.md) | **Start here for the Threads:** options, Critical Loops, area, conditions for the decision |
| [rtl-organization.md](rtl/rtl-organization.md) | Division of the chip into RTL files, with the ports and behaviour of each file |
| [rtl-improvements.md](rtl/rtl-improvements.md) | Proposed RTL and layout changes for 60 MHz |
| [isa.md](isa/isa.md) | Instruction sets, assembler, registers and Programs |
| [isa-review.md](isa/isa-review.md) | Review of the instruction sets: decisions, measurements, steps to the freeze |
| [isa-improvements.md](isa/isa-improvements.md) | Requirements for the new Threads and their tools |
| [golden-model.md](verification/golden-model/golden-model.md) | All golden references, architecture of the chip model, build plan, Thread model rules, Negative DUTs |
| [golden-model-organization.md](verification/golden-model/golden-model-organization.md) | Files of the chip model, interface of a model block, work procedure |
| [open-questions.md](open-questions.md) | Questions without an answer |
| [sources.md](sources.md) | **Source and credit** of each part: ISA, RTL, verification, Programs and layout |
| [candidates.md](candidates.md) | Checks of the other designs, and the comparison with our targets |
| [evidence/](evidence/README.md) | Tests and measurements of the other designs, with the commands |
| [adr/](adr/) | Decisions and their reasons |
| [emulator/emulator.md](emulator/emulator.md) | Interactive Emulator: engines, devices, views |
| [verification/](verification/README.md) | Verification Levels, benches, method, tools and scorecard |
| [../CONTEXT.md](../CONTEXT.md) | Glossary |
| [info.md](info.md) | Tiny Tapeout datasheet. It is still the empty template |

## Plan

[Linear](https://linear.app/orpheus016/project/jane-street-asic-160d89a77b40) contains the dates, the owners, the risks and the cut orders. These documents contain only the design.
