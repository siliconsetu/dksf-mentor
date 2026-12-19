// DKSF Week 1 checker - A2 mux4. Do not edit.
`timescale 1ns/1ps
module tb_mux4;
  int pass = 0, fail = 0;
  logic [31:0] st;
  function automatic logic [31:0] rnd();
    st ^= st << 13; st ^= st >> 17; st ^= st << 5; return st;
  endfunction
  task automatic check(input bit ok, input string what);
    if (ok) pass++; else begin fail++; if (fail <= 5) $display("FAIL %s", what); end
  endtask
  logic [7:0] d0, d1, d2, d3, y, e; logic [1:0] sel;
  mux4 #(.W(8)) dut (.d0(d0), .d1(d1), .d2(d2), .d3(d3), .sel(sel), .y(y));
  initial begin
    if (!$value$plusargs("seed=%d", st)) st = 32'd1;
    if (st == 0) st = 32'd1;
    for (int k = 0; k < 1000; k++) begin
      d0 = rnd(); d1 = rnd(); d2 = rnd(); d3 = rnd(); sel = (k < 4) ? k[1:0] : rnd();
      #1;
      case (sel) 2'd0: e = d0; 2'd1: e = d1; 2'd2: e = d2; default: e = d3; endcase
      check(y === e, $sformatf("sel=%0d d0=%h d1=%h d2=%h d3=%h: got y=%h, expected %h", sel, d0, d1, d2, d3, y, e));
    end
    $display("RESULT mux4 passed=%0d total=%0d", pass, pass + fail);
    $finish;
  end
endmodule
