#!/usr/bin/env python3
"""Regression suite for the RV32 pipeline simulator.  Run with `make test`.

For every program in tests/ it runs the single-cycle oracle and every
pipeline configuration, and checks:

  1. the program exits cleanly;
  2. every x register, every f register, fcsr and every printed character
     match the single-cycle oracle;
  3. `retired` equals the oracle's instruction count;
  4. the cycle-accounting identities hold exactly:
        classic model :  cycles = retired + stalls + flushes + 4
        predict model :  cycles = retired + 4 + 2*redirects + stalls
                         redirects = mispredicts + jalr
  5. where a lab sheet publishes reference figures for a program whose
     source the sheet also gives, the figures match (GOLDEN_STATS);
  6. expected final register values / printed output (GOLDEN_STATE).
"""

import os
import re
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
RVSIM = os.path.join(os.path.dirname(ROOT), "rvsim")

PREDICTORS = ["not-taken", "btfn", "1bit", "2bit"]
HAZARDS = ["forward", "stall"]

X_ABI = ("zero ra sp gp tp t0 t1 t2 s0 s1 a0 a1 a2 a3 a4 a5 a6 a7 "
         "s2 s3 s4 s5 s6 s7 s8 s9 s10 s11 t3 t4 t5 t6").split()
F_ABI = ("ft0 ft1 ft2 ft3 ft4 ft5 ft6 ft7 fs0 fs1 fa0 fa1 fa2 fa3 fa4 fa5 fa6 fa7 "
         "fs2 fs3 fs4 fs5 fs6 fs7 fs8 fs9 fs10 fs11 ft8 ft9 ft10 ft11").split()


def fbits(x):
    """IEEE-754 single bit pattern of a Python float."""
    return struct.unpack("<I", struct.pack("<f", x))[0]


# --------------------------------------------------------------------------
# Reference figures published in the lab sheets, for programs whose source
# the sheets give (or describe precisely enough to reconstruct).
# key: (program, mode) -> {stat: value}
# --------------------------------------------------------------------------
GOLDEN_STATS = {}


def classic(prog, stall, fwd):
    c, s, f = stall
    GOLDEN_STATS[(prog, "classic-stall")] = dict(cycles=c, stalls=s, flushes=f)
    c, s, f, fe, fm = fwd
    GOLDEN_STATS[(prog, "classic-forward")] = dict(cycles=c, stalls=s, flushes=f,
                                                   fwd_ex=fe, fwd_mem=fm)


# Lab Sheet 2 section 7 and Lab Sheet 3 section 9 (both tables).
classic("micro.s",                    (15, 6, 0),    (9, 0, 0, 2, 1))
classic("sample1_sum_loop.s",         (108, 40, 11), (68, 0, 11, 13, 11))
classic("sample2_mem_and_branches.s", (26, 8, 1),    (18, 0, 1, 2, 2))
classic("sample4_data_hazards.s",     (69, 35, 1),   (36, 2, 1, 9, 7))
GOLDEN_STATS[("sample4_data_hazards.s", "classic-forward")]["load_use"] = 2

# Lab Sheet 3 appendix A: the same program on the Lab 4/5 timing model.
GOLDEN_STATS[("sample4_data_hazards.s", "not-taken/forward")] = dict(
    cycles=37, stalls=2, forwards=19, redirects=1)
GOLDEN_STATS[("sample4_data_hazards.s", "not-taken/stall")] = dict(
    cycles=62, stalls=27, redirects=1)

# Lab Sheet 4 section 9: cycles and mispredicts per predictor.
LAB4 = {
    #                      instrs branches  cycles(nt,btfn,1bit,2bit)  mispredicts          jal
    "t1_counted_loop.s": (37, 10, (59, 43, 45, 45), (9, 1, 2, 2),    0),
    "t2_nested_loops.s": (52, 16, (78, 66, 76, 70), (11, 5, 10, 7),  0),
    "t3_alternating.s":  (50, 16, (76, 64, 74, 74), (11, 5, 10, 10), 4),
}
for prog, (instrs, branches, cycles, misses, jal) in LAB4.items():
    for pred, c, m in zip(PREDICTORS, cycles, misses):
        GOLDEN_STATS[(prog, pred + "/forward")] = dict(
            cycles=c, retired=instrs, branches=branches, mispredicts=m,
            jal=jal, jalr=0, stalls=0, redirects=m)

