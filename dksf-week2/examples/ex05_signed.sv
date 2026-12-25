// =============================================================================
// ex05_signed.sv - SystemVerilog example 5: signed and unsigned, and the three shifts
// DKSF Week 2. The most common Week 2 bugs live here. Read every comment.
//     python examples/run_examples.py ex05
// =============================================================================
//
// A weather station sends temperatures as 8-bit two's-complement numbers, -128..127 degrees:
//    0001 0100 = +20        1111 0110 = -10        1000 0000 = -128
// The same 8 bits can also be read as UNSIGNED, 0..255: then 1111 0110 is 246, not -10.
// The bits do not know which reading you mean. YOU choose, and SystemVerilog has rules.
//
// RULE 1: a "logic" signal is UNSIGNED. a < b on two logic signals compares them as 0..255.
// RULE 2: $signed(x) says "read these bits as two's complement". It changes no bits.
// RULE 3: an expression is signed only if EVERY operand in it is signed. Mix one unsigned operand
//         in, and the whole comparison goes back to unsigned, without any warning.
//
// Shifts by n places:
//    x << n    left, zeros come in on the right          (doubles, for small values)
//    x >> n    LOGICAL right: zeros come in on the left    (halves an UNSIGNED value)
//    x >>> n   ARITHMETIC right: copies of the top bit come in on the left (halves a SIGNED value)
//              but only when x is signed! On an unsigned x, >>> fills with zeros, just like >>.
//    -10 = 1111 0110:   >> 1 gives 0111 1011 = +123 (wrong)   $signed >>> 1 gives 1111 1011 = -5

module ex05_signed (
    input  logic [7:0] t1_i,              // two temperatures
    input  logic [7:0] t2_i,
    input  logic [7:0] n_i,               // a shift amount; only n_i[2:0] (0..7) is used
    output logic       colder_u_o,        // t1 < t2, read as unsigned (wrong for temperatures)
    output logic       colder_s_o,        // t1 < t2, read as signed (right for temperatures)
    output logic [7:0] half_logical_o,    // t1 >> 1
    output logic [7:0] half_arith_o,      // t1 halved, keeping its sign
    output logic [7:0] scaled_o           // t1 shifted left by n_i[2:0]
);

  // Unsigned compare: -10 (246) < +20 (20)? 246 < 20 is false. Wrong answer for temperatures.
  assign colder_u_o = t1_i < t2_i;

  // Signed compare: both operands wrapped in $signed, so the comparison is signed (RULE 3).
  // -10 < +20 is true.
  assign colder_s_o = $signed(t1_i) < $signed(t2_i);

  // Logical shift right: zeros come in. Fine for unsigned values, wrong for negative ones.
  assign half_logical_o = t1_i >> 1;

  // Arithmetic shift right: the operand must be signed for >>> to copy the sign bit.
  // The result of $signed(...) >>> 1 is signed; assigning it to a logic output just keeps the bits.
  assign half_arith_o = $signed(t1_i) >>> 1;

  // A shift amount wider than needed: an 8-bit value only has shifts 0..7 that mean anything, so
  // take the low 3 bits of n_i. Shifting by all of n_i would give 0 for n_i = 8, 9, ... instead.
  assign scaled_o = t1_i << n_i[2:0];

  // n_i[7:3] are not used, on purpose. Verilator -Wall would report UNUSEDSIGNAL; the next two
  // lines say "this is deliberate" (example 6 explains the idiom).
  logic _unused;
  assign _unused = &{1'b0, n_i[7:3]};

endmodule
