# DKSF Week 2: The instruction set is the contract

Dr. Kalam Silicon Forge, Cohort 1 · Session A Wednesday 9 December 2026 · Session B Saturday 12 December 2026

Name: [Your name]    College: [College]    Pair partner: [Partner name]

The RV32I instruction set is a contract between software and hardware. The compiler promises to
produce only these 32-bit instruction words, and the chip promises to do exactly what the spec says
for each one. This week you:

1. write the contract down as a SystemVerilog package, `rv32i_pkg.sv`;
2. decode ten real instructions by hand, bit by bit;
3. build the two blocks that turn instruction bits into results: the **ALU** (block B6), which does
   the arithmetic, and the **immediate generator** (block B4), which pulls the constant out of an
   instruction;
4. drop those two blocks into the real Kalam-SoC chip, running real firmware, and check them there.

Your blocks use the chip's exact module names and ports, so the same files you test here run inside
the chip in step 3, with no changes.

**New to SystemVerilog?** Start with [the examples](#new-to-systemverilog-start-here): six short,
fully commented files that teach every construct this week needs.

---

## Contents

- [What is in this folder](#what-is-in-this-folder)
- [Step 1: set up your workspace (once)](#step-1-set-up-your-workspace-once)
- [Step 2: run the self-check](#step-2-run-the-self-check)
- [New to SystemVerilog? Start here](#new-to-systemverilog-start-here)
- [Points, and when you are done](#points-and-when-you-are-done)
- [A1: the contract, `rtl/rv32i_pkg.sv`](#a1-the-contract-rtlrv32i_pkgsv)
- [A2: decode by hand, `asm/decode.csv`](#a2-decode-by-hand-asmdecodecsv)
- [A3: the ALU, `rtl/alu.sv`](#a3-the-alu-rtlalusv)
- [A4: the immediate generator, `rtl/imm_gen.sv`](#a4-the-immediate-generator-rtlimm_gensv)
- [Lint](#lint)
- [Specs, debug log and reflection](#specs-debug-log-and-reflection)
- [Step 3: your blocks inside the chip](#step-3-your-blocks-inside-the-chip)
- [When something goes wrong](#when-something-goes-wrong)
- [Reading for Week 2](#reading-for-week-2)

---

## What is in this folder

```text
dksf-week2/
├── README.md              this file
├── dksf_check.py          the self-check: runs every test and prints your score (do not edit)
├── rtl/                   YOUR CODE: the three files you finish this week
│   ├── rv32i_pkg.sv         A1, the contract (package of names and types)
│   ├── alu.sv               A3, the ALU
│   └── imm_gen.sv           A4, the immediate generator
├── asm/                   A2: the program you decode by hand
│   ├── sum10.S              ten instructions that add 1 to 10
│   ├── sum10.lst            its listing: the address and 32-bit word of each instruction
│   └── decode.csv           YOUR ANSWERS: one row per instruction
├── spec/                  YOUR SPECS: templates to copy
├── DEBUG.md               YOUR DEBUG LOG: at least two real bugs
├── REFLECTION.md          YOUR REFLECTION: five answers
├── examples/              SystemVerilog examples with full comments, and their runner
├── tb/                    the testbenches the self-check uses (do not edit)
└── lib/kalam/             the chip's frozen copy of rv32i_pkg.sv and its lint waiver (do not edit)
```

You edit only `rtl/`, `asm/decode.csv`, `spec/`, `DEBUG.md` and `REFLECTION.md`. Do not edit `tb/`,
`lib/` or `dksf_check.py`: the auto-grader uses its own copies of them, with a secret random seed.

---

## Step 1: set up your workspace (once)

Every command runs in a terminal on Crucible. Lines starting with `#` are comments: you do not
type them.

```sh
# 1. Get the Week 2 files
git clone https://github.com/siliconsetu/dksf-mentor.git
cd dksf-mentor

# 2. Set up igny for this folder, and make a fresh environment for Week 2.
#    CRUCIBLE_ENV may still point at another environment (for example the VP's, from Week 1);
#    unset it so the new one is created cleanly.
igny init
unset CRUCIBLE_ENV
igny env create dksf-week2
igny workspace create --path ./dksf-week2 --env dksf-week2
cd dksf-week2

# 3. Install the tools into the environment: a simulator and linter (Verilator), a waveform
#    viewer (GTKWave) and the RISC-V C compiler (used to build sum10.S if you want to).
igny tool install verilator
igny tool install gtkwave
igny compiler install riscv-none-elf-gcc
```

You do this once. After that, in **every new terminal**, enter the environment first, from the
`dksf-week2` folder:

```sh
igny env shell dksf-week2
```

Inside this shell `python`, `verilator` and `gtkwave` are the environment's own. If a command says
`verilator: not found`, you forgot this line.

---

## Step 2: run the self-check

From the `dksf-week2` folder, inside `igny env shell dksf-week2`:

```sh
python dksf_check.py --only alu       # just A3, the ALU
python dksf_check.py --only imm_gen   # just A4, the immediate generator
python dksf_check.py --only decode    # just A2, your decode.csv
python dksf_check.py                  # everything, with your score out of 100
```

Other parts you can name after `--only`: `pkg`, `lint`, `specs`, `debug`, `reflection`.

**Run with different seeds.** The ALU and immediate tests use 10,000 random values each, chosen by
a seed. The grader uses a seed you do not know, so make sure you pass with several:

```sh
python dksf_check.py --seed 7
python dksf_check.py --seed 42
python dksf_check.py --seed 2026
```

If you pass with seed 1 but fail with seed 7, your block is wrong for some values: look at the FAIL
lines for that seed.

### Reading the output

The starter code compiles but is not finished, and it has **planted bugs**. Your first run looks
like this, and that is expected:

```text
  FAIL alu        8415/11000 checks  ->  0/25 pts
      FAIL SLL  a=00000001 b=00000000: got 00000000, expected 00000001
      FAIL SLL  a=00000001 b=00000001: got 00000000, expected 00000002
      ...
      BY-OP failures: SLL=989 SLT=534 SLTU=558 SRA=504
```

- `8415/11000 checks`: how many test vectors gave the right answer.
- Each `FAIL` line is one vector: the operation, the inputs `a` and `b`, what your block gave, and
  what the RISC-V spec says it must give. All values are hexadecimal, 32 bits.
- `BY-OP failures:` counts failures per operation, so you know where to look. For the immediate
  generator it is `BY-FORMAT failures:`, per instruction format.

How to find a bug: take one FAIL line, work the expected answer out by hand in binary, then read
your code for that operation and ask why it gives a different answer. Write each bug in `DEBUG.md`
as you find it, not afterwards.

---

## New to SystemVerilog? Start here

The `examples/` folder teaches every construct Week 2 needs, one small block per file. None of them
is a RISC-V block: they are a door alarm, a fan controller, a sensor packet, a colour pixel, a
weather station and a channel picker, so you learn the construct and then apply it yourself. Every
line is commented. Read them in order, run them, change them, and run them again.

```sh
python examples/run_examples.py              # lint and run all six; each should print PASS
python examples/run_examples.py ex05         # just one
python examples/run_examples.py --lint-bad   # four broken files: see the lint warning each gets
```

| Example | You learn | You need it for |
| --- | --- | --- |
| `ex01_module_assign.sv` | `module`, ports, `logic`, `[3:0]` widths, `assign`, bitwise and reduction operators, and how a testbench (`tb/tb_ex01.sv`) checks a block | every file |
| `ex_pkg.sv` | `package`, `localparam`, `typedef enum`, `typedef struct packed` | A1 `rv32i_pkg.sv` |
| `ex02_always_case.sv` | `import`, `always_comb`, `unique case`, `default`, `if`/`else`, enum-typed ports, avoiding latches | A3 and A4 |
| `ex03_struct.sv` | using a packed struct: casting bits to it, reading and setting fields by name | A1, and reading instruction fields |
| `ex04_bits.sv` | bit select `x[7]`, part select `x[7:4]`, concatenation `{a, b}`, replication `{8{x}}`, sign extension, gathering scrambled bits | A4 |
| `ex05_signed.sv` | unsigned against signed (`$signed`), the three shifts `<<`, `>>`, `>>>`, using only the low bits of a shift amount | A3 |
| `ex06_lint_clean.sv` and `lint_bad/` | the Verilator `-Wall` warnings you will meet (WIDTH, LATCH, CASEINCOMPLETE, UNUSEDSIGNAL) and the `_unused` idiom | Lint, 10 points |

A few words you will see everywhere:

- **Combinational**: the output depends only on the inputs right now; there is no clock and no
  memory. The ALU and the immediate generator are both combinational.
- **Two's complement**: how signed numbers are stored. The top bit is the sign: in 8 bits,
  `0000 0101` is +5 and `1111 1011` is −5. The same bits read as unsigned are 251.
- **Sign extension**: widening a signed number by copying its top bit into the new bits, so its
  value stays the same.
- **Testbench**: a program, not hardware, that drives a block's inputs and checks its outputs.
- **Lint**: a tool that reads your code for mistakes that still compile.

---

## Points, and when you are done

| Part | What you do | Points |
| --- | --- | --- |
| A1 `rtl/rv32i_pkg.sv` | Write the contract: opcodes, `alu_op_e`, `imm_type_e`, six instruction-format structs | 10 |
| A2 `asm/decode.csv` | Decode the ten instructions of `asm/sum10.lst` by hand | 10 |
| A3 `rtl/alu.sv` | Finish the ALU and find its planted bugs; 10,000 random vectors plus 1,000 corner cases | 25 |
| A4 `rtl/imm_gen.sv` | Finish the immediate generator and find its planted bug; about 10,000 instructions in all five formats | 20 |
| Lint | Zero warnings with Verilator `-Wall`, exactly as the chip lints; never switch a warning off | 10 |
| Specs and code | `spec/alu.md`, `spec/imm_gen.md`, `spec/alu_uarch.md`; a header comment in every RTL file; no TODO left | 10 |
| `DEBUG.md` | At least two real bugs, every field filled | 10 |
| `REFLECTION.md` | Five answers | 5 |

A part earns full points only when every check passes; 90% or more of its checks earns half.

**You are done when:**

1. A3 and A4 pass every check, with seed 1 and at least two other seeds;
2. `python dksf_check.py --only lint` shows zero warnings;
3. your total score is 70 or more;
4. your ALU and immediate generator run inside the chip in shadow mode with no mismatch, and
   `week2_alu_imm` ends with `PASS` ([Step 3](#step-3-your-blocks-inside-the-chip)).

---

## A1: the contract, `rtl/rv32i_pkg.sv`

*Constructs: [`ex_pkg.sv`](examples/ex_pkg.sv), [`ex03_struct.sv`](examples/ex03_struct.sv).*

A package is the one place where the whole chip agrees on names: what number `ALU_ADD` is, which
bits of an instruction are `rs1`. Fill in every TODO from the tables below. Names, widths and values
must match exactly, because the chip's frozen copy in `lib/kalam/rv32i_pkg.sv` uses the same ones.
Write yours from the tables; do not copy the frozen file.

**Opcodes** (`localparam logic [6:0]`, instruction bits [6:0]):

| Name | Value | Name | Value | Name | Value |
| --- | --- | --- | --- | --- | --- |
| `OP_LUI` | `0110111` | `OP_BRANCH` | `1100011` | `OP_OP` | `0110011` |
| `OP_AUIPC` | `0010111` | `OP_LOAD` | `0000011` | `OP_FENCE` | `0001111` |
| `OP_JAL` | `1101111` | `OP_STORE` | `0100011` | `OP_SYSTEM` | `1110011` |
| `OP_JALR` | `1100111` | `OP_IMM` | `0010011` | | |

Write them as binary constants, for example `localparam logic [6:0] OP_LUI = 7'b0110111;`.

**`typedef enum logic [3:0] { … } alu_op_e;`**: `ALU_ADD` 0, `ALU_SUB` 1, `ALU_SLL` 2, `ALU_SLT` 3,
`ALU_SLTU` 4, `ALU_XOR` 5, `ALU_SRL` 6, `ALU_SRA` 7, `ALU_OR` 8, `ALU_AND` 9.

**`typedef enum logic [2:0] { … } imm_type_e;`**: `IMM_I` 0, `IMM_S` 1, `IMM_B` 2, `IMM_U` 3, `IMM_J` 4.

**Instruction formats** (`typedef struct packed`, fields from bit 31 down to bit 0, 32 bits each):

| Type | Fields, most significant first |
| --- | --- |
| `r_type_t` | `funct7[6:0]`, `rs2[4:0]`, `rs1[4:0]`, `funct3[2:0]`, `rd[4:0]`, `opcode[6:0]` (given) |
| `i_type_t` | `imm11_0[11:0]`, `rs1[4:0]`, `funct3[2:0]`, `rd[4:0]`, `opcode[6:0]` |
| `s_type_t` | `imm11_5[6:0]`, `rs2[4:0]`, `rs1[4:0]`, `funct3[2:0]`, `imm4_0[4:0]`, `opcode[6:0]` |
| `b_type_t` | `imm12`, `imm10_5[5:0]`, `rs2[4:0]`, `rs1[4:0]`, `funct3[2:0]`, `imm4_1[3:0]`, `imm11`, `opcode[6:0]` |
| `u_type_t` | `imm31_12[19:0]`, `rd[4:0]`, `opcode[6:0]` |
| `j_type_t` | `imm20`, `imm10_1[9:0]`, `imm11`, `imm19_12[7:0]`, `rd[4:0]`, `opcode[6:0]` |

A field named `imm10_5` holds immediate bits 10 down to 5. A field with no width, like `imm12`, is
one bit. Check each struct: its widths must add up to 32. Notice that the B and J formats scramble
their immediate bits: Session A explains why.

Check it with `python dksf_check.py --only pkg`.

---

## A2: decode by hand, `asm/decode.csv`

`asm/sum10.S` adds 1 to 10 in ten instructions that use all six formats; `asm/sum10.lst` is its
listing, with each instruction's address and 32-bit word in hexadecimal. For each word, write the
format and every field in `asm/decode.csv`, from the word alone: the rules are at the top of the
file, and the first row is a worked example.

How to do it, on paper first:

1. Write the 8 hex digits as 32 bits (each hex digit is 4 bits).
2. Bits [6:0] are the opcode: the opcode table in A1 tells you the format.
3. Cut the other bits into fields with the struct table in A1.
4. For the immediate, gather its pieces in order and sign-extend from bit 31.

The checker decodes the words itself and compares field by field: `python dksf_check.py --only decode`.

If you installed the RISC-V compiler in Step 1, you can build and list `sum10.S` yourself (the
commands are at the top of the file). Change one instruction and see which bits change.

---

## A3: the ALU, `rtl/alu.sv`

*Constructs: [`ex02_always_case.sv`](examples/ex02_always_case.sv), [`ex05_signed.sv`](examples/ex05_signed.sv).*

The ALU computes `res_o = a_i op b_i`, with no clock. The operations, as the RV32I spec defines them:

| `op_i` | Result |
| --- | --- |
| `ALU_ADD`, `ALU_SUB` | `a + b`, `a − b`, modulo 2³² (the carry out of bit 31 is dropped) |
| `ALU_SLL`, `ALU_SRL` | `a` shifted left or right by `b[4:0]` places, filling with zeros |
| `ALU_SRA` | `a` shifted right by `b[4:0]` places, filling with copies of `a[31]` |
| `ALU_SLT` | 1 if `a < b` as two's-complement (signed) numbers, else 0 |
| `ALU_SLTU` | 1 if `a < b` as unsigned numbers, else 0 |
| `ALU_XOR`, `ALU_OR`, `ALU_AND` | bitwise |

Only `b[4:0]` counts for a shift: a 32-bit value has only 32 positions, 0 to 31, so the other 27
bits of `b` must be ignored. Two operations are TODO, and two of the written ones are wrong. The
checker tells you which operations fail; finding why is your job.

Check it with `python dksf_check.py --only alu`, then with other seeds.

---

## A4: the immediate generator, `rtl/imm_gen.sv`

*Constructs: [`ex04_bits.sv`](examples/ex04_bits.sv).*

Many instructions carry a constant inside them, the **immediate**: `addi x5, x5, -1` carries −1.
Each format stores its immediate in different bits of the instruction. `imm_o` is that constant as
a 32-bit number, for the format `imm_type_i`, as the RISC-V spec, section 2.3, defines it:

- I, S, B and J: sign-extended from `insn_i[31]`, which is always the immediate's sign bit;
- U: the upper 20 bits, with 12 zeros below;
- B and J are jump distances in bytes and always even, so bit 0 of their immediate is always 0 and
  is not stored in the instruction.

Draw each format's bits before you write its line: which instruction bit goes to which immediate
bit. Two formats are TODO, and one written format is wrong.

The opcode bits `insn_i[6:0]` are not used by this block: the `_unused` signal at the end of the
file tells lint that this is on purpose ([`ex06_lint_clean.sv`](examples/ex06_lint_clean.sv)
explains it). Keep it.

Check it with `python dksf_check.py --only imm_gen`, then with other seeds.

---

## Lint

*Constructs: [`ex06_lint_clean.sv`](examples/ex06_lint_clean.sv) and `examples/lint_bad/`.*

The chip lints every block with Verilator `-Wall` and refuses a block with any warning. The only
waiver is the one in `lib/kalam/lint_waivers.vlt`, for the frozen package. Run

```sh
python dksf_check.py --only lint
```

before you drop your blocks into the chip (Step 3). Each warning names the file, line and column.
Never switch a warning off: fix the cause.

---

## Specs, debug log and reflection

- **Specs.** Copy `spec/_template.md` to `spec/alu.md` and to `spec/imm_gen.md`, and
  `spec/_uarch_template.md` to `spec/alu_uarch.md`. The uarch file is the microarchitecture you
  present in the Session B review: which sub-blocks, how the operands reach them, how the result
  is chosen, and why. Keep every `##` section of the template and fill it in; no `<placeholder>`
  may remain.
- **Header comments.** Every RTL file starts with a comment saying what the block does.
- **`DEBUG.md`.** At least two real bugs you found, every field filled: the symptom (the exact
  FAIL or warning line), your hypothesis (written *before* you look at the code), the root cause,
  the fix, the proof that the fix works, and the lesson.
- **`REFLECTION.md`.** Five answers, each at least 10 words, and your hours as numbers.

---

## Step 3: your blocks inside the chip

Your files pass the self-check. Now run them inside Kalam-SoC, the virtual prototype of the real
chip, while it runs real firmware. Your `alu.sv` and `imm_gen.sv` already have the chip's module
names and ports, so no wrapper is needed. The chip compiles its own frozen `rv32i_pkg.sv`: give it
**only your two files**, never your package.

You need the `igny-kalam-soc-vp` repository (the Kalam-SoC virtual prototype), with the Week 2
demo `week2_alu_imm`. Open a **new terminal** for this; do not use the `dksf-week2` environment
shell from Step 1.

```sh
# 1. Go to the VP repository and set it up. The VP has its own environment, kalam-vp.
# clone vp  repo or git pull to sync latest files
cd igny-kalam-soc-vp
igny init
export CRUCIBLE_ENV=kalam-vp
export PYTHONDONTWRITEBYTECODE=1
export BUILD="$PWD/../igny-kalam-soc-vp-build"       # the build goes next to the repository

# 2. Tell the VP where your Week 2 files are. Use the full path: go to your dksf-week2 folder,
#    type pwd, and paste what it prints here. For example:
export WEEK2="$HOME/week2/dksf-mentor/dksf-week2"

# 3. Build the chip with YOUR alu and imm_gen in place of the reference ones
igny run cmake -S . -B "$BUILD" \
    -DKALAM_RTL_SRC_alu="$WEEK2/rtl/alu.sv" \
    -DKALAM_RTL_SRC_imm_gen="$WEEK2/rtl/imm_gen.sv"
igny run cmake --build "$BUILD" -j8

# 4. Build the firmware: every demo, including week2_alu_imm
igny run make -C fw BUILD="$BUILD/fw"

# 5. Run the Week 2 test program with your two blocks in shadow mode
igny run vp/kalam_vp.py run "$BUILD/fw/week2_alu_imm.elf" --preset lt --build "$BUILD" \
    --set views.alu=shadow --set views.imm_gen=shadow
```

Step 3 also lints your files with Verilator `-Wall`. If it stops with a warning, the message names
your file and line: fix it there, and run step 3 again. You can also give a relative path instead of
`$WEEK2`; it is taken from the repository root, for example
`-DKALAM_RTL_SRC_alu="../../week2/dksf-mentor/dksf-week2/rtl/alu.sv"`.

### What the views mean

Each block in the chip can run in one of three **views**, chosen with `--set views.BLOCK=...`:

| View | What runs | Use it to |
| --- | --- | --- |
| `model` | the VP's own C++ model of the block (the default) | run firmware fast |
| `rtl` | your RTL only | see what the chip would really do with your block |
| `shadow` | both, side by side, on every use; your RTL's answer is compared with the model's | find the first instruction where your block is wrong |

Start with `shadow`. It stops at the **first** instruction where your block and the model disagree,
and prints the block, the output, both values and the program counter (pc), for example:

```text
SHADOW alu.res_o rtl=0x00000000 model=0x00000001
```

To find out which instruction that was, look up the pc in the program's listing: build one with
`igny run riscv-none-elf-objdump -d "$BUILD/fw/week2_alu_imm.elf" > week2.lst`, and find the pc in
the first column. Then ask: which operation was it, what were its operands, and what should my
block have given?

### What `week2_alu_imm` checks

It runs 27 checks, each one a single instruction: the ten ALU operations at their hardest values,
then negative immediates in all five formats. The list is at the top of `fw/demos/week2_alu_imm.c`
in the VP repository. It prints a dot for each check that holds, or the check's number and `F`, then
the result:

```text
...........................
PASS exit=0                         every check held

....5F.....
FAIL exit=5                         check 5 failed: read check 5 in the list at the top of the file
```

A wrong block also breaks the code around the checks: the compiler uses shifts, compares and
negative immediates for the stack and for printing. So a bug can stop the program before any dot
prints, or print wrong marks after it. That is why you start with shadow: it names the first wrong
instruction, whatever happens afterwards. Fix it, rebuild (steps 3 and 5), and run again.

**Pass means:** `PASS exit=0` with no `SHADOW` line. Then also try `--set views.alu=rtl --set
views.imm_gen=rtl`: your blocks alone should give the same `PASS`.

### Going back to the reference blocks

The block settings stay in the build folder until you remove them with `-U`:

```sh
igny run cmake -S . -B "$BUILD" -UKALAM_RTL_SRC_alu -UKALAM_RTL_SRC_imm_gen
igny run cmake --build "$BUILD" -j8
```

### Waveforms of your block inside the chip

To see every signal of your block for each use, configure with `-DKALAM_RTL_TRACE=ON`, rebuild, and
add `--vcd waves` to the run:

```sh
igny run cmake -S . -B "$BUILD" -DKALAM_RTL_TRACE=ON \
    -DKALAM_RTL_SRC_alu="$WEEK2/rtl/alu.sv" -DKALAM_RTL_SRC_imm_gen="$WEEK2/rtl/imm_gen.sv"
igny run cmake --build "$BUILD" -j8
igny run vp/kalam_vp.py run "$BUILD/fw/week2_alu_imm.elf" --preset lt --build "$BUILD" \
    --set views.alu=shadow --set views.imm_gen=shadow --vcd waves
gtkwave waves/alu.vcd
```

The blocks have no clock, so the file has one sample per use, 10 ns apart. In shadow view the last
sample is the use that differed. Turn tracing off again when you are done
(`-DKALAM_RTL_TRACE=OFF`): it slows the run down.

### If you use the DKSF kit v1.3.0 instead

Copy `dksf-week2` inside the kit folder (with the Week 2 kit add-on unzipped over it), then from
the kit folder:

```sh
make -C sc RTL="alu imm_gen" SRC_alu="../dksf-week2/rtl/alu.sv" SRC_imm_gen="../dksf-week2/rtl/imm_gen.sv"
python3 tools/kalam_vp.py run --set run.firmware=fw/prebuilt/week2_alu_imm.elf \
    --set views.alu=shadow --set views.imm_gen=shadow
```

---

## When something goes wrong

| You see | It means | Do this |
| --- | --- | --- |
| `verilator: not found` or `python: not found` | you are not in the environment | `igny env shell dksf-week2` (Step 1) |
| `COMPILE ERROR` with `%Error` lines | a syntax error in your file | read the first `%Error` line: it names the file and line. Fix that one first; later errors often follow from it |
| `pkg` fails but `alu` passes | your package has a wrong name, width or value | compare each line with the A1 tables |
| A part passes with seed 1 but fails with another | your block is right for some values only | read that seed's FAIL lines |
| Lint warning `WIDTH...` | two sides of an expression have different widths | give every constant a width (`8'd1`, not `1`), and pad narrow signals |
| Lint warning `LATCH` | an output is not assigned on every path of an `always_comb` | add a `default:` or a default value at the top |
| Lint warning `UNUSEDSIGNAL` | an input is never read | read it, or use the `_unused` idiom if leaving it unread is right |
| Step 3: `cmake` cannot find your file | the path in `$WEEK2` is wrong | `ls "$WEEK2/rtl/alu.sv"` must print the file |
| Step 3: `week2_alu_imm.elf` does not exist | your copy of the VP is older than the Week 2 update | ask your mentor for the current VP |
| Step 3: the run ends in `HALT` or `BUDGET` with no dots | a block broke the program before the first check | run with `shadow`: it names the instruction |
| Step 3: the old (reference) result keeps coming back | the build still has old settings, or you did not rebuild | run step 3 again, then step 5 |

---

## Reading for Week 2

- RISC-V Unprivileged ISA, chapter 2 (RV32I): sections 2.2 to 2.6.
- Harris and Harris, *Digital Design and Computer Architecture, RISC-V Edition*: section 5.2
  (arithmetic circuits, shifters) and sections 6.1 to 6.4 (architecture and machine language).
- Sutherland, *RTL Modeling with SystemVerilog*: packages, `typedef enum`, `struct packed`.

## Forge Code

> I will build honestly, own my bugs, test like lives depend on it, respect my teammates and others' work, and share what I learn.

The planted bugs only teach if you find them yourself. Do not publish solutions.