# --------------------------------------------------------------------------
# Expected architectural results.  "out" is the program's printed output;
# register names are ABI names; values are 32-bit patterns.
# --------------------------------------------------------------------------
GOLDEN_STATE = {
    "sample1_sum_loop.s": dict(out="55", t1=55, a0=55),
    "sample2_mem_and_branches.s": dict(a0=0xfffffff6, a1=0xf6, a2=1),
    "sample3_hazards.s": dict(out="42", a0=42, t1=7, t2=7, t3=14, t4=1),
    "micro.s": dict(t0=5, t1=15, t2=20),
    "sample4_data_hazards.s": dict(   # Lab Sheet 3 appendix: expected final registers
        out="36", t0=5, t1=15, t2=20, t3=5, t4=8, t5=9, t6=8, s0=1, s1=2, s2=3,
        s3=15, s4=7, s5=8, s6=20, s7=28, s8=36, s9=36, s10=4, s11=4, a0=36, gp=0x78),
    "t1_counted_loop.s": dict(out="55", a0=55),
    "t2_nested_loops.s": dict(out="22", a0=22),
    "t3_alternating.s": dict(out="44", a0=44),
    "t4_calls.s": dict(out="63", s0=63),
    "m_ext.s": dict(
        out="42", s0=42, s1=0xffffffee, s2=0x3fffffff, s3=0xfffffffa, s4=0xfffffffe,
        s5=14, s6=2, s7=0xffffffdf, s8=1, s9=0x24924924, s10=1, s11=0xffffffff,
        a1=100, a2=0x80000000, a3=0, a4=0xffffffff),
    "t1_fp_arith.s": dict(
        out="14", fcsr=0x01,
        fs0=fbits(3.75), fs3=fbits(14.0625), fs5=fbits(9.0), fs6=fbits(7.5),
        fs7=fbits(2.5), fs8=fbits(3.0), fs9=fbits(6.375), fs10=fbits(0.375),
        fs11=fbits(-0.375), ft8=fbits(-6.375), ft0=fbits(0.5), ft1=fbits(0.75),
        ft2=fbits(2.0), ft3=fbits(0.4), ft4=fbits(6.375), ft5=fbits(-6.375),
        ft6=fbits(6.375), ft7=fbits(14.0625), t0=fbits(14.0625), t1=fbits(6.375)),
    # self-checking: s0 = failed cases, s2 = cases run
    "t2_conversions.s": dict(out="0", s0=0, s1=0, s2=37),
    "t3_special_values.s": dict(
        out="0", s0=0, s1=0, s2=29, fcsr=0,
        t0=1 << 0, t1=1 << 1, t2=1 << 2, t3=1 << 3, t4=1 << 4,
        a2=1 << 5, a3=1 << 6, a4=1 << 7, a5=1 << 8, a6=1 << 9),
    "t5_precise_exit.s": dict(out="7", a0=7),
    # Lab Sheet 5: "It prints 12000014141000"
    "t4_fp_program.s": dict(out="12000014141000", fa0=fbits(120.0), fa2=fbits(1.0),
                            fa1=fbits(1.4142135)),
}

# --------------------------------------------------------------------------


def run(prog, args):
    r = subprocess.run([RVSIM, os.path.join("tests", prog)] + args, cwd=ROOT,
                       capture_output=True, text=True, timeout=60)
    return parse(r.stdout)


