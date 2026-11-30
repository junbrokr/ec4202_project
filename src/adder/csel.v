// Part 1 - Carry-select adder                       (implement here)
//   N is a multiple of 4.
//   4-bit groups. Group 0: one 4-bit ripple adder with carry-in = cin.
//   Other groups: two 4-bit ripple adders (carry-in 0 and 1); the real carry selects
//   the sums and the carry-out.  MUX2I is inverting: y = ~(s ? b : a).
//   Lecture 13, slide 24.
//   Prefix adders: p_i = a_i ^ b_i, g_i = a_i & b_i; fold cin into bit 0 (G_0 = g_0 + p_0 cin);
//   black cell G = G_hi + P_hi G_lo, P = P_hi P_lo;  sum s_i = p_i ^ G_(i-1:0).
//   Use only library cells (lib/cells.v) and fa / ha (lib/fa.v).

// ripple bit: s = p ^ c, co = maj(a, b, c).  p comes from outside so fa's XOR is not duplicated.
module csel_rb (input a, input b, input p, input c, output s, output co);
  wire cn;
  XOR2 x (.a(p), .b(c), .y(s));
  MAJI m (.a(a), .b(b), .c(c), .y(cn));
  INV  v (.a(cn), .y(co));
endmodule

// inverting mux + INV: y = s ? b : a
module csel_mx (input a, input b, input s, output y);
  wire yn;
  MUX2I m (.a(a), .b(b), .s(s), .y(yn));
  INV   v (.a(yn), .y(y));
endmodule

module csel #(parameter N = 16) (input [N-1:0] a, input [N-1:0] b, input cin,
                                    output [N-1:0] s, output cout);
  localparam K = N / 4;
  wire [N-1:0] p;
  wire [K:0]   cg;       // group carries
  genvar i, k;
  generate for (i = 0; i < N; i = i + 1) begin : px
    XOR2 x (.a(a[i]), .b(b[i]), .y(p[i]));
  end endgenerate
  // group 0: one ripple from cin
  wire [4:0] c0;
  assign c0[0] = cin;
  generate for (i = 0; i < 4; i = i + 1) begin : g0
    csel_rb r (.a(a[i]), .b(b[i]), .p(p[i]), .c(c0[i]), .s(s[i]), .co(c0[i+1]));
  end endgenerate
  assign cg[1] = c0[4];
  // other groups: ripple with carry-in 0 and 1, real group carry selects
  generate for (k = 1; k < K; k = k + 1) begin : grp
    wire [4:0] z, o;
    wire [3:0] sz, so;
    assign z[0] = 1'b0;
    assign o[0] = 1'b1;
    for (i = 0; i < 4; i = i + 1) begin : rip
      csel_rb rz (.a(a[4*k+i]), .b(b[4*k+i]), .p(p[4*k+i]), .c(z[i]), .s(sz[i]), .co(z[i+1]));
      csel_rb ro (.a(a[4*k+i]), .b(b[4*k+i]), .p(p[4*k+i]), .c(o[i]), .s(so[i]), .co(o[i+1]));
      csel_mx ms (.a(sz[i]), .b(so[i]), .s(cg[k]), .y(s[4*k+i]));
    end
    csel_mx mc (.a(z[4]), .b(o[4]), .s(cg[k]), .y(cg[k+1]));
  end endgenerate
  assign cout = cg[K];
endmodule
