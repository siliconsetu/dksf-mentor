// =============================================================================
// ex_pkg.sv - SystemVerilog example package, used by examples 2 and 3
// DKSF Week 2. Your rtl/rv32i_pkg.sv (A1) is a package just like this one.
// =============================================================================
//
// A PACKAGE is a shared box of names: constants, types and functions that several modules use.
// Write it once, and every module that says "import ex_pkg::*;" can use the names in it. That is
// how the whole chip agrees on what ALU_ADD or OP_LUI means: one package, rv32i_pkg, used by all.
// A package holds no hardware by itself.

package ex_pkg;

  // ---- 1. Constants: localparam -------------------------------------------------------------
  // A localparam is a named constant. Give it a type and width, here 8 bits.
  // 8'd40 means "8 bits, decimal 40". 8'h28 (hex) and 8'b0010_1000 (binary) are the same value;
  // underscores are only for reading.
  localparam logic [7:0] HOT_LIMIT = 8'd40;      // degrees: at or above this, the fan runs fast

  // ---- 2. Enumerations: typedef enum ----------------------------------------------------------
  // An ENUM gives names to the values of a signal. "typedef" makes it a new type you can use for
  // ports, like logic. logic [1:0] says each value is stored in 2 bits; then each name gets its
  // number. With fixed numbers you know exactly which bits go on the wire.
  typedef enum logic [1:0] {
    FAN_OFF  = 2'd0,
    FAN_LOW  = 2'd1,
    FAN_HIGH = 2'd2,
    FAN_AUTO = 2'd3      // low or high, chosen from the temperature
  } fan_mode_e;          // convention: enum types end in _e

  // ---- 3. Packed structs: typedef struct packed ------------------------------------------------
  // A PACKED STRUCT names the fields of a bundle of bits. The first field is the most significant.
  // This one is a 16-bit sensor packet:
  //
  //    bit:  15  | 14 13 12 | 11 10  9  8  7  6  5  4  3  2  1  0
  //         valid| channel  |              reading
  //
  // Widths add up to 1 + 3 + 12 = 16. A packed struct IS those 16 bits: you can assign a
  // logic [15:0] to it, and pick out fields by name: pkt.channel is bits [14:12].
  typedef struct packed {
    logic        valid;      // bit 15
    logic [2:0]  channel;    // bits 14..12
    logic [11:0] reading;    // bits 11..0
  } sensor_pkt_t;            // convention: struct types end in _t

endpackage
