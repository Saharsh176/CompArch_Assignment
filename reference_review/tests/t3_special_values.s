# t3_special_values.s -- the special-value reference of Lab Sheet 5's
# appendix, one case at a time with each flag isolated, plus a few more.
# Self-checking: every case clears fflags, runs one operation, then compares
# the result bits AND the flags it raised against a table of expected values
# taken from the sheet / the RISC-V F specification.
#   s0 = number of failed cases (0 when everything is right; also printed)
#   s1 = bitmask of failed cases        s2 = number of cases run (29)
# The ten fclass results are left in t0-t4 and a2-a6 at the end.

.text
.globl main
main:
    la   gp, consts
    flw  fs0, 0(gp)             # +0.0
    flw  fs1, 4(gp)             # 1.0
    flw  fs2, 8(gp)             # FLT_MAX
    flw  fs3, 12(gp)            # FLT_MIN (smallest normal)
    flw  fs4, 16(gp)            # smallest subnormal
    flw  fs5, 20(gp)            # +inf
    flw  fs6, 24(gp)            # quiet NaN
    flw  fs7, 28(gp)            # signalling NaN
    flw  fs8, 32(gp)            # -1.0
    flw  fs9, 36(gp)            # -0.0
    fneg.s fs10, fs5            # -inf
    fneg.s fs11, fs4            # -smallest subnormal
    la   s3, expected

    # case  0: 0.0 / 0.0 -> canonical NaN, NV
    fsflags zero                # clear all flags
    fdiv.s ft0, fs0, fs0
    fmv.x.w a0, ft0
    jal  ra, check

    # case  1: 1.0 / 0.0 -> +inf, DZ
    fsflags zero                # clear all flags
    fdiv.s ft0, fs1, fs0
    fmv.x.w a0, ft0
    jal  ra, check

    # case  2: FLT_MAX + FLT_MAX -> +inf, OF NX
    fsflags zero                # clear all flags
    fadd.s ft0, fs2, fs2
    fmv.x.w a0, ft0
    jal  ra, check

    # case  3: FLT_MIN * FLT_MIN -> +0, UF NX
    fsflags zero                # clear all flags
    fmul.s ft0, fs3, fs3
    fmv.x.w a0, ft0
    jal  ra, check

    # case  4: min subnormal * 1.0 -> itself, exact
    fsflags zero                # clear all flags
    fmul.s ft0, fs4, fs1
    fmv.x.w a0, ft0
    jal  ra, check

    # case  5: inf - inf -> canonical NaN, NV
    fsflags zero                # clear all flags
    fsub.s ft0, fs5, fs5
    fmv.x.w a0, ft0
    jal  ra, check

    # case  6: qNaN + 1.0 -> canonical NaN, quiet
    fsflags zero                # clear all flags
    fadd.s ft0, fs6, fs1
    fmv.x.w a0, ft0
    jal  ra, check

    # case  7: sNaN + 1.0 -> canonical NaN, NV
    fsflags zero                # clear all flags
    fadd.s ft0, fs7, fs1
    fmv.x.w a0, ft0
    jal  ra, check

    # case  8: sqrt(-1.0) -> canonical NaN, NV
    fsflags zero                # clear all flags
    fsqrt.s ft0, fs8
    fmv.x.w a0, ft0
    jal  ra, check

    # case  9: fmadd(inf, 0.0, qNaN) -> NaN, NV (RISC-V rule)
    fsflags zero                # clear all flags
    fmadd.s ft0, fs5, fs0, fs6
    fmv.x.w a0, ft0
    jal  ra, check

    # case 10: fmin(qNaN, 1.0) -> 1.0: a NaN never wins
    fsflags zero                # clear all flags
    fmin.s ft0, fs6, fs1
    fmv.x.w a0, ft0
    jal  ra, check

    # case 11: fmin(sNaN, 1.0) -> 1.0, NV
    fsflags zero                # clear all flags
    fmin.s ft0, fs7, fs1
    fmv.x.w a0, ft0
    jal  ra, check

    # case 12: fmin(qNaN, qNaN) -> canonical NaN
    fsflags zero                # clear all flags
    fmin.s ft0, fs6, fs6
    fmv.x.w a0, ft0
    jal  ra, check

    # case 13: fmin(-0.0, +0.0) -> -0.0
    fsflags zero                # clear all flags
    fmin.s ft0, fs9, fs0
    fmv.x.w a0, ft0
    jal  ra, check

    # case 14: fmax(-0.0, +0.0) -> +0.0
    fsflags zero                # clear all flags
    fmax.s ft0, fs9, fs0
    fmv.x.w a0, ft0
    jal  ra, check

    # case 15: feq(qNaN, qNaN) -> 0, quiet compare
    fsflags zero                # clear all flags
    feq.s a0, fs6, fs6
    jal  ra, check

    # case 16: flt(qNaN, 1.0) -> 0, NV
    fsflags zero                # clear all flags
    flt.s a0, fs6, fs1
    jal  ra, check

    # case 17: feq(sNaN, 1.0) -> 0, NV
    fsflags zero                # clear all flags
    feq.s a0, fs7, fs1
    jal  ra, check

    # case 18: fneg(sNaN) -> 0xffa00000: a bit operation
    fsflags zero                # clear all flags
    fneg.s ft0, fs7
    fmv.x.w a0, ft0
    jal  ra, check

    # case 19: fle(1.0, sNaN) -> 0, NV
    fsflags zero                # clear all flags
    fle.s a0, fs1, fs7
    jal  ra, check

    # case 20: feq(-0.0, +0.0) -> 1
    fsflags zero                # clear all flags
    feq.s a0, fs9, fs0
    jal  ra, check

    # case 21: flt(-1.0, 1.0) -> 1
    fsflags zero                # clear all flags
    flt.s a0, fs8, fs1
    jal  ra, check

    # case 22: fmax(1.0, -1.0) -> 1.0
    fsflags zero                # clear all flags
    fmax.s ft0, fs1, fs8
    fmv.x.w a0, ft0
    jal  ra, check

    # case 23: fabs(-1.0) -> 1.0
    fsflags zero                # clear all flags
    fabs.s ft0, fs8
    fmv.x.w a0, ft0
    jal  ra, check

    # case 24: fsgnj(1.0, -0.0) -> -1.0
    fsflags zero                # clear all flags
    fsgnj.s ft0, fs1, fs9
    fmv.x.w a0, ft0
    jal  ra, check

    # case 25: fsgnjx(-1.0, -0.0) -> 1.0
    fsflags zero                # clear all flags
    fsgnjx.s ft0, fs8, fs9
    fmv.x.w a0, ft0
    jal  ra, check

    # case 26: sqrt(-0.0) -> -0.0, exact
    fsflags zero                # clear all flags
    fsqrt.s ft0, fs9
    fmv.x.w a0, ft0
    jal  ra, check

    # case 27: inf * 0.0 -> canonical NaN, NV
    fsflags zero                # clear all flags
    fmul.s ft0, fs5, fs0
    fmv.x.w a0, ft0
    jal  ra, check

    # case 28: 1.0 / inf -> +0, exact
    fsflags zero                # clear all flags
    fdiv.s ft0, fs1, fs5
    fmv.x.w a0, ft0
    jal  ra, check

    # ---- fclass.s: one-hot class of each kind of value ------------------
    fclass.s t0, fs10           # -inf          -> 1 << 0
    fclass.s t1, fs8            # -normal       -> 1 << 1
    fclass.s t2, fs11           # -subnormal    -> 1 << 2
    fclass.s t3, fs9            # -0            -> 1 << 3
    fclass.s t4, fs0            # +0            -> 1 << 4
    fclass.s a2, fs4            # +subnormal    -> 1 << 5
    fclass.s a3, fs1            # +normal       -> 1 << 6
    fclass.s a4, fs5            # +inf          -> 1 << 7
    fclass.s a5, fs7            # signalling NaN-> 1 << 8
    fclass.s a6, fs6            # quiet NaN     -> 1 << 9
    fsflags zero                # leave fcsr clean: the cases above were deliberate

    mv   a0, s0
    addi a7, zero, 1
    ecall                       # print the number of failed cases: 0
    addi a7, zero, 10
    ecall


