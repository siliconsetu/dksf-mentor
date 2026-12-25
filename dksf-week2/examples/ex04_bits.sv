// =============================================================================
// ex04_bits.sv - SystemVerilog example 4: picking bits, joining bits, copying bits
// DKSF Week 2. The immediate generator (A4) is nothing but these three operations.
//     python examples/run_examples.py ex04
// =============================================================================
//
// Three small jobs on bits, none of them RISC-V:
//   1. A colour pixel in RGB565 format (red 5 bits, green 6, blue 5) widened to RGB888 (8 each).
//   2. An 8-bit signed offset (-128..127) widened to 16 bits without changing its value.
//   3. A made-up radio code that sends its 8 data bits in a scrambled order; put them back.
//
// The three operators:
//   x[7]        BIT SELECT: one bit
//   x[7:4]      PART SELECT: bits 7 down to 4, a 4-bit value
//   {a, b}      CONCATENATION: a on the left (high bits), b on the right (low bits)
//   {4{x}}      REPLICATION: four copies of x side by side
// Width check: count the bits on each side of every = ; they must be equal.

module ex04_bits (
    input  logic [15:0] rgb565_i,       // rrrrr gggggg bbbbb
    input  logic [7:0]  offset_i,       // two's complement, -128..127
    input  logic [7:0]  radio_i,        // the scrambled radio byte, layout below
    output logic [23:0] rgb888_o,       // rrrrrrrr gggggggg bbbbbbbb
    output logic [15:0] offset16_o,
    output logic [7:0]  data_o          // the radio data bits, back in order d7..d0
);

  // ---- 1. Pick fields, then widen each by repeating its top bits --------------------------------
  logic [4:0] r;
  logic [5:0] g;
  logic [4:0] b;
  assign r = rgb565_i[15:11];           // 5 bits
  assign g = rgb565_i[10:5];            // 6 bits
  assign b = rgb565_i[4:0];             // 5 bits
  // 5 bits -> 8 bits: put the 3 top bits again below, so 11111 becomes 11111111 (full brightness)
  // and 00000 stays 00000000. Widths: 5 + 3 = 8, 6 + 2 = 8, 5 + 3 = 8, total 24.
  assign rgb888_o = {r, r[4:2], g, g[5:4], b, b[4:2]};

  // ---- 2. Sign extension: copy the sign bit into every new bit ----------------------------------
  // In two's complement, bit 7 of an 8-bit number is its sign. To keep the VALUE when widening,
  // fill the 8 new high bits with copies of bit 7:
  //    0000 0101 (+5)  ->  0000 0000 0000 0101 (+5)
  //    1111 1011 (-5)  ->  1111 1111 1111 1011 (-5)
  // Filling with zeros instead would turn -5 into +251.  Widths: 8 copies + 8 bits = 16.
  assign offset16_o = {{8{offset_i[7]}}, offset_i};

  // ---- 3. Gathering scrambled bits --------------------------------------------------------------
  // The radio sends the data bits d7..d0 in this order (bit 7 of radio_i first):
  //    radio_i bit:   7    6    5    4    3    2    1    0
  //    carries:      d7   d3   d2   d1   d0   d6   d5   d4
  // To rebuild d7..d0, list, from d7 down to d0, WHERE each one sits in radio_i:
  //    d7 = radio_i[7], d6..d4 = radio_i[2:0], d3..d0 = radio_i[6:3]
  // Draw the table before you write the concatenation: that is the whole skill.
  assign data_o = {radio_i[7], radio_i[2:0], radio_i[6:3]};

endmodule
