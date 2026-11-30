// Part 1 - Carry-skip adder                       (implement here)
//   N is a multiple of 4.
//   4-bit groups. Inside a group, ripple from the group carry-in.
//   Group propagate P = p0 p1 p2 p3. Group carry-out: P ? (carry-in) : (ripple carry-out)  (a mux).
//   Lecture 13, slides 18-19.
//   Prefix adders: p_i = a_i ^ b_i, g_i = a_i & b_i; fold cin into bit 0 (G_0 = g_0 + p_0 cin);
//   black cell G = G_hi + P_hi G_lo, P = P_hi P_lo;  sum s_i = p_i ^ G_(i-1:0).
//   Use only library cells (lib/cells.v) and fa / ha (lib/fa.v).

// ripple bit: s = p ^ c, co = maj(a, b, c).  p comes from outside so fa's XOR is not duplicated.
module skip_rb (input a, input b, input p, input c, output s, output co);
  wire cn;
  XOR2 x (.a(p), .b(c), .y(s));
  MAJI m (.a(a), .b(b), .c(c), .y(cn));
  INV  v (.a(cn), .y(co));
endmodule

// group propagate P = p0 p1 p2 p3
module skip_gp (input [3:0] p, output P);
  wire n0, n1;
  NAND2 a0 (.a(p[0]), .b(p[1]), .y(n0));
  NAND2 a1 (.a(p[2]), .b(p[3]), .y(n1));
  NOR2  o  (.a(n0), .b(n1), .y(P));
endmodule

module skip #(parameter N = 16) (input [N-1:0] a, input [N-1:0] b, input cin,
                                    output [N-1:0] s, output cout);
  localparam K = N / 4;
  wire [N-1:0] p;
  wire [K:0]   cg;       // group carries
  assign cg[0] = cin;
  genvar i, k;
  generate for (i = 0; i < N; i = i + 1) begin : px
    XOR2 x (.a(a[i]), .b(b[i]), .y(p[i]));
  end endgenerate
  generate for (k = 0; k < K; k = k + 1) begin : grp
    wire [4:0] c;        // ripple carries inside this group
    assign c[0] = cg[k];
    for (i = 4*k; i < 4*k + 4; i = i + 1) begin : rip
      skip_rb r (.a(a[i]), .b(b[i]), .p(p[i]), .c(c[i-4*k]), .s(s[i]), .co(c[i-4*k+1]));
    end
    // group carry-out = P ? cg[k] : ripple carry-out   (MUX2I inverts, INV restores)
    wire P, yn;
    skip_gp gp (.p(p[4*k+3:4*k]), .P(P));
    MUX2I mx (.a(c[4]), .b(cg[k]), .s(P), .y(yn));
    INV   v  (.a(yn), .y(cg[k+1]));
  end endgenerate
  assign cout = cg[K];
endmodule
