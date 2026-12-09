// Icarus SDF trial (#15), part B: the registered adder of the pyuvm trial, mapped
// to sg13cmos5l cells by Yosys. Input a changes 0.05 ns before a clock edge
// (setup is approximately 0.12 ns). A simulator with timing checks reports a
// violation and makes the flip-flop output X. +sdf=<file> annotates the netlist.
`timescale 1ns / 1ps
module seq_tb;
    reg clk = 0, rst_n = 0, valid_in = 1;  // sum is 0 in reset
    reg [7:0] a = 0, b = 0;
    wire valid_out;
    wire [8:0] sum;
    reg [1023:0] sdf;
    adder dut (.clk(clk), .rst_n(rst_n), .valid_in(valid_in), .a(a), .b(b),
               .valid_out(valid_out), .sum(sum));
    always #5 clk = ~clk;                       // edges at 5, 15, 25, ...
    realtime t_q;
    always @(sum) if (t_q == 0 && rst_n) t_q = $realtime;  // first change after reset: edge at 15 ns
    initial begin
        if ($value$plusargs("sdf=%s", sdf)) $sdf_annotate(sdf, dut);
        #12 rst_n = 1; a = 8'd3; b = 8'd4;
        #12.95 a = 8'd100;                      // t = 24.95 ns: 0.05 ns before the edge at 25 ns
        #1 $display("RESULT sum=%0d (x=%0d) clk_to_q_ns=%0.3f", sum, ^sum === 1'bx, t_q - 15.0);
        $finish;
    end
endmodule
