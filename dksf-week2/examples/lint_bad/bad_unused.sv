// bad_unused.sv - DELIBERATELY BROKEN: Verilator -Wall reports UNUSEDSIGNAL for a_i[7:4].
// Fix: if ignoring them is right, add   logic _unused;  assign _unused = &{1'b0, a_i[7:4]};
module bad_unused (
    input  logic [7:0] a_i,
    output logic [3:0] y_o
);
  assign y_o = a_i[3:0];       // a_i[7:4] is never read
endmodule
