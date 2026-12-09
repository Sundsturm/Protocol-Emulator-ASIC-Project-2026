# ISA improvements

This note gives requirements for the new Threads and their tools. [architecture-options.md](../architecture-options.md) compares the options, and [ADR 0010](../adr/0010-own-architecture.md) gets the decision.

## Summary

| # | Requirement | Applies to | State |
|---|---|---|---|
| I1 to I3 | Changes to the Loom instruction set | — | [Withdrawn](#withdrawn) |
| [I4](#i4-load-a-thread-while-other-threads-run) | Load a Thread while other Threads run | Options A and B | Requirement |
| [I5](#i5-check-the-timing-of-each-program) | Check the timing of each Program | All options | Requirement |
| [I6](#i6-move-spi-target-to-a-lane) | Move SPI Target to a Lane | All options | Can start now |

## I4. Load a Thread while other Threads run

**Problem.** In the old design, the Host can write Instruction Memory only when all Threads are stopped. To change one protocol, the Host must stop all protocols ([question 48](../open-questions.md)).

**Change.** Let the Host use the memory slot of a stopped Thread.

- Give each Thread a constant fetch slot. A stopped Thread does not use its slot.
- The Host Port holds the request until the next free slot. The wait is one round of slots or less.
- Two Host words are a minimum of 128 clocks apart, so the Host does not see this wait.
- The running Threads keep their slots. Their timing does not change.

TSE gives the Host a constant slot in a frame of 16 clocks, and has a formal proof for it. Use that proof as an example.

**Rules**

1. If all Threads run, the chip refuses the write and sets an error bit.
2. The loader writes only to the memory area of the stopped Thread. The hardware does not check this.
3. [Load Check](../spec.md#103-load-check) does not change. `LOAD_OK` controls the start and has no effect on a Thread that runs.

**Check:** run one protocol alone and record the pins. Run it again while the Host loads a different Thread. The two pin traces must be equal.

## I5. Check the timing of each Program

**Problem.** A Program can be too slow for its protocol. Without a check in the tools, only a simulation finds this error.

**Requirement**

1. Each instruction has a constant or limited number of clocks, and the ISA table gives it.
2. A tool calculates the slowest path between two deadlines. Each event handler is also a start point.
3. Run `pio_check` of MarcosAsh on each Lane Program.
4. Publish the smallest slack of each Program, in clocks.

MarcosAsh does this check on the chip and needs 85,600 µm² for it. Our check is in the tools, and the Fault function stops a late Thread. Our claim is thus weaker: we do not prove that the RTL agrees with the check.

## I6. Move SPI Target to a Lane

**Problem.** Our SPI Target runs on a Thread at 128 clocks per bit, which is 469 kHz at 60 MHz. TSE gives 3.3 MHz for its SPI Target (claim). This is the clearest point at which a different design is better.

**Change.** Write a Lane Program for SPI Target. The Thread supplies the reply bytes and finds the end of the frame.

**Estimate.** A synchronized Lane needs 4 clocks from a pin change to its output, and 1 clock for the phase of the input. At 16 clocks per bit, half a bit has 8 clocks. The 3 clocks that stay are 50 ns for the pads and the Controller. The rate is 3.75 MHz.

**Check:** run the Program on the Lane model. Then test modes 0 to 3 with the external bus model and the maximum pad delay of 24 ns.

**If it fails:** keep the Thread Program. The Lanes are then free for other protocols.

## Withdrawn

ADR 0010 stopped the Loom instruction set, so these changes are not necessary. Keep the idea in the last column for the new Threads.

| # | Change | Idea to keep |
|---|---|---|
| I1 | Our own text for the Loom behaviour | The specification is complete in our repository |
| I2 | A Fault on a reserved word | A bad instruction stops the Thread and releases its pins |
| I3 | 0 in all unused bits | No instruction ignores a bit ([measurement](../evidence/README.md#unused-instruction-bits)) |
