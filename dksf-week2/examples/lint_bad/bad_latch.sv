// bad_latch.sv - DELIBERATELY BROKEN: Verilator -Wall reports LATCH. Fix: give y_o a value
// on every path (add an else, or assign a default before the if).
module bad_latch (
    input  logic       en_i,
    input  logic [7:0] d_i,
    output logic [7:0] y_o
);
  always_comb begin
    if (en_i) y_o = d_i;       // when en_i is 0, y_o keeps its old value: a latch
  end
endmodule
