// =============================================================================
// ex02_always_case.sv - SystemVerilog example 2: always_comb, case, enum ports
// DKSF Week 2. Your ALU (A3) and immediate generator (A4) use exactly these constructs.
//     python examples/run_examples.py ex02
// =============================================================================
//
// A fan controller. mode_i picks what the fan does:
//   FAN_OFF  -> speed 0          FAN_LOW  -> speed 80        FAN_HIGH -> speed 255
//   FAN_AUTO -> speed 255 if temp_i >= HOT_LIMIT, else 80
// It is COMBINATIONAL: no clock. The output depends only on the inputs at this moment.

module ex02_always_case
  import ex_pkg::*;                  // use the names of ex_pkg (fan_mode_e, HOT_LIMIT, ...)
(
    input  fan_mode_e  mode_i,       // an enum type as a port: 2 bits, but with names
    input  logic [7:0] temp_i,       // temperature in degrees, 0 to 255
    output logic [7:0] speed_o
);

  // always_comb describes combinational logic with if and case, which assign cannot do.
  // Rules that keep it real hardware:
  //   1. Use = (blocking assignment) inside always_comb. (<= is for clocked logic, Week 3.)
  //   2. Give every output a value on EVERY path. If some path leaves speed_o unassigned, the
  //      hardware would have to remember the old value: that is a LATCH, and Verilator -Wall
  //      reports it. A "default:" in the case, or a value before the case, prevents it.
  always_comb begin
    // "unique case" tells tools that exactly one branch matches; a simulator warns if none does.
    unique case (mode_i)
      FAN_OFF:  speed_o = 8'd0;
      FAN_LOW:  speed_o = 8'd80;
      FAN_HIGH: speed_o = 8'd255;
      FAN_AUTO: begin                // several statements in one branch need begin ... end
        if (temp_i >= HOT_LIMIT) speed_o = 8'd255;
        else                     speed_o = 8'd80;
      end
      default:  speed_o = 8'd0;      // all four values are named above, but keep a default:
    endcase                          // in hardware a 2-bit signal could still be X in simulation
  end

endmodule
