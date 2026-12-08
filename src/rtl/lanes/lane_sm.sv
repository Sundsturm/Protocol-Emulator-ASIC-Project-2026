// SPDX-License-Identifier: Apache-2.0
// lane_sm: One PIO Lane: connects the divider, execution, shift registers and pin mapping.
// Contract: docs/spec.md section 7.2 to 7.7. Ports: docs/rtl/rtl-organization.md (proposal).
// Connections only. The blocks inside are stubs.
`default_nettype none

module lane_sm (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        lane_id,
    input  wire        en,
    input  wire        restart,
    input  wire        clkdiv_restart,
    input  wire [23:0] cfg_clkdiv,
    input  wire [30:0] cfg_execctrl,
    input  wire [15:0] cfg_shiftctrl,
    input  wire [31:0] cfg_pinctrl,
    output wire [4:0]  mem_addr,
    input  wire [15:0] mem_rdata,
    input  wire        h_instr_we,
    input  wire [15:0] h_instr,
    output wire [15:0] cur_instr,
    output wire        exec_stalled,
    input  wire [31:0] pin_in,
    output wire [13:0] pin_out_mask,
    output wire [13:0] pin_out_data,
    output wire [7:0]  pin_oe_mask,
    output wire [7:0]  pin_oe_data,
    input  wire [7:0]  flags,
    output wire [7:0]  flag_set,
    output wire [7:0]  flag_clr,
    input  wire [31:0] tx_rdata,
    input  wire [3:0]  tx_level,
    output wire        tx_pop,
    output wire [31:0] rx_wdata,
    input  wire [3:0]  rx_level,
    input  wire        tx_empty,
    input  wire        rx_full,
    output wire        rx_push,
    output wire        txstall,
    output wire        rxstall,
    output wire        badop,
    output wire        tr_valid,
    output wire        tr_done,
    output wire [31:0] tr_x,
    output wire [31:0] tr_y,
    output wire [31:0] tr_isr,
    output wire [31:0] tr_osr,
    output wire [5:0]  tr_isr_cnt,
    output wire [5:0]  tr_osr_cnt
);

  wire tick;
  wire done;
  wire [31:0] x, y, isr, osr;
  wire [5:0] isr_cnt, osr_cnt;
  wire sh_in;
  wire sh_out;
  wire [5:0] sh_count;
  wire [31:0] sh_in_data;
  wire isr_we;
  wire [5:0] isr_wcount;
  wire osr_we;
  wire [31:0] sr_wdata;
  wire sh_push;
  wire sh_pull;
  wire sh_if;
  wire sh_block;
  wire pw_out;
  wire pw_out_dir;
  wire pw_set;
  wire pw_set_dir;
  wire [31:0] pw_data;
  wire side_valid;
  wire [4:0] side_data;
  wire [31:0] sh_out_data;
  wire sh_stall;
  wire osr_empty;
  wire [31:0] in_pins;

  lane_clkdiv u_clkdiv (
      .clk(clk),
      .rst_n(rst_n),
      .restart(clkdiv_restart),
      .div_int(cfg_clkdiv[23:8]),
      .div_frac(cfg_clkdiv[7:0]),
      .tick(tick)
  );

  lane_exec u_exec (
      .clk(clk),
      .rst_n(rst_n),
      .tick(tick),
      .en(en),
      .restart(restart),
      .lane_id(lane_id),
      .cfg_execctrl(cfg_execctrl),
      .sideset_count(cfg_pinctrl[31:29]),
      .mem_addr(mem_addr),
      .mem_rdata(mem_rdata),
      .h_instr_we(h_instr_we),
      .h_instr(h_instr),
      .cur_instr(cur_instr),
      .exec_stalled(exec_stalled),
      .pin_in(pin_in),
      .in_pins(in_pins),
      .flags(flags),
      .flag_set(flag_set),
      .flag_clr(flag_clr),
      .tx_level(tx_level),
      .rx_level(rx_level),
      .sh_in(sh_in),
      .sh_out(sh_out),
      .sh_count(sh_count),
      .sh_in_data(sh_in_data),
      .sh_out_data(sh_out_data),
      .isr_we(isr_we),
      .isr_wcount(isr_wcount),
      .osr_we(osr_we),
      .sr_wdata(sr_wdata),
      .sh_push(sh_push),
      .sh_pull(sh_pull),
      .sh_if(sh_if),
      .sh_block(sh_block),
      .x(x),
      .sh_stall(sh_stall),
      .osr_empty(osr_empty),
      .isr(isr),
      .osr(osr),
      .pw_out(pw_out),
      .pw_out_dir(pw_out_dir),
      .pw_set(pw_set),
      .pw_set_dir(pw_set_dir),
      .pw_data(pw_data),
      .side_valid(side_valid),
      .side_data(side_data),
      .badop(badop),
      .done(done),
      .y(y)
  );

  lane_shift u_shift (
      .clk(clk),
      .rst_n(rst_n),
      .tick(tick),
      .en(en),
      .restart(restart),
      .cfg_shiftctrl(cfg_shiftctrl),
      .sh_in(sh_in),
      .sh_out(sh_out),
      .sh_count(sh_count),
      .sh_in_data(sh_in_data),
      .sh_out_data(sh_out_data),
      .isr_we(isr_we),
      .isr_wcount(isr_wcount),
      .osr_we(osr_we),
      .sr_wdata(sr_wdata),
      .sh_push(sh_push),
      .sh_pull(sh_pull),
      .sh_if(sh_if),
      .sh_block(sh_block),
      .x(x),
      .sh_stall(sh_stall),
      .osr_empty(osr_empty),
      .isr(isr),
      .osr(osr),
      .tx_rdata(tx_rdata),
      .tx_empty(tx_empty),
      .tx_pop(tx_pop),
      .rx_wdata(rx_wdata),
      .rx_full(rx_full),
      .rx_push(rx_push),
      .txstall(txstall),
      .rxstall(rxstall),
      .isr_cnt(isr_cnt),
      .osr_cnt(osr_cnt)
  );

  lane_pinmap u_pinmap (
      .clk(clk),
      .rst_n(rst_n),
      .tick(tick),
      .restart(restart),
      .cfg_pinctrl(cfg_pinctrl),
      .cfg_execctrl(cfg_execctrl),
      .pin_in(pin_in),
      .in_pins(in_pins),
      .pw_out(pw_out),
      .pw_out_dir(pw_out_dir),
      .pw_set(pw_set),
      .pw_set_dir(pw_set_dir),
      .pw_data(pw_data),
      .side_valid(side_valid),
      .side_data(side_data),
      .pin_out_mask(pin_out_mask),
      .pin_out_data(pin_out_data),
      .pin_oe_mask(pin_oe_mask),
      .pin_oe_data(pin_oe_data)
  );

  assign tr_valid   = tick;
  assign tr_done    = done;
  assign tr_x       = x;
  assign tr_y       = y;
  assign tr_isr     = isr;
  assign tr_osr     = osr;
  assign tr_isr_cnt = isr_cnt;
  assign tr_osr_cnt = osr_cnt;

endmodule

`default_nettype wire
