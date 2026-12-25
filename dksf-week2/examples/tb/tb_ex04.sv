// tb_ex04.sv - testbench for example 4
`timescale 1ns/1ps
module tb_ex04;
  logic [15:0] rgb565, off16;
  logic [7:0]  off, radio, data;
  logic [23:0] rgb888;
  int          errors = 0;

  ex04_bits dut (.rgb565_i(rgb565), .offset_i(off), .radio_i(radio), .rgb888_o(rgb888),
                 .offset16_o(off16), .data_o(data));

  task automatic check(input logic [23:0] got, input logic [23:0] expected, input string what);
    if (got !== expected) begin
      errors++;
      $display("FAIL %s: got %h, expected %h", what, got, expected);
    end
  endtask

  initial begin
    rgb565 = 16'hFFFF; off = 8'd5;  radio = 8'b1101_1010; #1;    // data d7..d0 = 1010 1011 = AB
    check(rgb888, 24'hFFFFFF, "white stays white");
    check({8'd0, off16}, 24'h000005, "+5 widened");
    check({16'd0, data}, 24'h0000AB, "radio byte unscrambled");
    rgb565 = 16'hF800; off = 8'hFB; #1;                          // pure red; -5
    check(rgb888, 24'hFF0000, "pure red");
    check({8'd0, off16}, 24'h00FFFB, "-5 widened stays -5");
    if (errors == 0) $display("PASS ex04");
    else             $display("FAIL ex04: %0d errors", errors);
    $finish;
  end
endmodule
