# t3_alternating.s -- Lab Sheet 4. A forward branch whose outcome alternates
# T N T N T N T N: the pattern no single-branch history can represent.
# (Reconstructed from the sheet's description; the original file was not
# part of the handout. Branch outcomes and instruction count match.)
#   forward branch : T N T N T N T N   (8 executions)
#   loop branch    : T T T T T T T N   (8 executions)
#   50 instructions retired, 16 branches, 4 jal
#   mispredicts: not-taken 11, btfn 5, 1bit 10, 2bit 10
#   cycles:      76, 64, 74, 74
# Prints 44: t3 counts odd iterations (4), t4 counts even ones (4) -> 4*10+4.

.text
.globl main
main:
    addi t1, zero, 8      # loop bound (t0 = i starts at 0 from reset)
loop:
    andi t2, t0, 1        # t2 = i & 1
    beq  t2, zero, even   # FORWARD branch: taken when i is even
    addi t3, t3, 10       # odd iteration
    j    join
even:
    addi t4, t4, 1        # even iteration
join:
    addi t0, t0, 1        # i++
    bne  t0, t1, loop     # backward loop branch
    add  a0, t3, t4
    addi a7, zero, 1
    ecall                 # print 44
    addi a7, zero, 10
    ecall                 # exit
