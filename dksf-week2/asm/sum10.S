# sum10.S - A2: add 1 + 2 + ... + 10 and keep the result in data memory.
# Ten instructions that use all six RV32I formats. Build and list it (needs the RISC-V GCC in Crucible):
#     riscv-none-elf-gcc -march=rv32i -mabi=ilp32 -nostdlib -Ttext=0 -o sum10.elf sum10.S
#     riscv-none-elf-objdump -d -M no-aliases sum10.elf
# sum10.lst is that listing, made for you, in case the compiler is not installed.
    .globl _start
_start:
    addi  t0, zero, 0        # sum = 0
    addi  t1, zero, 1        # i = 1
    addi  t2, zero, 11       # stop when i reaches 11
loop:
    add   t0, t0, t1         # sum = sum + i
    addi  t1, t1, 1          # i = i + 1
    blt   t1, t2, loop       # while i < 11, go back
    lui   t3, 0x10000        # t3 = 0x1000_0000, the start of data memory
    sw    t0, 4(t3)          # store the sum at 0x1000_0004
    lw    t4, 4(t3)          # read it back
    jal   zero, 0            # stop here: jump to this same instruction forever
