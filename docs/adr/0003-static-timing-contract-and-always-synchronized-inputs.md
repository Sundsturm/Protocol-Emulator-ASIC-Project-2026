---
status: accepted. Amended Dec 7, 2026 for PIO Lanes, and Dec 8 for the Ethernet receiver
---

# A static Timing Contract and synchronized inputs

Each instruction has a constant and documented clock cost. A Thread instruction takes one or two slots. A Lane instruction takes one machine cycle and its delay.

Each Protocol Pin input goes through two flip-flops. Threads and Event Units always use this synchronizer. PIO Lanes can bypass it for each pin, and the bypass is off after reset.

**Reason for the bypass.** The official RP2040 SPI program samples MISO one clock after SCK falls. With the synchronizer, it reads the previous bit. Without the bypass, the program without changes cannot run at 4 clocks per bit ([spec.md section 7.8](../spec.md#78-spi-at-4-clocks-per-bit)).

**The bypass is for compatibility, not for real devices.** With the synchronizer on, the same instructions read the previous bit. The device then has 3 clocks and not 1 clock. If the pads are as slow as the TSE estimate, only this method gives a device sufficient time at 60 MHz.

**The Ethernet receiver** samples one pin on the two clock edges. Each edge has its own two flip-flops, so this input is also synchronized.

## Considered options

- **The adjustable sample delay of TSE.** Rejected. A delay gives an older sample. The Lane can get the same result with an `in` instruction at a different clock.

- **One clock for each instruction, as on the RP2040.** Rejected for Threads, because the SRAM read takes one clock. Lanes use this rule.
- **Bypass for all inputs.** Rejected. It adds a metastability risk, input paths without constraints and more gate-level tests.
- **No bypass.** This was the first decision (Dec 2). We changed it for the Lanes on Dec 7.
- **Pin changes at a timer value.** The first decision rejected this function because of its cost. Loom already has it as the deadline pin write.

## Consequences

- Use the bypass only for inputs that follow a clock from our chip.
- Bypassed inputs need an input constraint in the timing analysis and their own gate-level tests.
- The maximum SPI Controller clock is clk/4.
