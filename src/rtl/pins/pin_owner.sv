// SPDX-License-Identifier: Apache-2.0
// pin_owner: Owner of each pin, owner lock, write filter and violation flags.
// Contract: docs/spec.md section 3.5. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module pin_owner (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        cfg_we,
    input  wire [2:0]  cfg_addr,
    input  wire [15:0] cfg_wdata,
    output wire [15:0] cfg_rdata,
    input  wire [3:0]  run_thread,
    input  wire [1:0]  run_lane,
    input  wire        w_valid,
    input  wire [1:0]  w_thread,
    input  wire [13:0] w_out_mask,
    input  wire [13:0] w_out_data,
    input  wire [7:0]  w_oe_mask,
    input  wire [7:0]  w_oe_data,
    input  wire [55:0] st_out_mask,
    input  wire [55:0] st_out_data,
    input  wire [31:0] st_oe_mask,
    input  wire [31:0] st_oe_data,
    input  wire [27:0] l_out_mask,
    input  wire [27:0] l_out_data,
    input  wire [15:0] l_oe_mask,
    input  wire [15:0] l_oe_data,
    input  wire [13:0] rel_out_mask,
    input  wire [13:0] rel_out_data,
    input  wire [7:0]  rel_oe_mask,
    output wire [13:0] p_out_mask,
    output wire [13:0] p_out_data,
    output wire [7:0]  p_oe_mask,
    output wire [7:0]  p_oe_data,
    output wire [55:0] own_thread,
    output wire        viol_irq
);

  assign cfg_rdata  = '0;
  assign p_out_mask = '0;
  assign p_out_data = '0;
  assign p_oe_mask  = '0;
  assign p_oe_data  = '0;
  assign own_thread = '0;
  assign viol_irq   = '0;

  wire _unused = &{1'b0, clk, rst_n, cfg_we, cfg_addr, cfg_wdata, run_thread, run_lane, w_valid,
                    w_thread, w_out_mask, w_out_data, w_oe_mask, w_oe_data, st_out_mask,
                    st_out_data, st_oe_mask, st_oe_data, l_out_mask, l_out_data, l_oe_mask,
                    l_oe_data, rel_out_mask, rel_out_data, rel_oe_mask};

endmodule

`default_nettype wire
