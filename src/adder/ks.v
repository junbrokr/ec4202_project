// Part 1 - Kogge-Stone adder (prefix tree)                       (implement here)
//   Any N >= 2 (also non-powers of 2: it is used as the final adder in Part 2 with width 2N).
//   (l, f, t) = (0, 0, L-1):  log2(N) levels, fanout 2, N/2 tracks.
//   Lecture 13, slide 30.  Also used as the final adder in Part 2.
//   Prefix adders: p_i = a_i ^ b_i, g_i = a_i & b_i; fold cin into bit 0 (G_0 = g_0 + p_0 cin);
//   black cell G = G_hi + P_hi G_lo, P = P_hi P_lo;  sum s_i = p_i ^ G_(i-1:0).
//   Use only library cells (lib/cells.v) and fa / ha (lib/fa.v).
module ks #(parameter N = 16) (input [N-1:0] a, input [N-1:0] b, input cin,
                                  output [N-1:0] s, output cout);

  // TODO

endmodule
