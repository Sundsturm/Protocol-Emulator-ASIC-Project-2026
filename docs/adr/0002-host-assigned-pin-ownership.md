---
status: accepted. Amended Dec 7, 2026 for PIO Lanes, and Dec 8 for the owner lock and the violation flags
---

# The Host selects a Pin Owner for each Protocol Pin

The Host gives each output-capable pin an owner, which is a Thread or a PIO Lane. Only the owner can drive the pin. All Threads and Lanes can read all pins.

On the RP2040, the State Machine with the highest number wins if two State Machines write one pin. Pin Owner prevents this conflict. The rule "only the Pin Owner can change a pin" is also a simple formal property.

[spec.md section 3.5](../spec.md#35-pin-owner) contains the owner codes.

The Host cannot change an owner while that owner runs. If a Thread or a Lane tries to change a pin of a different owner, the chip sets a violation flag. Rishadd has these two functions, and formal proofs for them.

## Considered options

- **One owner without special codes.** Rejected. The Loom CAN Program and some RP2040 programs use two writers for one pin.
- **A new CAN Program with one writer.** Rejected. CAN at 500 kbit/s has little time, and the receiving Thread must send the ACK.
- **The full pin crossbar of TSE or Rishadd.** Rejected. The Rishadd pin manager needs 29,500 µm², which is more than 2 points. Our pin instructions already select pins.

## Consequences

- If a protocol needs two writers for one pin, the Host must use code 6 or 7. It can also stop the first writer and then change the owner.
- The Host can give a pin to the two Lanes together. The RP2040 rule then applies, because some RP2040 programs share a pin.
- Lanes use pin ranges (base and count), as on the RP2040. Threads use the Loom pin instructions.
- The Host can give a pin to all Threads together. The last write wins, as on Loom. The proof "only one owner changes a pin" does not apply to this code.
- I²C lines must use the bidirectional pins. The pull-up resistors are on the Pmod.
