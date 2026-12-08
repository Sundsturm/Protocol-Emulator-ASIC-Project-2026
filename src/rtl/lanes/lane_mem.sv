// SPDX-License-Identifier: Apache-2.0
// lane_mem: Lane Memory, 32 x 16 latches. Reset does not clear it.
// Contract: docs/spec.md section 7.1, 7.10. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module lane_mem (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        we,
    input  wire [4:0]  waddr,
    input  wire [15:0] wdata,
    input  wire [4:0]  raddr0,
    output wire [15:0] rdata0,
    input  wire [4:0]  raddr1,
    output wire [15:0] rdata1,
    input  wire [4:0]  raddr_h,
    output wire [15:0] rdata_h
);

  assign rdata0  = '0;
  assign rdata1  = '0;
  assign rdata_h = '0;

  wire _unused = &{1'b0, clk, rst_n, we, waddr, wdata, raddr0, raddr1, raddr_h};

endmodule

`default_nettype wire
