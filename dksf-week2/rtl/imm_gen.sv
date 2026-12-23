// imm_gen.sv - A4: the immediate generator (block B4). Combinational: imm_o is the 32-bit immediate of
// insn_i for the format imm_type_i, as the RISC-V spec, section 2.3, defines it. Ports and names are
// the chip's: this module drops into Kalam-SoC as the "imm_gen" view.
//
// The starter code is not finished, and one of the formats that is written is wrong.
module imm_gen
  import rv32i_pkg::*;
(
    input  logic [31:0] insn_i,
    input  imm_type_e   imm_type_i,
    output logic [31:0] imm_o
);
  always_comb begin
    unique case (imm_type_i)
      IMM_I:   imm_o = {20'd0, insn_i[31:20]};
      IMM_S:   imm_o = {{21{insn_i[31]}}, insn_i[30:25], insn_i[11:7]};
      IMM_B:   imm_o = 32'd0;                               // TODO
      IMM_U:   imm_o = {insn_i[31:12], 12'd0};
      IMM_J:   imm_o = 32'd0;                               // TODO
      default: imm_o = 32'd0;
    endcase
  end

  // The opcode bits are the decoder's business, not ours. Naming the signal _unused tells lint that
  // leaving them unread is on purpose (the chip's reference imm_gen does the same).
  logic _unused;
  assign _unused = &{1'b0, insn_i[6:0]};
endmodule
