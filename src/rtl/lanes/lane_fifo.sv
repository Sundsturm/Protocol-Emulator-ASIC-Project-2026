// SPDX-License-Identifier: Apache-2.0
// lane_fifo: TX and RX FIFO of one Lane with the join function.
// Contract: docs/spec.md section 7.7, 5.4. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module lane_fifo (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        join_tx,
    input  wire        join_rx,
    input  wire        flush,
    input  wire        tx_push,
    input  wire [31:0] tx_wdata,
    input  wire        tx_pop,
    output wire [31:0] tx_rdata,
    output wire        tx_empty,
    output wire        tx_full,
    output wire [3:0]  tx_level,
    input  wire        rx_push,
    input  wire [31:0] rx_wdata,
    input  wire        rx_pop,
    output wire [31:0] rx_rdata,
    output wire        rx_empty,
    output wire        rx_full,
    output wire [3:0]  rx_level
);

  assign tx_rdata = '0;
  assign tx_empty = '0;
  assign tx_full  = '0;
  assign tx_level = '0;
  assign rx_rdata = '0;
  assign rx_empty = '0;
  assign rx_full  = '0;
  assign rx_level = '0;

  wire _unused = &{1'b0, clk, rst_n, join_tx, join_rx, flush, tx_push, tx_wdata, tx_pop, rx_push,
                    rx_wdata, rx_pop};

endmodule

`default_nettype wire
