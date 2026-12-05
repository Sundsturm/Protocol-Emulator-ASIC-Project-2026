# Playground: an interactive end-to-end simulator of our chip

**Status:** planned stretch, Jan 8–15, 2027. It is built only after the Workload D replay dashboard works (Dec 18) and never blocks tape-out. Code goes in `verif/playground/`.

## What it is

One tool with two views of the same simulation:

1. **Emulator view**, in the style of the RP2040 PIO emulator (soundpaint/rp2040pio): the Program with the current position of each thread, FIFO contents and levels, pin levels and directions, and a timing diagram.
2. **Trading view**, in the style of a trading desk screen: the ITCH feed arriving, the order book (BBO and L2), orders the chip sends, Tick-to-Trade Latency, the gap to the Oracle and to the Spec, and slippage.

The scenario is a small trading setup that uses several protocols at once, as in Workload D:
- market data in over SPI;
- orders out over UART;
- device management over I²C;
- optionally, a relay out over 10BASE-T.

A user can load or edit a Program, change thresholds, burst rates and faults, pick the protocol for each link, and watch the chip react.

## Truth labels

The playground must never present a model as the chip. Every screen shows which mode it is in:

| Mode | Where | What runs | Label shown | Interactive? |
|---|---|---|---|---|
| **Local RTL** | Your machine | The real RTL in Verilator | "RTL" | Yes |
| **Local Model** | Your machine | Loom's golden model (Python) | "Model: matched RTL in cosim at `<SHA>`" | Yes |
| **Web RTL replay** | Browser, no install | Recorded traces from real Verilator RTL runs in CI | "RTL replay, recorded at `<SHA>`" | Playback only |
| **Web Model** | Browser, no install | Loom's golden model in Pyodide (Python compiled to WebAssembly) | "Model: matched RTL in cosim at `<SHA>`" | Yes |

**Why the model is not fake:** Loom's co-simulation compares the golden model with the RTL on every clock cycle, on constrained-random Programs, in every CI run. What the model shows has been checked against the RTL.

**What no mode shows:** gate-level delays, metastability, SRAM macro timing, pad timing, or behaviour the co-simulation does not exercise. Those are covered by STA and SDF gate-level sim, not by the playground.

## Architecture

The structure copies the RP2040 PIO emulator: one simulation server and several independent viewers.

```
 Scenario peers (reused from Workload D)        Engine
 SPI market-data peer · UART order gateway  ──► RTL (Verilator) or golden model
 I²C management · optional 10BASE-T relay        │  per-cycle records (pins, FIFOs, thread PCs, orders)
                                                 ▼
                                   Playground server (Python, local)
                                                 │  JSON over WebSocket: load · step · run · poke · observe
                       ┌───────────────┬─────────┴─────────┬────────────────┐
                       ▼               ▼                   ▼                ▼
                Code / thread     FIFO panel         Pins + timing      Trading panel
                panel                                (Surfer)           (Perspective)
```

- The **simulation runs in its own process**. It publishes per-cycle records to the playground server, which serves the browser. The simulator is not asked to host a web server itself (open question 33).
- **Message types** follow the ideas of the RP2040 emulator's socket API (read, write, step, observe) but as JSON. We copy the design, not its code.
- The **Web Model** mode runs the same Python engine and scenario peers inside Pyodide, with no server.
- The **Web RTL replay** mode loads recorded trace files instead.

## Reuse

| Piece | Source | Notes |
|---|---|---|
| Golden model | Loom `tools/loomisa` | Must run under Pyodide for Web Model (open question 31) |
| Real RTL engine | Loom RTL in Verilator | Same build as `make isa` / `make app` |
| Scenario peers, ITCH generator, Oracle/Spec, slippage | Workload D code in `verif/` | Shared, not copied |
| Order book | itch-book | Must run in the browser for Web Model (open question 32) |
| Trading panel | FINOS Perspective (browser WASM + `perspective-python`) | Same as the Workload D dashboard |
| Timing diagram | Surfer (web build, Waveform Control Protocol for live updates) | Already in IIC-OSIC-TOOLS for desktop |
| Python in the browser | Pyodide | Runs the model and peers with no server |
| Server + viewers pattern | soundpaint/rp2040pio | Pattern only |
| Browser playground pattern | MarcosAsh `playground/` (OCaml → JavaScript) | Pattern only; it checks firmware timing, it does not simulate pins |

## Custom code (estimate)

| Item | Size |
|---|---:|
| Playground server and session handling | ~300 lines Python |
| Record schema (per-cycle and per-order records) | ~100 lines |
| Panel layout and controls (Code, FIFO, controls; Perspective and Surfer do the heavy views) | ~400 lines HTML/JS |
| Pyodide bootstrap for Web Model | ~100 lines |

Total about 900 lines.

## Schedule and descope order

| By | Step |
|---|---|
| Dec 18 | Prerequisite: Workload D replay dashboard works |
| Jan 8–12 | Local Model and Local RTL modes, all four panels |
| Jan 12–15 | Web RTL replay (static files on GitHub Pages) |
| If time | Web Model (Pyodide) |

If time runs short, cut in reverse order: Web Model first, then Web RTL replay. The local modes are the minimum.
