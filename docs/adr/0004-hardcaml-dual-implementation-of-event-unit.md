---
status: proposed (go/no-go Dec 23, 2026)
---

# Event Unit implemented twice, in SystemVerilog and Hardcaml, proven equivalent

The Event Unit is written once in SystemVerilog (by the Core RTL owner) and once in Hardcaml (by the Verification lead), both from the same spec, and proven equivalent with Yosys `eqy`/SymbiYosys. Two independent implementations plus a formal proof catch spec ambiguities that a single implementation would hard-code. The Event Unit was chosen because it is the newest and least-proven block, and it is small. Hardcaml stays off the critical path: the generated Verilog is committed to `src/`, so the Tiny Tapeout flow never needs OCaml. CI checks that regeneration is identical and that the output passes the Verilator lint.

## Considered options

- **Baseline in SystemVerilog, then reimplement in Hardcaml.** Rejected: it does not fit the 47 days to the Jan 18, 2027 deadline.
- **No Hardcaml before the freeze.** This is the fallback.

## Consequences

- If equivalence is not proven by Dec 23, 2026, the SystemVerilog version ships alone and the Hardcaml work becomes a write-up section.
- No other block is written in Hardcaml before the Jan 8, 2027 RTL freeze.
