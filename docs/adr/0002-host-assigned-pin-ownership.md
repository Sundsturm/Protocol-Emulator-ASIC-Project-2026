# Host-assigned Pin Owner for every Protocol Pin

Each State Machine addresses pins through contiguous windows (base + count) for each pin function, as on the RP2040. Unlike the RP2040, where the highest-numbered State Machine silently wins when two drive the same pin, the Host sets a Pin Owner register. Only the owner can drive a pin, and every State Machine can read every pin. Conflicting writes become impossible by construction instead of being resolved by an implicit priority, and "only the Pin Owner can affect a pin" is a simple formal property. The usual reason to let two State Machines drive one pin, such as one watching for I²C START/STOP while another shifts bits, is removed by the Event Unit (ADR 0001).

## Consequences

- A protocol that genuinely needs two State Machines to drive one pin must hand ownership over through the Host. We accept this.
- I²C lines must sit on the bidirectional `uio` pins. Open-drain is emulated by driving 0 and toggling output-enable, with pull-ups on the Pmod.
