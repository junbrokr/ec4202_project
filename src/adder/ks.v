// Part 1 - Kogge-Stone adder (prefix tree)                       (implement here)
//   Any N >= 2 (also non-powers of 2: it is used as the final adder in Part 2 with width 2N).
//   (l, f, t) = (0, 0, L-1):  log2(N) levels, fanout 2, N/2 tracks.
//   Lecture 13, slide 30.  Also used as the final adder in Part 2.
//   Prefix adders: p_i = a_i ^ b_i, g_i = a_i & b_i; fold cin into bit 0 (G_0 = g_0 + p_0 cin);
//   black cell G = G_hi + P_hi G_lo, P = P_hi P_lo;  sum s_i = p_i ^ G_(i-1:0).
//   Use only library cells (lib/cells.v) and fa / ha (lib/fa.v).

// black cell: G = Gh + Ph*Gl (AOI21 + INV), P = Ph*Pl (NAND2 + INV).
// At gray positions the P output is unused and removed by the simulator.
module ks_bc (input gh, input ph, input gl, input pl, output g, output p);
  wire gn, pn;
  AOI21 ag (.a(ph), .b(gl), .c(gh), .y(gn));
  INV   ig (.a(gn), .y(g));
  NAND2 ap (.a(ph), .b(pl), .y(pn));
  INV   ip (.a(pn), .y(p));
endmodule

module ks #(parameter N = 16) (input [N-1:0] a, input [N-1:0] b, input cin,
                                  output [N-1:0] s, output cout);
  localparam LV = $clog2(N);
  // level l, bit i  ->  GG[l*N + i], PP[l*N + i];  level 0 = bitwise row
  wire [(LV+1)*N-1:0] GG, PP;
  genvar i, l;

  // bitwise row: p_i = a^b, g_i = a&b.  Bit 0 folds cin: G_0 = g_0 + p_0 cin = maj(a0, b0, cin)
  generate for (i = 0; i < N; i = i + 1) begin : bw
    XOR2 xp (.a(a[i]), .b(b[i]), .y(PP[i]));
    if (i == 0) begin : fold
      wire gn;
      MAJI m (.a(a[0]), .b(b[0]), .c(cin), .y(gn));
      INV  v (.a(gn), .y(GG[0]));
    end else begin : gen
      wire gn;
      NAND2 n (.a(a[i]), .b(b[i]), .y(gn));
      INV   v (.a(gn), .y(GG[i]));
    end
  end endgenerate

  // prefix levels: at level l, bit i >= 2^l combines with bit i - 2^l
  generate for (l = 0; l < LV; l = l + 1) begin : lv
    for (i = 0; i < N; i = i + 1) begin : col
      if (i >= (1 << l)) begin : bk
        ks_bc c (.gh(GG[l*N + i]), .ph(PP[l*N + i]),
                 .gl(GG[l*N + i - (1 << l)]), .pl(PP[l*N + i - (1 << l)]),
                 .g(GG[(l+1)*N + i]), .p(PP[(l+1)*N + i]));
      end else begin : thru
        assign GG[(l+1)*N + i] = GG[l*N + i];
        assign PP[(l+1)*N + i] = PP[l*N + i];
      end
    end
  end endgenerate

  // sum row: s_0 = p_0 ^ cin, s_i = p_i ^ G(i-1:0)
  generate for (i = 0; i < N; i = i + 1) begin : sm
    if (i == 0) begin : s0
      XOR2 x (.a(PP[0]), .b(cin), .y(s[0]));
    end else begin : si
      XOR2 x (.a(PP[i]), .b(GG[LV*N + i - 1]), .y(s[i]));
    end
  end endgenerate
  assign cout = GG[LV*N + N - 1];
endmodule
