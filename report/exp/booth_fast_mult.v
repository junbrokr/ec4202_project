// Experiment for the report (not part of the submission): booth_mult with the encoder copied
// once per G selectors, so SINGLE / DOUBLE drive at most G AOI22 inputs instead of N+1.
`ifndef BG
  `define BG 3
`endif
module booth_fast_mult #(parameter N = 8, parameter G = `BG)   // G: iverilog -DBG=<G>
  (input [N-1:0] x, input [N-1:0] y, output [2*N-1:0] p);
  localparam W = 2 * N;
  localparam R = N / 2 + 1;
  wire [R*W-1:0] rows;

  wire [N:0]   xe = {x, 1'b0};          // xe[k+1] = x[k],  xe[0] = x[-1] = 0
  wire [N+1:0] ye = {1'b0, y, 1'b0};    // ye[j+1] = y[j],  y[-1] = y[N] = 0
  wire [R-2:0] neg;
  genvar i, j, w;
  generate for (i = 0; i < R - 1; i = i + 1) begin : row
    // encoder: SINGLE = x2i ^ x2i-1,  DOUBLE = (x2i+1 ^ x2i) & ~SINGLE,  NEG = x2i+1
    wire ns;
    wire [N:0] sgl, dbl;               // sgl[j], dbl[j]: the copy that feeds selector j
    for (j = 0; j <= N; j = j + 1) begin : enc
      if (j % G == 0) begin : cp
        wire t;
        XOR2  es (.a(xe[2*i+1]), .b(xe[2*i]),   .y(sgl[j]));
        XNOR2 et (.a(xe[2*i+2]), .b(xe[2*i+1]), .y(t));
        NOR2  ed (.a(t), .b(sgl[j]), .y(dbl[j]));
      end else begin : sh
        assign sgl[j] = sgl[j - j % G];
        assign dbl[j] = dbl[j - j % G];
      end
    end
    assign neg[i] = xe[2*i+2];
    INV   en (.a(neg[i]), .y(ns));
    // selector: pp_j = (y_j SINGLE + y_j-1 DOUBLE) ^ NEG,  j = 0 .. N
    wire [N:0] pp;
    for (j = 0; j <= N; j = j + 1) begin : sel
      wire n;
      AOI22 ao (.a(ye[j+1]), .b(sgl[j]), .c(ye[j]), .d(dbl[j]), .y(n));
      XNOR2 xn (.a(n), .b(neg[i]), .y(pp[j]));
    end
    for (w = 0; w < W; w = w + 1) begin : col
      if (w >= 2*i && w <= 2*i + N)       assign rows[i*W + w] = pp[w - 2*i];
      else if (i > 0 && w == 2*i - 2)     assign rows[i*W + w] = neg[i-1];   // NEG of the row above
      // sign-extension trick: row 0 gets s s ~s, rows i > 0 get ~s 1 (bits >= 2N are dropped)
      else if (i == 0 && (w == N + 1 || w == N + 2)) assign rows[w] = neg[0];
      else if (i == 0 && w == N + 3)      assign rows[w] = ns;
      else if (i > 0 && w == 2*i + N + 1) assign rows[i*W + w] = ns;
      else if (i > 0 && w == 2*i + N + 2) assign rows[i*W + w] = 1'b1;
      else                                assign rows[i*W + w] = 1'b0;
    end
  end endgenerate
  // last row: x[N] = x[N+1] = 0, so the digit is x[N-1] and the row is x[N-1] * y at weight N
  generate for (w = 0; w < W; w = w + 1) begin : last
    if (w >= N) begin : pp
      wire t;
      NAND2 g (.a(x[N-1]), .b(y[w-N]), .y(t));
      INV   v (.a(t), .y(rows[(R-1)*W + w]));
    end else if (w == N - 2) begin : ng
      assign rows[(R-1)*W + w] = neg[R-2];
    end else begin : zero
      assign rows[(R-1)*W + w] = 1'b0;
    end
  end endgenerate

  pp_reduce #(.N(N), .R(R)) red (.rows(rows), .p(p));
endmodule
