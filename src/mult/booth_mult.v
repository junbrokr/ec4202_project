// Part 2 - Radix-4 Booth multiplier, sign-extension trick           (implement here)
//   unsigned N x N, N is even.
//   Same rows as booth_naive_mult, but use the sign-extension trick of lecture 15, slides 29-30:
//     row 0: s s ~s above the row;  rows i > 0: ~s and a constant 1 above the row.
//   Constants (1'b0, 1'b1) cost nothing in this cell library.
//   Build R partial-product rows of 2N bits and add them with pp_reduce
//   (see array_mult.v:  row r = rows[r*2N +: 2N],  unused bits = 1'b0).
module booth_mult #(parameter N = 8)
  (input [N-1:0] x, input [N-1:0] y, output [2*N-1:0] p);
  localparam W = 2 * N;
  localparam R = N / 2 + 1;
  wire [R*W-1:0] rows;

  // TODO

  pp_reduce #(.N(N), .R(R)) red (.rows(rows), .p(p));
endmodule
