// Ripple-carry adder (provided - example and baseline for Part 1)
module rca #(parameter N = 16) (input [N-1:0] a, input [N-1:0] b, input cin,
                                output [N-1:0] s, output cout);
  wire [N:0] c;
  assign c[0] = cin;
  genvar i;
  generate for (i = 0; i < N; i = i + 1) begin : bit_
    fa f (.a(a[i]), .b(b[i]), .c(c[i]), .s(s[i]), .co(c[i+1]));
  end endgenerate
  assign cout = c[N];
endmodule
