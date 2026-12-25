// tb_ex02.sv - testbench for example 2
`timescale 1ns/1ps
module tb_ex02;
  import ex_pkg::*;
  fan_mode_e  mode;
  logic [7:0] temp, speed;
  int         errors = 0;

  ex02_always_case dut (.mode_i(mode), .temp_i(temp), .speed_o(speed));

  task automatic check(input logic [7:0] expected, input string what);
    #1;
    if (speed !== expected) begin
      errors++;
      $display("FAIL %s: speed %0d, expected %0d", what, speed, expected);
    end
  endtask

  initial begin
    mode = FAN_OFF;  temp = 8'd30; check(8'd0,   "off");
    mode = FAN_LOW;  temp = 8'd30; check(8'd80,  "low");
    mode = FAN_HIGH; temp = 8'd30; check(8'd255, "high");
    mode = FAN_AUTO; temp = 8'd39; check(8'd80,  "auto at 39");
    mode = FAN_AUTO; temp = 8'd40; check(8'd255, "auto at 40 (the limit)");
    if (errors == 0) $display("PASS ex02");
    else             $display("FAIL ex02: %0d errors", errors);
    $finish;
  end
endmodule
