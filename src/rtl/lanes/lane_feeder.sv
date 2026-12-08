// SPDX-License-Identifier: Apache-2.0
// lane_feeder: Lets only the Feeder of a Lane use its FIFOs. Copies 16-bit Thread words into the two halves.
// Contract: docs/spec.md section 3.6, 7.7. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module lane_feeder (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [5:0]  feeder_sel,
    input  wire [1:0]  x_thread,
    input  wire        x_lane,
    output wire        x_is_feeder,
    output wire        x_tx_full,
    output wire        x_rx_empty,
    output wire [31:0] x_rx_data,
    input  wire        w_push,
    input  wire        w_pop,
    input  wire [1:0]  w_thread,
    input  wire        w_lane,
    input  wire [15:0] w_data,
    input  wire [1:0]  h_tx_push,
    input  wire [31:0] h_tx_wdata,
    input  wire [1:0]  h_rx_pop,
    output wire [1:0]  tx_push,
    output wire [63:0] tx_wdata,
    input  wire [1:0]  tx_full,
    output wire [1:0]  rx_pop,
    input  wire [63:0] rx_rdata,
    input  wire [1:0]  rx_empty,
    output wire [1:0]  err
);

  assign x_is_feeder = '0;
  assign x_tx_full   = '0;
  assign x_rx_empty  = '0;
  assign x_rx_data   = '0;
  assign tx_push     = '0;
  assign tx_wdata    = '0;
  assign rx_pop      = '0;
  assign err         = '0;

  wire _unused = &{1'b0, clk, rst_n, feeder_sel, x_thread, x_lane, w_push, w_pop, w_thread,
                    w_lane, w_data, h_tx_push, h_tx_wdata, h_rx_pop, tx_full, rx_rdata, rx_empty};

endmodule

`default_nettype wire
