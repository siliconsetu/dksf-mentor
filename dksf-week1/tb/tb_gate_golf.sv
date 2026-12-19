// DKSF Week 1 checker - A4 Gate Golf (function only; the script counts gates). Do not edit.
`timescale 1ns/1ps
module tb_gate_golf;
  int pass = 0, fail = 0;
  task automatic check(input bit ok, input string what);
    if (ok) pass++; else begin fail++; if (fail <= 5) $display("FAIL %s", what); end
  endtask
  logic a, b, c, x, m, s, co;
  xor_n  ux (.a(a), .b(b), .y(x));
  mux2_n um (.d0(a), .d1(b), .s(c), .y(m));
  fa_n   uf (.a(a), .b(b), .cin(c), .sum(s), .cout(co));
  initial begin
    for (int i = 0; i < 8; i++) begin
      {a, b, c} = i[2:0]; #1;
      check(x === (a ^ b), $sformatf("xor_n a=%0d b=%0d: y=%b", a, b, x));
      check(m === (c ? b : a), $sformatf("mux2_n d0=%0d d1=%0d s=%0d: y=%b", a, b, c, m));
      check({co, s} === ({1'b0, a} + {1'b0, b} + {1'b0, c}), $sformatf("fa_n a=%0d b=%0d cin=%0d: cout=%b sum=%b", a, b, c, co, s));
    end
    $display("RESULT gate_golf passed=%0d total=%0d", pass, pass + fail);
    $finish;
  end
endmodule
