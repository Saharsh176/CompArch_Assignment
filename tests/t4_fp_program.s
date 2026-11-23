# t4_fp_program.s -- three small FP kernels. Each result is scaled by 1000
# and converted to an integer for printing, so the program prints
#     12000014141000
# i.e. 120000 (a dot product of 120), 1414 (Newton's method for sqrt(2),
# 1.4142135) and 1000 (a Horner evaluation giving 1.0).
# FP code is dependence-heavy: every instruction of the Newton and Horner
# chains consumes the previous result, which is why forwarding matters more
# here than anywhere else.
# (Lab Sheet 5's own t4_fp_program.s was not part of the handout; this
# stand-in computes the same three results and prints the same string, but
# its instruction and cycle counts are its own.)

.text
.globl main
main:
    la   s0, consts
    flw  fs0, 0(s0)             # 1000.0

    # ---- kernel 1: dot product of two 8-element vectors -> 120.0 --------
    la   a0, vec_a
    la   a1, vec_b
    addi t0, zero, 8
    fmv.w.x fa0, zero           # acc = 0.0
dot:
    flw  ft0, 0(a0)
    flw  ft1, 0(a1)
    fmadd.s fa0, ft0, ft1, fa0  # acc += a[i] * b[i]   (load-use on ft1)
    addi a0, a0, 4
    addi a1, a1, 4
    addi t0, t0, -1
    bne  t0, zero, dot
    fmul.s ft2, fa0, fs0
    fcvt.w.s a0, ft2
    addi a7, zero, 1
    ecall                       # print 120000

    # ---- kernel 2: Newton's method, x <- 0.5 * (x + 2/x) -> sqrt(2) ----
    flw  fs1, 4(s0)             # 2.0
    flw  fs2, 8(s0)             # 0.5
    fmv.s fa1, fs1              # x0 = 2.0
    addi t0, zero, 6
newton:
    fdiv.s ft0, fs1, fa1        # 2 / x
    fadd.s ft0, ft0, fa1        # x + 2/x
    fmul.s fa1, ft0, fs2        # * 0.5
    addi t0, t0, -1
    bne  t0, zero, newton
    fmul.s ft2, fa1, fs0
    fcvt.w.s a0, ft2
    addi a7, zero, 1
    ecall                       # print 1414

    # ---- kernel 3: Horner, p(x) = 2x^3 - 3x^2 + x + 1 at x = 1 -> 1.0 --
    la   a2, poly
    flw  fa3, 12(s0)            # x = 1.0
    flw  fa2, 0(a2)             # acc = leading coefficient
    addi t0, zero, 3
horner:
    addi a2, a2, 4
    flw  ft0, 0(a2)
    fmadd.s fa2, fa2, fa3, ft0  # acc = acc * x + c[i]
    addi t0, t0, -1
    bne  t0, zero, horner
    fmul.s ft2, fa2, fs0
    fcvt.w.s a0, ft2
    addi a7, zero, 1
    ecall                       # print 1000

    addi a7, zero, 10
    ecall

.data
consts:
    .float 1000.0, 2.0, 0.5, 1.0
vec_a:
    .float 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0
vec_b:
    .float 8.0, 7.0, 6.0, 5.0, 4.0, 3.0, 2.0, 1.0
poly:
    .float 2.0, -3.0, 1.0, 1.0
