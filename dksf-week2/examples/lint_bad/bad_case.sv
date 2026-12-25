// bad_case.sv - DELIBERATELY BROKEN: Verilator -Wall reports CASEINCOMPLETE (and LATCH).
// Fix: add  default: y_o = 8'd0;  to the case.
module bad_case (
    input  logic [1:0] sel_i,
    output logic [7:0] y_o
);
  always_comb begin
    case (sel_i)
      2'd0: y_o = 8'd1;
      2'd1: y_o = 8'd2;
      2'd2: y_o = 8'd4;        // 2'd3 is missing, and there is no default
    endcase
  end
endmodule
