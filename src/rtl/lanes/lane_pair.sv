// SPDX-License-Identifier: Apache-2.0
// lane_pair: Connects the two Lanes, Lane Memory, the Lane FIFOs and the Lane registers.
// Contract: docs/spec.md section 7. Ports: docs/rtl/rtl-organization.md (proposal).
// Connections only. The blocks inside are stubs.
`default_nettype none

module lane_pair (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        h_we,
    input  wire        h_re,
    input  wire [7:0]  h_addr,
    input  wire [15:0] h_wdata,
    output wire [15:0] h_rdata,
    input  wire [31:0] pin_in,
    input  wire [7:0]  flags,
    output wire [15:0] flag_set,
    output wire [15:0] flag_clr,
    output wire [7:0]  h_flag_set,
    output wire [7:0]  h_flag_clr,
    output wire [27:0] pin_out_mask,
    output wire [27:0] pin_out_data,
    output wire [15:0] pin_oe_mask,
    output wire [15:0] pin_oe_data,
    input  wire [1:0]  tx_push,
    input  wire [63:0] tx_wdata,
    output wire [1:0]  tx_full,
    input  wire [1:0]  rx_pop,
    output wire [63:0] rx_rdata,
    output wire [1:0]  rx_empty,
    output wire [1:0]  h_tx_push,
    output wire [31:0] h_tx_wdata,
    output wire [1:0]  h_rx_pop,
    input  wire [1:0]  feeder_err,
    output wire [5:0]  feeder_sel,
    output wire [12:0] sync_bypass,
    output wire [13:0] inv_out,
    output wire [7:0]  inv_oe,
    output wire [1:0]  lane_run,
    output wire        lane_irq
);

  wire [1:0] en;
  wire [1:0] restart;
  wire [1:0] clkdiv_restart;
  wire [47:0] cfg_clkdiv;
  wire [61:0] cfg_execctrl;
  wire [31:0] cfg_shiftctrl;
  wire [63:0] cfg_pinctrl;
  wire [1:0] fifo_flush;
  wire [1:0] h_instr_we;
  wire [15:0] h_instr;
  wire [31:0] cur_instr;
  wire [1:0] exec_stalled;
  wire [9:0] cur_pc;
  wire [31:0] imem;
  wire mem_we;
  wire [4:0] mem_addr;
  wire [15:0] mem_wdata;
  wire [15:0] mem_rdata;
  wire [1:0] tx_empty;
  wire [1:0] rx_full;
  wire [7:0] tx_level;
  wire [7:0] rx_level;
  wire [63:0] tx_rdata;
  wire [1:0] tx_pop;
  wire [63:0] rx_wdata;
  wire [1:0] rx_push;
  wire [1:0] txstall;
  wire [1:0] rxstall;
  wire [1:0] badop;

  // Simulation trace. A bench reads the trace ports of each lane_sm.

  assign lane_run = en;

  lane_regs u_regs (
      .clk(clk),
      .rst_n(rst_n),
      .h_we(h_we),
      .h_re(h_re),
      .h_addr(h_addr),
      .h_wdata(h_wdata),
      .h_rdata(h_rdata),
      .en(en),
      .restart(restart),
      .clkdiv_restart(clkdiv_restart),
      .cfg_clkdiv(cfg_clkdiv),
      .cfg_execctrl(cfg_execctrl),
      .cfg_shiftctrl(cfg_shiftctrl),
      .cfg_pinctrl(cfg_pinctrl),
      .fifo_flush(fifo_flush),
      .h_instr_we(h_instr_we),
      .h_instr(h_instr),
      .cur_instr(cur_instr),
      .exec_stalled(exec_stalled),
      .cur_pc(cur_pc),
      .mem_we(mem_we),
      .mem_addr(mem_addr),
      .mem_wdata(mem_wdata),
      .mem_rdata(mem_rdata),
      .flags(flags),
      .h_flag_set(h_flag_set),
      .h_flag_clr(h_flag_clr),
      .tx_full(tx_full),
      .tx_empty(tx_empty),
      .rx_full(rx_full),
      .rx_empty(rx_empty),
      .tx_level(tx_level),
      .rx_level(rx_level),
      .rx_rdata(rx_rdata),
      .h_tx_push(h_tx_push),
      .h_tx_wdata(h_tx_wdata),
      .h_rx_pop(h_rx_pop),
      .txstall(txstall),
      .rxstall(rxstall),
      .badop(badop),
      .feeder_err(feeder_err),
      .feeder_sel(feeder_sel),
      .sync_bypass(sync_bypass),
      .inv_out(inv_out),
      .inv_oe(inv_oe),
      .lane_irq(lane_irq)
  );

  lane_mem u_mem (
      .clk(clk),
      .rst_n(rst_n),
      .we(mem_we),
      .waddr(mem_addr),
      .wdata(mem_wdata),
      .raddr0(cur_pc[4:0]),
      .rdata0(imem[15:0]),
      .raddr1(cur_pc[9:5]),
      .rdata1(imem[31:16]),
      .raddr_h(mem_addr),
      .rdata_h(mem_rdata)
  );

  lane_sm u_lane0 (
      .clk(clk),
      .rst_n(rst_n),
      .lane_id(1'b0),
      .en(en[0]),
      .restart(restart[0]),
      .clkdiv_restart(clkdiv_restart[0]),
      .cfg_clkdiv(cfg_clkdiv[23:0]),
      .cfg_execctrl(cfg_execctrl[30:0]),
      .cfg_shiftctrl(cfg_shiftctrl[15:0]),
      .cfg_pinctrl(cfg_pinctrl[31:0]),
      .mem_addr(cur_pc[4:0]),
      .mem_rdata(imem[15:0]),
      .h_instr_we(h_instr_we[0]),
      .h_instr(h_instr),
      .cur_instr(cur_instr[15:0]),
      .exec_stalled(exec_stalled[0]),
      .pin_in(pin_in),
      .pin_out_mask(pin_out_mask[13:0]),
      .pin_out_data(pin_out_data[13:0]),
      .pin_oe_mask(pin_oe_mask[7:0]),
      .pin_oe_data(pin_oe_data[7:0]),
      .flags(flags),
      .flag_set(flag_set[7:0]),
      .flag_clr(flag_clr[7:0]),
      .tx_rdata(tx_rdata[31:0]),
      .tx_level(tx_level[3:0]),
      .tx_pop(tx_pop[0]),
      .rx_wdata(rx_wdata[31:0]),
      .rx_level(rx_level[3:0]),
      .tx_empty(tx_empty[0]),
      .rx_full(rx_full[0]),
      .rx_push(rx_push[0]),
      .txstall(txstall[0]),
      .rxstall(rxstall[0]),
      .badop(badop[0]),
      .tr_valid(),
      .tr_done(),
      .tr_x(),
      .tr_y(),
      .tr_isr(),
      .tr_osr(),
      .tr_isr_cnt(),
      .tr_osr_cnt()
  );

  lane_fifo u_fifo0 (
      .clk(clk),
      .rst_n(rst_n),
      .join_tx(cfg_shiftctrl[14]),
      .join_rx(cfg_shiftctrl[15]),
      .flush(fifo_flush[0]),
      .tx_push(tx_push[0]),
      .tx_wdata(tx_wdata[31:0]),
      .tx_pop(tx_pop[0]),
      .tx_rdata(tx_rdata[31:0]),
      .tx_empty(tx_empty[0]),
      .tx_full(tx_full[0]),
      .tx_level(tx_level[3:0]),
      .rx_push(rx_push[0]),
      .rx_wdata(rx_wdata[31:0]),
      .rx_pop(rx_pop[0]),
      .rx_rdata(rx_rdata[31:0]),
      .rx_empty(rx_empty[0]),
      .rx_full(rx_full[0]),
      .rx_level(rx_level[3:0])
  );

  lane_sm u_lane1 (
      .clk(clk),
      .rst_n(rst_n),
      .lane_id(1'b1),
      .en(en[1]),
      .restart(restart[1]),
      .clkdiv_restart(clkdiv_restart[1]),
      .cfg_clkdiv(cfg_clkdiv[47:24]),
      .cfg_execctrl(cfg_execctrl[61:31]),
      .cfg_shiftctrl(cfg_shiftctrl[31:16]),
      .cfg_pinctrl(cfg_pinctrl[63:32]),
      .mem_addr(cur_pc[9:5]),
      .mem_rdata(imem[31:16]),
      .h_instr_we(h_instr_we[1]),
      .h_instr(h_instr),
      .cur_instr(cur_instr[31:16]),
      .exec_stalled(exec_stalled[1]),
      .pin_in(pin_in),
      .pin_out_mask(pin_out_mask[27:14]),
      .pin_out_data(pin_out_data[27:14]),
      .pin_oe_mask(pin_oe_mask[15:8]),
      .pin_oe_data(pin_oe_data[15:8]),
      .flags(flags),
      .flag_set(flag_set[15:8]),
      .flag_clr(flag_clr[15:8]),
      .tx_rdata(tx_rdata[63:32]),
      .tx_level(tx_level[7:4]),
      .tx_pop(tx_pop[1]),
      .rx_wdata(rx_wdata[63:32]),
      .rx_level(rx_level[7:4]),
      .tx_empty(tx_empty[1]),
      .rx_full(rx_full[1]),
      .rx_push(rx_push[1]),
      .txstall(txstall[1]),
      .rxstall(rxstall[1]),
      .badop(badop[1]),
      .tr_valid(),
      .tr_done(),
      .tr_x(),
      .tr_y(),
      .tr_isr(),
      .tr_osr(),
      .tr_isr_cnt(),
      .tr_osr_cnt()
  );

  lane_fifo u_fifo1 (
      .clk(clk),
      .rst_n(rst_n),
      .join_tx(cfg_shiftctrl[30]),
      .join_rx(cfg_shiftctrl[31]),
      .flush(fifo_flush[1]),
      .tx_push(tx_push[1]),
      .tx_wdata(tx_wdata[63:32]),
      .tx_pop(tx_pop[1]),
      .tx_rdata(tx_rdata[63:32]),
      .tx_empty(tx_empty[1]),
      .tx_full(tx_full[1]),
      .tx_level(tx_level[7:4]),
      .rx_push(rx_push[1]),
      .rx_wdata(rx_wdata[63:32]),
      .rx_pop(rx_pop[1]),
      .rx_rdata(rx_rdata[63:32]),
      .rx_empty(rx_empty[1]),
      .rx_full(rx_full[1]),
      .rx_level(rx_level[7:4])
  );

endmodule

`default_nettype wire
