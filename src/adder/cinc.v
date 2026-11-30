// Part 1 - Carry-increment adder                       (implement here)
//   N is a multiple of 4.
//   4-bit groups. Inside a group, compute G(i:j), P(i:j) as if the carry-in were 0 (ripple).
//   Then G(i:0) = G(i:j) + P(i:j) G(j-1:0): one gray cell per bit, all in parallel.
//   Lecture 13, slides 25-26.
//   Prefix adders: p_i = a_i ^ b_i, g_i = a_i & b_i; fold cin into bit 0 (G_0 = g_0 + p_0 cin);
//   black cell G = G_hi + P_hi G_lo, P = P_hi P_lo;  sum s_i = p_i ^ G_(i-1:0).
//   Use only library cells (lib/cells.v) and fa / ha (lib/fa.v).

// AO21 = c + a*b  (AOI21 + INV)
module cinc_ao (input a, input b, input c, output y);
  wire yn;
  AOI21 g (.a(a), .b(b), .c(c), .y(yn));
  INV   v (.a(yn), .y(y));
endmodule

// AND2 = a*b  (NAND2 + INV)
module cinc_an (input a, input b, output y);
  wire yn;
  NAND2 g (.a(a), .b(b), .y(yn));
  INV   v (.a(yn), .y(y));
endmodule

module cinc #(parameter N = 16) (input [N-1:0] a, input [N-1:0] b, input cin,
                                    output [N-1:0] s, output cout);
  localparam K = N / 4;
  wire [N-1:0] p, g;
  wire [N-1:0] Gg, Pg;   // G(i:j), P(i:j) inside the group (j = group start), carry-in 0
  wire [N-1:0] G;        // G(i:0)
  genvar i, k;
  // bitwise: bit 0 folds cin (G_0 = maj(a0, b0, cin))
  generate for (i = 0; i < N; i = i + 1) begin : pg
    wire gn;
    XOR2 x (.a(a[i]), .b(b[i]), .y(p[i]));
    if (i == 0) begin : fold
      MAJI  m (.a(a[0]), .b(b[0]), .c(cin), .y(gn));
    end else begin : gen
      NAND2 n (.a(a[i]), .b(b[i]), .y(gn));
    end
    INV v (.a(gn), .y(g[i]));
  end endgenerate
  generate for (k = 0; k < K; k = k + 1) begin : grp
    // ripple prefix inside the group
    for (i = 4*k; i < 4*k + 4; i = i + 1) begin : rip
      if (i == 4*k) begin : first
        assign Gg[i] = g[i];
        assign Pg[i] = p[i];
      end else begin : next
        cinc_ao ag (.a(p[i]), .b(Gg[i-1]), .c(g[i]), .y(Gg[i]));
        cinc_an ap (.a(p[i]), .b(Pg[i-1]), .y(Pg[i]));
      end
      // increment: group 0 already includes cin; others add G(j-1:0) with one gray cell
      if (k == 0) begin : g0
        assign G[i] = Gg[i];
      end else begin : inc
        cinc_ao ai (.a(Pg[i]), .b(G[4*k-1]), .c(Gg[i]), .y(G[i]));
      end
    end
  end endgenerate
  // sums: s_0 = p_0 ^ cin, s_i = p_i ^ G(i-1:0)
  generate for (i = 0; i < N; i = i + 1) begin : sm
    if (i == 0) begin : s0
      XOR2 x (.a(p[0]), .b(cin), .y(s[0]));
    end else begin : si
      XOR2 x (.a(p[i]), .b(G[i-1]), .y(s[i]));
    end
  end endgenerate
  assign cout = G[N-1];
endmodule
