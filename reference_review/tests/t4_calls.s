# t4_calls.s -- calls and returns. jal is redirected in IF and costs nothing;
# jalr (every `ret`) is never predicted and costs 2 cycles, whatever the
# predictor. The stack reloads give load-use stalls.
# (Lab Sheet 4's own t4_calls.s was not part of the handout; this is a
# stand-in written for this simulator, so the sheet's 219-instruction figures
# do not apply to it.)
# Prints 63:  sum over i = 6..1 of (2i + i).

.text
.globl main
main:
    li   sp, 0x8000       # stack top
    addi s0, zero, 0      # accumulator
    addi s1, zero, 6      # loop counter
loop:
    mv   a0, s1
    jal  ra, f            # call f(i) -> a0 = 3i
    add  s0, s0, a0
    addi s1, s1, -1
    bne  s1, zero, loop
    mv   a0, s0
    addi a7, zero, 1
    ecall                 # print 63
    addi a7, zero, 10
    ecall                 # exit

# f(x) = twice(x) + x. Not a leaf: saves ra and its argument on the stack.
f:
    addi sp, sp, -8
    sw   ra, 4(sp)
    sw   a0, 0(sp)
    jal  ra, twice        # a0 = 2x
    lw   t0, 0(sp)        # reload x
    add  a0, a0, t0       # load-use              -> a0 = 3x
    lw   ra, 4(sp)
    addi sp, sp, 8
    ret

twice:
    slli a0, a0, 1
    ret
