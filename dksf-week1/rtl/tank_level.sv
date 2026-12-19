// -----------------------------------------------------------------------------
// A3 Build Challenge: village water-tank level indicator.
// Read the full spec in README.md (section A3) and write spec/tank_level.md first.
//   level 0-2 EMPTY, 3-6 LOW, 7-11 HALF, 12-15 FULL
//   led: EMPTY 0001, LOW 0011, HALF 0111, FULL 1111
//   pump_on = 1 only when the tank is EMPTY and the sensor is OK
//   sensor_ok = 0: fault = 1, pump_on = 0, led = 1010, state = EMPTY
// TODO: write the body.
// -----------------------------------------------------------------------------
module tank_level
  import tank_pkg::*;
(
  input  logic [3:0]  level,
  input  logic        sensor_ok,
  output tank_state_e state,
  output logic [3:0]  led,
  output logic        pump_on,
  output logic        fault
);
  // TODO
  assign state   = EMPTY;
  assign led     = 4'b0000;
  assign pump_on = 1'b0;
  assign fault   = 1'b0;
endmodule
