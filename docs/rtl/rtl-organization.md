# RTL organization

> **On hold.** All files with the status `old` in `test/verif/blocks.yaml`, section 4 and step 1 of the build order describe the old Threads. The Lane, pin, flag and receiver files continue. [ADR 0010](../adr/0010-own-architecture.md) stopped the use of Loom for the chip. Do not implement or extend this part.

This file divides the chip into RTL files. For each file, it gives the purpose, the ports and the necessary behaviour. [spec.md](../spec.md) tells what the chip must do. If the two files differ, `spec.md` is correct. [rtl-improvements.md](rtl-improvements.md) gives the work for 60 MHz. [sources.md](../sources.md#4-rtl) gives the sources for each block.

**Status, Dec 8, 2026: proposal.** The RTL owner of each block accepts or changes the ports ([question 58](../open-questions.md)). After the acceptance, change a port of a Contract Block only together with its bench and its model.

**Contents**

1. [From system to block](#1-from-system-to-block)
2. [Rules](#2-rules)
3. [File map](#3-file-map)
4. [Threads, Host Port and pins](#4-threads-host-port-and-pins)
5. [PIO Lanes](#5-pio-lanes)
6. [Feeder and Shared Flags](#6-feeder-and-shared-flags)
7. [Event Unit](#7-event-unit)
8. [Pins and safety](#8-pins-and-safety)
9. [Ethernet receiver](#9-ethernet-receiver)
10. [Local register addresses](#10-local-register-addresses)
11. [Build order](#11-build-order)

## 1. From system to block

We start with the tasks of the chip. Each task shows which blocks must operate together.

| System task | Path through the blocks |
|---|---|
| The Host loads and starts a Program | Host Port → `load_check` → Instruction Memory → `thread_core` |
| A Thread sends SPI data at full speed | `thread_core` → `lane_feeder` → `lane_fifo` → `lane_sm` → `pin_owner` → pins |
| An I²C START stops the work of a Thread | Pins → `pe_sync` → `evt_unit` → fetch stage of `thread_core` |
| A Lane and a Thread signal each other | `lane_sm` ↔ `shared_flags` ↔ `thread_core` |
| A Thread is late | `thread_core` → `thread_fault` → `pin_owner` → pins |
| An Ethernet frame arrives | Pin → `eth_rx` → CSR read in `thread_core` |

The files form this tree. The sign `*` shows a new file, and `+` shows a file that starts from a different design and that we change. A number in parentheses is the number of copies.

```
tt_um_<name>.v +                 pads
└─ pe_top.v +                  connects all blocks
   ├─ pe_sync.v +              input synchronizers, bypass for Lanes
   ├─ pe_spi_host.v            Host Port, bits to bytes
   ├─ pe_host_ctl.v +          Host Port, commands and registers
   │  └─ load_check.sv *         CRC of the load
   ├─ pe_imem.v +              Instruction Memory
   │  ├─ pe_imem_macro.v       SRAM macro
   │  └─ imem_mbist.sv *         March C− test, from TSE
   ├─ thread_core.v +              pipeline of the 4 Threads
   │  ├─ thread_decode.v +         generated from threads.yaml
   │  ├─ thread_regfile.v, thread_alu.v, thread_timer.v, thread_be.v, thread_fifo.v
   │  ├─ evt_unit.sv * (4)       Event Unit of each Thread
   │  │  └─ evt_matcher.sv * (2)
   │  └─ thread_fault.sv *       Fault and pin release
   ├─ lane_pair.sv *             2 PIO Lanes
   │  ├─ lane_regs.sv *          RP2040 registers
   │  ├─ lane_mem.sv *           Lane Memory
   │  ├─ lane_fifo.sv * (2)      TX and RX FIFO
   │  └─ lane_sm.sv * (2)        one PIO Lane
   │     ├─ lane_clkdiv.sv *     clock divider
   │     ├─ lane_exec.sv *       decode, PC, X, Y, delay, stall
   │     ├─ lane_shift.sv *      ISR, OSR, autopush, autopull
   │     └─ lane_pinmap.sv *     pin ranges, side-set
   ├─ lane_feeder.sv *           data between Threads, Host and Lanes
   ├─ shared_flags.sv *          8 Shared Flags
   ├─ pin_owner.sv *             write filter for pins
   ├─ pe_pins.v +              pin registers, open drain
   ├─ pe_etx.v                 Ethernet serializer
   └─ eth_rx.sv *                Ethernet receiver
      ├─ eth_rx_sample.sv *      samples on the two clock edges
      ├─ eth_rx_clock.sv *       clock recovery
      └─ eth_rx_frame.sv *       words, CRC, FIFO, CSRs
```

The files are in these folders:

| Folder in `src/rtl/` | Files |
|---|---|
| `top/` | `tt_um_<name>`, `pe_top`. Now it contains the Tiny Tapeout template `project.v` |
| `host/` | `pe_spi_host`, `pe_host_ctl` |
| `threads/` | `thread_core` and its submodules, `pe_imem`, `imem_mbist` |
| `lanes/` | `lane_*` |
| `events/` | `evt_unit`, `evt_matcher` |
| `pins/` | `pe_sync`, `pe_pins`, `pin_owner`, `shared_flags` |
| `safety/` | `thread_fault`, `load_check` |
| `ethernet/` | `pe_etx`, `eth_rx` and its submodules |

**Paths for Tiny Tapeout.** `info.yaml` and `test/Makefile` use paths from `src/`, for example `rtl/lanes/lane_sm.sv`. The Tiny Tapeout tools accept subfolders, but not `*`. `src/config.json` stays in `src/`. The first GDS job after the move must confirm this layout.

## 2. Rules

**Contract Blocks.** `spec.md` defines the behaviour at the ports of a Contract Block. Each Contract Block has one [bench](../verification/organization.md). The files inside it have no bench of their own. The RTL owner can change those files freely if the Contract Block still agrees with its bench.

**Stubs.** Each new file exists in `src/rtl/` as a stub, but `imem_mbist.sv` comes from TSE later.

- A stub has the ports and no behaviour. All its outputs are 0, so each test on it must fail.
- `lane_pair`, `lane_sm` and `eth_rx` contain only connections. They show that the ports fit together.
- `info.yaml` and `test/Makefile` do not list the stubs. Add a file to these two lists when its behaviour is complete.

**Authors.** The RTL author uses `spec.md`, the source documents and this file. The RTL author can read `test/golden/`, but does not change it. If a model or a result is wrong, open a `golden-change` issue ([WORKFLOW.md](../../WORKFLOW.md#who-can-read-and-who-can-write)). The author of the model of a block does not write the RTL of that block. These rules also apply to AI sessions.

**Code**

1. Write new files in SystemVerilog, with one module in each file. Put each file in the folder of its block.
2. Use one clock and a synchronous reset. Only `eth_rx_sample` uses the falling edge.
3. Use latches only in `lane_mem` and `lane_fifo`.
4. If a file comes from a different design, keep its license and credit. Mark our changes in its header. Record it in [sources.md](../sources.md). Select the best source for each block. No design is the default.
5. Use build parameters to remove the Event Units, the Ethernet receiver and one Lane. The [cut order](../spec.md#51-clock) needs them.
6. Do not make the Compatibility Build (`LOOM_COMPAT`). ADR 0010 removed it.

**Time.** Ports on the Thread side use the pipeline stages F, D, X and W. An effect in stage W becomes visible after the edge that ends W. Ports on the Lane side use clock *n*, as in [spec.md section 7.2](../spec.md#72-time). "Pulse" means a level of 1 for one clock.

**Pin vectors.** A 14-bit vector has pins 0–7 in bits 7:0 and pins 16–21 in bits 13:8. This is the order of the `PIN_OUT` CSR.

## 3. File map

Yes in the column "Contract" means that the file has a bench.

| File | Contract | Specification | Testpoints |
|---|---|---|---|
| `lane_sm` | Yes | Sections 7.2 to 7.7 | LANE-01 to 05, 08, 09, 11, 13, 15, 20 |
| `lane_pair` | Yes | Section 7 | LANE-06, 07, 21 |
| `lane_clkdiv`, `lane_exec`, `lane_shift`, `lane_pinmap` | No, in `lane_sm` | Sections 7.2 to 7.7 | — |
| `lane_regs`, `lane_mem`, `lane_fifo` | No, in `lane_pair` | Sections 5.4, 7.1, 7.7, 7.10 | — |
| `lane_feeder` | Yes | Sections 3.6, 7.7 | LANE-17 |
| `shared_flags` | Yes | Section 3.7 | LANE-14 |
| `evt_unit` | Yes | Section 8 | EVT-01, 04, 05, 11 |
| `evt_matcher` | No, in `evt_unit` | Sections 8.1, 8.2 | — |
| `pin_owner` with `pe_pins` | Yes | Section 3.5 | LANE-12, SAFE-01, SAFE-02 |
| `thread_fault` | Yes | Section 10.2 | SAFE-04 |
| `load_check` | Yes | Section 10.3 | SAFE-07, SAFE-08 |
| `eth_rx` | Yes | Section 9 | ERX-01 to 07 |
| `eth_rx_sample`, `eth_rx_clock`, `eth_rx_frame` | No, in `eth_rx` | Sections 9.1 to 9.3 | — |
| `thread_core` with its submodules | Yes | Sections 6, 8.3, 10.2 | EVT-02, 03, 06, 07, 09, SAFE-03, SAFE-05 |
| `pe_spi_host` with `pe_host_ctl` | Yes | Section 6 | `HOST-*`, `SPI-1*` |
| `pe_imem` with `imem_mbist` | Yes | Section 6 | `L1-IMEM`, `MBIST-*` |

[blocks.yaml](../../test/verif/blocks.yaml) contains the same map for scripts, with the model file and the bench folder. The testpoints that are not in this table need the full chip.

## 4. Threads, Host Port and pins

**On hold.** This table describes the old design. Use it only as a list of the functions that the new Threads, Host Port and pins must supply.

| File | Change | New connections |
|---|---|---|
| `pe_top` | Connects the new blocks. Selects the Compatibility Build | All blocks in section 1 |
| `pe_sync` | Adds a path with one flip-flop for each bypassed pin. Only Lanes use it | `sync_bypass` in, `pin_in` for the Lanes out |
| `pe_host_ctl` | Decodes address space 6. Sends register accesses to the new blocks. Adds causes for `HOST_IRQ` | Register ports, `lane_irq`, `viol_irq`, `fault` |
| `thread_decode` | Adds `ARM`, `DISARM`, `LPUSH`, `LPOP` and `LPEEK`. It exists already. A tool generates it, so change [isa/threads.yaml](../isa/isa.md#change-an-instruction) | — |
| `thread_core`, stage F | If `redirect` is 1, fetches from `vector`. Applies the state changes of [spec.md section 8.3](../spec.md#83-redirect) | `f_slot`, `redirect`, `vector` |
| `thread_core`, stage X | Stalls `LPUSH`, `LPOP` and `LPEEK`. Gives the FIFO status to `JP` and `WAITP` (pin numbers 22 to 27). Finds a missed `WAITD`. Reads `EVT_TIME` and the receiver CSRs | `x_*` of `lane_feeder`, `evt_time`, `ctrl_rd`, `stat_rd`, `data_rd` |
| `thread_core`, stage W | Gives the Thread number with each pin write. Gives staged writes separately, because their Thread is not always the Thread in W | `w_*` and `st_*` of `pin_owner`, `w_missed` |
| `thread_core`, flags | `SFLAGS` moves to `shared_flags` | `t_set`, `t_clr`, `flags_x` |
| `pe_pins` | Gets only permitted writes. Keeps the pins of the previous clock for the Event Units. Adds the inversion and pin number 15 | `p_*`, `pin_prev`, `inv_out`, `inv_oe`, `not_empty` |
| `pe_imem` | Gives the memory port to the March C− test when the Host starts it | Start, busy and result |

`pe_spi_host`, `pe_imem_macro`, `thread_regfile`, `thread_alu`, `thread_timer`, `thread_be`, `thread_fifo` and `pe_etx` do not change for a function. The 60 MHz work can change their timing.

## 5. PIO Lanes

The RP2040 datasheet and [spec.md section 7](../spec.md#7-pio-lane) are normative. The configuration ports have the bit layout of the RP2040 registers (DS 3.7).

### lane_pair

**Purpose:** connects the two Lanes, Lane Memory, the FIFOs and the registers. It contains no logic.

**Behaviour:** two State Machines of one RP2040 PIO block, with the deviations in [section 7.11](../spec.md#711-deviations-from-the-rp2040).

<details>
<summary>Ports of <code>lane_pair</code> (33, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `h_we` | in | One-clock pulse: the Host writes one word of address space 6 |
| `h_re` | in | One-clock pulse: the Host completed the read of one word. It removes a word from an RX FIFO |
| `h_addr[7:0]` | in | Word address, as in spec section 7.10 |
| `h_wdata[15:0]` | in | Write data, valid with `h_we` |
| `h_rdata[15:0]` | out | Read data for `h_addr`, in the same clock |
| `pin_in[31:0]` | in | Pin numbers 0-31 as a Lane sees them. `pe_sync` already applied the bypass |
| `flags[7:0]` | in | Shared Flags |
| `flag_set[15:0]` | out | Flags to set. Lane 0 is in bits 7:0, and Lane 1 is in bits 15:8 |
| `flag_clr[15:0]` | out | Flags to clear, in the same order |
| `h_flag_set[7:0]` | out | Host write to the RP2040 register `IRQ_FORCE` |
| `h_flag_clr[7:0]` | out | Host write to the RP2040 register `IRQ` |
| `pin_out_mask[27:0]` | out | Level writes. Lane 1 is in the upper half |
| `pin_out_data[27:0]` | out | Levels, valid with the mask |
| `pin_oe_mask[15:0]` | out | Direction writes. Lane 1 is in the upper half |
| `pin_oe_data[15:0]` | out | Directions, valid with the mask |
| `tx_push[1:0]` | in | From the Feeder: add a word to the TX FIFO of each Lane |
| `tx_wdata[63:0]` | in | Words, valid with `tx_push` |
| `tx_full[1:0]` | out | TX FIFO is full |
| `rx_pop[1:0]` | in | From the Feeder: remove a word from the RX FIFO of each Lane |
| `rx_rdata[63:0]` | out | Oldest word of each RX FIFO |
| `rx_empty[1:0]` | out | RX FIFO is empty |
| `h_tx_push[1:0]` | out | Host write to `TXF0` or `TXF1`, to the Feeder |
| `h_tx_wdata[31:0]` | out | Word, valid with `h_tx_push` |
| `h_rx_pop[1:0]` | out | Host read of `RXF0` or `RXF1`, to the Feeder |
| `feeder_err[1:0]` | in | Pulse from the Feeder: an access that is not permitted |
| `feeder_sel[5:0]` | out | Feeder of each Lane, 3 bits each: 0-3 Thread, 4 Host |
| `sync_bypass[12:0]` | out | Synchronizer bypass for pins 0-12 |
| `inv_out[13:0]` | out | Inversion of the output level |
| `inv_oe[7:0]` | out | Inversion of the output enable |
| `lane_run[1:0]` | out | The Lane is enabled. The owner lock uses this signal |
| `lane_irq` | out | One of the enabled Lane causes for `HOST_IRQ` is active |

</details>

### lane_sm

**Purpose:** one PIO Lane.

| Subject | Behaviour |
|---|---|
| Rate | One instruction in each machine cycle. [Section 7.2](../spec.md#72-time) gives the pin times |
| State | PC, X, Y, ISR, OSR, the two shift counts, the delay counter, the held EXEC instruction and the divider |
| Stall | A stalled cycle does not change a shift register or a counter. Autopull is the exception |
| Disabled | The Lane does not read Lane Memory, but the divider continues. An instruction from the Host still runs |

The trace ports are only for simulation. The bench compares them with the model in each clock.

<details>
<summary>Ports of <code>lane_sm</code> (43, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `lane_id` | in | Lane number, constant |
| `en` | in | The Host enabled the Lane |
| `restart` | in | Pulse: `SM_RESTART` |
| `clkdiv_restart` | in | Pulse: set the divider phase to 0 |
| `cfg_clkdiv[23:0]` | in | Bits 31:8 of `SMx_CLKDIV` |
| `cfg_execctrl[30:0]` | in | Bits 30:0 of `SMx_EXECCTRL` |
| `cfg_shiftctrl[15:0]` | in | Bits 31:16 of `SMx_SHIFTCTRL` |
| `cfg_pinctrl[31:0]` | in | `SMx_PINCTRL` |
| `mem_addr[4:0]` | out | PC. Also the value of `SMx_ADDR` |
| `mem_rdata[15:0]` | in | Instruction at `mem_addr`, in the same clock |
| `h_instr_we` | in | Pulse: the Host writes `SMx_INSTR` |
| `h_instr[15:0]` | in | Instruction, valid with `h_instr_we` |
| `cur_instr[15:0]` | out | Instruction in operation, for a read of `SMx_INSTR` |
| `exec_stalled` | out | An instruction from the Host or from EXEC stalls |
| `pin_in[31:0]` | in | Pin numbers 0-31 as this Lane sees them in this clock |
| `pin_out_mask[13:0]` | out | Level write for each pin: bits 7:0 are pins 0-7, bits 13:8 are pins 16-21 |
| `pin_out_data[13:0]` | out | Levels, valid with the mask |
| `pin_oe_mask[7:0]` | out | Direction write for pins 0-7 |
| `pin_oe_data[7:0]` | out | Directions, valid with the mask. 1 is output |
| `flags[7:0]` | in | Shared Flags |
| `flag_set[7:0]` | out | Flags to set at the end of this clock |
| `flag_clr[7:0]` | out | Flags to clear at the end of this clock |
| `tx_rdata[31:0]` | in | Oldest word of the TX FIFO |
| `tx_level[3:0]` | in | Number of words in the TX FIFO, 0 to 8 |
| `tx_pop` | out | Remove one word at the end of this clock |
| `rx_wdata[31:0]` | out | Word for the RX FIFO, valid with `rx_push` |
| `rx_level[3:0]` | in | Number of words in the RX FIFO, 0 to 8 |
| `tx_empty` | in | TX FIFO is empty |
| `rx_full` | in | RX FIFO is full |
| `rx_push` | out | Add one word at the end of this clock |
| `txstall` | out | Pulse: the Lane stalled on an empty TX FIFO |
| `rxstall` | out | Pulse: the Lane stalled on a full RX FIFO, or a non-blocking PUSH lost data |
| `badop` | out | Pulse: a reserved encoding |
| `tr_valid` | out | Simulation only: this clock is a machine cycle |
| `tr_done` | out | Simulation only: the instruction completes in this clock |
| `tr_x[31:0]` | out | Simulation only: X |
| `tr_y[31:0]` | out | Simulation only: Y |
| `tr_isr[31:0]` | out | Simulation only: ISR |
| `tr_osr[31:0]` | out | Simulation only: OSR |
| `tr_isr_cnt[5:0]` | out | Simulation only: input shift count |
| `tr_osr_cnt[5:0]` | out | Simulation only: output shift count |

</details>

### lane_clkdiv

**Purpose:** gives one `tick` in each machine cycle ([section 7.6](../spec.md#76-clock-divider)). **State:** the integer counter and the sum of the fractions.

<details>
<summary>Ports of <code>lane_clkdiv</code> (6, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `restart` | in | Pulse: set the phase to 0 |
| `div_int[15:0]` | in | Integer part. 0 means 65536 |
| `div_frac[7:0]` | in | Fraction in 1/256 |
| `tick` | out | This clock is a machine cycle |

</details>

### lane_exec

**Purpose:** selects and decodes the instruction, and controls the other parts. **State:** PC, X, Y, the delay counter and the held EXEC instruction.

- The order of the sources is: Host instruction, held EXEC instruction, Lane Memory.
- `lane_exec` removes the pin writes and flag changes of an instruction that stalls. Side-set still operates in the first cycle.

<details>
<summary>Ports of <code>lane_exec</code> (49, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `tick` | in | Machine cycle |
| `en` | in | The Host enabled the Lane |
| `restart` | in | Pulse: `SM_RESTART` |
| `lane_id` | in | Lane number, for relative flag numbers |
| `cfg_execctrl[30:0]` | in | Bits 30:0 of `SMx_EXECCTRL` |
| `sideset_count[2:0]` | in | `SIDESET_COUNT`, divides the delay and side-set field |
| `mem_addr[4:0]` | out | PC |
| `mem_rdata[15:0]` | in | Instruction at `mem_addr`, in the same clock |
| `h_instr_we` | in | Pulse: the Host writes `SMx_INSTR` |
| `h_instr[15:0]` | in | Instruction, valid with `h_instr_we` |
| `cur_instr[15:0]` | out | Instruction in operation |
| `exec_stalled` | out | An instruction from the Host or from EXEC stalls |
| `pin_in[31:0]` | in | Pins by absolute number, for `WAIT GPIO` and `JMP PIN` |
| `in_pins[31:0]` | in | Pins from `IN_BASE` up, for `IN`, `MOV` and `WAIT PIN` |
| `flags[7:0]` | in | Shared Flags |
| `flag_set[7:0]` | out | Flags to set |
| `flag_clr[7:0]` | out | Flags to clear |
| `tx_level[3:0]` | in | For `MOV STATUS` |
| `rx_level[3:0]` | in | For `MOV STATUS` |
| `sh_in` | out | IN: shift `sh_count` bits of `sh_in_data` into the ISR |
| `sh_out` | out | OUT: shift `sh_count` bits from the OSR |
| `sh_count[5:0]` | out | Bit count, 1 to 32 |
| `sh_in_data[31:0]` | out | Source data for IN |
| `sh_out_data[31:0]` | in | Bits from the OSR, right-aligned, in the same clock |
| `isr_we` | out | `OUT ISR` or `MOV ISR`: load the ISR from `sr_wdata` |
| `isr_wcount[5:0]` | out | New input shift count, valid with `isr_we` |
| `osr_we` | out | `MOV OSR`: load the OSR from `sr_wdata`. The output shift count becomes 0 |
| `sr_wdata[31:0]` | out | Load value, valid with `isr_we` or `osr_we` |
| `sh_push` | out | PUSH instruction |
| `sh_pull` | out | PULL instruction |
| `sh_if` | out | `IFFULL` or `IFEMPTY` |
| `sh_block` | out | Blocking form |
| `x[31:0]` | out | X. PULL copies it when the TX FIFO is empty |
| `sh_stall` | in | The shift operation cannot complete in this clock |
| `osr_empty` | in | The output shift count is at `PULL_THRESH` or more |
| `isr[31:0]` | in | ISR, a source for MOV |
| `osr[31:0]` | in | OSR, a source for MOV |
| `pw_out` | out | Level write with the OUT mapping |
| `pw_out_dir` | out | Direction write with the OUT mapping |
| `pw_set` | out | Level write with the SET mapping |
| `pw_set_dir` | out | Direction write with the SET mapping |
| `pw_data[31:0]` | out | Write data |
| `side_valid` | out | Side-set operates in this clock |
| `side_data[4:0]` | out | Side-set value |
| `badop` | out | Pulse: a reserved encoding |
| `done` | out | The instruction completes in this clock |
| `y[31:0]` | out | Y, for the simulation trace |

</details>

### lane_shift

**Purpose:** contains all shift data and decides if a shift instruction stalls ([section 7.5](../spec.md#75-autopush-and-autopull)). **State:** ISR, OSR and the two shift counts.

<details>
<summary>Ports of <code>lane_shift</code> (34, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `tick` | in | Machine cycle |
| `en` | in | The Host enabled the Lane |
| `restart` | in | Pulse: `SM_RESTART` |
| `cfg_shiftctrl[15:0]` | in | Bits 31:16 of `SMx_SHIFTCTRL` |
| `sh_in` | in | IN: shift `sh_count` bits of `sh_in_data` into the ISR |
| `sh_out` | in | OUT: shift `sh_count` bits from the OSR |
| `sh_count[5:0]` | in | Bit count, 1 to 32 |
| `sh_in_data[31:0]` | in | Source data for IN |
| `sh_out_data[31:0]` | out | Bits from the OSR, right-aligned, in the same clock |
| `isr_we` | in | `OUT ISR` or `MOV ISR`: load the ISR from `sr_wdata` |
| `isr_wcount[5:0]` | in | New input shift count, valid with `isr_we` |
| `osr_we` | in | `MOV OSR`: load the OSR from `sr_wdata`. The output shift count becomes 0 |
| `sr_wdata[31:0]` | in | Load value, valid with `isr_we` or `osr_we` |
| `sh_push` | in | PUSH instruction |
| `sh_pull` | in | PULL instruction |
| `sh_if` | in | `IFFULL` or `IFEMPTY` |
| `sh_block` | in | Blocking form |
| `x[31:0]` | in | X. PULL copies it when the TX FIFO is empty |
| `sh_stall` | out | The shift operation cannot complete in this clock |
| `osr_empty` | out | The output shift count is at `PULL_THRESH` or more |
| `isr[31:0]` | out | ISR, a source for MOV |
| `osr[31:0]` | out | OSR, a source for MOV |
| `tx_rdata[31:0]` | in | Oldest word of the TX FIFO |
| `tx_empty` | in | TX FIFO is empty |
| `tx_pop` | out | Remove one word |
| `rx_wdata[31:0]` | out | Word for the RX FIFO |
| `rx_full` | in | RX FIFO is full |
| `rx_push` | out | Add one word |
| `txstall` | out | Pulse for `FDEBUG` |
| `rxstall` | out | Pulse for `FDEBUG` |
| `isr_cnt[5:0]` | out | Input shift count |
| `osr_cnt[5:0]` | out | Output shift count |

</details>

### lane_pinmap

**Purpose:** converts pin ranges to absolute pin numbers ([section 7.7](../spec.md#77-pins-flags-and-fifos)). Side-set has priority over `OUT` and `SET`. **State:** the last `OUT` or `SET` write, for the sticky output.

<details>
<summary>Ports of <code>lane_pinmap</code> (19, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `tick` | in | Machine cycle |
| `restart` | in | Pulse: `SM_RESTART` |
| `cfg_pinctrl[31:0]` | in | `SMx_PINCTRL` |
| `cfg_execctrl[30:0]` | in | Bits 30:0 of `SMx_EXECCTRL` |
| `pin_in[31:0]` | in | Pins by absolute number |
| `in_pins[31:0]` | out | `pin_in` from `IN_BASE` up, modulo 32 |
| `pw_out` | in | Level write with the OUT mapping |
| `pw_out_dir` | in | Direction write with the OUT mapping |
| `pw_set` | in | Level write with the SET mapping |
| `pw_set_dir` | in | Direction write with the SET mapping |
| `pw_data[31:0]` | in | Write data |
| `side_valid` | in | Side-set operates in this clock |
| `side_data[4:0]` | in | Side-set value |
| `pin_out_mask[13:0]` | out | Level write for each pin: bits 7:0 are pins 0-7, bits 13:8 are pins 16-21 |
| `pin_out_data[13:0]` | out | Levels, valid with the mask |
| `pin_oe_mask[7:0]` | out | Direction write for pins 0-7 |
| `pin_oe_data[7:0]` | out | Directions, valid with the mask. 1 is output |

</details>

### lane_regs

**Purpose:** the RP2040 register map in 16-bit halves ([section 7.10](../spec.md#710-host-registers)). **State:** all configuration, the held low half of a write, and the `FDEBUG` and error bits.

- A write to the high half commits the 32 bits in one clock.
- A change of the join setting gives one `fifo_flush` pulse.

<details>
<summary>Ports of <code>lane_regs</code> (46, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `h_we` | in | One-clock pulse: write one word |
| `h_re` | in | One-clock pulse: the read of one word is complete |
| `h_addr[7:0]` | in | Word address |
| `h_wdata[15:0]` | in | Write data, valid with `h_we` |
| `h_rdata[15:0]` | out | Read data for `h_addr`, in the same clock |
| `en[1:0]` | out | Lane enable |
| `restart[1:0]` | out | Pulse for each Lane |
| `clkdiv_restart[1:0]` | out | Pulse for each Lane |
| `cfg_clkdiv[47:0]` | out | 24 bits for each Lane |
| `cfg_execctrl[61:0]` | out | 31 bits for each Lane |
| `cfg_shiftctrl[31:0]` | out | 16 bits for each Lane |
| `cfg_pinctrl[63:0]` | out | 32 bits for each Lane |
| `fifo_flush[1:0]` | out | Pulse: the join setting of the Lane changed |
| `h_instr_we[1:0]` | out | Pulse: write to `SMx_INSTR` |
| `h_instr[15:0]` | out | Instruction, valid with `h_instr_we` |
| `cur_instr[31:0]` | in | 16 bits for each Lane |
| `exec_stalled[1:0]` | in | For `SMx_EXECCTRL` bit 31 |
| `cur_pc[9:0]` | in | 5 bits for each Lane |
| `mem_we` | out | Pulse: write Lane Memory |
| `mem_addr[4:0]` | out | Address for a write or a Host read |
| `mem_wdata[15:0]` | out | Write data |
| `mem_rdata[15:0]` | in | Read data |
| `flags[7:0]` | in | Shared Flags, for a read of `IRQ` |
| `h_flag_set[7:0]` | out | Write to `IRQ_FORCE` |
| `h_flag_clr[7:0]` | out | Write to `IRQ` |
| `tx_full[1:0]` | in | For `FSTAT`, and for `TXOVER` |
| `tx_empty[1:0]` | in | For `FSTAT` |
| `rx_full[1:0]` | in | For `FSTAT` |
| `rx_empty[1:0]` | in | For `FSTAT`, and for `RXUNDER` |
| `tx_level[7:0]` | in | 4 bits for each Lane |
| `rx_level[7:0]` | in | 4 bits for each Lane |
| `rx_rdata[63:0]` | in | Oldest word of each RX FIFO |
| `h_tx_push[1:0]` | out | Host write to `TXFx` is complete |
| `h_tx_wdata[31:0]` | out | Word, valid with `h_tx_push` |
| `h_rx_pop[1:0]` | out | Host read of `RXFx` is complete |
| `txstall[1:0]` | in | For `FDEBUG` |
| `rxstall[1:0]` | in | For `FDEBUG` |
| `badop[1:0]` | in | For the error register |
| `feeder_err[1:0]` | in | For the error register |
| `feeder_sel[5:0]` | out | Feeder of each Lane, 3 bits each |
| `sync_bypass[12:0]` | out | `INPUT_SYNC_BYPASS` for pins 0-12 |
| `inv_out[13:0]` | out | Inversion of the output level |
| `inv_oe[7:0]` | out | Inversion of the output enable |
| `lane_irq` | out | An enabled cause is active |

</details>

### lane_mem

**Purpose:** 32 words of latches. A read has no clock delay. **State:** 512 latches and the write control.

<details>
<summary>Ports of <code>lane_mem</code> (11, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `clk` | in | System clock |
| `rst_n` | in | Resets the write control only |
| `we` | in | Pulse: write one word. The write can take 3 clocks |
| `waddr[4:0]` | in | Write address, valid with `we` |
| `wdata[15:0]` | in | Write data, valid with `we` |
| `raddr0[4:0]` | in | PC of Lane 0 |
| `rdata0[15:0]` | out | Instruction for Lane 0, in the same clock |
| `raddr1[4:0]` | in | PC of Lane 1 |
| `rdata1[15:0]` | out | Instruction for Lane 1, in the same clock |
| `raddr_h[4:0]` | in | Host read address (open question 63) |
| `rdata_h[15:0]` | out | Word for the Host, in the same clock |

</details>

### lane_fifo

**Purpose:** the TX and RX FIFO of one Lane, from latches ([section 5.4](../spec.md#54-area)). **State:** 256 latches, the write register and the counters.

- A word that enters in clock *n* is available in clock *n*+1. LANE-21 tests this rule also at gate level.
- A push and a pop in one clock both occur.

<details>
<summary>Ports of <code>lane_fifo</code> (19, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `join_tx` | in | The TX FIFO uses the two halves |
| `join_rx` | in | The RX FIFO uses the two halves |
| `flush` | in | Pulse: the join setting changed. Delete the data |
| `tx_push` | in | Add one word. It is available in the next clock |
| `tx_wdata[31:0]` | in | Word, valid with `tx_push` |
| `tx_pop` | in | Remove the oldest word |
| `tx_rdata[31:0]` | out | Oldest word |
| `tx_empty` | out | No word is available |
| `tx_full` | out | No space is available |
| `tx_level[3:0]` | out | Number of words, 0 to 8 |
| `rx_push` | in | Add one word. It is available in the next clock |
| `rx_wdata[31:0]` | in | Word, valid with `rx_push` |
| `rx_pop` | in | Remove the oldest word |
| `rx_rdata[31:0]` | out | Oldest word |
| `rx_empty` | out | No word is available |
| `rx_full` | out | No space is available |
| `rx_level[3:0]` | out | Number of words, 0 to 8 |

</details>

## 6. Feeder and Shared Flags

### lane_feeder

**Purpose:** permits only the Feeder to use the FIFOs of a Lane ([section 3.6](../spec.md#36-lane-feeder)). **State:** none.

- `LPUSH`, `LPOP` and `LPEEK` decide in stage X and commit in stage W, as `PUSH` and `POP` do. `LPEEK` does not use `w_pop`.
- Only the Feeder adds to the TX FIFO and removes from the RX FIFO. The decision in X thus stays correct until W.
- The specification does not give the Feeder after reset ([question 62](../open-questions.md)). If the Thread in X is not the Feeder, `x_tx_full`, `x_rx_empty` and `x_rx_data` are 0.

<details>
<summary>Ports of <code>lane_feeder</code> (24, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `feeder_sel[5:0]` | in | Feeder of each Lane, 3 bits each |
| `x_thread[1:0]` | in | Thread in stage X |
| `x_lane` | in | Lane operand of the instruction in X |
| `x_is_feeder` | out | The Thread in X is the Feeder of `x_lane` |
| `x_tx_full` | out | TX FIFO of `x_lane` is full. `LPUSH` stalls |
| `x_rx_empty` | out | RX FIFO of `x_lane` is empty. `LPOP` and `LPEEK` stall |
| `x_rx_data[31:0]` | out | Oldest word of `x_lane`. `LPOP` and `LPEEK` select one half |
| `w_push` | in | `LPUSH` commits at the end of this W clock |
| `w_pop` | in | `LPOP` commits at the end of this W clock |
| `w_thread[1:0]` | in | Thread in stage W |
| `w_lane` | in | Lane operand in W |
| `w_data[31:0]` | in | `{ra, rb}` of the `LPUSH` |
| `h_tx_push[1:0]` | in | Host write to a TX FIFO |
| `h_tx_wdata[31:0]` | in | Word, valid with `h_tx_push` |
| `h_rx_pop[1:0]` | in | Host read from an RX FIFO |
| `tx_push[1:0]` | out | To the Lane FIFOs |
| `tx_wdata[63:0]` | out | 32 bits for each Lane |
| `tx_full[1:0]` | in | From the Lane FIFOs |
| `rx_pop[1:0]` | out | To the Lane FIFOs |
| `rx_rdata[63:0]` | in | 32 bits for each Lane |
| `rx_empty[1:0]` | in | From the Lane FIFOs |
| `err[1:0]` | out | Pulse for each Lane: the access was not from the Feeder |

</details>

### shared_flags

**Purpose:** contains the 8 Shared Flags and applies the rules of [section 3.7](../spec.md#37-shared-flags). **State:** 8 flip-flops.

Stage X sees the changes of the Thread in stage W. Two Threads thus cannot take the same flag. A Lane does not have this path, so a Lane and a Thread can take one flag together ([question 60](../open-questions.md)).

<details>
<summary>Ports of <code>shared_flags</code> (10, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `t_set[7:0]` | in | `SIG` of the Thread in W |
| `t_clr[7:0]` | in | `CLR` or a complete `WAITS` of the Thread in W |
| `l_set[15:0]` | in | Flags that the Lanes set, 8 bits each |
| `l_clr[15:0]` | in | Flags that the Lanes clear, 8 bits each |
| `h_set[7:0]` | in | Flags that the Host sets |
| `h_clr[7:0]` | in | Flags that the Host clears |
| `flags[7:0]` | out | Committed flags, as a Lane sees them (open question 60) |
| `flags_x[7:0]` | out | Flags with the forward path from W, as stage X sees them |

</details>

## 7. Event Unit

### evt_unit

**Purpose:** monitors the pins in each clock and redirects one Thread ([section 8](../spec.md#8-event-unit)). The chip has four copies. **State:** the setup of two Matchers, `ARMED`, `PENDING`, `ENABLED` and `EVT_TIME`.

- `redirect` depends only on registers and `f_slot`. The path continues to the SRAM address, so it is a timing risk ([section 8.5](../spec.md#85-latency)).
- These ports are the limit of the equivalence proof with the Hardcaml version ([ADR 0004](../adr/0004-hardcaml-dual-implementation-of-event-unit.md)).

<details>
<summary>Ports of <code>evt_unit</code> (20, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `cfg_we` | in | One-clock pulse from the Host Port: write one 16-bit word |
| `cfg_addr[2:0]` | in | Local word address, valid with `cfg_we` and for a read |
| `cfg_wdata[15:0]` | in | Write data, valid with `cfg_we` |
| `cfg_rdata[15:0]` | out | Read data for `cfg_addr`, in the same clock. Spec section 8.1 |
| `pin_now[12:0]` | in | Synchronized pins 0-12 in this clock |
| `pin_prev[12:0]` | in | The same pins in the previous clock |
| `now[15:0]` | in | `NOW` of the Thread |
| `w_arm` | in | `ARM` commits at the end of this W clock |
| `w_disarm` | in | `DISARM` commits at the end of this W clock |
| `w_mask[1:0]` | in | Matcher mask, valid with `w_arm` or `w_disarm`. `DISARM` with mask 0 clears `ENABLED` |
| `t_reset` | in | Pulse: the Host resets the Thread |
| `f_slot` | in | This clock is stage F of a valid slot of the Thread, and `MEM_PEND` is 0 |
| `redirect` | out | The Thread must fetch from `vector`. Valid in the `f_slot` clock |
| `vector[8:0]` | out | Address, valid with `redirect` |
| `evt_time[15:0]` | out | `EVT_TIME`, for CSR 0x1E |
| `armed[1:0]` | out | For debug and for the bench |
| `pending[1:0]` | out | For debug and for the bench |
| `enabled` | out | For debug and for the bench |

</details>

### evt_matcher

**Purpose:** one fire condition ([section 8.2](../spec.md#82-conditions-to-fire)). **State:** `ARMED` and `PENDING`. `ARM` and `take` do not clear `ARMED`. If a fire and a `DISARM` occur together, `DISARM` has priority. If a fire and an `ARM` or `take` occur together, the fire has priority.

<details>
<summary>Ports of <code>evt_matcher</code> (15, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `pin_now[12:0]` | in | Synchronized pins 0-12 in this clock |
| `pin_prev[12:0]` | in | The same pins in the previous clock |
| `lvl_mask[12:0]` | in | Pins that must be steady |
| `lvl_value[12:0]` | in | Necessary levels |
| `edge_pin[3:0]` | in | Edge pin, 0-12 |
| `edge_type[1:0]` | in | Bit 0: rise. Bit 1: fall |
| `arm` | in | `ARM` commits for this Matcher |
| `disarm` | in | `DISARM` commits for this Matcher |
| `take` | in | The Thread takes the redirect of this Matcher |
| `t_reset` | in | The Host resets the Thread |
| `fire` | out | The conditions of spec section 8.2 are true in this clock |
| `armed` | out | `ARMED` |
| `pending` | out | `PENDING` |

</details>

## 8. Pins and safety

### pin_owner

**Purpose:** lets only the owner change a pin ([section 3.5](../spec.md#35-pin-owner)). **State:** 14 owner fields of 4 bits, 6 violation flags and the lock error.

If two permitted writes are for one pin in one clock, use this order. The first item has priority:

1. A release from `thread_fault` (proposal).
2. With owner code 6: Lane 1, then Lane 0.
3. With owner codes 0–3 and 7: the ordinary write of the Thread in W, then a staged write. This is the Loom rule (`SEMANTICS.md` section 6.10).

A Thread can also write the open-drain mask, and `pin_owner` does not filter that write ([question 59](../open-questions.md)).

<details>
<summary>Ports of <code>pin_owner</code> (31, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `cfg_we` | in | One-clock pulse from the Host Port: write one 16-bit word |
| `cfg_addr[2:0]` | in | Local word address, valid with `cfg_we` and for a read |
| `cfg_wdata[15:0]` | in | Write data, valid with `cfg_we` |
| `cfg_rdata[15:0]` | out | Read data for `cfg_addr`, in the same clock. Owners, flags and lock error |
| `run_thread[3:0]` | in | The Thread runs |
| `run_lane[1:0]` | in | The Lane is enabled |
| `w_valid` | in | A valid slot is in W |
| `w_thread[1:0]` | in | Thread in W |
| `w_out_mask[13:0]` | in | Level write of the Thread in W, with the open-drain rule applied |
| `w_out_data[13:0]` | in | Levels |
| `w_oe_mask[7:0]` | in | Direction write of the Thread in W |
| `w_oe_data[7:0]` | in | Directions |
| `st_out_mask[55:0]` | in | Staged write of each Thread that operates in this clock, 14 bits each |
| `st_out_data[55:0]` | in | Levels |
| `st_oe_mask[31:0]` | in | Direction part of the staged writes, 8 bits each |
| `st_oe_data[31:0]` | in | Directions |
| `l_out_mask[27:0]` | in | Level writes of the Lanes, 14 bits each |
| `l_out_data[27:0]` | in | Levels |
| `l_oe_mask[15:0]` | in | Direction writes of the Lanes, 8 bits each |
| `l_oe_data[15:0]` | in | Directions |
| `rel_out_mask[13:0]` | in | Output pins that a Fault releases |
| `rel_out_data[13:0]` | in | Idle levels |
| `rel_oe_mask[7:0]` | in | Bidirectional pins that a Fault releases |
| `p_out_mask[13:0]` | out | Permitted level writes, to `pe_pins` |
| `p_out_data[13:0]` | out | Levels |
| `p_oe_mask[7:0]` | out | Permitted direction writes, to `pe_pins` |
| `p_oe_data[7:0]` | out | Directions |
| `own_thread[55:0]` | out | Pins that each Thread owns, 14 bits each. Code 7 gives 1 for all Threads |
| `viol_irq` | out | One or more violation flags are 1 |

</details>

### thread_fault

**Purpose:** applies the effects of a missed deadline ([section 10.2](../spec.md#102-missed-deadline)). `thread_core` finds the missed deadline. **State:** 4 Fault bits and 6 idle levels. All effects occur at the edge that commits the `WAITD`.

<details>
<summary>Ports of <code>thread_fault</code> (15, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `cfg_we` | in | One-clock pulse from the Host Port: write one 16-bit word |
| `cfg_addr` | in | Local word address, valid with `cfg_we` and for a read |
| `cfg_wdata[15:0]` | in | Write data, valid with `cfg_we` |
| `cfg_rdata[15:0]` | out | Read data for `cfg_addr`, in the same clock. Fault bits and idle levels |
| `w_missed[3:0]` | in | A `WAITD` that missed its deadline commits, one bit for each Thread |
| `t_reset[3:0]` | in | Pulse: the Host resets the Thread |
| `own_thread[55:0]` | in | Pins that each Thread owns, from `pin_owner` |
| `fault[3:0]` | out | Fault bits. They can cause `HOST_IRQ` |
| `stop[3:0]` | out | Stop the Thread at the end of this clock. Keep its PC |
| `st_cancel[3:0]` | out | Cancel the staged pin write of the Thread |
| `rel_out_mask[13:0]` | out | Output pins that go to their idle level |
| `rel_out_data[13:0]` | out | Idle levels |
| `rel_oe_mask[7:0]` | out | Bidirectional pins with an output enable that becomes 0 |

</details>

### load_check

**Purpose:** calculates the CRC-32 of the load and permits the start ([section 10.3](../spec.md#103-load-check)). **State:** the CRC, the expected CRC, `LOAD_OK` and the error bit.

Two Host words are a minimum of 128 clocks apart (16 bits at clk/8). A circuit that calculates one bit in each clock is thus sufficient.

<details>
<summary>Ports of <code>load_check</code> (12, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `cfg_we` | in | One-clock pulse from the Host Port: write one 16-bit word |
| `cfg_addr[1:0]` | in | Local word address, valid with `cfg_we` and for a read |
| `cfg_wdata[15:0]` | in | Write data, valid with `cfg_we` |
| `cfg_rdata[15:0]` | out | Read data for `cfg_addr`, in the same clock. `LOAD_BEGIN`, `LOAD_CRC` in two halves, and status |
| `h_imem_we` | in | The Host writes one word of Instruction Memory. The chip accepted the write |
| `h_imem_addr[15:0]` | in | Address of the word |
| `h_imem_wdata[15:0]` | in | Data of the word |
| `h_start` | in | The Host tries to start or step one or more Threads |
| `load_ok` | out | `LOAD_OK`. If it is 0, `thread_core` ignores `h_start` |
| `err` | out | A start was refused. The bit stays 1 until the Host clears it |

</details>

## 9. Ethernet receiver

### eth_rx

**Purpose:** receives 10BASE-T frames ([section 9](../spec.md#9-ethernet-receiver)). It contains only connections.

<details>
<summary>Ports of <code>eth_rx</code> (10, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `pad` | in | Pin `ui[0]`, not synchronized |
| `w_ctrl_we` | in | `CSRW ERX_CTRL` commits at the end of this W clock |
| `w_wdata[15:0]` | in | CSR write data |
| `w_data_pop` | in | `CSRR ERX_DATA` commits. Remove the oldest word |
| `ctrl_rd[15:0]` | out | `ERX_CTRL`, as stage X sees it |
| `stat_rd[15:0]` | out | `ERX_STAT`, as stage X sees it |
| `data_rd[15:0]` | out | `ERX_DATA`, as stage X sees it |
| `not_empty` | out | The FIFO contains a word. This is pin number 15 |

</details>

### eth_rx_sample

**Purpose:** two samples in each clock, with two flip-flops for each edge ([section 9.1](../spec.md#91-line-and-samples)).

<details>
<summary>Ports of <code>eth_rx_sample</code> (4, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `pad` | in | Pin `ui[0]`, not synchronized |
| `smp[1:0]` | out | Two samples for each clock. Bit 0 is the earlier sample |

</details>

### eth_rx_clock

**Purpose:** the states Idle, Hunt and Frame, and the gain schedule ([section 9.2](../spec.md#92-clock-recovery)). **State:** `POS`, the state, the number of centres and the last 8 bits. Two centres have a minimum distance of 9 samples, so one clock gives a maximum of one bit.

<details>
<summary>Ports of <code>eth_rx_clock</code> (8, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `enable` | in | Receiver enable |
| `smp[1:0]` | in | Two samples. Bit 0 is the earlier sample |
| `bit_valid` | out | One data bit after the delimiter |
| `bit_data` | out | Bit value, valid with `bit_valid` |
| `frame_start` | out | Pulse: the delimiter is complete |
| `frame_end` | out | Pulse: the carrier is lost in a frame |

</details>

### eth_rx_frame

**Purpose:** makes words from bits and stores them for the Thread ([section 9.3](../spec.md#93-data-for-the-thread)). **State:** the shift register, the CRC-32, a FIFO of 4 × 17 bits (16 data bits and the end mark) and the CSR bits.

<details>
<summary>Ports of <code>eth_rx_frame</code> (14, with clock and reset)</summary>

| Port | Dir | Meaning and time |
|---|---|---|
| `bit_valid` | in | One data bit after the delimiter |
| `bit_data` | in | Bit value, valid with `bit_valid` |
| `frame_start` | in | Pulse: the delimiter is complete |
| `frame_end` | in | Pulse: the carrier is lost in a frame |
| `w_ctrl_we` | in | `CSRW ERX_CTRL` commits |
| `w_wdata[15:0]` | in | CSR write data |
| `w_data_pop` | in | `CSRR ERX_DATA` commits |
| `enable` | out | Receiver enable |
| `ctrl_rd[15:0]` | out | `ERX_CTRL` |
| `stat_rd[15:0]` | out | `ERX_STAT` |
| `data_rd[15:0]` | out | `ERX_DATA` |
| `not_empty` | out | The FIFO contains a word |

</details>

## 10. Local register addresses

The specification names these registers but does not give their addresses ([question 58](../open-questions.md)). This is the proposal. [isa/registers.yaml](../../isa/registers.yaml) contains the same registers with all fields. The base address of each block in the Host Port is also open.

| Block | Local address | Contents |
|---|---|---|
| `pin_owner` | 0–3 | Owner fields, 4 bits each: pins 0–3, 4–7, 16–19, 20–21 |
| `pin_owner` | 4 | Violation flags: bits 3:0 Threads, bits 5:4 Lanes. Write 1 to clear |
| `pin_owner` | 5 | Lock error. Write 1 to clear |
| `evt_unit` | 0–3 | Matcher 0: level mask, level value, edge (type in bits 5:4, pin in bits 3:0), vector |
| `evt_unit` | 4–7 | Matcher 1, in the same order |
| `thread_fault` | 0 | Fault bits, read only |
| `thread_fault` | 1 | Idle levels of pins 16–21. The reset value is 0x3F |
| `load_check` | 0 | `LOAD_BEGIN`, write only |
| `load_check` | 1, 2 | `LOAD_CRC`, bits 15:0 and 31:16. The write to address 2 starts the comparison |
| `load_check` | 3 | Bit 0: `LOAD_OK`. Bit 1: start error, write 1 to clear |
| `lane_regs` | Byte offset 0x180 | Feeder of each Lane, 3 bits each |
| `lane_regs` | Byte offset 0x184 | Inversion of the output level |
| `lane_regs` | Byte offset 0x188 | Inversion of the output enable |
| `lane_regs` | Byte offset 0x18C | Error bits: reserved encoding and Feeder error. Write 1 to clear |

## 11. Build order

Each step gives a Contract Block that its bench can test alone.

| Step | Files | Reason for this position |
|---|---|---|
| 1 | Threads, Host Port, Instruction Memory and Ethernet transmitter. On hold until [ADR 0010](../adr/0010-own-architecture.md) has a decision | The Compatibility Build must pass first |
| 2 | `shared_flags`, `pin_owner`, `pe_pins` | All other new blocks use the pins and flags |
| 3 | `lane_clkdiv`, `lane_shift`, `lane_pinmap`, `lane_exec` | One complete Lane, for the trial synthesis |
| 4 | `lane_mem`, `lane_fifo`, `lane_regs` | The Lane pair |
| 5 | `lane_feeder`, and `LPUSH` and `LPOP` in `thread_core` | Continuous SPI from a Thread |
| 6 | `evt_matcher`, `evt_unit`, and the redirect in `thread_core` | I²C Target |
| 7 | `load_check`, `thread_fault` | Small blocks, but they change the start and the commit |
| 8 | `eth_rx_*`, `eth_rx` | First item in the cut order |

Steps 5 to 8 do not need each other. Different persons can do them at the same time.
