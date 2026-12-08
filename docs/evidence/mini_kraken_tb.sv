`timescale 1ns/1ps
module tb;
 logic clk=0; always #5 clk=~clk; logic rst_n=0, en=0, push=0; logic [7:0] txd=0;
 logic [15:0] mem[0:7]; wire [2:0] a; reg ap=0; integer i,n,t0,t1; reg p;
 wire [1:0] go,goe; wire [7:0] irqs,irqc; wire tf,re; wire [7:0] rxd;
 kraken_sm dut(.clk(clk),.rst_n(rst_n),.enable(en),.clk_en(1'b1),.sm_restart(1'b0),.host_exec_stb(1'b0),.host_exec_instr(16'h0),.sm_id(2'd0),
  .wrap_bottom(3'd0),.wrap_top(3'd7),.set_base(5'd0),.set_count(3'd1),.out_base(5'd0),.out_count(6'd1),.in_base(5'd0),.jmp_pin(5'd0),
  .sideset_base(5'd0),.sideset_count(3'd0),.side_en(1'b0),.side_pindir(1'b0),.in_shiftdir(1'b0),.out_shiftdir(1'b1),.push_thresh(5'd0),.pull_thresh(5'd0),
  .autopush(1'b0),.autopull(ap),.fjoin_tx(1'b0),.fjoin_rx(1'b0),.status_sel(1'b0),.status_n(4'd0),.imem_addr(a),.imem_data(mem[a]),.gpio_in(2'b0),.gpio_out(go),.gpio_oe(goe),
  .irq_flags(4'b0),.tx_push(push),.tx_data(txd),.tx_full(tf),.rx_pop(1'b0),.rx_data(rxd),.rx_empty(re));
 task rs; begin en=0; rst_n=0; for(i=0;i<8;i=i+1) mem[i]=16'h0007; mem[7]=16'h0007; repeat(3) @(negedge clk); rst_n=1; @(negedge clk); end endtask
 task pw(input [7:0] d); begin txd=d; push=1; @(negedge clk); push=0; end endtask
 initial begin
  // K0 control: set x,5
  rs; mem[0]=16'hE025; en=1; repeat(10) @(negedge clk); $display("K0 SET X control X=%0d %s",dut.x,(dut.x==5) ?"PASS":"FAIL");
  // K1 JMP !OSRE with a FULL OSR (after PULL): must jump. pull block; jmp !osre,4; set x,2; jmp 7; set x,1; jmp 7
  rs; mem[0]=16'h80A0; mem[1]=16'h00E4; mem[2]=16'hE022; mem[3]=16'h0007; mem[4]=16'hE021; mem[5]=16'h0007; pw(8'h55); en=1; repeat(14) @(negedge clk);
  $display("K1 JMP !OSRE, OSR full: expect X=1 (taken) got X=%0d %s",dut.x,(dut.x==1) ?"PASS":"FAIL");
  // K2 JMP X-- at 0 must wrap to all ones
  rs; mem[0]=16'hE020; mem[1]=16'h0047; en=1; repeat(10) @(negedge clk); $display("K2 JMP X-- at 0: expect ff got %h %s",dut.x,(dut.x==8'hff) ?"PASS":"FAIL");
  // K3 MOV OSR must clear the output shift count (reset value is 'empty')
  rs; mem[0]=16'hA0E3; en=1; repeat(10) @(negedge clk); $display("K3 MOV OSR,NULL: expect count 0 got %0d %s",dut.osr_count,(dut.osr_count==0) ?"PASS":"FAIL");
  // K4 OUT with autopull and empty OSR: first OUT must stall at least one cycle
  rs; ap=1; mem[0]=16'h6001; pw(8'hff); repeat(2) @(negedge clk); en=1; n=0; @(posedge clk); #1 n=go[0]; $display("K4 OUT on empty OSR: expect pin 0 after first cycle (stall) got %0d %s",n,(n==0) ?"PASS":"FAIL"); ap=0;
  $finish; end
endmodule
