# Evidence of Dec 7 and 8, 2026

These files let you repeat our checks of other designs. They are not a part of the chip.

## Files

| File | Check | Result |
|---|---|---|
| [fpga_pio_tb.v](fpga_pio_tb.v) | 7 checks from the RP2040 datasheet, and 3 controls | 7 fail. The 3 controls pass |
| [mini_kraken_tb.sv](mini_kraken_tb.sv) | 4 checks from the RP2040 datasheet, and 1 control | 4 fail. The control passes |
| [eth_rx_jitter.c](eth_rx_jitter.c) | Algorithm of the [Ethernet receiver](../spec.md#9-ethernet-receiver) with jitter | [Table in the specification](../spec.md#94-jitter) |
| [rp2040_i2c_recording.py](rp2040_i2c_recording.py) | Cycle counts in a recording of a real RP2040 | [Table in golden-model.md](../golden-model/golden-model.md#62-recorded-rp2040-run) |
| [pru_reaction.py](pru_reaction.py) | Clocks from pin to pin in the TI PRU simulator | [TI PRU reaction](#ti-pru-reaction) |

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

We did not run the RTL tests, the formal proofs or the hardening of these designs.
