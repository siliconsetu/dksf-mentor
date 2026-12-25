// tb_ex06.sv - testbench for example 6
`timescale 1ns/1ps
module tb_ex06;
  logic [2:0] req, grant;
  logic [7:0] value;
  int         errors = 0;

  ex06_lint_clean dut (.req_i(req), .v0_i(8'd10), .v1_i(8'd11), .v2_i(8'd12), .spare_i(8'd0),
                       .grant_o(grant), .value_o(value));

  task automatic check(input logic [2:0] g, input logic [7:0] v, input string what);
    #1;
    if (grant !== g || value !== v) begin
      errors++;
      $display("FAIL %s: grant %b value %0d", what, grant, value);
    end
  endtask

  initial begin
    req = 3'b000; check(3'b000, 8'd0,  "no request");
    req = 3'b001; check(3'b001, 8'd10, "only 0");
    req = 3'b011; check(3'b010, 8'd11, "1 beats 0");
    req = 3'b111; check(3'b100, 8'd12, "2 beats all");
    if (errors == 0) $display("PASS ex06");
    else             $display("FAIL ex06: %0d errors", errors);
    $finish;
  end
endmodule
