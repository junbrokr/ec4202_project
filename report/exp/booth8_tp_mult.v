// EXPERIMENT ONLY (not submitted): booth8 with a 3Y adder that has no constant-gated bit 0
//   unsigned N x N, any N >= 4.
//   Not covered in class - design it yourself:
//     look at 4 bits of x per row (3 new bits + 1 overlapping bit) -> digits {0, +-Y, +-2Y, +-3Y, +-4Y}
//     4Y is a shift, but 3Y = Y + 2Y needs an adder (use your ks, any width)
//     design the encoder, the selector, the rows, and the sign extension;
//     x is unsigned: add enough zero bits above x[N-1].
//   Build R partial-product rows of 2N bits and add them with pp_reduce
//   (see array_mult.v:  row r = rows[r*2N +: 2N],  unused bits = 1'b0).
module booth8_tp_mult #(parameter N = 8)
  (input [N-1:0] x, input [N-1:0] y, output [2*N-1:0] p);
  localparam W = 2 * N;
  localparam R = (N + 3) / 3;   // ceil((N+1)/3) digits: top digit sees x[3R-1] = 0, so it is never negative
  wire [R*W-1:0] rows;

  wire [3*R:0]   xe = {{(3*R-N){1'b0}}, x, 1'b0};   // xe[k+1] = x[k],  x[-1] = 0,  x[k >= N] = 0
  wire [N+3:0]   ye = {2'b0, y, 2'b0};              // ye[j+2] = y[j],  y[-2] = y[-1] = y[N] = y[N+1] = 0
  wire [N+1:0]   y3;                                // 3Y = Y + 2Y
  wire [R-1:0]   neg;
  // experiment: bit 0 of Y + 2Y is y0 with no carry, so 3Y >> 1 = (Y >> 1) + Y.
  // Dropping that bit removes the constant-gated P1*G0 input that makes the booth8 static path false.
  assign y3[0] = y[0];
  ks #(.N(N)) t3 (.a({1'b0, y[N-1:1]}), .b(y), .cin(1'b0), .s(y3[N:1]), .cout(y3[N+1]));
  genvar i, j, w;
  generate for (i = 0; i < R; i = i + 1) begin : row
    // encoder on (x3 x2 x1 x0) = (x3i+2, x3i+1, x3i, x3i-1),  digit = -4 x3 + 2 x2 + x1 + x0
    //   |digit| = 2a + b + c  with a = x2^x3, b = x1^x3, c = x0^x3;  e = b^c = x1^x0
    //   ONE = ~a e,  THREE = a e,  TWO = ~e (x2^x1),  FOUR = ~e a ~(x2^x1),  NEG = x3
    wire a, an, e, en, d, dn, one, two, thr, four, ns;
    XOR2  ea (.a(xe[3*i+2]), .b(xe[3*i+3]), .y(a));
    XNOR2 eb (.a(xe[3*i+2]), .b(xe[3*i+3]), .y(an));
    XOR2  ec (.a(xe[3*i+1]), .b(xe[3*i]),   .y(e));
    XNOR2 ed (.a(xe[3*i+1]), .b(xe[3*i]),   .y(en));
    XOR2  ef (.a(xe[3*i+2]), .b(xe[3*i+1]), .y(d));
    XNOR2 eg (.a(xe[3*i+2]), .b(xe[3*i+1]), .y(dn));
    NOR2  o1 (.a(a),  .b(en), .y(one));
    NOR2  o2 (.a(e),  .b(dn), .y(two));
    NOR2  o3 (.a(an), .b(en), .y(thr));
    NOR3  o4 (.a(e),  .b(an), .c(d), .y(four));
    assign neg[i] = xe[3*i+3];
    INV   es (.a(neg[i]), .y(ns));
    // selector: pp_j = (y_j ONE + y_j-1 TWO + 3y_j THREE + y_j-2 FOUR) ^ NEG,  j = 0 .. N+1
    wire [N+1:0] pp;
    for (j = 0; j <= N + 1; j = j + 1) begin : sel
      wire n1, n2, m;
      AOI22 s1 (.a(ye[j+2]), .b(one), .c(ye[j+1]), .d(two),  .y(n1));
      AOI22 s2 (.a(y3[j]),   .b(thr), .c(ye[j]),   .d(four), .y(n2));
      NAND2 s3 (.a(n1), .b(n2), .y(m));
      XOR2  s4 (.a(m), .b(neg[i]), .y(pp[j]));
    end
    // row i: pp at weight 3i;  NEG of row i-1 at weight 3i-3;
    // sign-extension trick (rows 3 bits apart): row 0 gets s s s ~s, rows i > 0 get ~s 1 1 (bits >= 2N dropped)
    for (w = 0; w < W; w = w + 1) begin : col
      if (w >= 3*i && w <= 3*i + N + 1)   assign rows[i*W + w] = pp[w - 3*i];
      else if (i > 0 && w == 3*i - 3)     assign rows[i*W + w] = neg[i-1];
      else if (i == 0 && w >= N + 2 && w <= N + 4) assign rows[w] = neg[0];
      else if (i == 0 && w == N + 5)      assign rows[w] = ns;
      else if (i > 0 && w == 3*i + N + 2) assign rows[i*W + w] = ns;
      else if (i > 0 && (w == 3*i + N + 3 || w == 3*i + N + 4)) assign rows[i*W + w] = 1'b1;
      else                                assign rows[i*W + w] = 1'b0;
    end
  end endgenerate

  pp_reduce #(.N(N), .R(R)) red (.rows(rows), .p(p));
endmodule
