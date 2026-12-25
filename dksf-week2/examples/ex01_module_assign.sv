// =============================================================================
// ex01_module_assign.sv - SystemVerilog example 1: a module, its ports, and assign
// DKSF Week 2. Read it top to bottom; every line is explained. Run it with:
//     python examples/run_examples.py ex01
// =============================================================================
//
// A MODULE is one block of hardware. Its PORTS are the wires that go in and out of the block.
// Everything between "module" and "endmodule" describes what the block does.
//
// This block is a "door alarm": four doors each send one bit (1 = open). The block reports
//   any_open   - 1 when at least one door is open
//   all_closed - 1 when every door is closed
//   open_mask  - the four door bits, but only while the alarm is armed; 0000 when disarmed
//
// Naming rule used in Kalam-SoC: inputs end in _i, outputs end in _o. The file name must be the
// module name plus .sv (Verilator's DECLFILENAME check), so this module is ex01_module_assign.

module ex01_module_assign (
    input  logic [3:0] doors_i,      // [3:0] means 4 bits wide, numbered 3 (left) down to 0 (right)
    input  logic       armed_i,      // no [..] means 1 bit wide
    output logic       any_open_o,
    output logic       all_closed_o,
    output logic [3:0] open_mask_o
);

  // "logic" is the SystemVerilog type for a wire or a register: a bundle of bits, each 0 or 1
  // (in simulation also X = unknown, Z = not driven). You declare internal signals the same way:
  logic [3:0] armed_mask;            // four copies of armed_i, made below

  // "assign" is CONTINUOUS: the left side is a wire that ALWAYS equals the right side. It is not a
  // step that runs once; it is a piece of hardware. When doors_i changes, any_open_o changes.
  //
  // |doors_i is a REDUCTION OR: it ORs all bits of doors_i together into one bit.
  // &, |, ^ in front of a single signal reduce it; between two signals they are bitwise.
  assign any_open_o   = |doors_i;    // 1 if any bit is 1
  assign all_closed_o = ~|doors_i;   // ~ is NOT: 1 only if every bit is 0

  // {4{armed_i}} is REPLICATION: four copies of armed_i side by side, so 1 becomes 4'b1111.
  // (Example 4 shows more of these braces.)
  assign armed_mask   = {4{armed_i}};

  // & between two 4-bit signals is BITWISE AND: bit 0 with bit 0, bit 1 with bit 1, and so on.
  assign open_mask_o  = doors_i & armed_mask;

endmodule
