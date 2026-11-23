# m_ext.s -- the RV32M extension, including the two defined corner cases of
# division (by zero, and INT_MIN / -1). No pipeline change was needed for any
# of these instructions: they arrive through the ISA registry.
# Prints 42.

.text
.globl main
main:
    addi t0, zero, 6
    addi t1, zero, 7
    mul  s0, t0, t1       # 42
    addi t2, zero, -3
    mul  s1, t0, t2       # -18            = 0xffffffee
    li   t3, 0x7fffffff
    mulh   s2, t3, t3     # high(0x7fffffff^2)        = 0x3fffffff
    mulhu  s3, t2, t2     # high(0xfffffffd^2)        = 0xfffffffa
    mulhsu s4, t2, t3     # high(-3 * 0x7fffffff)     = 0xfffffffe
    addi t4, zero, 100
    div  s5, t4, t1       # 14
    rem  s6, t4, t1       # 2
    div  s7, t4, t2       # -33            = 0xffffffdf
    rem  s8, t4, t2       # 1   (sign follows the dividend)
    divu s9, t2, t1       # 0xfffffffd / 7 = 0x24924924
    remu s10, t2, t1      # 0xfffffffd % 7 = 1
    div  s11, t4, zero    # divide by zero -> all ones
    rem  a1, t4, zero     # ... and the remainder is the dividend: 100
    li   t5, 0x80000000
    addi t6, zero, -1
    div  a2, t5, t6       # overflow: INT_MIN / -1 = INT_MIN
    rem  a3, t5, t6       # ... remainder 0
    divu a4, t4, zero     # 0xffffffff
    mv   a0, s0
    addi a7, zero, 1
    ecall                 # print 42
    addi a7, zero, 10
    ecall
