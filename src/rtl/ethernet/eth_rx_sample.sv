// SPDX-License-Identifier: Apache-2.0
// eth_rx_sample: Samples the pin on the two clock edges.
// Contract: docs/spec.md section 9.1. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module eth_rx_sample (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       pad,
    output wire [1:0] smp
);

  assign smp = '0;

  wire _unused = &{1'b0, clk, rst_n, pad};

endmodule

`default_nettype wire
