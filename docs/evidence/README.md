# Evidence of Dec 7 and 8, 2026

These files let you repeat our checks of other designs. They are not a part of the chip.

## Files

| File | Check | Result |
|---|---|---|
| [fpga_pio_tb.v](fpga_pio_tb.v) | 7 checks from the RP2040 datasheet, and 3 controls | 7 fail. The 3 controls pass |
| [mini_kraken_tb.sv](mini_kraken_tb.sv) | 4 checks from the RP2040 datasheet, and 1 control | 4 fail. The control passes |
| [eth_rx_jitter.c](eth_rx_jitter.c) | Algorithm of the [Ethernet receiver](../spec.md#9-ethernet-receiver) with jitter | [Table in the specification](../spec.md#94-jitter) |
| [rp2040_i2c_recording.py](rp2040_i2c_recording.py) | Cycle counts in a recording of a real RP2040 | [Table in golden-model.md](../verification/golden-model/golden-model.md#62-recorded-rp2040-run) |
| [pru_reaction.py](pru_reaction.py) | Clocks from pin to pin in the TI PRU simulator | [TI PRU reaction](#ti-pru-reaction) |
| [isa_profile.py](isa_profile.py) | Slots of each Thread instruction in the Loom protocol tests | [Instruction use](#instruction-use) |
| [scope_isa.py](scope_isa.py) | Thread instructions in the 9 Loom Programs of our scope | [Instructions in our scope](#instructions-in-our-scope) |
| [unused_bits.py](unused_bits.py) | Unused bits in the Thread instructions and the Loom Programs | [Unused instruction bits](#unused-instruction-bits) |
| [loom_rtl.py](loom_rtl.py) | Loom cocotb tests on the Loom RTL | [Loom RTL tests](#loom-rtl-tests) |

## Commands

**fpga_pio** at `f38be97`. Icarus Verilog reads `null` as a keyword, so change that name in a copy of the sources.

```
for f in pio machine decoder divider pc scratch fifo isr osr; do sed 's/\bnull\b/null_w/g' fpga_pio/src/$f.v > $f.v; done
iverilog -g2012 -s tb -o t fpga_pio_tb.v pio.v machine.v decoder.v divider.v pc.v scratch.v fifo.v isr.v osr.v && vvp -n t
```

**mini_kraken** at `abb5d50`. Icarus Verilog 12 stops with an internal error on these sources. First make one flat Verilog file with Yosys:

```
read_verilog -sv kraken_pkg.sv kraken_alu.sv kraken_decode.sv kraken_fifo.sv kraken_pins.sv kraken_regfile.sv kraken_sm.sv
hierarchy -top kraken_sm -chparam ENABLE_RX 1
proc; flatten; opt; rename -top kraken_sm
write_verilog -noattr kraken_flat.v
```

```
iverilog -g2012 -s tb -o t kraken_flat.v mini_kraken_tb.sv && vvp -n t
```

**Receiver**

```
gcc -O2 -o eth_rx_jitter eth_rx_jitter.c && ./eth_rx_jitter 25000 64 && ./eth_rx_jitter 2500 1518
```

**Recording.** The file is `test/board/start_hold_pio/start_hold.sr` in `MarcosAsh/protocol-emulator` at `7089bdd`.

```
python rp2040_i2c_recording.py start_hold.sr
```

## TI PRU reaction

The simulator is `TexasInstruments/pru-simulator` at `e9dc9b8`, without changes. An input pin changes before a given clock. The result is the number of clocks to the end of the instruction that changes the output. We used 36 different input clocks.

```
python -B pru_reaction.py <path to pru-simulator>
```

| Program | Minimum | Maximum |
|---|---:|---:|
| `WBS`, then `SET` | 2 | 2 |
| `QBBC` poll loop, then `SET` | 2 | 2 |
| Poll loop with 8 `ADD` instructions | 2 | 10 |

**Limit.** `read_r31` in `pru_io/io_port.py` returns the pin level directly. The simulator thus has no delay for an input synchronizer. We did not compare the result with a real PRU.

## Area after synthesis

Tool: Yosys 0.71 (pyosys) with `sg13g2_stdcell_typ_1p20V_25C.lib`. The commands are `synth -flatten`, `dfflibmap`, `abc` and `stat`. The contest process is SG13CMOS5L. Its flip-flop has the same area, but we did not have its library on this computer. Use the values to compare blocks, not as sign-off values.

| Block | Area, µm² | Flip-flops |
|---|---:|---:|
| Loom, full chip without the SRAM | 334,397 | 3,309 |
| Loom Ethernet serializer | 9,451 | 101 |
| Loom Ethernet receiver (`73faa1f`) | 42,590 | 281 |
| fpga_pio, 1 State Machine with memory and FIFOs | 132,848 | 1,090 |
| fpga_pio, 2 State Machines with memory and FIFOs | 227,256 | 1,636 |
| MarcosAsh `frame_rx`, 10BASE-T | 13,045 | 140 |
| MarcosAsh `edge_stamps` | 25,889 | 346 |
| MarcosAsh `load_checker` | 85,551 | 506 |
| TSE event unit | 30,300 | 316 |
| TSE response rules, without configuration | 6,908 | 64 |
| TSE clock recovery (`tse_dpll`) | 11,560 | 42 |
| TSE memory self-test | 6,678 | 60 |
| Rishadd pin manager | 29,531 | 201 |
| Rishadd logic analyser, without memory | 16,739 | 159 |

## Sign-off files

Each Tiny Tapeout build has an artifact with the name `tt_submission`. Its file `stats/metrics.csv` comes from the flow. GitHub deletes artifacts after a time limit.

| Design | Commit | GDS run | Setup slack in the slow corner | Period | Utilisation |
|---|---|---|---:|---:|---:|
| Loom | `19a5513` | 46313190860 | +1.08 ns | 22 ns | 48.3% |
| TSE | `97104e6` | 42874884301 | +1.61 ns | 16.67 ns | 44.0% |
| MarcosAsh | `3f0d3e2` | 47405296904 | +2.23 ns | 20 ns | 66.6% |
| Rishadd | `ab665d6` | 46464846995 | −6.73 ns | 17 ns | 65.3% |
| AstraPIO, 1x2 tiles, test branch | `e66a4a8` | 35483793555 | No usable value | 20 ns | 95.8% |
| mini_kraken, 1x2 tiles | `abb5d50` | 35597846120 | +8.97 ns | 20 ns | 78.0% |

## Software tests that we ran

| Design | Tests | Result |
|---|---|---|
| Loom `bd6dc4d` | `pytest tools/tests` | 3,528 passed, 1 skipped, 24 min |
| TSE `97104e6` | `pytest verif/judges`, then `pytest model tools` | 701 passed, 7 skipped |
| Loom deadline count | 12 firmware test files, with a counter in `loomsim` | 131 tests passed. Approximately 29,000 deadline waits, 0 late |

We did not run the formal proofs or the hardening of these designs. We ran RTL tests only on Loom.

## Loom RTL tests

Tools: Icarus Verilog 12 and cocotb 2.0.1 on Windows, without `make`. The design is Loom at `bd6dc4d`. The simulation has no gate delays.

| Tests | Passed | Failed |
|---|---:|---:|
| ALU and FIFO | 14 | 0 |
| Host, control, pins, timing, interrupt, bit engine, deadline write, memory, Ethernet serializer | 113 | 0 |
| Random co-simulation with `loomsim`, 48,048 clocks, and two related tests | 3 | 0 |
| Protocols: UART, SPI, SPI Target, I²C, I²C Target, USB, CAN, JTAG, SWD, PS/2, Ethernet transmit, four at once | 89 | 0 |

We did not run `test_uart` and `test_flops`.

```
python loom_rtl.py <Loom copy> build_alu test_alu,test_fifo
```

## Instruction use

The 12 protocol test files ran on `loomsim`: 131 tests passed. The header of `isa_profile.py` gives the commands and the limits.

| Test file | Completed slots | Stalled slots | Busy |
|---|---:|---:|---:|
| UART | 6,675 | 149,519 | 4.3% |
| SPI Controller | 12,881 | 11,161 | 53.6% |
| SPI Target | 20,968 | 15,503 | 57.5% |
| I²C Controller | 10,055 | 23,179 | 30.3% |
| I²C Target | 60,205 | 108,011 | 35.8% |
| USB | 48,223 | 58,854 | 45.0% |
| JTAG | 2,415 | 4,299 | 36.0% |
| SWD | 13,122 | 14,968 | 46.7% |
| PS/2 | 1,396 | 205,104 | 0.7% |
| CAN | 27,075 | 374,191 | 6.7% |
| Ethernet transmit | 47,326 | 311,342 | 13.2% |
| Four at once | 3,756 | 23,462 | 13.8% |

The most frequent instructions are `WAITD` 13.6%, `JP` 11.4%, `DJNZ` 7.8%, `SETP` 7.5% and `SETD` 4.8%. These tests do not run `SHL`, `SHR`, `ROR`, `NEG`, `HALT`, `WAITS` and `DLY`.

## Unused instruction bits

The script counts the 16-bit words that are instructions. It counts them again with the rule that all unused bits must be 0. Data words are not in the Program count.

```
python -B docs/evidence/unused_bits.py <Loom copy>/firmware
```

| Value | Result |
|---|---:|
| Instructions with unused bits | 32 of 69 |
| Instruction words now | 46,280 |
| Instruction words with the rule | 28,782 |
| Instruction words in the 184 Programs | 25,684 |
| Of these, words with an unused bit that is not 0 | 0 |

## Instructions in our scope

The script counts the words in the code and not the instructions that run. Data words are not in the count.

```
python -B docs/evidence/scope_isa.py <Loom copy>/firmware
```

| Value | Result |
|---|---:|
| Instruction words in the 9 Programs | 1,278 |
| Different instructions | 57 of 69 |
| Words that the 35 most frequent instructions cover | 91.7% |

The Programs do not use `SHL`, `SHR`, `ROR`, `NEG`, `HALT`, `WAITS` and `DLY`. They also do not use our five additions.
