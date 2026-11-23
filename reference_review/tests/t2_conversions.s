# t2_conversions.s -- conversions and rounding. Exercises every rounding
# mode both statically (the rm operand) and dynamically (fcsr.frm set with
# fsrm, then an instruction with no rm operand), the saturating out-of-range
# cases, and the round-to-nearest-max-magnitude tie.
# Self-checking, exactly like t3_special_values.s:
#   s0 = number of failed cases (0 when everything is right; also printed)
#   s1 = bitmask of failed cases (cases 0-31)   s2 = number of cases run (37)

.text
.globl main
main:
    la   gp, consts
    flw  fs0, 0(gp)             # 2.5
    flw  fs1, 4(gp)             # -2.5
    flw  fs2, 8(gp)             # 3.5
    flw  fs3, 12(gp)            # 1.0
    flw  fs4, 16(gp)            # 2^-24: half an ulp of 1.0
    flw  fs5, 20(gp)            # 3e9: too big for int32, fits uint32
    flw  fs6, 24(gp)            # quiet NaN
    li   s4, 16777217           # 2^24 + 1: needs 25 significant bits
    addi s5, zero, -1           # 0xffffffff
    la   s3, expected

    # case  0: fcvt.w.s(2.5, rne) -> 2
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs0, rne
    jal  ra, check

    # case  1: fcvt.w.s(2.5, rtz) -> 2
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs0, rtz
    jal  ra, check

    # case  2: fcvt.w.s(2.5, rdn) -> 2
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs0, rdn
    jal  ra, check

    # case  3: fcvt.w.s(2.5, rup) -> 3
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs0, rup
    jal  ra, check

    # case  4: fcvt.w.s(2.5, rmm) -> 3
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs0, rmm
    jal  ra, check

    # case  5: fcvt.w.s(-2.5, rne) -> -2
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs1, rne
    jal  ra, check

    # case  6: fcvt.w.s(-2.5, rtz) -> -2
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs1, rtz
    jal  ra, check

    # case  7: fcvt.w.s(-2.5, rdn) -> -3
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs1, rdn
    jal  ra, check

    # case  8: fcvt.w.s(-2.5, rup) -> -2
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs1, rup
    jal  ra, check

    # case  9: fcvt.w.s(-2.5, rmm) -> -3
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs1, rmm
    jal  ra, check

    # case 10: fcvt.w.s(3.5, rne) -> 4
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs2, rne
    jal  ra, check

    # case 11: fcvt.w.s(3.5, rtz) -> 3
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs2, rtz
    jal  ra, check

    # case 12: fcvt.w.s(3.5, rdn) -> 3
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs2, rdn
    jal  ra, check

    # case 13: fcvt.w.s(3.5, rup) -> 4
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs2, rup
    jal  ra, check

    # case 14: fcvt.w.s(3.5, rmm) -> 4
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs2, rmm
    jal  ra, check

    # case 15: frm=rne, fcvt.w.s(-2.5) with no rm operand -> -2
    fsflags zero                # clear all flags
    addi t0, zero, 0
    fsrm t0
    fcvt.w.s a0, fs1
    jal  ra, check

    # case 16: frm=rtz, fcvt.w.s(-2.5) with no rm operand -> -2
    fsflags zero                # clear all flags
    addi t0, zero, 1
    fsrm t0
    fcvt.w.s a0, fs1
    jal  ra, check

    # case 17: frm=rdn, fcvt.w.s(-2.5) with no rm operand -> -3
    fsflags zero                # clear all flags
    addi t0, zero, 2
    fsrm t0
    fcvt.w.s a0, fs1
    jal  ra, check

    # case 18: frm=rup, fcvt.w.s(-2.5) with no rm operand -> -2
    fsflags zero                # clear all flags
    addi t0, zero, 3
    fsrm t0
    fcvt.w.s a0, fs1
    jal  ra, check

    # case 19: frm=rmm, fcvt.w.s(-2.5) with no rm operand -> -3
    fsflags zero                # clear all flags
    addi t0, zero, 4
    fsrm t0
    fcvt.w.s a0, fs1
    jal  ra, check

    # case 20: 1 + 2^-24 under rne: the tie goes to even, 1.0
    fsflags zero                # clear all flags
    fsrm zero                   # back to rne
    fadd.s ft0, fs3, fs4, rne
    fmv.x.w a0, ft0
    jal  ra, check

    # case 21: 1 + 2^-24 under rmm: the tie goes away, 1.0000001
    fsflags zero                # clear all flags
    fadd.s ft0, fs3, fs4, rmm
    fmv.x.w a0, ft0
    jal  ra, check

    # case 22: 1 + 2^-24 under rtz -> 1.0
    fsflags zero                # clear all flags
    fadd.s ft0, fs3, fs4, rtz
    fmv.x.w a0, ft0
    jal  ra, check

    # case 23: 1 + 2^-24 under rup -> 1.0000001
    fsflags zero                # clear all flags
    fadd.s ft0, fs3, fs4, rup
    fmv.x.w a0, ft0
    jal  ra, check

    # case 24: fcvt.wu.s(-2.5) -> 0, NV only (clipped, not inexact)
    fsflags zero                # clear all flags
    fcvt.wu.s a0, fs1, rne
    jal  ra, check

    # case 25: fcvt.wu.s(2.5, rup) -> 3
    fsflags zero                # clear all flags
    fcvt.wu.s a0, fs0, rup
    jal  ra, check

    # case 26: fcvt.w.s(NaN) -> INT_MAX, NV
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs6
    jal  ra, check

    # case 27: fcvt.wu.s(NaN) -> UINT_MAX, NV
    fsflags zero                # clear all flags
    fcvt.wu.s a0, fs6
    jal  ra, check

    # case 28: fcvt.w.s(3e9) -> saturates at INT_MAX, NV
    fsflags zero                # clear all flags
    fcvt.w.s a0, fs5
    jal  ra, check

    # case 29: fcvt.w.s(-3e9) -> saturates at INT_MIN, NV
    fsflags zero                # clear all flags
    fneg.s ft1, fs5
    fcvt.w.s a0, ft1
    jal  ra, check

    # case 30: fcvt.wu.s(3e9) -> 3000000000, exact
    fsflags zero                # clear all flags
    fcvt.wu.s a0, fs5
    jal  ra, check

    # case 31: fcvt.s.w(2^24+1, rne) -> 2^24, NX
    fsflags zero                # clear all flags
    fcvt.s.w ft0, s4, rne
    fmv.x.w a0, ft0
    jal  ra, check

    # case 32: fcvt.s.w(2^24+1, rmm) -> 2^24+2, NX
    fsflags zero                # clear all flags
    fcvt.s.w ft0, s4, rmm
    fmv.x.w a0, ft0
    jal  ra, check

    # case 33: fcvt.s.w(2^24+1, rup) -> 2^24+2, NX
    fsflags zero                # clear all flags
    fcvt.s.w ft0, s4, rup
    fmv.x.w a0, ft0
    jal  ra, check

    # case 34: fcvt.s.w(-1) -> -1.0, exact
    fsflags zero                # clear all flags
    fcvt.s.w ft0, s5
    fmv.x.w a0, ft0
    jal  ra, check

    # case 35: fcvt.s.wu(0xffffffff, rne) -> 2^32, NX
    fsflags zero                # clear all flags
    fcvt.s.wu ft0, s5, rne
    fmv.x.w a0, ft0
    jal  ra, check

    # case 36: fcvt.s.wu(0xffffffff, rtz) -> largest float below 2^32, NX
    fsflags zero                # clear all flags
    fcvt.s.wu ft0, s5, rtz
    fmv.x.w a0, ft0
    jal  ra, check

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
    .float 2.5, -2.5, 3.5, 1.0
    .word 0x33800000            # 2^-24
    .float 3e9
    .word 0x7fc00000            # quiet NaN
