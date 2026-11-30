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

  // TODO

  pp_reduce #(.N(N), .R(R)) red (.rows(rows), .p(p));
endmodule
