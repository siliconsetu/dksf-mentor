// DKSF Week 1 checker - A1 adder. Do not edit: the auto-grader uses its own copy.
`timescale 1ns/1ps
module tb_adder;
  int pass = 0, fail = 0;
  logic [31:0] st;
  function automatic logic [31:0] rnd();
    st ^= st << 13; st ^= st >> 17; st ^= st << 5; return st;
  endfunction
  task automatic check(input bit ok, input string what);
    if (ok) pass++; else begin fail++; if (fail <= 5) $display("FAIL %s", what); end
  endtask

  logic [3:0]  a4, b4, s4;   logic c4, co4;
  logic [31:0] a32, b32, s32; logic c32, co32;
  adder #(.W(4))  u4  (.a(a4),  .b(b4),  .cin(c4),  .sum(s4),  .cout(co4));
  adder #(.W(32)) u32 (.a(a32), .b(b32), .cin(c32), .sum(s32), .cout(co32));

  task automatic t32(input logic [31:0] x, input logic [31:0] y, input logic c);
    logic [32:0] e;
    a32 = x; b32 = y; c32 = c; #1;
    e = {1'b0, x} + {1'b0, y} + {32'd0, c};
    check({co32, s32} === e, $sformatf("W=32 a=%h b=%h cin=%0d: got cout=%0d sum=%h, expected cout=%0d sum=%h", x, y, c, co32, s32, e[32], e[31:0]));
  endtask

  initial begin
    if (!$value$plusargs("seed=%d", st)) st = 32'd1;
    if (st == 0) st = 32'd1;
    // W=4: every input combination (512 cases)
    for (int i = 0; i < 16; i++)
      for (int j = 0; j < 16; j++)
        for (int c = 0; c < 2; c++) begin
          logic [4:0] e;
          a4 = i[3:0]; b4 = j[3:0]; c4 = c[0]; #1;
          e = {1'b0, a4} + {1'b0, b4} + {4'd0, c4};
          check({co4, s4} === e, $sformatf("W=4 a=%0d b=%0d cin=%0d: got cout=%0d sum=%0d, expected cout=%0d sum=%0d", i, j, c, co4, s4, e[4], e[3:0]));
        end
    // W=32: corner cases
    t32(32'h0, 32'h0, 0); t32(32'hFFFFFFFF, 32'h1, 0); t32(32'hFFFFFFFF, 32'h0, 1);
    t32(32'hFFFFFFFF, 32'hFFFFFFFF, 1); t32(32'h7FFFFFFF, 32'h1, 0); t32(32'h80000000, 32'h80000000, 0);
    // W=32: 1,000 random cases
    for (int k = 0; k < 1000; k++) t32(rnd(), rnd(), rnd() & 1);
    $display("RESULT adder passed=%0d total=%0d", pass, pass + fail);
    $finish;
  end
endmodule
