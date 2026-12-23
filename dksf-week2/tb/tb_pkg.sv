// DKSF Week 2 checker - A1 your rv32i_pkg against the contract in README.md. Do not edit.
`timescale 1ns/1ps
module tb_pkg;
  import rv32i_pkg::*;
  int pass = 0, fail = 0;
  task automatic check(input bit good, input string what);
    if (good) pass++; else begin fail++; if (fail <= 6) $display("FAIL %s", what); end
  endtask
  task automatic val(input string name, input logic [31:0] got, input logic [31:0] want);
    check(got === want, $sformatf("%s is %0h, the contract says %0h", name, got, want));
  endtask

  r_type_t r; i_type_t i; s_type_t s; b_type_t b; u_type_t u; j_type_t j;

  initial begin
    // Opcodes
    val("OP_LUI",    OP_LUI,    7'b0110111);  val("OP_AUIPC",  OP_AUIPC,  7'b0010111);
    val("OP_JAL",    OP_JAL,    7'b1101111);  val("OP_JALR",   OP_JALR,   7'b1100111);
    val("OP_BRANCH", OP_BRANCH, 7'b1100011);  val("OP_LOAD",   OP_LOAD,   7'b0000011);
    val("OP_STORE",  OP_STORE,  7'b0100011);  val("OP_IMM",    OP_IMM,    7'b0010011);
    val("OP_OP",     OP_OP,     7'b0110011);  val("OP_FENCE",  OP_FENCE,  7'b0001111);
    val("OP_SYSTEM", OP_SYSTEM, 7'b1110011);
    // alu_op_e
    check($bits(alu_op_e) == 4, "alu_op_e must be 4 bits wide");
    val("ALU_ADD", ALU_ADD, 0);  val("ALU_SUB", ALU_SUB, 1);  val("ALU_SLL", ALU_SLL, 2);
    val("ALU_SLT", ALU_SLT, 3);  val("ALU_SLTU", ALU_SLTU, 4); val("ALU_XOR", ALU_XOR, 5);
    val("ALU_SRL", ALU_SRL, 6);  val("ALU_SRA", ALU_SRA, 7);  val("ALU_OR", ALU_OR, 8);
    val("ALU_AND", ALU_AND, 9);
    // imm_type_e
    check($bits(imm_type_e) == 3, "imm_type_e must be 3 bits wide");
    val("IMM_I", IMM_I, 0); val("IMM_S", IMM_S, 1); val("IMM_B", IMM_B, 2); val("IMM_U", IMM_U, 3);
    val("IMM_J", IMM_J, 4);
    // Instruction formats: every struct is 32 bits, and each field lands on its bits
    check($bits(r_type_t) == 32 && $bits(i_type_t) == 32 && $bits(s_type_t) == 32 &&
          $bits(b_type_t) == 32 && $bits(u_type_t) == 32 && $bits(j_type_t) == 32,
          "every instruction struct must be exactly 32 bits");
    r = 32'h40c58533;                                          // sub a0, a1, a2
    val("r_type_t.funct7", r.funct7, 7'b0100000); val("r_type_t.rs2", r.rs2, 12);
    val("r_type_t.rs1", r.rs1, 11); val("r_type_t.funct3", r.funct3, 0); val("r_type_t.rd", r.rd, 10);
    val("r_type_t.opcode", r.opcode, OP_OP);
    i = 32'hfff28293;                                          // addi t0, t0, -1
    val("i_type_t.imm11_0", i.imm11_0, 12'hfff); val("i_type_t.rs1", i.rs1, 5);
    val("i_type_t.funct3", i.funct3, 0); val("i_type_t.rd", i.rd, 5); val("i_type_t.opcode", i.opcode, OP_IMM);
    s = 32'hfe552e23;                                          // sw t0, -4(a0)
    val("s_type_t.imm11_5", s.imm11_5, 7'h7f); val("s_type_t.rs2", s.rs2, 5); val("s_type_t.rs1", s.rs1, 10);
    val("s_type_t.funct3", s.funct3, 3'b010); val("s_type_t.imm4_0", s.imm4_0, 5'h1c);
    val("s_type_t.opcode", s.opcode, OP_STORE);
    b = 32'hfe734ce3;                                          // blt t1, t2, -8
    val("b_type_t.imm12", b.imm12, 1); val("b_type_t.imm10_5", b.imm10_5, 6'h3f); val("b_type_t.rs2", b.rs2, 7);
    val("b_type_t.rs1", b.rs1, 6); val("b_type_t.funct3", b.funct3, 3'b100); val("b_type_t.imm4_1", b.imm4_1, 4'hc);
    val("b_type_t.imm11", b.imm11, 1); val("b_type_t.opcode", b.opcode, OP_BRANCH);
    u = 32'h10000e37;                                          // lui t3, 0x10000
    val("u_type_t.imm31_12", u.imm31_12, 20'h10000); val("u_type_t.rd", u.rd, 28); val("u_type_t.opcode", u.opcode, OP_LUI);
    j = 32'h7ff0f0ef;                                          // jal ra, +65534 (each immediate field holds a different pattern)
    val("j_type_t.imm20", j.imm20, 0); val("j_type_t.imm10_1", j.imm10_1, 10'h3ff); val("j_type_t.imm11", j.imm11, 1);
    val("j_type_t.imm19_12", j.imm19_12, 8'h0f); val("j_type_t.rd", j.rd, 1); val("j_type_t.opcode", j.opcode, OP_JAL);
    $display("RESULT pkg passed=%0d total=%0d", pass, pass + fail);
    $finish;
  end
endmodule
