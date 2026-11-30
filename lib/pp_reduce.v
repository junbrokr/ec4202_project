// Partial-product reduction (provided - do not modify)
//   rows : R rows of 2N bits, row r = rows[r*2N +: 2N]  (unused bits: 1'b0)
//   p    : sum of all rows (mod 2^2N)
// A carry-save (3:2) tree, as in lecture 15: at each level, every group of three rows
// becomes two rows (sum, carry) through one row of full adders, so the number of rows
// goes 16 -> 11 -> 8 -> 6 -> 4 -> 3 -> 2.  The last two rows are added by your Part 1
// Kogge-Stone adder `ks`.  Constant inputs (1'b0 / 1'b1) are simplified automatically
// by the cell library, so padding the rows with 1'b0 costs nothing.
module pp_reduce #(parameter N = 8, parameter R = 8) (input [R*2*N-1:0] rows, output [2*N-1:0] p);
  localparam W = 2 * N;
  // number of rows after l levels
  function integer nr(input integer l);
    integer k, r;
    begin r = R; for (k = 0; k < l; k = k + 1) r = 2 * (r / 3) + r % 3; nr = r; end
  endfunction
  // number of levels until two rows are left
  function integer nlev(input integer dummy);
    integer k, r;
    begin r = R; k = 0; while (r > 2) begin r = 2 * (r / 3) + r % 3; k = k + 1; end nlev = k; end
  endfunction
  localparam NL = nlev(0);
  wire [W-1:0] V [0:(NL+1)*R-1];          // V[l*R + r] = row r at level l
  genvar l, t, w, r;
  generate for (r = 0; r < R; r = r + 1) begin : in_
    assign V[r] = rows[r*W +: W];
  end endgenerate
  generate for (l = 0; l < NL; l = l + 1) begin : lv
    for (t = 0; t < nr(l) / 3; t = t + 1) begin : csa          // three rows -> two rows
      wire [W-1:0] c;
      for (w = 0; w < W; w = w + 1) begin : col
        fa f (.a(V[l*R + 3*t][w]), .b(V[l*R + 3*t + 1][w]), .c(V[l*R + 3*t + 2][w]),
              .s(V[(l+1)*R + 2*t][w]), .co(c[w]));
      end
      assign V[(l+1)*R + 2*t + 1] = {c[W-2:0], 1'b0};          // carries have weight +1
    end
    for (r = 0; r < nr(l) % 3; r = r + 1) begin : pass          // leftover rows pass through
      assign V[(l+1)*R + 2*(nr(l) / 3) + r] = V[l*R + 3*(nr(l) / 3) + r];
    end
  end endgenerate
  wire co;
  ks #(.N(W)) cpa (.a(V[NL*R]), .b(V[NL*R + 1]), .cin(1'b0), .s(p), .cout(co));
endmodule
