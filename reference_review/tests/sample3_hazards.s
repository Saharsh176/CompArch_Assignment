# sample3_hazards.s -- a mixed bag of hazards for the Lab 2 pipeline:
# back-to-back dependences, a load followed by its use, a store of a value
# just computed, a taken branch, a jal/jalr call and return.
# (Lab Sheet 2's Appendix A program was not part of the handout; this is a
# stand-in written for this simulator, so the sheet's 44/19/3 figures do not
# apply to it.)
# Prints 42.

.text
.globl main
main:
    addi t0, zero, 6      # t0 = 6
    addi t1, t0, 1        # distance 1            -> t1 = 7
    la   gp, cell
    sw   t1, 0(gp)        # store a just-computed value
    lw   t2, 0(gp)        # t2 = 7
    add  t3, t2, t2       # load-use              -> t3 = 14
    jal  ra, triple       # call: a0 = 3 * t3 = 42
    beq  a0, zero, skip   # not taken
    addi t4, zero, 1
skip:
    bne  t4, zero, done   # taken
    addi a0, zero, 0      # squashed -- must never execute
done:
    addi a7, zero, 1
    ecall                 # print 42
    addi a7, zero, 10
    ecall                 # exit

triple:
    add  a0, t3, t3
    add  a0, a0, t3
    jalr zero, 0(ra)      # return

.data
cell:
    .word 0
