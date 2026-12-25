// bad_width.sv - DELIBERATELY BROKEN: Verilator -Wall reports WIDTHEXPAND. Fix: make both
// operands 8 bits, by padding b_i with four zeros on the left: a_i + {4'd0, b_i}.
module bad_width (
    input  logic [7:0] a_i,
    input  logic [3:0] b_i,
    output logic [7:0] y_o
);
  assign y_o = a_i + b_i;      // 8 bits + 4 bits: Verilator wants you to say how to widen b_i
endmodule
