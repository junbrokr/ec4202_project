// Part 1 - Carry-lookahead adder                       (implement here)
//   N is a multiple of 4.
//   4-bit groups. Each group computes its G and P directly (valency-4):
//      G = g3 + p3 (g2 + p2 (g1 + p1 g0)),   P = p3 p2 p1 p0
//   Group carries: c(k+1) = G_k + P_k c(k).  Sums: ripple inside the group from c(k).
//   Lecture 13, slides 21-23.
//   Prefix adders: p_i = a_i ^ b_i, g_i = a_i & b_i; fold cin into bit 0 (G_0 = g_0 + p_0 cin);
//   black cell G = G_hi + P_hi G_lo, P = P_hi P_lo;  sum s_i = p_i ^ G_(i-1:0).
//   Use only library cells (lib/cells.v) and fa / ha (lib/fa.v).
module cla #(parameter N = 16) (input [N-1:0] a, input [N-1:0] b, input cin,
                                   output [N-1:0] s, output cout);

  // TODO

endmodule
