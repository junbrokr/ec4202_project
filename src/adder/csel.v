// Part 1 - Carry-select adder                       (implement here)
//   N is a multiple of 4.
//   4-bit groups. Group 0: one 4-bit ripple adder with carry-in = cin.
//   Other groups: two 4-bit ripple adders (carry-in 0 and 1); the real carry selects
//   the sums and the carry-out.  MUX2I is inverting: y = ~(s ? b : a).
//   Lecture 13, slide 24.
//   Prefix adders: p_i = a_i ^ b_i, g_i = a_i & b_i; fold cin into bit 0 (G_0 = g_0 + p_0 cin);
//   black cell G = G_hi + P_hi G_lo, P = P_hi P_lo;  sum s_i = p_i ^ G_(i-1:0).
//   Use only library cells (lib/cells.v) and fa / ha (lib/fa.v).
module csel #(parameter N = 16) (input [N-1:0] a, input [N-1:0] b, input cin,
                                    output [N-1:0] s, output cout);

  // TODO

endmodule
