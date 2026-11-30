// Part 1 - Carry-lookahead adder                       (implement here)
//   N is a multiple of 4.
//   4-bit groups. Each group computes its G and P directly (valency-4):
//      G = g3 + p3 (g2 + p2 (g1 + p1 g0)),   P = p3 p2 p1 p0
//   Group carries: c(k+1) = G_k + P_k c(k).  Sums: ripple inside the group from c(k).
//   Lecture 13, slides 21-23.
//   Prefix adders: p_i = a_i ^ b_i, g_i = a_i & b_i; fold cin into bit 0 (G_0 = g_0 + p_0 cin);
//   black cell G = G_hi + P_hi G_lo, P = P_hi P_lo;  sum s_i = p_i ^ G_(i-1:0).
//   Use only library cells (lib/cells.v) and fa / ha (lib/fa.v).

// ripple bit: s = p ^ c, co = maj(a, b, c).  p comes from outside so fa's XOR is not duplicated.
module cla_rb (input a, input b, input p, input c, output s, output co);
  wire cn;
  XOR2 x (.a(p), .b(c), .y(s));
  MAJI m (.a(a), .b(b), .c(c), .y(cn));
  INV  v (.a(cn), .y(co));
endmodule

// group propagate P = p0 p1 p2 p3
module cla_gp (input [3:0] p, output P);
  wire n0, n1;
  NAND2 a0 (.a(p[0]), .b(p[1]), .y(n0));
  NAND2 a1 (.a(p[2]), .b(p[3]), .y(n1));
  NOR2  o  (.a(n0), .b(n1), .y(P));
endmodule

// AO21 = c + a*b  (AOI21 + INV)
module cla_ao (input a, input b, input c, output y);
  wire yn;
  AOI21 g (.a(a), .b(b), .c(c), .y(yn));
  INV   v (.a(yn), .y(y));
endmodule

module cla #(parameter N = 16) (input [N-1:0] a, input [N-1:0] b, input cin,
                                   output [N-1:0] s, output cout);
  localparam K = N / 4;
  wire [N-1:0] p, g;
  wire [K:0]   cg;       // group carries
  assign cg[0] = cin;
  genvar i, k;
  generate for (i = 0; i < N; i = i + 1) begin : pg
    wire gn;
    XOR2  x (.a(a[i]), .b(b[i]), .y(p[i]));
    NAND2 n (.a(a[i]), .b(b[i]), .y(gn));
    INV   v (.a(gn), .y(g[i]));
  end endgenerate
  generate for (k = 0; k < K; k = k + 1) begin : grp
    // G = g3 + p3 (g2 + p2 (g1 + p1 g0)),  P = p3 p2 p1 p0
    wire t1, t2, G, P;
    cla_ao a1 (.a(p[4*k+1]), .b(g[4*k]),   .c(g[4*k+1]), .y(t1));
    cla_ao a2 (.a(p[4*k+2]), .b(t1),       .c(g[4*k+2]), .y(t2));
    cla_ao a3 (.a(p[4*k+3]), .b(t2),       .c(g[4*k+3]), .y(G));
    cla_gp gp (.p(p[4*k+3:4*k]), .P(P));
    cla_ao ac (.a(P), .b(cg[k]), .c(G), .y(cg[k+1]));   // c(k+1) = G + P c(k)
    wire [4:0] c;        // ripple carries inside this group
    assign c[0] = cg[k];
    for (i = 4*k; i < 4*k + 4; i = i + 1) begin : rip
      cla_rb r (.a(a[i]), .b(b[i]), .p(p[i]), .c(c[i-4*k]), .s(s[i]), .co(c[i-4*k+1]));
    end
  end endgenerate
  assign cout = cg[K];
endmodule
