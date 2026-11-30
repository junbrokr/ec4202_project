// Unsigned array multiplier (provided - reference for Part 2)
//   partial product row i = x[i] * y, shifted left by i:  bit w = x[i] & y[w-i]
//   AND = NAND2 + INV.  All rows are summed by pp_reduce (carry-save tree + ks).
module array_mult #(parameter N = 8)
  (input [N-1:0] x, input [N-1:0] y, output [2*N-1:0] p);
  localparam W = 2 * N;
  wire [N*W-1:0] rows;
  genvar i, w;
  generate for (i = 0; i < N; i = i + 1) begin : row
    for (w = 0; w < W; w = w + 1) begin : col
      if (w >= i && w < i + N) begin : pp
        wire t;
        NAND2 g (.a(x[i]), .b(y[w-i]), .y(t));
        INV   v (.a(t), .y(rows[i*W + w]));
      end else begin : zero
        assign rows[i*W + w] = 1'b0;
      end
    end
  end endgenerate
  pp_reduce #(.N(N), .R(N)) red (.rows(rows), .p(p));
endmodule
