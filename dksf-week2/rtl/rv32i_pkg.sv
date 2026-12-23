// rv32i_pkg.sv - A1: the RV32I contract, as a SystemVerilog package.
// Fill in every TODO from the tables in README.md (section A1). The names, widths and values must be
// exactly the ones in the tables: the chip's frozen copy (lib/kalam/rv32i_pkg.sv) uses the same, and
// tb/tb_pkg.sv checks every one. Do not copy the frozen file: write it from the tables.
package rv32i_pkg;

  // RV32I base opcodes, instruction bits [6:0]
  localparam logic [6:0] OP_LUI    = 7'b0110111;
  localparam logic [6:0] OP_AUIPC  = 7'b0010111;
  // TODO: OP_JAL, OP_JALR, OP_BRANCH, OP_LOAD, OP_STORE, OP_IMM, OP_OP, OP_FENCE, OP_SYSTEM

  // The ten ALU operations
  // TODO: typedef enum logic [3:0] { ... } alu_op_e;

  // The five immediate formats
  // TODO: typedef enum logic [2:0] { ... } imm_type_e;

  // Instruction formats as packed structs, most significant field first (32 bits each)
  typedef struct packed {
    logic [6:0] funct7;
    logic [4:0] rs2;
    logic [4:0] rs1;
    logic [2:0] funct3;
    logic [4:0] rd;
    logic [6:0] opcode;
  } r_type_t;
  // TODO: i_type_t, s_type_t, b_type_t, u_type_t, j_type_t

endpackage
