`timescale 1ns/100ps
// Directed checks of fpga_pio against RP2040 datasheet chapter 3.
module tb;
 reg clk=0; always #5 clk=~clk;
 reg reset; reg [31:0] din=0; reg [4:0] index=0; reg [3:0] action=0; reg [1:0] mindex=0; reg [31:0] gpio_in=0;
 wire [31:0] gpio_out,gpio_dir,dout; wire [3:0] tx_full,rx_empty,pclk; wire irq0,irq1;
 pio #(.NUM_MACHINES(2)) dut(.clk(clk),.reset(reset),.mindex(mindex),.din(din),.index(index),.action(action),.gpio_in(gpio_in),
  .gpio_out(gpio_out),.gpio_dir(gpio_dir),.dout(dout),.irq0(irq0),.irq1(irq1),.tx_full(tx_full),.rx_empty(rx_empty),.pclk(pclk));
 task act(input [3:0] a,input [31:0] d); begin @(negedge clk); action=a; din=d; @(posedge clk); #1; end endtask
 task ins(input [4:0] i,input [15:0] w); begin @(negedge clk); index=i; action=1; din=w; @(posedge clk); #1; end endtask
 task pushw(input [31:0] d); begin act(4,d); action=0; @(posedge clk); #1; end endtask
 task rst; integer k; begin reset=1; action=0; repeat(3) @(posedge clk); #1 reset=0; for(k=0;k<32;k=k+1) ins(k,16'h0000); end endtask
 task cfg(input [4:0] top,input [4:0] jp,input [31:0] pinctrl,input [31:0] shift);
  begin mindex=0; act(2,{3'b0,jp,7'b0,top,5'b0,7'b0}); act(7,32'h100); act(5,pinctrl); act(10,shift); end endtask
 integer i,n,first,last,prevt; reg p; 
 wire [31:0] X=dut.mach[0].machine.x; wire [31:0] ISR=dut.mach[0].machine.in_shift;
 initial begin
  // T1 JMP PIN: jmp_pin=2, pin 2 high. Taken jump must set X=1. (jmp pin,3 ; set x,2 ; jmp 2(self) ; set x,1; jmp 4)
  rst; ins(0,16'h00C3); ins(1,16'hE022); ins(2,16'h0002); ins(3,16'hE021); ins(4,16'h0004);
  cfg(31,2,0,0); gpio_in=32'h4; act(6,1); action=0; repeat(20) @(posedge clk); #1
  $display("T1 JMP PIN   pin2=1 expect X=1 got X=%0d %s",X,X==1?"PASS":"FAIL");
  act(6,0);
  // T2 IN pins with IN_BASE=4, 4 bits; gpio=0xA5 -> bits[7:4]=A  (in pins,4 ; jmp 1)
  rst; ins(0,16'h4004); ins(1,16'h0001); cfg(31,0,32'h00020000,0); gpio_in=32'h000000A5; act(6,1); action=0; repeat(10) @(posedge clk); #1
  $display("T2 IN base 4 expect ISR=a got ISR=%h %s",ISR,ISR==(32'ha) ?"PASS":"FAIL");
  act(6,0);
  // T3 JMP X-- at zero: X=0 must become ffffffff (set x,0; jmp x--,2; jmp 2)
  rst; ins(0,16'hE020); ins(1,16'h0042); ins(2,16'h0002); cfg(31,0,0,0); act(6,1); action=0; repeat(10) @(posedge clk); #1
  $display("T3 JMP X--   expect X=ffffffff got %h %s",X,X==32'hffffffff ?"PASS":"FAIL");
  act(6,0);
  // T4 autopull, threshold 32 (encoded 0): out pins,1 [0] loop; push 0xAAAAAAAA ×2; count toggles over 64 bits without gap
  rst; ins(0,16'h6001); cfg(0,0,32'h00100000,32'h000A0000);  // OUT_COUNT=1, autopull, shift right, thresh 0=32
  pushw(32'hAAAAAAAA); pushw(32'hAAAAAAAA); act(0,0); act(6,1); action=0; n=0; first=-1; last=-1; p=0;
  for(i=0;i<120;i=i+1) begin @(posedge clk); #1 if(gpio_out[0]!==p) begin n=n+1; if(first<0) first=i; last=i; p=gpio_out[0]; end end
  $display("T4 autopull 32: expect 63 toggles in 62 clocks (no gap), got %0d toggles in %0d clocks %s",n,last-first,(n==63&&last-first==62)?"PASS":"FAIL");
  act(6,0);
  // T5 autopull, threshold 8: 4 words 0x55/0xAA bytes, seamless
  rst; ins(0,16'h6001); cfg(0,0,32'h00100000,32'h000A0000|(8<<25));
  pushw(32'hAA); pushw(32'hAA); pushw(32'hAA); act(0,0); act(6,1); action=0; n=0; first=-1; last=-1; p=0;
  for(i=0;i<60;i=i+1) begin @(posedge clk); #1 if(gpio_out[0]!==p) begin n=n+1; if(first<0) first=i; last=i; p=gpio_out[0]; end end
  $display("T5 autopull 8: expect 23 toggles in 22 clocks (no gap), got %0d toggles in %0d clocks %s",n,last-first,(n==23&&last-first==22)?"PASS":"FAIL");
  act(6,0);
  // T6 OUT to 8 pins
  rst; ins(0,16'h80A0); ins(1,16'h6008); ins(2,16'h0002); cfg(31,0,32'h00800000,32'h00080000); pushw(32'hFF); act(0,0); act(6,1); action=0; repeat(12) @(posedge clk); #1
  $display("T6 OUT 8 pins expect ff got %h %s",gpio_out[7:0],gpio_out[7:0]==(8'hff) ?"PASS":"FAIL"); act(6,0);
  // T7 IRQ between machines: SM0 irq set 0, SM1 not needed: SM0 'irq set 0; wait 1 irq 0; set x,5; jmp 3'
  rst; ins(0,16'hC000); ins(1,16'h20C0); ins(2,16'hE025); ins(3,16'h0003); cfg(31,0,0,0); act(6,1); action=0; repeat(20) @(posedge clk); #1
  $display("T7 IRQ set then WAIT expect X=5 got %h %s",X,X==5?"PASS":"FAIL"); act(6,0);
  // controls
  rst; ins(0,16'h4004); ins(1,16'h0001); cfg(31,0,32'h0,0); gpio_in=32'h000000A5; act(6,1); action=0; repeat(10) @(posedge clk); #1
  $display("C1 IN base 0 expect ISR=5 got ISR=%h %s",ISR,(ISR==32'h5) ?"PASS":"FAIL"); act(6,0);
  rst; ins(0,16'hE023); ins(1,16'h0043); ins(2,16'h0002); ins(3,16'h0003); cfg(31,0,0,0); act(6,1); action=0; repeat(10) @(posedge clk); #1
  $display("C2 JMP X-- X=3 expect X=2 got %h %s",X,(X==2) ?"PASS":"FAIL"); act(6,0);
  rst; ins(0,16'h80A0); ins(1,16'h6004); ins(2,16'h0002); cfg(31,0,32'h00400000,32'h00080000); pushw(32'hF); act(6,1); action=0; repeat(12) @(posedge clk); #1
  $display("C3 OUT 4 pins expect f got %h %s",gpio_out[7:0],(gpio_out[7:0]==8'hf) ?"PASS":"FAIL"); act(6,0);
  $finish; end
endmodule
