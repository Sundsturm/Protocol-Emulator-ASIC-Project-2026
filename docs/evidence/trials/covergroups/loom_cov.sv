// Covergroups from the Loom L2-COV list (docs/VERIFICATION.md of Loom at bd6dc4d),
// bound into the Loom RTL for the trial #8. This is a trial, not our coverage model.
//   fifo_cov: FIFO empty, full, and a push while full (each loom_fifo instance)
//   core_cov: instruction group (ir[15:12]) x thread, at each completed slot
// Result with Verilator 5.052: core_cov is correct. fifo_cov is bound to 8
// loom_fifo instances in a generate loop, and its data is wrong (all bins 0;
// with constant bins, 16 'empty' samples each clock and 'mid' never hit).
`timescale 1ns / 1ps

module loom_fifo_cov #(parameter integer DEPTH = 4, parameter integer AW = 2) (
    input wire          clk,
    input wire          rst_n,
    input wire          push,
    input wire          pop,
    input wire [AW:0]   count
);
    covergroup fifo_cg @(posedge clk);
        option.per_instance = 1;
        cp_level: coverpoint count iff (rst_n) {
            bins empty = {0};
            bins mid   = {[1:DEPTH-1]};
            bins full  = {DEPTH};
        }
        cp_push_full: coverpoint (push && !pop && count == DEPTH) iff (rst_n) {
            bins push_while_full = {1'b1};
        }
    endgroup
    fifo_cg cg = new();
endmodule

module loom_core_cov (
    input wire          clk,
    input wire          rst_n,
    input wire          tr_valid,
    input wire          tr_done,
    input wire [1:0]    tr_thread,
    input wire [15:0]   tr_ir
);
    covergroup core_cg @(posedge clk);
        cp_group:  coverpoint tr_ir[15:12] iff (rst_n && tr_valid && tr_done);
        cp_thread: coverpoint tr_thread    iff (rst_n && tr_valid && tr_done);
        x_group_thread: cross cp_group, cp_thread;
    endgroup
    core_cg cg = new();
endmodule

bind loom_fifo loom_fifo_cov #(.DEPTH(DEPTH), .AW(AW)) u_fifo_cov (
    .clk(clk), .rst_n(rst_n), .push(push), .pop(pop), .count(count));

bind loom_core loom_core_cov u_core_cov (
    .clk(clk), .rst_n(rst_n), .tr_valid(tr_valid), .tr_done(tr_done),
    .tr_thread(tr_thread), .tr_ir(tr_ir));
