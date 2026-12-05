# Coverage of the "three-tier verification framework" prompt

On Dec 5, 2026 we checked a generic three-tier verification prompt against these docs. Each prompt item is mapped to one of four outcomes:
- **Covered:** already in the docs (where).
- **Decided:** settled on Dec 5 (D1–D11, recorded in methodology and tooling).
- **Not adopted:** the prompt's version conflicts with our facts (why).
- **Open:** tracked in [open-questions.md](open-questions.md) (#).

The prompt's "Tier 1/2/3" are called **ISA level / Pin level / Application level** here, because "Tier" already names Candidate selection.

## Prompt assumptions that differ from our design

| Prompt says | Our facts | Outcome |
|---|---|---|
| DUT is RP2040-style PIO microcode, 32-instruction RAM, side-set, 24 GPIO | Baseline is Loom: its own ~60-op ISA, 512×16 SRAM, 4-thread barrel, 19 Protocol Pins | Not adopted: the docs follow Loom (ADR 0005) |
| "Inspect the existing RTL first" | We have no RTL of our own; Loom is transplanted Dec 10 | Covered: README timeline |
| 50 MHz system clock | Must-close 50 MHz, or Loom's measured clock if ≥ 40 MHz | Decided (ADR 0005); open #18 |
| `libitch.so` (Essenceia) generates ITCH frames | Essenceia's ITCH library only decodes; we generate from its layout XML | Not adopted as written; covered: methodology §6a |
| itch-book is the golden order book | — | Decided D5; open #26 (incremental-update spike) |

## ISA level (prompt Tier 1)

| Prompt item | Outcome |
|---|---|
| Cycle-accurate Python golden model running the same binary | Decided D3: reuse Loom's independent model and `test/test_cosim.py` (every-cycle full-state compare) |
| rp2040pio-docs-style decoupled observers (PC, FIFO, GPIO, IRQ) | Decided D3: thin observer layer for pins, pin directions, FIFO levels and stalls (IRQ only if Loom has one) |
| Cycle-by-cycle equivalence on pins, pindirs, FIFO levels, stall flags | Covered by Loom's cosim; observers add traces and coverage |
| Verilator + FST tracing | Decided D4: Verilator + FST primary; Icarus for SDF GL and cross-check. Open #23 |

## Pin level (prompt Tier 2)

| Prompt item | Outcome |
|---|---|
| UART 115.2 kbps – 3 Mbps | Decided D1: committed to 921600; 3 Mbps measured, not committed |
| SPI modes 0–3 up to 25 MHz | Decided D1: both roles, modes 0–3, SCK ≤ clk/4. 25 MHz not adopted (breaks 2-FF input sync and clk/4) |
| I²C 100/400 kHz, ACK/NACK, stretching | Covered: required matrix (scorecard) |
| I²C open-drain multi-master arbitration | Decided D1 + D7: multi-controller arbitration-loss case added (stretch) |
| 10BASE-T Manchester, preamble/SFD, CRC32, fractional 2.5-cycle half-bit | Decided D1 (stretch, Loom's `eth_tx` / `tenbaset_link*`); open #25 (fractional timing, wiring) |
| USB 1.1 Low-Speed 1.5 Mbps | Decided D1 (stretch, Loom's `usb_ls_device`) |
| USB 1.1 Full-Speed 12 Mbps | Not adopted: about 4 cycles per bit breaks the input-sync rule |
| cocotbext UART/SPI/I²C BFMs | Covered: methodology §1 (G1) |
| Custom BFMs for 10BASE-T and USB | Open #27 (reference request first) |
| Back-to-back microbursts at minimum inter-frame gap | Decided D7: added to Workload C |
| Host RX-FIFO backpressure / stalls mid-packet | Decided D7: added to Workload C |
| Clock-divider jitter | Decided D7: divider sweep added to Workload C; clock-ratio sweep already in §5 |
| `sigrok-cli` post-run decode, cross-checked against BFM logs | Decided D11 (G3 observer, `make sigrok`); open #24 (FST→VCD, decoder availability) |

## Application level (prompt Tier 3)

| Prompt item | Outcome |
|---|---|
| Order book only in the testbench, never in RTL | Covered: methodology §6a |
| ITCH 5.0 microbursts: Add Order, Order Executed, Order Cancel, Trade | Covered (Workload D); Order Cancel added to the message subset alongside Order Delete |
| ITCH framed in 10BASE-T frames or SPI bursts | Covered: SPI in. Decided D6: relay out over UART or 10BASE-T |
| Golden itch-book from the generated stream | Decided D5 |
| DUT path: bytes → chip → pins → BFM recovers → second itch-book | Decided D6: relay mode |
| 100% deterministic state equivalence, zero dropped or corrupted messages | Decided D6 (relay pass criterion); determinism rule in §6 |
| "FINOS-style" | Covered: FINOS Perspective dashboard (§6a) |

## Deliverables

| Prompt item | Outcome |
|---|---|
| Directory tree `tb/`, `sim/`, `scripts/`, `firmware/` | Decided D10: keep Loom's layout (`test/` for TT gl_test, `firmware/`) plus `verif/` |
| `make sim_tier1/2/3`, `sigrok_verify`, `coverage` | Decided D10: `make isa`, `make pin`, `make app`, `make sigrok`, `make coverage`, `make dashboard`, wrapping FuseSoC |
| Scaffold ISA level first, verified on a toggle/shift Program | Covered by reuse: Loom's cosim already does this; first task after transplant is running it under Verilator (#23) |
| Python 3.11+ | Decided: pinned to the IIC-OSIC-TOOLS image's Python (tooling.md) |
| Markdown + JSON report: latency, max sustainable burst throughput, functional coverage | Covered: metrics JSON + radar + Perspective. Decided D6 (throughput in relay mode), D9 (coverage); Markdown summary added to outputs |

## What our docs have that the prompt does not

Candidate scoring and neutrality rules, mutation testing (mcy), formal temporal contracts, digital PVT/Monte Carlo analogues, SDF gate-level sim, MBIST and self-test, Unplanned Protocol challenge (SpaceWire + RFFE), tick-to-trade latency with Oracle/Spec comparison and slippage, trace replay with PR-approved golden traces.
