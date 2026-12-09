// Icarus SDF trial (#15), part A: the CI netlist of tt_um_example (an 8-bit adder).
// Measures the time from an input change to the last uo_out change.
// +sdf=<file> annotates the netlist; without it, the cell delays are 0.
`timescale 1ns / 1ps
module comb_tb;
    reg  [7:0] ui_in = 0, uio_in = 0;
    wire [7:0] uo_out, uio_out, uio_oe;
    reg  [1023:0] sdf;
    tt_um_example dut (.ui_in(ui_in), .uo_out(uo_out), .uio_in(uio_in), .uio_out(uio_out),
                       .uio_oe(uio_oe), .ena(1'b1), .clk(1'b0), .rst_n(1'b1));
    realtime t_in, t_last;
    always @(uo_out) t_last = $realtime;
    initial begin
        if ($value$plusargs("sdf=%s", sdf)) $sdf_annotate(sdf, dut);
        #10 ui_in = 8'hFF; uio_in = 8'h00;
        #10 t_in = $realtime; uio_in = 8'h01;            // carry through all 8 bits
        #20 $display("RESULT uo_out=%h delay_ns=%0.3f", uo_out, t_last - t_in);
        $finish;
    end
endmodule
