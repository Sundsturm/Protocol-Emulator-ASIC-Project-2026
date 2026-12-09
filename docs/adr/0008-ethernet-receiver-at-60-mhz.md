---
status: accepted Dec 8, 2026. First item in the cut order
---

# A 10BASE-T receiver at 60 MHz, from MarcosAsh with a gain schedule

We add a hardware block that receives 10BASE-T frames. With the Loom serializer, the chip then sends and receives. The contest names 10 Mbit Ethernet as a stretch goal. Its FAQ prefers chips that do line coding, CRC and clock recovery themselves.

A Thread cannot do this work. A half-bit has 3 clocks at 60 MHz, and a Thread acts in each fourth clock.

The block has the structure of the MarcosAsh receiver. We change two items:

- **12 samples for each bit.** We use 60 MHz and the two clock edges. MarcosAsh uses 8 or 10 samples.
- **A gain schedule.** The clock recovery starts with a gain of 1/2 and ends with 1/64. Loom changes the gain in its receiver for the same reason. MarcosAsh has a constant gain of 1/8.

[spec.md section 9](../spec.md#9-ethernet-receiver) contains the contract and the simulation results.

## Considered options

| | MarcosAsh | Loom, branch `erx` | Our block |
|---|---|---|---|
| Clock | 40 or 50 MHz | 40 MHz only | 60 MHz |
| Area after synthesis | 13,000 µm² | 42,600 µm² | Not measured |
| Data input pins | 1 | 1 or 4, and 1 for the carrier | 1 |
| External parts | Line receiver with squelch | Two comparators, and a delay line for the full tolerance | As MarcosAsh |
| Evidence | Formal proof. Frames received on an FPGA | Simulation and formal proofs. No layout on Dec 7 | Simulation of the algorithm |

- **The Loom receiver at 40 MHz.** The Host can set the clock to 40 MHz for Ethernet. Rejected by the lead, because all other protocols then become slower.
- **The Loom receiver with a new design for 60 MHz.** Rejected. All filter constants, the model and the proofs must be done again.
- **The MarcosAsh receiver without changes.** Rejected. In our simulation at 40 MHz it lost 495 of 25,000 short frames at the IEEE jitter limit.
- **A PIO Lane as the receiver.** Rejected. A Lane has 6 clocks for each bit, and the official Manchester receiver needs 12.
- **No receiver.** This is the result if the first item in the cut order is necessary.

## Consequences

- The receiver operates only at 60 MHz. We remove it before we change to the 40 MHz fallback.
- The chip has falling-edge flip-flops. The timing analysis and the gate-level tests must include the half-clock path.
- The receiver uses the CSR numbers 0x1B to 0x1D. The edge timestamp uses 0x1E. 0x1F is free, and the unused bits of `CSRR` and `CSRW` permit more numbers later.
- The claim has a limit. With worst-case two-level jitter, the simulation loses 0.6% of the short frames. We do not write "IEEE 802.3 compliant".
- Name MarcosAsh and Loom as sources in `info.yaml`, the README and the write-up. Keep the Apache-2.0 license.
