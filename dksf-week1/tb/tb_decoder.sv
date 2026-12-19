// DKSF Week 1 checker - A2 decoder. Do not edit.
`timescale 1ns/1ps
module tb_decoder;
  int pass = 0, fail = 0;
  logic [31:0] st;
  function automatic logic [31:0] rnd();
    st ^= st << 13; st ^= st >> 17; st ^= st << 5; return st;
  endfunction
  task automatic check(input bit ok, input string what);
    if (ok) pass++; else begin fail++; if (fail <= 5) $display("FAIL %s", what); end
  endtask
  logic en; logic [2:0] a; logic [7:0] y, e;
  decoder dut (.en(en), .a(a), .y(y));
  initial begin
    if (!$value$plusargs("seed=%d", st)) st = 32'd1;
    if (st == 0) st = 32'd1;
    // every input, enabled then disabled, so a held (latched) value is caught
    for (int i = 0; i < 8; i++) begin
      en = 1; a = i[2:0]; #1; e = 8'b1 << i;
      check(y === e, $sformatf("en=1 a=%0d: got y=%b, expected %b", a, y, e));
      en = 0; #1;
      check(y === 8'b0, $sformatf("en=0 (after a=%0d): got y=%b, expected 00000000", a, y));
    end
    for (int k = 0; k < 1000; k++) begin
      en = rnd() & 1; a = rnd(); #1;
      e = en ? (8'b1 << a) : 8'b0;
      check(y === e, $sformatf("en=%0d a=%0d: got y=%b, expected %b", en, a, y, e));
    end
    $display("RESULT decoder passed=%0d total=%0d", pass, pass + fail);
    $finish;
  end
endmodule
