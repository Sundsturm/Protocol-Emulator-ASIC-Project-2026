---
status: proposed. Decision before the RTL freeze
---

# Two versions of the Event Unit, in SystemVerilog and Hardcaml

The Core RTL owner writes the Event Unit in SystemVerilog. The verification lead writes it in Hardcaml. The two authors use [spec.md section 8](../spec.md#8-event-unit). We then prove with Yosys `eqy` or SymbiYosys that the two versions are equivalent.

Two versions from one specification show its unclear points. We selected the Event Unit because it is new and small.

The duplicated part contains the Matchers and their state. The redirect logic in the Thread pipeline has one version, in Verilog.

## Considered options

- **A full SystemVerilog design first, and Hardcaml later.** Rejected. There is not sufficient time before Jan 18, 2027.
- **No Hardcaml before the freeze.** This is the fallback.

## Consequences

- We commit the generated Verilog to `src/rtl/events/`. The Tiny Tapeout flow does not need OCaml.
- CI makes sure that a new generation gives the same file, and that the file passes the Verilator lint.
- If there is no proof at the time of the decision, only the SystemVerilog version stays. The Hardcaml work becomes a part of the write-up.
- If the Event Unit is removed, this experiment stops.
- We write no other block in Hardcaml before the RTL freeze.
