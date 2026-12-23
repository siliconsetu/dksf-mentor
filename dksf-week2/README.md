DKSF Week 2: The instruction set is the contract
Dr. Kalam Silicon Forge, Cohort 1 · Session A Wednesday 9 December 2026 · Session B Saturday 12 December 2026
Name: [Your name]    College: [College]    Pair partner: [Partner name]
The RV32I instruction set is a contract between software and hardware: the compiler promises to
produce only these 32-bit words, and the chip promises to do exactly what the spec says for each.
This week you write the contract down as `rv32i_pkg.sv`, decode real instructions by hand, and build
the two blocks that turn instruction bits into results: the ALU (B6) and the immediate generator (B4).
Both use the chip's exact ports, so they drop straight into Kalam-SoC.
Quick start
```sh
cd dksf-week2
python dksf_check.py                  # everything, score out of 100
python dksf_check.py --only alu       # one part: pkg, decode, alu, imm_gen, lint, specs, debug, reflection
python dksf_check.py --seed 7         # other random vectors
python dksf_check.py --sim verilator  # lint exactly as the chip does
```
The starter code compiles but is not finished, and it contains planted bugs. Expect many FAIL lines
on the first run. Read them before you change anything.
Do not edit `tb/`, `lib/` or `dksf_check.py`. The auto-grader uses its own copies and a secret seed.
Points
Part	What you do	Points
A1 `rtl/rv32i_pkg.sv`	Write the contract: opcodes, `alu_op_e`, `imm_type_e`, six instruction-format structs	10
A2 `asm/decode.csv`	Decode the ten instructions of `asm/sum10.lst` by hand	10
A3 `rtl/alu.sv`	Finish the ALU and find its planted bugs; 10,000 random golden vectors plus 1,000 corner cases	25
A4 `rtl/imm_gen.sv`	Finish the immediate generator and find its planted bug; about 10,000 instructions in all five formats	20
Lint	Zero warnings with Verilator `-Wall`, exactly as the chip lints; never switch a warning off	10
Specs and code	`spec/alu.md`, `spec/imm_gen.md`, `spec/alu_uarch.md`; a header comment in every RTL file; no TODO left	10
`DEBUG.md`	At least two real bugs, every field filled	10
`REFLECTION.md`	Five answers	5
A part earns full points only when every check passes; 90% or more of its checks earns half.
Done when: A3 and A4 pass every check, lint shows zero warnings with `--sim verilator`, the score
is 70 or more, and your ALU and immediate generator run in the chip in shadow mode with no mismatch.
A1: the contract, `rtl/rv32i_pkg.sv`
Fill in every TODO from these tables. Names, widths and values must match exactly: the chip's
frozen copy in `lib/kalam/rv32i_pkg.sv` uses the same ones. Write yours from the tables; do not
copy the frozen file.
Opcodes (`localparam logic [6:0]`, instruction bits [6:0]):
Name	Value	Name	Value	Name	Value
`OP_LUI`	`0110111`	`OP_BRANCH`	`1100011`	`OP_OP`	`0110011`
`OP_AUIPC`	`0010111`	`OP_LOAD`	`0000011`	`OP_FENCE`	`0001111`
`OP_JAL`	`1101111`	`OP_STORE`	`0100011`	`OP_SYSTEM`	`1110011`
`OP_JALR`	`1100111`	`OP_IMM`	`0010011`		
`typedef enum logic [3:0] { … } alu_op_e;`: `ALU_ADD` 0, `ALU_SUB` 1, `ALU_SLL` 2, `ALU_SLT` 3,
`ALU_SLTU` 4, `ALU_XOR` 5, `ALU_SRL` 6, `ALU_SRA` 7, `ALU_OR` 8, `ALU_AND` 9.
`typedef enum logic [2:0] { … } imm_type_e;`: `IMM_I` 0, `IMM_S` 1, `IMM_B` 2, `IMM_U` 3, `IMM_J` 4.
Instruction formats (`typedef struct packed`, fields from bit 31 down to bit 0, 32 bits each):
Type	Fields, most significant first
`r_type_t`	`funct7[6:0]`, `rs2[4:0]`, `rs1[4:0]`, `funct3[2:0]`, `rd[4:0]`, `opcode[6:0]` (given)
`i_type_t`	`imm11_0[11:0]`, `rs1[4:0]`, `funct3[2:0]`, `rd[4:0]`, `opcode[6:0]`
`s_type_t`	`imm11_5[6:0]`, `rs2[4:0]`, `rs1[4:0]`, `funct3[2:0]`, `imm4_0[4:0]`, `opcode[6:0]`
`b_type_t`	`imm12`, `imm10_5[5:0]`, `rs2[4:0]`, `rs1[4:0]`, `funct3[2:0]`, `imm4_1[3:0]`, `imm11`, `opcode[6:0]`
`u_type_t`	`imm31_12[19:0]`, `rd[4:0]`, `opcode[6:0]`
`j_type_t`	`imm20`, `imm10_1[9:0]`, `imm11`, `imm19_12[7:0]`, `rd[4:0]`, `opcode[6:0]`
A field named `imm10_5` holds immediate bits 10 to 5. Notice that the B and J formats scramble their
immediate bits: work out why in Session A.
A2: decode by hand, `asm/decode.csv`
`asm/sum10.S` adds 1 to 10 in ten instructions that use all six formats; `asm/sum10.lst` is its
listing. For each 32-bit word, write the format and every field in `asm/decode.csv`, from the word
alone: the rules are at the top of the file. Do it on paper first, bit by bit. The checker decodes
the words itself and compares field by field.
If Crucible has the RISC-V GCC, build and list it yourself (the commands are in `sum10.S`), change
one instruction, and see which bits change.
A3: the ALU, `rtl/alu.sv`
`res_o = a_i op b_i`, combinational. The operations, as the RV32I spec defines them:
`op_i`	Result
`ALU_ADD`, `ALU_SUB`	`a + b`, `a − b`, modulo 2³²
`ALU_SLL`, `ALU_SRL`	`a` shifted left or right by `b[4:0]`, filling with zeros
`ALU_SRA`	`a` shifted right by `b[4:0]`, filling with copies of `a[31]`
`ALU_SLT`	1 if `a < b` as two's-complement numbers, else 0
`ALU_SLTU`	1 if `a < b` as unsigned numbers, else 0
`ALU_XOR`, `ALU_OR`, `ALU_AND`	bitwise
Only `b[4:0]` counts for a shift: the other 27 bits of `b` must be ignored. Two operations are
TODO, and two of the written ones are wrong. The checker prints which operations fail
(`BY-OP failures: …`), but finding why is your job.
A4: the immediate generator, `rtl/imm_gen.sv`
`imm_o` is the 32-bit immediate of `insn_i` in the format `imm_type_i`, as the RISC-V spec,
section 2.3, defines it: sign-extended from `insn_i[31]` for I, S, B and J; the upper 20 bits for U;
B and J offsets in bytes, so their bit 0 is always 0. Two formats are TODO, and one written format
is wrong. The opcode bits `insn_i[6:0]` are not used: the `_unused` signal at the end of the file
tells lint that this is on purpose. Keep it.
Lint
The chip lints every block with Verilator `-Wall`; the only waiver is the one in
`lib/kalam/lint_waivers.vlt`, for the frozen package. Run `python dksf_check.py --only lint --sim verilator`
before you drop your blocks into the chip. Never switch a warning off: fix the cause.
Specs
Use `spec/_template.md` for `spec/alu.md` and `spec/imm_gen.md`, and `spec/_uarch_template.md` for
`spec/alu_uarch.md`, the microarchitecture you present in the Session B review: which sub-blocks,
how the operands reach them, how the result is chosen, and why.
Your blocks inside the chip
Your `alu.sv` and `imm_gen.sv` have the chip's module names and ports, so no wrapper is needed. The
chip compiles its own frozen `rv32i_pkg.sv`: give it only your two files, never your package.
DKSF kit v1.3.0 (copy `dksf-week2` inside the kit folder, then run from the kit folder):
```sh
make -C sc RTL="alu imm_gen" SRC_alu="../dksf-week2/rtl/alu.sv" SRC_imm_gen="../dksf-week2/rtl/imm_gen.sv"
python3 tools/kalam_vp.py check --set views.alu=shadow --set views.imm_gen=shadow
```
Expect SCORE 19/19 with no SHADOW MISMATCH line.
Ignytion VP (igny-kalam-soc-vp), from the repository root:
```sh
igny run cmake -S . -B "$BUILD" -DKALAM_RTL_SRC_alu="$HOME/dksf-week2/rtl/alu.sv" \
  -DKALAM_RTL_SRC_imm_gen="$HOME/dksf-week2/rtl/imm_gen.sv"
igny run cmake --build "$BUILD" -j8
igny run make -C fw BUILD="$BUILD/fw"
for d in blink counters registers; do
  igny run vp/kalam_vp.py run "$BUILD/fw/$d.elf" --preset lt --build "$BUILD" \
    --set views.alu=shadow --set views.imm_gen=shadow
done
```
Expect `PASS` for each, with no SHADOW line. If the configure step stops with a Verilator warning,
it names your file and line: fix it there. To go back to the reference blocks:
`igny run cmake -S . -B "$BUILD" -UKALAM_RTL_SRC_alu -UKALAM_RTL_SRC_imm_gen`.
A shadow mismatch names the block, the output and the pc, for example
`SHADOW alu.res_o rtl=0x00000000 model=0x00000001`. Find the instruction at that pc in the
listing (`.lst`), and ask which operation it was and what its operands were.
Reading for Week 2
RISC-V Unprivileged ISA, chapter 2 (RV32I): sections 2.2 to 2.6.
Harris and Harris, Digital Design and Computer Architecture, RISC-V Edition: section 5.2
(arithmetic circuits, shifters) and sections 6.1 to 6.4 (architecture and machine language).
Sutherland, RTL Modeling with SystemVerilog: packages, `typedef enum`, `struct packed`.
Forge Code
> I will build honestly, own my bugs, test like lives depend on it, respect my teammates and others' work, and share what I learn.
The planted bugs only teach if you find them yourself. Do not publish solutions.
