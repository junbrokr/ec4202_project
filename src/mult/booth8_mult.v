// Part 2 - Radix-8 Booth multiplier           (implement here)
//   unsigned N x N, any N >= 4.
//   Not covered in class - design it yourself:
//     look at 4 bits of x per row (3 new bits + 1 overlapping bit) -> digits {0, +-Y, +-2Y, +-3Y, +-4Y}
//     4Y is a shift, but 3Y = Y + 2Y needs an adder (use your ks, any width)
//     design the encoder, the selector, the rows, and the sign extension;
//     x is unsigned: add enough zero bits above x[N-1].
//   Build R partial-product rows of 2N bits and add them with pp_reduce
//   (see array_mult.v:  row r = rows[r*2N +: 2N],  unused bits = 1'b0).
module booth8_mult #(parameter N = 8)
  (input [N-1:0] x, input [N-1:0] y, output [2*N-1:0] p);
  localparam W = 2 * N;
  localparam R = 1  /* TODO: number of rows */;
  wire [R*W-1:0] rows;

  // TODO

  pp_reduce #(.N(N), .R(R)) red (.rows(rows), .p(p));
endmodule
