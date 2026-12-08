// SPDX-License-Identifier: Apache-2.0
// lane_shift: ISR, OSR, shift counters, autopush and autopull.
// Contract: docs/spec.md section 7.5. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module lane_shift (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        tick,
    input  wire        en,
    input  wire        restart,
    input  wire [15:0] cfg_shiftctrl,
    input  wire        sh_in,
    input  wire        sh_out,
    input  wire [5:0]  sh_count,
    input  wire [31:0] sh_in_data,
    output wire [31:0] sh_out_data,
    input  wire        isr_we,
    input  wire [5:0]  isr_wcount,
    input  wire        osr_we,
    input  wire [31:0] sr_wdata,
    input  wire        sh_push,
    input  wire        sh_pull,
    input  wire        sh_if,
    input  wire        sh_block,
    input  wire [31:0] x,
    output wire        sh_stall,
    output wire        osr_empty,
    output wire [31:0] isr,
    output wire [31:0] osr,
    input  wire [31:0] tx_rdata,
    input  wire        tx_empty,
    output wire        tx_pop,
    output wire [31:0] rx_wdata,
    input  wire        rx_full,
    output wire        rx_push,
    output wire        txstall,
    output wire        rxstall,
    output wire [5:0]  isr_cnt,
    output wire [5:0]  osr_cnt
);

  assign sh_out_data = '0;
  assign sh_stall    = '0;
  assign osr_empty   = '0;
  assign isr         = '0;
  assign osr         = '0;
  assign tx_pop      = '0;
  assign rx_wdata    = '0;
  assign rx_push     = '0;
  assign txstall     = '0;
  assign rxstall     = '0;
  assign isr_cnt     = '0;
  assign osr_cnt     = '0;

  wire _unused = &{1'b0, clk, rst_n, tick, en, restart, cfg_shiftctrl, sh_in, sh_out, sh_count,
                    sh_in_data, isr_we, isr_wcount, osr_we, sr_wdata, sh_push, sh_pull, sh_if,
                    sh_block, x, tx_rdata, tx_empty, rx_full};

endmodule

`default_nettype wire
