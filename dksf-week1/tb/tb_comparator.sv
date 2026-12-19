// DKSF Week 1 checker - A2 comparator. Do not edit.
`timescale 1ns/1ps
module tb_comparator;
  int pass = 0, fail = 0;
  task automatic check(input bit ok, input string what);
    if (ok) pass++; else begin fail++; if (fail <= 5) $display("FAIL %s", what); end
  endtask
  logic [3:0] a, b; logic sg, lt, eq, gt, elt, eeq, egt;
  comparator #(.W(4)) dut (.a(a), .b(b), .is_signed(sg), .lt(lt), .eq(eq), .gt(gt));
  initial begin
    // every input combination, unsigned and signed (512 cases)
    for (int s = 0; s < 2; s++)
      for (int i = 0; i < 16; i++)
        for (int j = 0; j < 16; j++) begin
          int x, y;
          sg = s[0]; a = i[3:0]; b = j[3:0]; #1;
          x = (s && i > 7) ? i - 16 : i;
          y = (s && j > 7) ? j - 16 : j;
          elt = x < y; eeq = x == y; egt = x > y;
          check({lt, eq, gt} === {elt, eeq, egt},
                $sformatf("is_signed=%0d a=%b (%0d) b=%b (%0d): got lt=%0d eq=%0d gt=%0d, expected lt=%0d eq=%0d gt=%0d", s, a, x, b, y, lt, eq, gt, elt, eeq, egt));
        end
    $display("RESULT comparator passed=%0d total=%0d", pass, pass + fail);
    $finish;
  end
endmodule
