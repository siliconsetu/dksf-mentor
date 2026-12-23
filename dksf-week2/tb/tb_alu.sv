// DKSF Week 2 checker - A3 ALU against golden vectors. Do not edit.
// dksf_check.py writes the vectors (a b op expected, in hex) from its Python model of RV32I and passes
// the file as +vec=<path>. The ALU is compiled with the chip's frozen rv32i_pkg (lib/kalam).
`timescale 1ns/1ps
module tb_alu;
  import rv32i_pkg::*;
  logic [31:0] a, b, res, e;
  logic [3:0]  opv;
  alu_op_e     op;
  int pass = 0, fail = 0, fd, n;
  int fails_by_op [10];
  string vec;
  function automatic string name_of(input int k);
    case (k)
      0: return "ADD";  1: return "SUB";  2: return "SLL"; 3: return "SLT"; 4: return "SLTU";
      5: return "XOR";  6: return "SRL";  7: return "SRA"; 8: return "OR";  9: return "AND";
      default: return "?";
    endcase
  endfunction
  alu dut (.a_i(a), .b_i(b), .op_i(op), .res_o(res));
  initial begin
    foreach (fails_by_op[i]) fails_by_op[i] = 0;
    if (!$value$plusargs("vec=%s", vec)) begin $display("RESULT alu passed=0 total=0 (no +vec)"); $finish; end
    fd = $fopen(vec, "r");
    if (fd == 0) begin $display("RESULT alu passed=0 total=0 (cannot open %s)", vec); $finish; end
    n = 4;
    while (!$feof(fd) && n == 4) begin
      n = $fscanf(fd, "%h %h %h %h\n", a, b, opv, e);
      if (n == 4) begin
      op = alu_op_e'(opv);
      #1;
      if (res === e) pass++;
      else begin
        fail++;
        fails_by_op[opv]++;
        if (fail <= 6) $display("FAIL %-4s a=%08h b=%08h: got %08h, expected %08h", name_of(opv), a, b, res, e);
      end
      end
    end
    $fclose(fd);
    if (fail != 0) begin
      string s;
      s = "BY-OP failures:";
      for (int i = 0; i < 10; i++) if (fails_by_op[i] != 0) s = {s, $sformatf(" %s=%0d", name_of(i), fails_by_op[i])};
      $display("%s", s);
    end
    $display("RESULT alu passed=%0d total=%0d", pass, pass + fail);
    $finish;
  end
endmodule
