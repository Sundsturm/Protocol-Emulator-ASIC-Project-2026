<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

**Status, Dec 9, 2026:** the design is a proposal. The top module of this GDS is still the Tiny Tapeout template `tt_um_example`: `uo_out = ui_in + uio_in`. The planned top module is `tt_um_protocol_emulator`. The pinout in `info.yaml` is the planned pinout of `docs/spec.md`, section 3.4.

The chip is a programmable protocol emulator. It combines the ideas of the RP2040 PIO and the TI PRU:

- Two **PIO Lanes** move bits. They run RP2040 PIO programs and can change pins in each clock.
- **Threads** make decisions. They build frames and calculate CRCs. The Thread architecture is not selected yet (`docs/adr/0010-own-architecture.md`).
- An **Event Unit** for each Thread starts work when a pin pattern occurs.
- The **Host** loads the Programs through an SPI Host Port. The Host also selects the owner of each pin.
- **Safety functions** protect the bus. A bad load does not start. A Thread that misses a deadline releases its pins.

The chip has 19 Protocol Pins: 8 bidirectional pins with open drain (`uio`), 5 input pins and 6 output pins. The output pins `uo[1:0]` also carry the Ethernet transmit pair when the Ethernet serializer is busy.

## How to test

For the template design: set `ui_in` and `uio_in`, then read `uo_out`. The value is the 8-bit sum.

For the planned design:

1. Connect an RP2350 or RP2040 as the Host to `HOST_CS_n`, `HOST_SCK`, `HOST_MOSI` and `HOST_MISO`. Use SPI mode 0, MSB first, with SCK at 1/8 of the chip clock or less.
2. Load a Program through the Host Port and start it.
3. Connect the protocol device to the Protocol Pins. Add pull-up resistors to each open-drain pin that you use, for example for I²C.
4. Use `HOST_IRQ` to know when the chip has data for the Host.

## External hardware

- An RP2350 or RP2040 board as the Host.
- Pull-up resistors for the open-drain pins.
- The protocol devices to test, for example a UART adapter, an SPI flash or an I²C EEPROM.
