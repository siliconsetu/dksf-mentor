// -----------------------------------------------------------------------------
// A1 adder: W-bit adder with carry in and carry out.
// Spec: {cout, sum} = a + b + cin, for every input, for any W >= 1.
// STARTER CODE: this compiles, but it hides a bug. Find it with the checker,
// log it in DEBUG.md, then fix it.
// -----------------------------------------------------------------------------
module adder #(parameter int W = 4) (
  input  logic [W-1:0] a,
  input  logic [W-1:0] b,
  input  logic         cin,
  output logic [W-1:0] sum,
  output logic         cout
);
  logic [W-1:0] full;
  assign full = a + b + cin;
  assign sum  = full;
  assign cout = full[W-1];
endmodule
