// Testbench for Part 1.  The adder module name is given by the macro ADDER
// (rca, csel, or ks):  module ADDER #(parameter N = 16)
//                      (input [N-1:0] a, b, input cin, output [N-1:0] s, output cout);
`timescale 1ps/1fs
`ifndef ADDER
  `define ADDER rca
`endif
module tb_adder;
  parameter integer N = 16;
  parameter integer NRAND = 2000;      // random vectors for delay / energy
  parameter integer PERIOD = 1000;     // time between vectors [tau]
  reg  [N-1:0] ai, bi; reg cini;
  wire [N-1:0] a, b, s; wire cin, cout;
  genvar i;
  generate for (i = 0; i < N; i = i + 1) begin : io
    PIN  pa (.d(ai[i]), .q(a[i]));
    PIN  pb (.d(bi[i]), .q(b[i]));
    POUT ps (.a(s[i]));
  end endgenerate
  PIN  pc  (.d(cini), .q(cin));
  POUT pco (.a(cout));

  `ADDER #(.N(N)) dut (.a(a), .b(b), .cin(cin), .s(s), .cout(cout));

  real t0, tlast, dmax; integer n, nerr; reg [N-1:0] wa, wb; reg wc;
  always @(s or cout) tlast = $realtime;

  task apply(input [N-1:0] x, input [N-1:0] y, input c);
    real d;
    begin
      t0 = $realtime; tlast = t0;
      ai = x; bi = y; cini = c;
      #(PERIOD);
      d = tlast - t0;
      if ({cout, s} !== x + y + c) begin
        nerr = nerr + 1;
        if (nerr <= 5) $display("WRONG: %h + %h + %b = %h, got %b_%h", x, y, c, {1'b0, x} + y + c, cout, s);
      end
      if (d > dmax) begin dmax = d; wa = x; wb = y; wc = c; end
    end
  endtask

  initial begin
    ai = 0; bi = 0; cini = 0; nerr = 0; dmax = 0;
    wait (meter.ready); #100;
    if (meter.errors > 0) begin $display("Netlist has %0d connection errors. Stop.", meter.errors); $finish; end
`ifdef WAVE
    $dumpfile("sim/wave.vcd"); $dumpvars(0, dut);
`endif
    // directed: long carry propagation
    apply({N{1'b1}}, {N{1'b0}}, 1'b0); apply({N{1'b1}}, {N{1'b0}}, 1'b1);
    apply({N{1'b1}}, {N{1'b0}}, 1'b0); apply({N{1'b1}}, 1, 1'b0);
    apply(0, 0, 1'b0);                 apply({1'b0, {(N-1){1'b1}}}, 1, 1'b0);
    // random
    meter.energy_start;
    for (n = 0; n < NRAND; n = n + 1) apply({$random, $random}, {$random, $random}, $random);
    meter.energy_stop;
    $display("------------------------------------------------------------------------------");
    $display(" N = %0d", N);
    $display(" functional errors : %0d %0s", nerr, nerr == 0 ? "(PASS)" : "(FAIL)");
    $display(" max delay (sim)   : %0.2f tau   (a=%h b=%h cin=%b)", dmax, wa, wb, wc);
    meter.report(NRAND);
    $finish;
  end
endmodule
