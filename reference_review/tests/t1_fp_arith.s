# t1_fp_arith.s -- loads, stores, moves and the arithmetic instructions.
# FP dependences are handled by exactly the Lab 3 machinery: the
# fadd -> fmul pair forwards from EX/MEM, and flw -> fmul is the program's
# single load-use stall.
# (Lab Sheet 5's own test programs were not part of the handout; this is a
# stand-in written for this simulator, so the sheet's cycle counts do not
# apply to it.)
# Prints 14.

.text
.globl main
main:
    la   a0, vals
    flw  fs1, 0(a0)             # 1.5
    flw  fs2, 4(a0)             # 2.25
    fadd.s fs0, fs1, fs2        # 3.75        produces fs0
    fmul.s fs3, fs0, fs0        # 14.0625     consumes fs0 one instruction later
    flw  fs4, 8(a0)             # 3.0
    fmul.s fs5, fs4, fs4        # 9.0         LOAD-USE: one stall, then MEM/WB
    fsub.s fs6, fs5, fs1        # 7.5
    fdiv.s fs7, fs6, fs4        # 2.5
    fsqrt.s fs8, fs5            # 3.0
    fmadd.s fs9, fs1, fs2, fs4  # 1.5*2.25 + 3.0 = 6.375   (three sources)
    fmsub.s fs10, fs1, fs2, fs4 # 1.5*2.25 - 3.0 = 0.375
    fnmsub.s fs11, fs1, fs2, fs4 # -(1.5*2.25) + 3.0 = -0.375
    fnmadd.s ft8, fs1, fs2, fs4  # -(1.5*2.25) - 3.0 = -6.375
    fdiv.s ft0, fs1, fs4        # 0.5: exact
    fdiv.s ft1, fs2, fs4        # 0.75: exact
    fdiv.s ft2, fs4, fs1        # 2.0: exact
    fdiv.s ft3, fs1, fs0        # 1.5/3.75 = 0.4: INEXACT -> NX
    fmv.s  ft4, fs9             # 6.375
    fneg.s ft5, fs9             # -6.375
    fabs.s ft6, ft5             # 6.375
    fsw  fs3, 12(a0)            # store 14.0625 ...
    lw   t0, 12(a0)             # ... and read its bits back as an integer
    fmv.x.w t1, fs9             # raw bits of 6.375
    fmv.w.x ft7, t0             # and back into the f file
    fcvt.w.s a0, fs3, rtz       # 14 (inexact, but NX is already set)
    addi a7, zero, 1
    ecall                       # print 14
    addi a7, zero, 10
    ecall

.data
vals:
    .float 1.5, 2.25, 3.0
    .word 0
