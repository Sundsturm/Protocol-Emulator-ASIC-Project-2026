// SPDX-License-Identifier: Apache-2.0
// lane_pinmap: Pin ranges for IN, OUT, SET and side-set, sticky output and inline output enable.
// Contract: docs/spec.md section 7.7. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module lane_pinmap (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        tick,
    input  wire        restart,
    input  wire [31:0] cfg_pinctrl,
    input  wire [30:0] cfg_execctrl,
    input  wire [31:0] pin_in,
    output wire [31:0] in_pins,
    input  wire        pw_out,
    input  wire        pw_out_dir,
    input  wire        pw_set,
    input  wire        pw_set_dir,
    input  wire [31:0] pw_data,
    input  wire        side_valid,
    input  wire [4:0]  side_data,
    output wire [13:0] pin_out_mask,
    output wire [13:0] pin_out_data,
    output wire [7:0]  pin_oe_mask,
    output wire [7:0]  pin_oe_data
);

  assign in_pins      = '0;
  assign pin_out_mask = '0;
  assign pin_out_data = '0;
  assign pin_oe_mask  = '0;
  assign pin_oe_data  = '0;

  wire _unused = &{1'b0, clk, rst_n, tick, restart, cfg_pinctrl, cfg_execctrl, pin_in, pw_out,
                    pw_out_dir, pw_set, pw_set_dir, pw_data, side_valid, side_data};

endmodule

`default_nettype wire