# check: a0 = result bits. Reads the accrued flags, compares both against
# the next row of the expected table, and records any mismatch:
#   s0 = number of failed cases, s1 = bitmask of failed cases, s2 = cases run
check:
    frflags a1                  # the flags the operation under test raised
    lw   t5, 0(s3)              # expected result
    lw   t6, 4(s3)              # expected flags
    bne  a0, t5, bad
    bne  a1, t6, bad
    j    next
bad:
    addi s0, s0, 1
    addi t5, zero, 1
    sll  t5, t5, s2
    or   s1, s1, t5
next:
    addi s3, s3, 8
    addi s2, s2, 1
    ret

.data
consts:
    .float 0.0, 1.0
    .word 0x7f7fffff            # FLT_MAX
    .word 0x00800000            # FLT_MIN
    .word 0x00000001            # smallest subnormal
    .word 0x7f800000            # +inf
    .word 0x7fc00000            # canonical (quiet) NaN
    .word 0x7fa00000            # a signalling NaN: no decimal literal denotes one
    .float -1.0
    .word 0x80000000            # -0.0
expected:
    .word 0x7fc00000, 0x10        #  0: 0.0 / 0.0 -> canonical NaN, NV
    .word 0x7f800000, 0x08        #  1: 1.0 / 0.0 -> +inf, DZ
    .word 0x7f800000, 0x05        #  2: FLT_MAX + FLT_MAX -> +inf, OF NX
    .word 0x00000000, 0x03        #  3: FLT_MIN * FLT_MIN -> +0, UF NX
    .word 0x00000001, 0x00        #  4: min subnormal * 1.0 -> itself, exact
    .word 0x7fc00000, 0x10        #  5: inf - inf -> canonical NaN, NV
    .word 0x7fc00000, 0x00        #  6: qNaN + 1.0 -> canonical NaN, quiet
    .word 0x7fc00000, 0x10        #  7: sNaN + 1.0 -> canonical NaN, NV
    .word 0x7fc00000, 0x10        #  8: sqrt(-1.0) -> canonical NaN, NV
    .word 0x7fc00000, 0x10        #  9: fmadd(inf, 0.0, qNaN) -> NaN, NV (RISC-V rule)
    .word 0x3f800000, 0x00        # 10: fmin(qNaN, 1.0) -> 1.0: a NaN never wins
    .word 0x3f800000, 0x10        # 11: fmin(sNaN, 1.0) -> 1.0, NV
    .word 0x7fc00000, 0x00        # 12: fmin(qNaN, qNaN) -> canonical NaN
    .word 0x80000000, 0x00        # 13: fmin(-0.0, +0.0) -> -0.0
    .word 0x00000000, 0x00        # 14: fmax(-0.0, +0.0) -> +0.0
    .word 0x00000000, 0x00        # 15: feq(qNaN, qNaN) -> 0, quiet compare
    .word 0x00000000, 0x10        # 16: flt(qNaN, 1.0) -> 0, NV
    .word 0x00000000, 0x10        # 17: feq(sNaN, 1.0) -> 0, NV
    .word 0xffa00000, 0x00        # 18: fneg(sNaN) -> 0xffa00000: a bit operation
    .word 0x00000000, 0x10        # 19: fle(1.0, sNaN) -> 0, NV
    .word 0x00000001, 0x00        # 20: feq(-0.0, +0.0) -> 1
    .word 0x00000001, 0x00        # 21: flt(-1.0, 1.0) -> 1
    .word 0x3f800000, 0x00        # 22: fmax(1.0, -1.0) -> 1.0
    .word 0x3f800000, 0x00        # 23: fabs(-1.0) -> 1.0
    .word 0xbf800000, 0x00        # 24: fsgnj(1.0, -0.0) -> -1.0
    .word 0x3f800000, 0x00        # 25: fsgnjx(-1.0, -0.0) -> 1.0
    .word 0x80000000, 0x00        # 26: sqrt(-0.0) -> -0.0, exact
    .word 0x7fc00000, 0x10        # 27: inf * 0.0 -> canonical NaN, NV
    .word 0x00000000, 0x00        # 28: 1.0 / inf -> +0, exact
