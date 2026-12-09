---
status: partly superseded by ADR 0005 (execution model) and ADR 0006 (PIO Lanes). Event Unit accepted Dec 7, 2026. Amended Dec 8 for the edge timestamp and for the `ARM` rule
---

# An Event Unit for each Thread

Each Thread has an Event Unit with two Matchers. A Matcher fires on steady levels on selected pins and an edge on one pin. The Thread then continues at the vector of the Matcher.

I²C Target makes this block necessary. A Target must see START and STOP at all times, also in a byte. A program that waits for one condition cannot do this. The first version of this ADR also named a UART break and a USB end-of-packet. This was incorrect ([spec.md section 8](../spec.md#8-event-unit)).

Each Event Unit also records the time of the edge in one register. A Thread acts only in each fourth clock, so it cannot measure an edge exactly. The eCAP unit of TI, TSE and MarcosAsh also record edge times in hardware.

[spec.md section 8](../spec.md#8-event-unit) contains the contract.

## Considered options

- **Matcher with levels only.** Rejected. "SCL high and SDA low" also occurs for each data bit with the value 0.
- **One Matcher.** Rejected. An I²C Target needs START and STOP at the same time.
- **A timestamp for each Matcher.** Rejected. It needs two times the registers. One register is sufficient for automatic baud rate and pulse width.
- **A shared clock counter of 32 bits.** Rejected. Each value needs two reads and more wires.
- **The TSE response rules.** They answer a bit pattern in hardware. Rejected, because their function and area overlap with the Event Unit.
- **A saved return address.** Not in ISA v1. The encodings `1110 0100` are kept for it ([review](../isa/isa-review.md#return-from-an-event)).
- **No Event Unit, and a Lane that monitors the pins.** The lead rejected this option on Dec 7. It uses a full Lane for each monitored bus.

## Consequences

- Each rule of the Event Unit becomes a formal property.
- A build parameter can remove the Event Unit. It is the third item in the [cut order](../spec.md#51-clock).
- A redirect prevents other redirects until the handler runs `ARM`. `ARM` keeps pending events. The event of the second Matcher is thus late but not lost.

## History

The first version of this ADR (Dec 2) selected N independent State Machines and rejected a shared pipeline. ADR 0005 replaced that part when it selected Loom. The first version also gave a constant latency of 2 + 1 clocks. A Thread can act only in each fourth clock, so this latency is not possible.
