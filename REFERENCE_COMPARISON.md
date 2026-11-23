# Reference comparison and review notes

## Scope

This package is based on the submitted `fixed_v3` project and was compared with the supplied
full-marks archive `Final_2024A7PS0084H_2024A7PS0101H.zip`.

The reference archive is a smaller project snapshot (56 ZIP entries); the v3 project has a
larger test and support tree. The implementations share the same broad module boundaries
(assembler, CPU state, decoder/executor, RV32I/M/F and CSR support, pipeline, UI), but their
source files are not interchangeable drop-ins. This review therefore keeps the v3 project
as the base and uses the reference's assembly tests as additional regression coverage.

## Changes made after v3

1. **Precise FP state at pipeline termination.** Each instruction now carries an `fcsr_after`
   snapshot from EX through MEM/WB. When an older instruction exits or faults at WB, the
   simulator restores that snapshot so younger speculative FP instructions cannot leave
   floating-point flags behind.
2. **Retirement-precise FP visibility.** `fp_used` is now set when an FP/FP-CSR instruction
   retires, rather than when it merely executes in EX. A younger FP instruction squashed by
   an older `ecall` therefore cannot change the visible architectural register dump.
3. **FP CSR aliases.** One-operand forms `fsflags rs1`, `fsrm rs1`, and `fscsr rs1` are accepted
   as write-only aliases, in addition to the existing two-operand forms. This supports the
   reference's conversion/rounding tests.
4. **Assembler immediate validation.** Immediate validation now checks the original numeric
   literal before its 32-bit representation can wrap. For example, `addi x1, x0, 4294967295`
   and `lw x1, 4294967295(x2)` are rejected instead of being interpreted as `-1`.
   Unsigned 32-bit data values such as `.word 0xffffffff` remain accepted.
5. **Batch output compatibility.** The legacy pipeline banner is suppressed in batch mode so
   the program's printed output matches the reference harness's expected output region.
6. **Expanded regression inputs.** The reference's `m_ext.s`, `t1_fp_arith.s`,
   `t2_conversions.s`, `t3_special_values.s`, `t4_fp_program.s`, and `t5_precise_exit.s`
   are included in the project's normal test set. The full reference assembly suite and its
   original test harness are also preserved under `reference_review/`.

## Verification performed on this package

- `make clean all`: passed; no GCC warnings with `-Wall -Wextra -Wpedantic`.
- `make test`: **869 checks, 0 failures**.
- `make test-extended`: **55 checks, 0 failures**.
- UndefinedBehaviorSanitizer build (`-fsanitize=undefined -fno-sanitize-recover=all`), followed by
  `make test` and `make test-extended`: **passed with no sanitizer findings**. The first sanitizer
  run exposed a signed-left-shift in the `li` pseudo-instruction splitter; this was corrected by
  replacing the negative-capable shift with multiplication by 4096, then the full sanitizer run
  passed.
- The reference's 1,280-check harness was run against this implementation: **1,280 passed, 0 failed**.
  An earlier revision failed 10 cycle-accounting identities (`sample3_hazards.s`, `t4_calls.s`, stall
  modes). Cause: stalls were added to the global counter the moment ID held an instruction, so a
  wrong-path instruction stalled in ID after the final exit `ecall` (never retired) was still counted,
  making `stalls` one too high. Stalls are now carried with the held instruction through the latches
  and committed at WB only when it retires, matching how the control-flow counters already work.
  Forwarding counters (`fwd_ex`/`fwd_mem`) had the same flaw (counted in EX, so an instruction
  that forwarded and then faulted at WB was still counted) and are now committed at WB too.
  Cycle totals, registers and output were never affected.

## Important compatibility decision

The JALR misalignment behaviour from v3 has been retained to preserve the assignment's
provided golden behaviour, as discussed in the earlier review. This is an assignment-compatibility
choice, not a claim of complete architectural exception compliance.

## Reproducing the reference comparison

From the project root:

```bash
make clean all
python3 reference_review/tests/run_tests.py
```

The reference harness is expected to report `1280 checks, 0 failed`.

## Recommendation

All known discrepancies against the reference harness are closed. Do not infer complete RV32I/RV32F
compliance from these regression results alone.
