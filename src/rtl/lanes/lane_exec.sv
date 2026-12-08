// SPDX-License-Identifier: Apache-2.0
// lane_exec: Decode, program counter, X and Y, delay, stall and EXEC.
// Contract: docs/spec.md section 7.2 to 7.4. Ports: docs/rtl/rtl-organization.md (proposal).
// STUB: no behaviour. All outputs are 0, so each test must fail.
`default_nettype none

module lane_exec (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        tick,
    input  wire        en,
    input  wire        restart,
    input  wire        lane_id,
    input  wire [30:0] cfg_execctrl,
    input  wire [2:0]  sideset_count,
    output wire [4:0]  mem_addr,
    input  wire [15:0] mem_rdata,
    input  wire        h_instr_we,
    input  wire [15:0] h_instr,
    output wire [15:0] cur_instr,
    output wire        exec_stalled,
    input  wire [31:0] pin_in,
    input  wire [31:0] in_pins,
    input  wire [7:0]  flags,
    output wire [7:0]  flag_set,
    output wire [7:0]  flag_clr,
    input  wire [3:0]  tx_level,
    input  wire [3:0]  rx_level,
    output wire        sh_in,
    output wire        sh_out,
    output wire [5:0]  sh_count,
    output wire [31:0] sh_in_data,
    input  wire [31:0] sh_out_data,
    output wire        isr_we,
    output wire [5:0]  isr_wcount,
    output wire        osr_we,
    output wire [31:0] sr_wdata,
    output wire        sh_push,
    output wire        sh_pull,
    output wire        sh_if,
    output wire        sh_block,
    output wire [31:0] x,
    input  wire        sh_stall,
    input  wire        osr_empty,
    input  wire [31:0] isr,
    input  wire [31:0] osr,
    output wire        pw_out,
    output wire        pw_out_dir,
    output wire        pw_set,
    output wire        pw_set_dir,
    output wire [31:0] pw_data,
    output wire        side_valid,
    output wire [4:0]  side_data,
    output wire        badop,
    output wire        done,
    output wire [31:0] y
);

  assign mem_addr     = '0;
  assign cur_instr    = '0;
  assign exec_stalled = '0;
  assign flag_set     = '0;
  assign flag_clr     = '0;
  assign sh_in        = '0;
  assign sh_out       = '0;
  assign sh_count     = '0;
  assign sh_in_data   = '0;
  assign isr_we       = '0;
  assign isr_wcount   = '0;
  assign osr_we       = '0;
  assign sr_wdata     = '0;
  assign sh_push      = '0;
  assign sh_pull      = '0;
  assign sh_if        = '0;
  assign sh_block     = '0;
  assign x            = '0;
  assign pw_out       = '0;
  assign pw_out_dir   = '0;
  assign pw_set       = '0;
  assign pw_set_dir   = '0;
  assign pw_data      = '0;
  assign side_valid   = '0;
  assign side_data    = '0;
  assign badop        = '0;
  assign done         = '0;
  assign y            = '0;

  wire _unused = &{1'b0, clk, rst_n, tick, en, restart, lane_id, cfg_execctrl, sideset_count,
                    mem_rdata, h_instr_we, h_instr, pin_in, in_pins, flags, tx_level, rx_level,
                    sh_out_data, sh_stall, osr_empty, isr, osr};

endmodule

`default_nettype wire
