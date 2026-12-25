// tb_ex05.sv - testbench for example 5
`timescale 1ns/1ps
module tb_ex05;
  logic [7:0] t1, t2, n, hl, ha, sc;
  logic       cu, cs;
  int         errors = 0;

  ex05_signed dut (.t1_i(t1), .t2_i(t2), .n_i(n), .colder_u_o(cu), .colder_s_o(cs),
                   .half_logical_o(hl), .half_arith_o(ha), .scaled_o(sc));

  task automatic check(input logic [7:0] got, input logic [7:0] expected, input string what);
    if (got !== expected) begin
      errors++;
      $display("FAIL %s: got %b, expected %b", what, got, expected);
    end
  endtask

  initial begin
    t1 = -8'sd10; t2 = 8'sd20; n = 8'd1; #1;     // -8'sd10: a signed decimal constant, = 1111 0110
    check({7'd0, cu}, 8'd0, "unsigned: is 246 < 20? no");
    check({7'd0, cs}, 8'd1, "signed: is -10 < +20? yes");
    check(hl, 8'b0111_1011, "-10 >> 1 = +123 (zeros in)");
    check(ha, 8'b1111_1011, "-10 >>> 1 = -5 (sign in)");
    check(sc, 8'b1110_1100, "-10 << 1 = -20");
    t1 = 8'sd20; t2 = -8'sd10; n = 8'd9; #1;     // 9 = 0000 1001: low 3 bits are 1
    check({7'd0, cu}, 8'd1, "unsigned: is 20 < 246? yes");
    check({7'd0, cs}, 8'd0, "signed: is +20 < -10? no");
    check(ha, 8'd10, "+20 >>> 1 = +10");
    check(sc, 8'd40, "shift by 9 uses only n[2:0] = 1");
    if (errors == 0) $display("PASS ex05");
    else             $display("FAIL ex05: %0d errors", errors);
    $finish;
  end
endmodule
