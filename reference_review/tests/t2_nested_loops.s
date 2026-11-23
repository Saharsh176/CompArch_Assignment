# t2_nested_loops.s -- Lab Sheet 4. An inner loop of 3 iterations run 4 times.
# (Reconstructed from the sheet's description; the original file was not
# part of the handout. Branch outcomes and instruction count match.)
#   inner branch: T T N  T T N  T T N  T T N     (12 executions)
#   outer branch: T T T N                        ( 4 executions)
#   52 instructions retired, 16 branches
#   mispredicts: not-taken 11, btfn 5, 1bit 10, 2bit 7
#   cycles:      78, 66, 76, 70
# Prints 22  (4 x 3 from the inner counts, plus 4+3+2+1 from the outer).

.text
.globl main
main:
    addi t0, zero, 4      # outer counter
    addi t2, zero, 0      # total
    addi t3, zero, 3      # inner trip count
outer:
    addi t1, zero, 0      # j = 0
inner:
    addi t1, t1, 1        # j++
    bne  t1, t3, inner    # backward: taken twice, then falls out
    add  t2, t2, t1       # total += 3
    add  t2, t2, t0       # total += outer counter
    addi t0, t0, -1
    bne  t0, zero, outer  # backward: taken three times
    mv   a0, t2
    addi a7, zero, 1
    ecall                 # print 22
    addi a7, zero, 10
    ecall                 # exit
