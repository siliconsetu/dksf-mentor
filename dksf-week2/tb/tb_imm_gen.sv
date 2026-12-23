// DKSF Week 2 checker - A4 immediate generator against golden vectors. Do not edit.
// dksf_check.py writes the vectors (insn type expected, in hex) from its Python model and passes the
// file as +vec=<path>. imm_gen is compiled with the chip's frozen rv32i_pkg (lib/kalam).
`timescale 1ns/1ps
module tb_imm_gen;
  import rv32i_pkg::*;
  logic [31:0] insn, imm, e;
  logic [2:0]  tv;
  imm_type_e   t;
  int pass = 0, fail = 0, fd, n;
  int fails_by_type [5];
  string vec;
  function automatic string name_of(input int k);
    case (k)
      0: return "I"; 1: return "S"; 2: return "B"; 3: return "U"; 4: return "J";
      default: return "?";
    endcase
  endfunction
  imm_gen dut (.insn_i(insn), .imm_type_i(t), .imm_o(imm));
  initial begin
    foreach (fails_by_type[i]) fails_by_type[i] = 0;
    if (!$value$plusargs("vec=%s", vec)) begin $display("RESULT imm_gen passed=0 total=0 (no +vec)"); $finish; end
    fd = $fopen(vec, "r");
    if (fd == 0) begin $display("RESULT imm_gen passed=0 total=0 (cannot open %s)", vec); $finish; end
    n = 3;
    while (!$feof(fd) && n == 3) begin
      n = $fscanf(fd, "%h %h %h\n", insn, tv, e);
      if (n == 3) begin
      t = imm_type_e'(tv);
      #1;
      if (imm === e) pass++;
      else begin
        fail++;
        fails_by_type[tv]++;
        if (fail <= 6) $display("FAIL %s-type insn=%08h: got %08h, expected %08h", name_of(tv), insn, imm, e);
      end
      end
    end
    $fclose(fd);
    if (fail != 0) begin
      string s;
      s = "BY-FORMAT failures:";
      for (int i = 0; i < 5; i++) if (fails_by_type[i] != 0) s = {s, $sformatf(" %s=%0d", name_of(i), fails_by_type[i])};
      $display("%s", s);
    end
    $display("RESULT imm_gen passed=%0d total=%0d", pass, pass + fail);
    $finish;
  end
endmodule
