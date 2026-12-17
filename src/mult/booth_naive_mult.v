// Part 2 - Radix-4 Booth multiplier, naive sign extension           (implement here)
//   unsigned N x N, N is even.
//   Booth rows i = 0 .. N/2-1 from (x[2i+1], x[2i], x[2i-1]), x[-1] = 0  ->  {0, +-Y, +-2Y}
//     encoder : SINGLE, DOUBLE, NEG (one per row)
//     selector: pp_j = (y_j SINGLE + y_(j-1) DOUBLE) xor NEG,  j = 0 .. N   (one per bit)
//     row i   : pp_j at weight 2i + j;  NEG_i is added at weight 2i (put it in row i+1)
//     sign extension: copy the sign (= NEG) into every bit above the row, up to bit 2N-1
//   Last row (i = N/2): x is unsigned -> x[N] = x[N+1] = 0, so this row is x[N-1] * y.
//   Lecture 15, slides 25-28.
//   Build R partial-product rows of 2N bits and add them with pp_reduce
//   (see array_mult.v:  row r = rows[r*2N +: 2N],  unused bits = 1'b0).
module booth_naive_mult #(parameter N = 8)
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
    wire sgl, dbl, t;
    XOR2  es (.a(xe[2*i+1]), .b(xe[2*i]),   .y(sgl));
    XNOR2 et (.a(xe[2*i+2]), .b(xe[2*i+1]), .y(t));
    NOR2  ed (.a(t), .b(sgl), .y(dbl));
    assign neg[i] = xe[2*i+2];
    // selector: pp_j = (y_j SINGLE + y_j-1 DOUBLE) ^ NEG,  j = 0 .. N
    wire [N:0] pp;
    for (j = 0; j <= N; j = j + 1) begin : sel
      wire n;
      AOI22 ao (.a(ye[j+1]), .b(sgl), .c(ye[j]), .d(dbl), .y(n));
      XNOR2 xn (.a(n), .b(neg[i]), .y(pp[j]));
    end
    for (w = 0; w < W; w = w + 1) begin : col
      if (w >= 2*i && w <= 2*i + N)       assign rows[i*W + w] = pp[w - 2*i];
      else if (i > 0 && w == 2*i - 2)     assign rows[i*W + w] = neg[i-1];   // NEG of the row above
      else if (w > 2*i + N)               assign rows[i*W + w] = neg[i];     // copy the sign up to 2N-1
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
