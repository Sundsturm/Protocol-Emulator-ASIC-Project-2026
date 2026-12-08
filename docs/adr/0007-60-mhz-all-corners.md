---
status: accepted Dec 7, 2026. Amended Dec 8 with values from the sign-off files. Decision about the fallback before the RTL freeze
---

# 60 MHz in all corners, with a fallback

The chip must close timing at 60 MHz in the fast, typical and slow corners. This target replaces 50 MHz.

The Loom Ethernet serializer needs a whole number of clocks for each half-bit. A 10BASE-T half-bit has 3 clocks at 60 MHz, 2 clocks at 40 MHz and 2.5 clocks at 50 MHz. The contest confirms that the demo board can supply 60 MHz. The [Ethernet receiver](0008-ethernet-receiver-at-60-mhz.md) also needs 60 MHz.

## Necessary work

The last complete Loom build uses a period of 22 ns. It closes with a slack of 1.08 ns in the slow corner. Its slowest path is thus **20.9 ns**, and 60 MHz permits 16.7 ns. The path must become approximately 4.3 ns shorter, and our new blocks add logic. These values come from the sign-off file. The first version of this ADR used 24.2 ns from an older build.

The decrease from 24.2 ns was not free. The Loom RTL is the same in the two builds. The flow repaired more paths, so the number of cells increased by 25%, and the build needed 5 h 09 min.

TSE closes 60 MHz in all three corners with a slack of 1.61 ns. We confirmed this in its sign-off file and its constraint file. It has one false path, at the SRAM, with a formal proof. The process thus permits this target.

The Loom documents give two groups of slow paths and a solution for each. The solutions are not built:

- The Thread number selects the Thread state in the execute stage. Solution: a one-hot select.
- The debug address of the Host goes to the timer logic. Solution: decode the address one clock earlier.

These two solutions are possibly not sufficient. The TSE settings in `config.json` are a second example: all three corners in the layout, timing repair after routing, and a maximum fanout of 8.

## Fallback

We examine the slow corner before the RTL freeze. If it is not near the target, we use **40 MHz in all corners and 60 MHz in the typical corner**. Some Loom Programs then do not fit:

| Protocol | Minimum of the Loom Program | At 60 MHz | At 40 MHz |
|---|---|---|---|
| 10BASE-T transmit | Whole clocks for each half-bit | 3 | 2 |
| Low-speed USB, 1.5 Mbit/s | 33 clocks per bit | 40 | **26.7: does not fit** |
| CAN, 500 kbit/s | 100 clocks per bit | 120 | **80: does not fit**. 250 kbit/s fits |
| I²C Controller, 400 kHz | 96 clocks per bit | 150 | 100 |

Before we use the fallback, we remove the Ethernet receiver. In the fallback, we claim low-speed USB and CAN at 500 kbit/s only for the typical corner. New Programs can change this (open question 49).

## Considered options

- **40 MHz in all corners and 60 MHz typical from the start.** A lower risk. It is now the fallback.
- **50 MHz.** Rejected. 10BASE-T then needs a second clock setting or a new serializer.

## Consequences

- More timing repair increases the build time. GitHub stops a build after 6 hours. [spec.md section 5.5](../spec.md#55-build-time) gives the order: GitHub, IIC-OSIC-TOOLS on a local computer, university server.
- At least 33 Loom Programs set their own tick for a constant clock. In our scope, change and test `usb_ls_device`, `ps2_host` (50 MHz) and `eth_tx` (40 MHz).
- 10BASE-T needs a clock error of ±100 ppm or less. The contest page gives +92 ppm for one board and recommends a separate oscillator.
- The Scorecard formula keeps 50 MHz because it is frozen. A chip with 60 MHz gets the full points.
