// SPDX-License-Identifier: Apache-2.0
// lane_clkdiv: Clock divider of one Lane.
// Contract: docs/spec.md section 7.6. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module lane_clkdiv (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        restart,
    input  wire [15:0] div_int,
    input  wire [7:0]  div_frac,
    output wire        tick
);

  assign tick = '0;

  wire _unused = &{1'b0, clk, rst_n, restart, div_int, div_frac};

endmodule

`default_nettype wire
