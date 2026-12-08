// SPDX-License-Identifier: Apache-2.0
// load_check: CRC-32 of the Instruction Memory load, and the permission to start a Thread.
// Contract: docs/spec.md section 10.3. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module load_check (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        cfg_we,
    input  wire [1:0]  cfg_addr,
    input  wire [15:0] cfg_wdata,
    output wire [15:0] cfg_rdata,
    input  wire        h_imem_we,
    input  wire [15:0] h_imem_addr,
    input  wire [15:0] h_imem_wdata,
    input  wire        h_start,
    output wire        load_ok,
    output wire        err
);

  assign cfg_rdata = '0;
  assign load_ok   = '0;
  assign err       = '0;

  wire _unused = &{1'b0, clk, rst_n, cfg_we, cfg_addr, cfg_wdata, h_imem_we, h_imem_addr,
                    h_imem_wdata, h_start};

endmodule

`default_nettype wire
