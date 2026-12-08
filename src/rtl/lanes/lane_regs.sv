// SPDX-License-Identifier: Apache-2.0
// lane_regs: RP2040 register map in address space 6, our own Lane registers, and interrupt causes.
// Contract: docs/spec.md section 7.10. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module lane_regs (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        h_we,
    input  wire        h_re,
    input  wire [7:0]  h_addr,
    input  wire [15:0] h_wdata,
    output wire [15:0] h_rdata,
    output wire [1:0]  en,
    output wire [1:0]  restart,
    output wire [1:0]  clkdiv_restart,
    output wire [47:0] cfg_clkdiv,
    output wire [61:0] cfg_execctrl,
    output wire [31:0] cfg_shiftctrl,
    output wire [63:0] cfg_pinctrl,
    output wire [1:0]  fifo_flush,
    output wire [1:0]  h_instr_we,
    output wire [15:0] h_instr,
    input  wire [31:0] cur_instr,
    input  wire [1:0]  exec_stalled,
    input  wire [9:0]  cur_pc,
    output wire        mem_we,
    output wire [4:0]  mem_addr,
    output wire [15:0] mem_wdata,
    input  wire [15:0] mem_rdata,
    input  wire [7:0]  flags,
    output wire [7:0]  h_flag_set,
    output wire [7:0]  h_flag_clr,
    input  wire [1:0]  tx_full,
    input  wire [1:0]  tx_empty,
    input  wire [1:0]  rx_full,
    input  wire [1:0]  rx_empty,
    input  wire [7:0]  tx_level,
    input  wire [7:0]  rx_level,
    input  wire [63:0] rx_rdata,
    output wire [1:0]  h_tx_push,
    output wire [31:0] h_tx_wdata,
    output wire [1:0]  h_rx_pop,
    input  wire [1:0]  txstall,
    input  wire [1:0]  rxstall,
    input  wire [1:0]  badop,
    input  wire [1:0]  feeder_err,
    output wire [5:0]  feeder_sel,
    output wire [12:0] sync_bypass,
    output wire [13:0] inv_out,
    output wire [7:0]  inv_oe,
    output wire        lane_irq
);

  assign h_rdata        = '0;
  assign en             = '0;
  assign restart        = '0;
  assign clkdiv_restart = '0;
  assign cfg_clkdiv     = '0;
  assign cfg_execctrl   = '0;
  assign cfg_shiftctrl  = '0;
  assign cfg_pinctrl    = '0;
  assign fifo_flush     = '0;
  assign h_instr_we     = '0;
  assign h_instr        = '0;
  assign mem_we         = '0;
  assign mem_addr       = '0;
  assign mem_wdata      = '0;
  assign h_flag_set     = '0;
  assign h_flag_clr     = '0;
  assign h_tx_push      = '0;
  assign h_tx_wdata     = '0;
  assign h_rx_pop       = '0;
  assign feeder_sel     = '0;
  assign sync_bypass    = '0;
  assign inv_out        = '0;
  assign inv_oe         = '0;
  assign lane_irq       = '0;

  wire _unused = &{1'b0, clk, rst_n, h_we, h_re, h_addr, h_wdata, cur_instr, exec_stalled,
                    cur_pc, mem_rdata, flags, tx_full, tx_empty, rx_full, rx_empty, tx_level,
                    rx_level, rx_rdata, txstall, rxstall, badop, feeder_err};

endmodule

`default_nettype wire
