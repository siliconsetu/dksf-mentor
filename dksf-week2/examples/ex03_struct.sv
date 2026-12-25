// =============================================================================
// ex03_struct.sv - SystemVerilog example 3: packed structs and casts
// DKSF Week 2. A1 asks you for six structs like this one, one per instruction format.
//     python examples/run_examples.py ex03
// =============================================================================
//
// Unpacks a 16-bit sensor packet (the sensor_pkt_t of ex_pkg.sv) into its fields, and packs a
// reply packet from fields. Both directions are just wires: a struct only NAMES the bits.

module ex03_struct
  import ex_pkg::*;
(
    input  logic [15:0] raw_i,          // the packet as plain bits, as it arrives on a bus
    output logic        valid_o,
    output logic [2:0]  channel_o,
    output logic [11:0] reading_o,
    output logic [15:0] reply_o         // a packet we build: valid, channel 7, reading halved
);

  sensor_pkt_t pkt;                     // a signal whose type is the struct
  sensor_pkt_t reply;

  // A CAST turns one type into another of the same width. sensor_pkt_t'(raw_i) says: take these
  // 16 bits and read them as a sensor_pkt_t. Nothing is computed; the bits are the same.
  assign pkt = sensor_pkt_t'(raw_i);

  // Fields by name. pkt.channel is exactly raw_i[14:12], but the name says what it means,
  // and if the layout ever changes, only the package changes.
  assign valid_o   = pkt.valid;
  assign channel_o = pkt.channel;
  assign reading_o = pkt.reading;

  // Building a struct field by field, in an always_comb (example 2). Each field is set by name.
  // pkt.reading >> 1 is half the reading (example 5 explains shifts).
  always_comb begin
    reply.valid   = 1'b1;
    reply.channel = 3'd7;
    reply.reading = pkt.reading >> 1;
  end

  // A packed struct goes back to plain bits by plain assignment.
  assign reply_o = reply;

endmodule
