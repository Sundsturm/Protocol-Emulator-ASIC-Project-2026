# Project documents

Start with [spec.md](spec.md). It is the only specification of the chip.

## Index

| File | Contents |
|---|---|
| [spec.md](spec.md) | Architecture, requirements, PIO Lane, Event Unit, Ethernet receiver, safety functions, testpoints, sign-off |
| [architecture.html](architecture.html) | Interactive view of the proposed architecture. Open it in a browser |
| [rtl-organization.md](rtl/rtl-organization.md) | Division of the chip into RTL files, with the ports and behaviour of each file |
| [golden-model.md](golden-model/golden-model.md) | All golden references, architecture of the chip model, build plan, `loomsim` audit, Negative DUTs |
| [golden-model-organization.md](golden-model/golden-model-organization.md) | Files of the chip model, interface of a model block, work procedure |
| [open-questions.md](open-questions.md) | Questions without an answer, in date order |
| [candidates.md](candidates.md) | Other designs that we examined, and the parts that we use |
| [evidence/](evidence/README.md) | Tests and measurements of the other designs, with the commands |
| [adr/](adr/) | Decisions and their reasons |
| [emulator/emulator.md](emulator/emulator.md) | Interactive Emulator: engines, devices, views, schedule |
| [verification/](verification/README.md) | Verification Levels, benches, method, tools and scorecard |
| [../CONTEXT.md](../CONTEXT.md) | Glossary |
| [info.md](info.md) | Tiny Tapeout datasheet. It is still the empty template |

## Schedule

The dates from Dec 10 to Dec 23 are proposals. The team must confirm them.

| Date | Step | Owner |
|---|---|---|
| Dec 8 | Install the tools. Run the Loom test suite without changes | Verification |
| Dec 9 | Give each new block an owner (question 43) | Lead |
| Dec 9 | Complete the golden frame. Start the expected results for the PIO Lane | Verification |
| Dec 10 | Review spec sections 7 to 10. Accept the [ports](rtl/rtl-organization.md) of the new blocks. Freeze ISA v1 | ISA, Core RTL |
| Dec 10 | Fork the Loom RTL. Harden it, and measure the difference from 60 MHz | Core RTL, PD |
| Dec 10 | Run `make level1` and `make level2` on the Stand-in DUT | Verification |
| Dec 12 | Do a trial synthesis of two PIO Lanes with latches | PD |
| Dec 12 | Make a trial build of Loom with IIC-OSIC-TOOLS on the local computer | PD |
| Dec 16 | The PIO Lane model agrees with the datasheet, pioemu and the recorded RP2040 run | Verification |
| Dec 18 | Complete the `loomsim` audit and the Shared Bug test | Verification |
| Dec 18 | Run the Level 1 benches of the Lanes | Verification |
| Dec 18 | Run Loom on the PYNQ-Z1 | Host |
| Dec 23 | Complete the chip model with all blocks | Verification |
| Dec 23 | Make the scope decision with the [cut order](spec.md#51-clock). Make the Hardcaml decision | Lead |
| Dec 23 | Complete the Market Engine without the chip | Verification |
| Dec 30 | Run Workloads D, E and H, SpaceWire and UPDI on the chip model. Run one Lane on the PYNQ-Z1 | Verification, ISA, Host |
| Dec 30 | Show the first version of the Emulator | Question 64 |
| Jan 5 | Publish the method for the Drawn Protocols | Verification |
| Jan 8 | Freeze the RTL functions. Then draw the two protocols | All |
| Jan 8 | Publish the DV dashboard. Run all Workloads on the RTL | Verification |
| Jan 13 | GDS, precheck and gate-level simulation pass | PD, Verification |
| Jan 15 | Submit the design. The contest deadline is Jan 18 | Lead |

Linear contains the work items: project "Jane Street ASIC", team PER2. The golden model is PER2-68. If a date here and a date in Linear differ, Linear is correct.

## Roles

| Role | Work |
|---|---|
| Core RTL | Loom fork, PIO Lanes, Event Unit in SystemVerilog, Ethernet receiver, Fault logic, timing changes |
| ISA and toolchain | `isa.yaml`, decoder, assembler, Programs |
| Verification (lead) | Golden model, expected results, `loomsim` audit, bus models, formal proofs, gate-level simulation, Hardcaml Event Unit, final edit of the write-up |
| Host and integration | Host Port, Pin Owner, Load Check, Lane Feeder, top level, RP2350 driver, PYNQ-Z1, demo |
| PD and PPA | Synthesis, floorplan, timing, area, GDS, precheck |

The author of the PIO Lane RTL and the author of the PIO Lane model must be different persons. Each owner writes the related part of the write-up.

## Risks

The largest risk is first.

| Risk | Action |
|---|---|
| Five RTL tasks in 31 days: Lanes, Event Unit, 60 MHz, Ethernet receiver and safety functions | Use the cut order on Dec 23. The receiver is the first item |
| The chip can need 69–78% of the area. No compared contest design has more than 66.6% | Do the trial synthesis on Dec 12. Use latches. Remove the second Lane if necessary |
| The build needs more than 6 hours on GitHub | Make a local trial build by Dec 12. If the computer is too small, ask for a university server |
| The slowest Loom path needs 4.3 ns less delay for 60 MHz | Measure it on Dec 10. The fallback clock is 40 MHz |
| The specification, the model and the RTL contain the same bug | Do the Shared Bug test |
| I²C Target makes an ISA change necessary after the freeze | Write the I²C Target Program on paper before Dec 10 |
| No real RP2040 or RP2350 for the Lane comparison | Use the recorded RP2040 run. Find a board before Jan 8 (open question 42) |
| The expected results need one hour of one person each day until Dec 18 | Steps that do not need these results continue in parallel |
| Gate-level simulation or precheck fails late | Harden the design early and frequently. Keep local hardening available |
| Pad timing is only an estimate. The worst estimate is 24 ns | Use the "previous bit" SPI Program for real devices |
| We submit a build on which the Loom test suite cannot run | Run our own tests, the proofs and the gate-level tests on the submitted build |
| 12 block benches and the refactor of the Loom tests need more time than one person has | Use the shared agents again. Use the [cut order of the benches](verification/organization.md#8-order-dates-and-cut-order) |
| The Emulator and six new Workloads use time that the tests need | Give the Emulator a different owner. Use its [cut order](emulator/emulator.md#9-schedule-and-cut-order) |
| Not sufficient time for the write-up | Each owner writes during the work |
