// SPDX-License-Identifier: Apache-2.0
// eth_rx_clock: Clock recovery: finds the centre of each bit, the delimiter and the loss of the carrier.
// Contract: docs/spec.md section 9.2. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module eth_rx_clock (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       enable,
    input  wire [1:0] smp,
    output wire       bit_valid,
    output wire       bit_data,
    output wire       frame_start,
    output wire       frame_end
);

  assign bit_valid   = '0;
  assign bit_data    = '0;
  assign frame_start = '0;
  assign frame_end   = '0;

  wire _unused = &{1'b0, clk, rst_n, enable, smp};

endmodule

`default_nettype wire
