// SPDX-License-Identifier: Apache-2.0
// evt_matcher: One Matcher: fire condition, ARMED and PENDING.
// Contract: docs/spec.md section 8.1, 8.2. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module evt_matcher (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [12:0] pin_now,
    input  wire [12:0] pin_prev,
    input  wire [12:0] lvl_mask,
    input  wire [12:0] lvl_value,
    input  wire [3:0]  edge_pin,
    input  wire [1:0]  edge_type,
    input  wire        arm,
    input  wire        disarm,
    input  wire        take,
    input  wire        t_reset,
    output wire        fire,
    output wire        armed,
    output wire        pending
);

  assign fire    = '0;
  assign armed   = '0;
  assign pending = '0;

  wire _unused = &{1'b0, clk, rst_n, pin_now, pin_prev, lvl_mask, lvl_value, edge_pin, edge_type,
                    arm, disarm, take, t_reset};

endmodule

`default_nettype wire