expected:
    .word 0x00000002, 0x01        #  0: fcvt.w.s(2.5, rne) -> 2
    .word 0x00000002, 0x01        #  1: fcvt.w.s(2.5, rtz) -> 2
    .word 0x00000002, 0x01        #  2: fcvt.w.s(2.5, rdn) -> 2
    .word 0x00000003, 0x01        #  3: fcvt.w.s(2.5, rup) -> 3
    .word 0x00000003, 0x01        #  4: fcvt.w.s(2.5, rmm) -> 3
    .word 0xfffffffe, 0x01        #  5: fcvt.w.s(-2.5, rne) -> -2
    .word 0xfffffffe, 0x01        #  6: fcvt.w.s(-2.5, rtz) -> -2
    .word 0xfffffffd, 0x01        #  7: fcvt.w.s(-2.5, rdn) -> -3
    .word 0xfffffffe, 0x01        #  8: fcvt.w.s(-2.5, rup) -> -2
    .word 0xfffffffd, 0x01        #  9: fcvt.w.s(-2.5, rmm) -> -3
    .word 0x00000004, 0x01        # 10: fcvt.w.s(3.5, rne) -> 4
    .word 0x00000003, 0x01        # 11: fcvt.w.s(3.5, rtz) -> 3
    .word 0x00000003, 0x01        # 12: fcvt.w.s(3.5, rdn) -> 3
    .word 0x00000004, 0x01        # 13: fcvt.w.s(3.5, rup) -> 4
    .word 0x00000004, 0x01        # 14: fcvt.w.s(3.5, rmm) -> 4
    .word 0xfffffffe, 0x01        # 15: frm=rne, fcvt.w.s(-2.5) with no rm operand -> -2
    .word 0xfffffffe, 0x01        # 16: frm=rtz, fcvt.w.s(-2.5) with no rm operand -> -2
    .word 0xfffffffd, 0x01        # 17: frm=rdn, fcvt.w.s(-2.5) with no rm operand -> -3
    .word 0xfffffffe, 0x01        # 18: frm=rup, fcvt.w.s(-2.5) with no rm operand -> -2
    .word 0xfffffffd, 0x01        # 19: frm=rmm, fcvt.w.s(-2.5) with no rm operand -> -3
    .word 0x3f800000, 0x01        # 20: 1 + 2^-24 under rne: the tie goes to even, 1.0
    .word 0x3f800001, 0x01        # 21: 1 + 2^-24 under rmm: the tie goes away, 1.0000001
    .word 0x3f800000, 0x01        # 22: 1 + 2^-24 under rtz -> 1.0
    .word 0x3f800001, 0x01        # 23: 1 + 2^-24 under rup -> 1.0000001
    .word 0x00000000, 0x10        # 24: fcvt.wu.s(-2.5) -> 0, NV only (clipped, not inexact)
    .word 0x00000003, 0x01        # 25: fcvt.wu.s(2.5, rup) -> 3
    .word 0x7fffffff, 0x10        # 26: fcvt.w.s(NaN) -> INT_MAX, NV
    .word 0xffffffff, 0x10        # 27: fcvt.wu.s(NaN) -> UINT_MAX, NV
    .word 0x7fffffff, 0x10        # 28: fcvt.w.s(3e9) -> saturates at INT_MAX, NV
    .word 0x80000000, 0x10        # 29: fcvt.w.s(-3e9) -> saturates at INT_MIN, NV
    .word 0xb2d05e00, 0x00        # 30: fcvt.wu.s(3e9) -> 3000000000, exact
    .word 0x4b800000, 0x01        # 31: fcvt.s.w(2^24+1, rne) -> 2^24, NX
    .word 0x4b800001, 0x01        # 32: fcvt.s.w(2^24+1, rmm) -> 2^24+2, NX
    .word 0x4b800001, 0x01        # 33: fcvt.s.w(2^24+1, rup) -> 2^24+2, NX
    .word 0xbf800000, 0x00        # 34: fcvt.s.w(-1) -> -1.0, exact
    .word 0x4f800000, 0x01        # 35: fcvt.s.wu(0xffffffff, rne) -> 2^32, NX
    .word 0x4f7fffff, 0x01        # 36: fcvt.s.wu(0xffffffff, rtz) -> largest float below 2^32, NX
