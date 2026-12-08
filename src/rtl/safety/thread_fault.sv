// SPDX-License-Identifier: Apache-2.0
// thread_fault: Fault bits, idle levels, and the release of pins after a missed deadline.
// Contract: docs/spec.md section 10.2. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module thread_fault (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        cfg_we,
    input  wire        cfg_addr,
    input  wire [15:0] cfg_wdata,
    output wire [15:0] cfg_rdata,
    input  wire [3:0]  w_missed,
    input  wire [3:0]  t_reset,
    input  wire [55:0] own_thread,
    output wire [3:0]  fault,
    output wire [3:0]  stop,
    output wire [3:0]  st_cancel,
    output wire [13:0] rel_out_mask,
    output wire [13:0] rel_out_data,
    output wire [7:0]  rel_oe_mask
);

  assign cfg_rdata    = '0;
  assign fault        = '0;
  assign stop         = '0;
  assign st_cancel    = '0;
  assign rel_out_mask = '0;
  assign rel_out_data = '0;
  assign rel_oe_mask  = '0;

  wire _unused = &{1'b0, clk, rst_n, cfg_we, cfg_addr, cfg_wdata, w_missed, t_reset, own_thread};

endmodule

`default_nettype wire
