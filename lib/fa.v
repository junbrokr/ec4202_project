// Full adder and half adder built from library cells (provided - do not modify)
//   fa: s = a ^ b ^ c,  co = majority(a, b, c).  Input c is the fast input
//       (it drives the MAJI c pin, g = 2): connect the late-arriving carry to c.
module fa (input a, input b, input c, output s, output co);
  wire p, con;
  XOR2 x1 (.a(a), .b(b), .y(p));
  XOR2 x2 (.a(p), .b(c), .y(s));
  MAJI m  (.a(a), .b(b), .c(c), .y(con));
  INV  v  (.a(con), .y(co));
endmodule

module ha (input a, input b, output s, output co);
  wire n;
  XOR2  x (.a(a), .b(b), .y(s));
  NAND2 g (.a(a), .b(b), .y(n));
  INV   v (.a(n), .y(co));
endmodule
