// SPDX-License-Identifier: Apache-2.0
// evt_unit: Event Unit of one Thread: two Matchers, setup registers, ENABLED, priority and Edge Timestamp.
// Contract: docs/spec.md section 8. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module evt_unit (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        cfg_we,
    input  wire [2:0]  cfg_addr,
    input  wire [15:0] cfg_wdata,
    output wire [15:0] cfg_rdata,
    input  wire [12:0] pin_now,
    input  wire [12:0] pin_prev,
    input  wire [15:0] now,
    input  wire        w_arm,
    input  wire        w_disarm,
    input  wire [1:0]  w_mask,
    input  wire        t_reset,
    input  wire        f_slot,
    output wire        redirect,
    output wire [8:0]  vector,
    output wire [15:0] evt_time,
    output wire [1:0]  armed,
    output wire [1:0]  pending,
    output wire        enabled
);

  assign cfg_rdata = '0;
  assign redirect  = '0;
  assign vector    = '0;
  assign evt_time  = '0;
  assign armed     = '0;
  assign pending   = '0;
  assign enabled   = '0;

  wire _unused = &{1'b0, clk, rst_n, cfg_we, cfg_addr, cfg_wdata, pin_now, pin_prev, now, w_arm,
                    w_disarm, w_mask, t_reset, f_slot};

endmodule

`default_nettype wire
