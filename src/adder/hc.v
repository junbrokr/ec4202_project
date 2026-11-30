// Part 1 - Han-Carlson adder (prefix tree)                       (implement here)
//   N is a power of 2.
//   (l, f, t) = (1, 0, L-2):  Kogge-Stone on the odd bits, even bits filled at the last level.
//   Lecture 13, slide 33.
//   Prefix adders: p_i = a_i ^ b_i, g_i = a_i & b_i; fold cin into bit 0 (G_0 = g_0 + p_0 cin);
//   black cell G = G_hi + P_hi G_lo, P = P_hi P_lo;  sum s_i = p_i ^ G_(i-1:0).
//   Use only library cells (lib/cells.v) and fa / ha (lib/fa.v).
module hc #(parameter N = 16) (input [N-1:0] a, input [N-1:0] b, input cin,
                                  output [N-1:0] s, output cout);

  // TODO

endmodule
