// DKSF Week 1 checker - A3 tank_level. Do not edit.
`timescale 1ns/1ps
module tb_tank_level;
  import tank_pkg::*;
  int pass = 0, fail = 0;
  task automatic check(input bit ok, input string what);
    if (ok) pass++; else begin fail++; if (fail <= 5) $display("FAIL %s", what); end
  endtask
  logic [3:0] level, led, eled; logic ok, pump, flt, epump, eflt;
  tank_state_e state, es;
  tank_level dut (.level(level), .sensor_ok(ok), .state(state), .led(led), .pump_on(pump), .fault(flt));
  initial begin
    for (int k = 0; k < 2; k++)
      for (int i = 0; i < 16; i++) begin
        ok = k[0]; level = i[3:0]; #1;
        if (!ok)          begin es = EMPTY; eled = 4'b1010; epump = 0; eflt = 1; end
        else if (i <= 2)  begin es = EMPTY; eled = 4'b0001; epump = 1; eflt = 0; end
        else if (i <= 6)  begin es = LOW;   eled = 4'b0011; epump = 0; eflt = 0; end
        else if (i <= 11) begin es = HALF;  eled = 4'b0111; epump = 0; eflt = 0; end
        else              begin es = FULL;  eled = 4'b1111; epump = 0; eflt = 0; end
        check(state === es, $sformatf("sensor_ok=%0d level=%0d: state=%0d, expected %0d", ok, i, state, es));
        check(led === eled, $sformatf("sensor_ok=%0d level=%0d: led=%b, expected %b", ok, i, led, eled));
        check(pump === epump, $sformatf("sensor_ok=%0d level=%0d: pump_on=%0d, expected %0d", ok, i, pump, epump));
        check(flt === eflt, $sformatf("sensor_ok=%0d level=%0d: fault=%0d, expected %0d", ok, i, flt, eflt));
      end
    $display("RESULT tank_level passed=%0d total=%0d", pass, pass + fail);
    $finish;
  end
endmodule
