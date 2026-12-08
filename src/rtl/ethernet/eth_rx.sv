// SPDX-License-Identifier: Apache-2.0
// eth_rx: Ethernet receiver: connects the sampler, clock recovery and frame logic.
// Contract: docs/spec.md section 9. Ports: docs/rtl/rtl-organization.md (proposal).
// Connections only. The blocks inside are stubs.
`default_nettype none

module eth_rx (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        pad,
    input  wire        w_ctrl_we,
    input  wire [15:0] w_wdata,
    input  wire        w_data_pop,
    output wire [15:0] ctrl_rd,
    output wire [15:0] stat_rd,
    output wire [15:0] data_rd,
    output wire        not_empty
);

  wire [1:0] smp;
  wire bit_valid;
  wire bit_data;
  wire frame_start;
  wire frame_end;
  wire enable;

  eth_rx_sample u_sample (
      .clk(clk),
      .rst_n(rst_n),
      .pad(pad),
      .smp(smp)
  );

  eth_rx_clock u_clock (
      .clk(clk),
      .rst_n(rst_n),
      .enable(enable),
      .smp(smp),
      .bit_valid(bit_valid),
      .bit_data(bit_data),
      .frame_start(frame_start),
      .frame_end(frame_end)
  );

  eth_rx_frame u_frame (
      .clk(clk),
      .rst_n(rst_n),
      .bit_valid(bit_valid),
      .bit_data(bit_data),
      .frame_start(frame_start),
      .frame_end(frame_end),
      .w_ctrl_we(w_ctrl_we),
      .w_wdata(w_wdata),
      .w_data_pop(w_data_pop),
      .enable(enable),
      .ctrl_rd(ctrl_rd),
      .stat_rd(stat_rd),
      .data_rd(data_rd),
      .not_empty(not_empty)
  );

endmodule

`default_nettype wire
