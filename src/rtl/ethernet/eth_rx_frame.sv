// SPDX-License-Identifier: Apache-2.0
// eth_rx_frame: Words, CRC-32, end word, FIFO and the three CSRs.
// Contract: docs/spec.md section 9.3. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module eth_rx_frame (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        bit_valid,
    input  wire        bit_data,
    input  wire        frame_start,
    input  wire        frame_end,
    input  wire        w_ctrl_we,
    input  wire [15:0] w_wdata,
    input  wire        w_data_pop,
    output wire        enable,
    output wire [15:0] ctrl_rd,
    output wire [15:0] stat_rd,
    output wire [15:0] data_rd,
    output wire        not_empty
);

  assign enable    = '0;
  assign ctrl_rd   = '0;
  assign stat_rd   = '0;
  assign data_rd   = '0;
  assign not_empty = '0;

  wire _unused = &{1'b0, clk, rst_n, bit_valid, bit_data, frame_start, frame_end, w_ctrl_we,
                    w_wdata, w_data_pop};

endmodule

`default_nettype wire
