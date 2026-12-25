// tb_ex03.sv - testbench for example 3
`timescale 1ns/1ps
module tb_ex03;
  logic [15:0] raw, reply;
  logic        valid;
  logic [2:0]  channel;
  logic [11:0] reading;
  int          errors = 0;

  ex03_struct dut (.raw_i(raw), .valid_o(valid), .channel_o(channel), .reading_o(reading),
                   .reply_o(reply));

  initial begin
    // 16'hB0C8 = 1011 0000 1100 1000: valid 1, channel 011 = 3, reading 0000 1100 1000 = 200
    raw = 16'hB0C8; #1;
    if (valid !== 1'b1 || channel !== 3'd3 || reading !== 12'd200) begin
      errors++;
      $display("FAIL unpack: valid %b channel %0d reading %0d", valid, channel, reading);
    end
    // reply: valid 1, channel 111, reading 100 = 0000 0110 0100 -> 1111 0000 0110 0100 = F064
    if (reply !== 16'hF064) begin
      errors++;
      $display("FAIL pack: reply %h, expected F064", reply);
    end
    if (errors == 0) $display("PASS ex03");
    else             $display("FAIL ex03: %0d errors", errors);
    $finish;
  end
endmodule
