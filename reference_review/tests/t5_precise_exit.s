# t5_precise_exit.s -- precise state at exit.
# The instructions that follow the final ecall are fetched, decoded and even
# executed in EX before the ecall reaches WB and stops the machine. They must
# leave no trace: no register write, no memory write, and no fcsr flag --
# fcsr is written in EX, so the pipeline has to put it back.
# Prints 7. The oracle ends with fcsr = 0 and the word at `cell` still 7.

.text
.globl main
main:
    la   gp, cell
    lw   a0, 0(gp)        # a0 = 7
    addi a7, zero, 1
    ecall                 # print 7
    addi a7, zero, 10
    ecall                 # exit -- nothing below may take effect
    fdiv.s ft0, ft1, ft1  # 0.0 / 0.0 would raise NV in EX
    sw   zero, 0(gp)      # would overwrite the 7
    addi a0, zero, 99     # would change a0
    fsqrt.s ft2, ft0
    jal  zero, main

.data
cell:
    .word 7
