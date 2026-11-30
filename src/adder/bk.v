// Part 1 - Brent-Kung adder (prefix tree)                       (implement here)
//   N is a power of 2.
//   (l, f, t) = (L-1, 0, 0):  2 log2(N) - 1 levels, fanout 2, 1 track.
//   Forward tree, then inverse tree.  Lecture 13, slide 28.
//   Prefix adders: p_i = a_i ^ b_i, g_i = a_i & b_i; fold cin into bit 0 (G_0 = g_0 + p_0 cin);
//   black cell G = G_hi + P_hi G_lo, P = P_hi P_lo;  sum s_i = p_i ^ G_(i-1:0).
//   Use only library cells (lib/cells.v) and fa / ha (lib/fa.v).

// black cell: G = Gh + Ph*Gl (AOI21 + INV), P = Ph*Pl (NAND2 + INV).
// At gray positions the P output is unused and removed by the simulator.
module bk_bc (input gh, input ph, input gl, input pl, output g, output p);
  wire gn, pn;
  AOI21 ag (.a(ph), .b(gl), .c(gh), .y(gn));
  INV   ig (.a(gn), .y(g));
  NAND2 ap (.a(ph), .b(pl), .y(pn));
  INV   ip (.a(pn), .y(p));
endmodule

module bk #(parameter N = 16) (input [N-1:0] a, input [N-1:0] b, input cin,
                                  output [N-1:0] s, output cout);
  localparam L = $clog2(N);
  localparam LV = 2*L - 1;
  // lower operand of bit i at level l, or -1 if bit i passes through
  function integer lo(input integer l, input integer i);
    integer d;
    begin
      if (l < L) begin            // forward tree: span 2d ends at bit i
        d = 1 << l;
        lo = (i % (2*d) == 2*d - 1) ? i - d : -1;
      end else begin              // inverse tree: fill the midpoints
        d = 1 << (2*L - 2 - l);
        lo = (i >= 3*d - 1 && i % (2*d) == d - 1) ? i - d : -1;
      end
    end
  endfunction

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

  generate for (l = 0; l < LV; l = l + 1) begin : lv
    for (i = 0; i < N; i = i + 1) begin : col
      if (lo(l, i) >= 0) begin : bk
        bk_bc c (.gh(GG[l*N + i]), .ph(PP[l*N + i]),
                  .gl(GG[l*N + lo(l, i)]), .pl(PP[l*N + lo(l, i)]),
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
