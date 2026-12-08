// SPDX-License-Identifier: Apache-2.0
// shared_flags: The 8 Shared Flags and the rule for simultaneous changes.
// Contract: docs/spec.md section 3.7. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module shared_flags (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [7:0]  t_set,
    input  wire [7:0]  t_clr,
    input  wire [15:0] l_set,
    input  wire [15:0] l_clr,
    input  wire [7:0]  h_set,
    input  wire [7:0]  h_clr,
    output wire [7:0]  flags,
    output wire [7:0]  flags_x
);

  assign flags   = '0;
  assign flags_x = '0;

  wire _unused = &{1'b0, clk, rst_n, t_set, t_clr, l_set, l_clr, h_set, h_clr};

endmodule

`default_nettype wire
