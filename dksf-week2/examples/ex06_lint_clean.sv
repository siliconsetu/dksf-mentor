// =============================================================================
// ex06_lint_clean.sv - SystemVerilog example 6: code that Verilator -Wall accepts
// DKSF Week 2. Lint is worth 10 points, and the chip refuses a block that has any warning.
//     python examples/run_examples.py ex06
//     python examples/run_examples.py --lint-bad     (see each warning below, for real)
// =============================================================================
//
// LINT is a tool reading your code for mistakes that still compile. Verilator -Wall is strict.
// The four warnings students meet most in Week 2, each with a broken file in examples/lint_bad/:
//
//   WIDTH...       the two sides of = (or of +, <, ...) have different widths
//                  (WIDTHEXPAND when one is narrower, WIDTHTRUNC when bits would be cut off).
//                  bad:  8-bit a + 4-bit b                  good: a + {4'd0, b}
//                  Give constants a width too: 8'd1, not 1 (a bare 1 is 32 bits).
//   LATCH          an always_comb leaves an output unassigned on some path, so the hardware would
//                  have to remember it. Give it a value on every path, or a default first.
//   CASEINCOMPLETE a case that does not cover every value and has no default:.
//   UNUSEDSIGNAL   an input or signal, or some of its bits, is never read. If that is on purpose,
//                  say so with the _unused idiom at the end of this file. Never switch the warning
//                  off: the chip's lint would still see it.
//
// The block: pick a channel. req_i[2] wins over req_i[1], which wins over req_i[0].
// grant_o says which won (one-hot), and value_o is the winner's 8-bit value.

module ex06_lint_clean (
    input  logic [2:0] req_i,
    input  logic [7:0] v0_i,
    input  logic [7:0] v1_i,
    input  logic [7:0] v2_i,
    input  logic [7:0] spare_i,          // a port the chip makes us have, but this block ignores
    output logic [2:0] grant_o,
    output logic [7:0] value_o
);

  always_comb begin
    // Defaults first: every output has a value even if no branch below runs. No latch.
    grant_o = 3'b000;
    value_o = 8'd0;
    if (req_i[2]) begin
      grant_o = 3'b100;
      value_o = v2_i;
    end else if (req_i[1]) begin
      grant_o = 3'b010;
      value_o = v1_i;
    end else if (req_i[0]) begin
      grant_o = 3'b001;
      value_o = v0_i;
    end
  end

  // The _unused idiom. & reduces everything inside the braces to one bit; nothing reads _unused,
  // and Verilator knows the name _unused means "not read, on purpose". The 1'b0 keeps the
  // expression valid even if the list shrinks. Your imm_gen.sv uses this for insn_i[6:0].
  logic _unused;
  assign _unused = &{1'b0, spare_i};

endmodule
