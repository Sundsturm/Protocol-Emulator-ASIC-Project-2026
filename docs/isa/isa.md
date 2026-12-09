# Instruction sets

The chip has two instruction sets, because it has two types of execution context.

> **On hold.** All parts about Threads in this folder describe the old instruction set. The PIO Lanes do not change. [ADR 0010](../adr/0010-own-architecture.md) stopped the use of Loom for the chip. Do not implement or extend this part.

| | Threads | PIO Lanes |
|---|---|---|
| Use | Decisions, frames, CRC, replies | Bits at a high rate |
| Instruction set | [69 instructions](instructions.md) | RP2040 PIO version 0, without changes |
| Source of the encodings | [isa/threads.yaml](../../isa/threads.yaml) | RP2040 datasheet, section 3.4 |
| Assembler | `python -m isa.tools.asm` ([manual](assembler.md)) | `pioasm` from the Pico SDK |
| Source files | `.loom` | `.pio` |
| Program memory | 512 words for 4 Threads | 32 words for 2 Lanes |
| Time for one instruction | 1 slot (4 clocks) | 1 machine cycle |

**Status:** the Thread part was an ISA v1 draft, changed after the [review](isa-review.md) of Dec 8. The review gives the decisions and the steps to the freeze. [isa-improvements.md](isa-improvements.md) proposes more changes. [sources.md](../sources.md#3-instruction-sets) gives the origin of each part.

## Files

```
isa/
├─ threads.yaml      Thread instructions, CSRs and pin numbers. Change only this file
├─ registers.yaml    Host registers of our own blocks. Change only this file
├─ generated/        constants for benches and proofs
├─ programs/
│  ├─ programs.yaml  one entry for each Program, with its status
│  └─ <protocol>/    <name>.loom for a Thread, <name>.pio for a Lane
└─ tools/
   ├─ isa/           check and generator
   ├─ asm/           assembler, disassembler and deadline check
   ├─ programs.py    list, make and check Programs
   └─ tests/         tests of all of these
```

| Generated file | Use |
|---|---|
| [instructions.md](instructions.md) | Reference of all Thread instructions, CSRs and pins |
| [registers.md](registers.md) | Reference of our Host registers |
| `src/rtl/threads/loom_decode.v` | Instruction decoder of the Threads |
| `isa/generated/*.vh` | Constants for benches and formal proofs |

Do not edit a generated file. The tests fail if it does not agree with its table.

## Commands

Run the commands from the root of the repository. They need Python and PyYAML. The tests also need pytest.

| Task | Command |
|---|---|
| Check the two tables | `python -m isa.tools.isa check` |
| Write the generated files | `python -m isa.tools.isa gen` |
| Show all Programs | `python -m isa.tools.programs list` |
| Make the missing stubs | `python -m isa.tools.programs new` |
| Check all Programs | `python -m isa.tools.programs check` |
| Assemble one Program with a listing | `python -m isa.tools.asm isa/programs/i2c/i2c_target.loom --listing` |
| Run all tests | `python -m pytest isa/tools/tests` |

## Add a Program

1. Add one entry to `isa/programs/programs.yaml`.
2. Run `python -m isa.tools.programs new`. It makes the file with a header.
3. Write the Program. Change the status to `draft` in the file and in the manifest.
4. Run `python -m isa.tools.programs check`.

## Change an instruction

1. Change the encoding table in [spec.md](../spec.md) first. The specification has priority.
2. Change `isa/threads.yaml`.
3. Run `python -m isa.tools.isa check`, then `python -m isa.tools.isa gen`.
4. Run the tests. They compare our new encodings with the text of the specification.

## Events, Lanes and status

These parts connect the Threads to the other blocks. They are our own.

| Part | Function | Specification |
|---|---|---|
| `ARM`, `DISARM` | Control of the Event Unit | [Section 8.4](../spec.md#84-instructions) |
| `LPUSH`, `LPOP`, `LPEEK` | 32-bit words between a Thread and a PIO Lane | [Section 7.7](../spec.md#77-pins-flags-and-fifos) |
| Pins 22 to 27 | FIFO status for `JP` and `WAITP` | [Section 3.4](../spec.md#34-pins) |
| CSR 0x1B to 0x1D, pin 15 | Ethernet receiver | [Section 9.3](../spec.md#93-data-for-the-thread) |
| CSR 0x1E, `EVT_TIME` | Edge Timestamp | [Section 8.2](../spec.md#82-conditions-to-fire) |

**Lanes have no table here.** The RTL author and the model author must each use the datasheet. A shared table can put the same error into the two.

## Compatibility

The other 64 instructions have the same encodings as Loom 0.5.0. We assembled the 184 Loom Programs with the two assemblers, and all words are equal. One rule is different: bits 2:0 of `CSRR` and `CSRW` must be 0. Loom ignores them.
