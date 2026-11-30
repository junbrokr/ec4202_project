// Part 1 - Carry-increment adder                       (implement here)
//   N is a multiple of 4.
//   4-bit groups. Inside a group, compute G(i:j), P(i:j) as if the carry-in were 0 (ripple).
//   Then G(i:0) = G(i:j) + P(i:j) G(j-1:0): one gray cell per bit, all in parallel.
//   Lecture 13, slides 25-26.
//   Prefix adders: p_i = a_i ^ b_i, g_i = a_i & b_i; fold cin into bit 0 (G_0 = g_0 + p_0 cin);
//   black cell G = G_hi + P_hi G_lo, P = P_hi P_lo;  sum s_i = p_i ^ G_(i-1:0).
//   Use only library cells (lib/cells.v) and fa / ha (lib/fa.v).
module cinc #(parameter N = 16) (input [N-1:0] a, input [N-1:0] b, input cin,
                                    output [N-1:0] s, output cout);

  // TODO

endmodule
