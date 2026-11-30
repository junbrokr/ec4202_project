// Testbench for Part 2.  The multiplier module name is given by the macro MULT
// (array_mult or booth_mult):  module MULT #(parameter N = 8)
//                              (input [N-1:0] x, y, output [2*N-1:0] p);   unsigned
`timescale 1ps/1fs
`ifndef MULT
  `define MULT array_mult
`endif
module tb_mult;
  parameter integer N = 8;
  parameter integer NRAND = (N <= 8) ? 2000 : 500;   // random vectors for delay / energy
  parameter integer PERIOD = 2000;                   // time between vectors [tau]
  reg  [N-1:0] xi, yi; wire [N-1:0] x, y; wire [2*N-1:0] p;
  genvar i;
  generate for (i = 0; i < N; i = i + 1) begin : in
    PIN px (.d(xi[i]), .q(x[i]));
    PIN py (.d(yi[i]), .q(y[i]));
  end endgenerate
  generate for (i = 0; i < 2*N; i = i + 1) begin : out
    POUT pp (.a(p[i]));
  end endgenerate

  `MULT #(.N(N)) dut (.x(x), .y(y), .p(p));

  real t0, tlast, dmax; integer n, nerr, nchk; reg [N-1:0] wx, wy; reg [2*N-1:0] ex;
  always @(p) tlast = $realtime;

  task apply(input [N-1:0] a, input [N-1:0] b);
    real d;
    begin
      t0 = $realtime; tlast = t0; xi = a; yi = b;
      #(PERIOD);
      d = tlast - t0; ex = a * b;
      if (p !== ex) begin nerr = nerr + 1;
        if (nerr <= 5) $display("WRONG: %0d * %0d = %0d, got %0d", a, b, ex, p); end
      if (d > dmax) begin dmax = d; wx = a; wy = b; end
    end
  endtask

  initial begin
    xi = 0; yi = 0; nerr = 0; dmax = 0; nchk = 0;
    wait (meter.ready); #100;
    if (meter.errors > 0) begin $display("Netlist has %0d connection errors. Stop.", meter.errors); $finish; end
`ifdef WAVE
    $dumpfile("sim/wave.vcd"); $dumpvars(0, dut);
`endif
    if (N <= 8) begin                  // exhaustive functional check (short period)
      for (n = 0; n < (1 << (2*N)); n = n + 1) begin
        xi = n; yi = n >> N; #(PERIOD/4); ex = xi * yi; nchk = nchk + 1;
        if (p !== ex) begin nerr = nerr + 1;
          if (nerr <= 5) $display("WRONG: %0d * %0d = %0d, got %0d", xi, yi, ex, p); end
      end
    end
    apply({N{1'b1}}, {N{1'b1}}); apply(0, 0); apply({N{1'b1}}, {N{1'b1}});
    apply(1, {N{1'b1}}); apply({N{1'b1}}, 1);
    meter.energy_start;
    for (n = 0; n < NRAND; n = n + 1) apply($random, $random);
    meter.energy_stop;
    $display("------------------------------------------------------------------------------");
    $display(" N = %0d", N);
    if (N <= 8) $display(" functional errors : %0d %0s  (all input pairs + random)", nerr, nerr == 0 ? "(PASS)" : "(FAIL)");
    else        $display(" functional errors : %0d %0s  (random inputs)", nerr, nerr == 0 ? "(PASS)" : "(FAIL)");
    $display(" max delay (sim)   : %0.2f tau   (x=%h y=%h)", dmax, wx, wy);
    meter.report(NRAND);
    $finish;
  end
endmodule