def parse(text):
    res = dict(regs={}, reglines=[], stats={}, status=None, out="")
    marker = "\n---------------------------- registers"
    head = text.split(marker)[0] if marker in text else text
    # everything after the "assembled ..." line and before the dump is program output
    res["out"] = head.split("\n", 1)[1].strip() if "\n" in head else ""

    for line in text.splitlines():
        if re.match(r"^(x|f)\d", line):
            res["reglines"].append(line.rstrip())
            for idx, name, val in re.findall(r"([xf]\d+)\s*/(\w+)\s*=0x([0-9a-f]{8})", line):
                res["regs"][name] = int(val, 16)
        elif line.startswith("fcsr"):
            res["reglines"].append(line.rstrip())
            res["regs"]["fcsr"] = int(re.search(r"0x([0-9a-f]+)", line).group(1), 16)
        elif line.startswith("status"):
            m = re.match(r"status = (\w+)\s+cycles = (\d+)", line)
            res["status"], res["stats"]["cycles"] = m.group(1), int(m.group(2))
        elif line.startswith("pipeline:"):                      # classic summary line
            for k, v in re.findall(r"(\w+)=(\d+)(?![\d.])", line):
                res["stats"][k] = int(v)
        else:                                                   # predict stats block
            m = re.match(r"(\w+)\s+= (\d+)\b(?!\.)", line)
            if m:
                res["stats"][m.group(1)] = int(m.group(2))
    return res


def modes():
    yield "classic-stall", ["--pipeline"]
    yield "classic-forward", ["--pipeline-forward"]
    for p in PREDICTORS:
        for h in HAZARDS:
            yield "%s/%s" % (p, h), ["--batch", "--predictor", p, "--hazard", h]


def main():
    if not os.path.exists(RVSIM):
        sys.exit("rvsim not built: run `make` first")

    progs = sorted(f for f in os.listdir(HERE) if f.endswith(".s"))
    checks = failures = 0

    def check(ok, what):
        nonlocal checks, failures
        checks += 1
        if not ok:
            failures += 1
            print("  FAIL  " + what)

    for prog in progs:
        ref = run(prog, ["--batch", "--single-cycle"])
        instrs = ref["stats"].get("cycles")
        check(ref["status"] == "ECALL_EXIT", "%s: single-cycle status %s" % (prog, ref["status"]))

        for name, want in GOLDEN_STATE.get(prog, {}).items():
            got = ref["out"] if name == "out" else ref["regs"].get(name, 0)
            shown = got if name == "out" else "0x%08x" % got
            wanted = want if name == "out" else "0x%08x" % want
            check(got == want, "%s: %s = %s, expected %s" % (prog, name, shown, wanted))

        summary = []
        for mode, args in modes():
            r = run(prog, args)
            s = r["stats"]
            tag = "%s [%s]" % (prog, mode)
            check(r["status"] == "ECALL_EXIT", "%s: status %s" % (tag, r["status"]))
            check(r["reglines"] == ref["reglines"], "%s: registers differ from the oracle" % tag)
            check(r["out"] == ref["out"], "%s: printed %r, oracle printed %r" % (tag, r["out"], ref["out"]))
            check(s.get("retired") == instrs,
                  "%s: retired %s, oracle executed %s" % (tag, s.get("retired"), instrs))

            if mode.startswith("classic"):
                check(s["cycles"] == s["retired"] + s["stalls"] + s["flushes"] + 4,
                      "%s: cycles != retired + stalls + flushes + 4  %s" % (tag, s))
                check(s["load_use"] <= s["stalls"], "%s: load_use > stalls" % tag)
            else:
                check(s["cycles"] == s["retired"] + 4 + 2 * s["redirects"] + s["stalls"],
                      "%s: cycles != retired + 4 + 2*redirects + stalls  %s" % (tag, s))
                check(s["redirects"] == s["mispredicts"] + s["jalr"],
                      "%s: redirects != mispredicts + jalr  %s" % (tag, s))
                check(s["squashed"] == 2 * s["redirects"], "%s: squashed != 2*redirects" % tag)

            for k, want in GOLDEN_STATS.get((prog, mode), {}).items():
                check(s.get(k) == want,
                      "%s: %s = %s, lab sheet says %s" % (tag, k, s.get(k), want))

            if mode in ("classic-stall", "classic-forward", "2bit/stall", "2bit/forward"):
                summary.append("%s %d" % (mode, s["cycles"]))

        print("%-28s %4d instrs | %s" % (prog, instrs, " | ".join(summary)))

    print()
    print("%d checks, %d failed" % (checks, failures))
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    main()
