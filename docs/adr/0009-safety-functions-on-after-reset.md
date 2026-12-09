---
status: accepted Dec 8, 2026
---

# Safety functions that are on after reset

The chip has four safety functions. They are active after reset, and the Host cannot switch them off:

| Function | Source of the idea | Effect |
|---|---|---|
| Owner lock | Rishadd | The Host cannot change the owner of a pin while that owner runs |
| Violation flags | Rishadd | A flag shows which Thread or Lane tried to drive a pin of a different owner |
| Fault on a missed deadline | MarcosAsh | The Thread releases its pins and stops |
| Load check | TSE | A Thread does not start until the CRC-32 of the load is correct |

The chip connects to real buses. A late or damaged Program can drive a line at an incorrect time and stop the communication of other devices. In Loom, such a Program continues, and the Host gets no information.

[spec.md sections 3.5 and 10](../spec.md#10-safety-functions) contain the contract.

## The Compatibility Build (removed by ADR 0010)

The Loom test suite loads Programs without a CRC and without Pin Owners. It thus cannot pass on our chip. The build parameter `LOOM_COMPAT` removes the safety functions. The Loom suite must pass on that build without changes, and our own tests check the chip.

## Considered options

- **Off after reset.** We recommended this option, because one build is then sufficient. The lead rejected it. A protection that the Host can forget is weak.
- **Enable bits that are 1 after reset.** Rejected. One incorrect Host write can remove the protection.
- **A CRC in the Loom loader.** Rejected. We can then no longer say that the Loom suite passes without changes.
- **The load check of MarcosAsh.** It proves on the chip that a Program meets its deadlines. Rejected, because it needs 85,600 µm², which is 7 points or more.

## Consequences

- We test two builds. The chip that we submit is not the chip on which the Loom suite runs. The formal proofs and the gate-level tests must use the submitted build.
- The assembler or the loader must supply the CRC and the Pin Owners for each Program.
- A Program must run `SETD` before its first `WAITD`. We found no late `WAITD` in the Loom Programs of our scope at 50 MHz. Do the check again at 60 MHz.
- The load check does not include Lane Memory. RP2040 drivers write it without a CRC.
- PIO Lanes do not release their pins after an error, because the RP2040 does not.
