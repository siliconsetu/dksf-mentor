// tb_ex01.sv - testbench for example 1. A TESTBENCH is not hardware: it is a program that drives
// the block's inputs, waits, and checks the outputs. Your Week 2 checker works the same way.
`timescale 1ns/1ps                   // #1 below means wait 1 ns
module tb_ex01;
  logic [3:0] doors;
  logic       armed, any_open, all_closed;
  logic [3:0] mask;
  int         errors = 0;

  // Make one copy (an INSTANCE) of the block, called dut ("device under test"), and connect each
  // port .name(signal) to a testbench signal.
  ex01_module_assign dut (.doors_i(doors), .armed_i(armed), .any_open_o(any_open),
                         .all_closed_o(all_closed), .open_mask_o(mask));

  // A task is a reusable piece of testbench code. === compares exactly, X and Z included.
  task automatic check(input logic [5:0] got, input logic [5:0] expected, input string what);
    if (got !== expected) begin
      errors++;
      $display("FAIL %s: got %b, expected %b", what, got, expected);
    end
  endtask

  // "initial" runs once, from time 0, line by line: this is where the test happens.
  initial begin
    doors = 4'b0000; armed = 1'b1; #1;                 // 4'b0000 = 4-bit binary constant
    check({any_open, all_closed, mask}, 6'b01_0000, "all closed, armed");
    doors = 4'b0100; armed = 1'b1; #1;
    check({any_open, all_closed, mask}, 6'b10_0100, "door 2 open, armed");
    doors = 4'b0100; armed = 1'b0; #1;
    check({any_open, all_closed, mask}, 6'b10_0000, "door 2 open, disarmed");
    doors = 4'b1111; armed = 1'b1; #1;
    check({any_open, all_closed, mask}, 6'b10_1111, "all open, armed");
    if (errors == 0) $display("PASS ex01");
    else             $display("FAIL ex01: %0d errors", errors);
    $finish;
  end
endmodule
