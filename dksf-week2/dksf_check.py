#!/usr/bin/env python3
"""
DKSF Week 2 self-check  -  Dr. Kalam Silicon Forge, Cohort 1
=============================================================
Run it from the dksf-week2 folder, inside your Crucible environment:

    python dksf_check.py                 # check everything, show score out of 100
    python dksf_check.py --only alu      # check one part (pkg, decode, alu, imm_gen,
                                         #   lint, specs, debug, reflection)
    python dksf_check.py --seed 42       # different random vectors

The ALU is checked against 10,000 random golden vectors plus 1,000 corner cases, and the immediate
generator against about 10,000 instructions in all five formats. The expected values come from a
model of RV32I written in Python, independently of any SystemVerilog: the "golden" model.

The auto-grader runs this same script on every push, with a secret seed. Passing here with the
default seed does not guarantee full marks: make your design correct for ALL inputs.

Needs only Python 3.8+ (no extra packages) and a SystemVerilog simulator (Verilator or Icarus
Verilog). Choose one with --sim or the DKSF_SIM variable; by default the script uses whichever it
finds first.
"""
import argparse
import json
import os
import random
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
BUILD = ROOT / ".dksf_build"
FROZEN_PKG = "lib/kalam/rv32i_pkg.sv"      # the chip's own copy: the ALU and imm_gen are tested with it
WAIVERS = "lib/kalam/lint_waivers.vlt"
M = 0xFFFFFFFF

# name, testbench top, files, points, vector generator (or None)
TESTS = [
    ("pkg",     "tb_pkg",     ["rtl/rv32i_pkg.sv"], 10, None),
    ("alu",     "tb_alu",     [FROZEN_PKG, "rtl/alu.sv"], 25, "alu"),
    ("imm_gen", "tb_imm_gen", [FROZEN_PKG, "rtl/imm_gen.sv"], 20, "imm"),
]
DECODE_POINTS, LINT_POINTS, SPEC_POINTS, CODE_POINTS, DEBUG_POINTS, REFL_POINTS = 10, 10, 6, 4, 10, 5
SPEC_DOCS = {
    "spec/alu.md":       ["## Ports", "## Behaviour", "## Corner cases"],
    "spec/imm_gen.md":   ["## Ports", "## Behaviour", "## Corner cases"],
    "spec/alu_uarch.md": ["## Sub-blocks", "## Datapath", "## Decisions"],
}

USE_COLOR = sys.stdout.isatty() and os.name != "nt"


def c(text, code):
    return f"\033[{code}m{text}\033[0m" if USE_COLOR else text


def ok(t): return c(t, "32")
def bad(t): return c(t, "31")
def warn(t): return c(t, "33")


# ------------------------------------------------------------------------------------------ golden model
ALU_OPS = ["ADD", "SUB", "SLL", "SLT", "SLTU", "XOR", "SRL", "SRA", "OR", "AND"]   # alu_op_e values 0..9
IMM_TYPES = ["I", "S", "B", "U", "J"]                                              # imm_type_e values 0..4


def sx(v, bits=32):
    v &= (1 << bits) - 1
    return v - (1 << bits) if v >> (bits - 1) else v


def alu_golden(op, a, b):
    sh = b & 31
    return [
        lambda: (a + b) & M,
        lambda: (a - b) & M,
        lambda: (a << sh) & M,
        lambda: int(sx(a) < sx(b)),
        lambda: int(a < b),
        lambda: a ^ b,
        lambda: a >> sh,
        lambda: (sx(a) >> sh) & M,
        lambda: a | b,
        lambda: a & b,
    ][op]()


def imm_golden(kind, w):
    bit = lambda i: (w >> i) & 1
    f = lambda hi, lo: (w >> lo) & ((1 << (hi - lo + 1)) - 1)
    if kind == 0:                                   # I
        return sx(f(31, 20), 12) & M
    if kind == 1:                                   # S
        return sx(f(31, 25) << 5 | f(11, 7), 12) & M
    if kind == 2:                                   # B
        return sx(bit(31) << 12 | bit(7) << 11 | f(30, 25) << 5 | f(11, 8) << 1, 13) & M
    if kind == 3:                                   # U
        return w & 0xFFFFF000
    return sx(bit(31) << 20 | f(19, 12) << 12 | bit(20) << 11 | f(30, 21) << 1, 21) & M   # J


EDGES = [0x00000000, 0x00000001, 0x00000002, 0x0000001F, 0x00000020, 0x7FFFFFFF, 0x80000000,
         0x80000001, 0xFFFFFFFE, 0xFFFFFFFF]


def write_vectors(kind, seed, path):
    rnd = random.Random(seed)
    rows = []
    if kind == "alu":
        for op in range(10):                        # 1,000 corner cases: every edge pair, every operation
            for a in EDGES:
                for b in EDGES:
                    rows.append((a, b, op))
        for _ in range(10000):                      # 10,000 random operations
            op = rnd.randrange(10)
            a = rnd.choice(EDGES) if rnd.random() < 0.1 else rnd.getrandbits(32)
            b = rnd.choice(EDGES) if rnd.random() < 0.1 else rnd.getrandbits(32)
            rows.append((a, b, op))
        text = "".join(f"{a:08x} {b:08x} {op:x} {alu_golden(op, a, b):08x}\n" for a, b, op in rows)
    else:
        for t in range(5):                          # sign bit clear and set, all zeros and all ones
            for w in (0x00000000, 0xFFFFFFFF, 0x7FFFFFFF, 0x80000000, 0x00000FFF, 0xFFFFF000):
                rows.append((w, t))
        for _ in range(10000):                      # 2,000 random instructions per format
            rows.append((rnd.getrandbits(32), rnd.randrange(5)))
        text = "".join(f"{w:08x} {t:x} {imm_golden(t, w):08x}\n" for w, t in rows)
    path.write_text(text)
    return len(rows)


# ------------------------------------------------------------------------------------------ simulation
def run(cmd, timeout=300, cwd=ROOT):
    try:
        p = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=timeout)
        return p.returncode, p.stdout + p.stderr
    except subprocess.TimeoutExpired:
        return 124, "TIMEOUT: the run took too long (infinite loop or combinational loop?)"
    except FileNotFoundError as e:
        return 127, str(e)


def find_sim(choice):
    choice = choice or os.environ.get("DKSF_SIM", "auto")
    order = ["verilator", "iverilog"] if choice == "auto" else [choice]
    for s in order:
        if shutil.which(s) and (s != "iverilog" or shutil.which("vvp")):
            return s
    return None


def simulate(sim, top, files, plusargs):
    out_dir = BUILD / top
    if out_dir.exists():
        shutil.rmtree(out_dir, ignore_errors=True)
    out_dir.mkdir(parents=True, exist_ok=True)
    srcs = [str(ROOT / f) for f in files] + [str(ROOT / "tb" / f"{top}.sv")]
    if sim == "verilator":
        rc, log = run(["verilator", "--binary", "--timing", "-Wno-fatal", "-Wno-lint", "-Wno-style", "-Wno-TIMESCALEMOD",
                       "--top-module", top, "--Mdir", str(out_dir), "-o", "simv"] + srcs, timeout=600)
        exe = out_dir / ("simv.exe" if os.name == "nt" else "simv")
        if rc != 0 or not exe.exists():
            return None, log
        rc, log2 = run([str(exe)] + plusargs, timeout=300)
        return log2, log
    rc, log = run(["iverilog", "-g2012", "-s", top, "-o", str(out_dir / "simv.vvp")] + srcs)
    if rc != 0:
        return None, log
    rc, log2 = run(["vvp", "-n", str(out_dir / "simv.vvp")] + plusargs, timeout=300)
    return log2, log


def grade(passed, total, pts):
    return pts if passed == total else (pts // 2 if passed >= 0.9 * total else 0)


def score_tests(sim, seed, only, report):
    total = 0
    for name, top, files, pts, vec in TESTS:
        if only and name not in only:
            continue
        missing = [f for f in files if not (ROOT / f).exists()]
        if missing:
            print(f"  {bad('FAIL')} {name:<10} missing file(s): {', '.join(missing)}")
            report[name] = {"points": 0, "max": pts, "note": "missing files"}
            continue
        plus = [f"+seed={seed}"]
        if vec:
            BUILD.mkdir(parents=True, exist_ok=True)
            vpath = BUILD / f"{vec}_vectors_seed{seed}.txt"
            write_vectors(vec, seed, vpath)
            plus.append(f"+vec={vpath}")
        log, build_log = simulate(sim, top, files, plus)
        if log is None:
            lines = [l for l in build_log.splitlines() if l.strip()]
            errors = [l for l in lines if "error" in l.lower()]
            first = "\n".join((errors or lines)[:8])[:900]
            print(f"  {bad('FAIL')} {name:<10} does not compile:\n{first}")
            if name == "pkg":
                print(f"      {warn('hint')} finish every TODO in rtl/rv32i_pkg.sv: the test uses every name in the A1 tables")
            report[name] = {"points": 0, "max": pts, "note": "compile error"}
            continue
        m = re.search(r"RESULT \w+ passed=(\d+) total=(\d+)", log)
        if not m or int(m.group(2)) == 0:
            print(f"  {bad('FAIL')} {name:<10} test did not finish. Log:\n{log[-600:]}")
            report[name] = {"points": 0, "max": pts, "note": "no result"}
            continue
        passed, tot = int(m.group(1)), int(m.group(2))
        got = grade(passed, tot, pts)
        tag = ok("PASS") if got == pts else bad("FAIL")
        print(f"  {tag} {name:<10} {passed}/{tot} checks  ->  {got}/{pts} pts")
        for line in [l for l in log.splitlines() if l.startswith("FAIL")][:6]:
            print(f"      {line}")
        summary = [l for l in log.splitlines() if l.startswith("BY-OP") or l.startswith("BY-FORMAT")]
        if summary and got != pts:
            print(f"      {summary[0]}")
        report[name] = {"points": got, "max": pts, "passed": passed, "total": tot}
        total += got
    return total


# ------------------------------------------------------------------------------------------ A2 decode
ABI = ["zero", "ra", "sp", "gp", "tp", "t0", "t1", "t2", "s0", "s1"] + [f"a{i}" for i in range(8)] + \
      [f"s{i}" for i in range(2, 12)] + [f"t{i}" for i in range(3, 7)]
FIELDS = ["format", "opcode", "rd", "rs1", "rs2", "funct3", "funct7", "imm"]
FORMAT_OF = {0x33: "R", 0x13: "I", 0x03: "I", 0x67: "I", 0x73: "I", 0x23: "S", 0x63: "B",
             0x37: "U", 0x17: "U", 0x6F: "J"}


def decode_golden(w):
    op = w & 0x7F
    fmt = FORMAT_OF.get(op, "?")
    rd, f3, rs1, rs2, f7 = (w >> 7) & 31, (w >> 12) & 7, (w >> 15) & 31, (w >> 20) & 31, w >> 25
    has = {"R": "rd rs1 rs2 funct3 funct7", "I": "rd rs1 funct3 imm", "S": "rs1 rs2 funct3 imm",
           "B": "rs1 rs2 funct3 imm", "U": "rd imm", "J": "rd imm"}.get(fmt, "").split()
    imm = {"I": 0, "S": 1, "B": 2, "U": 3, "J": 4}.get(fmt)
    out = {"format": fmt, "opcode": op, "rd": rd, "rs1": rs1, "rs2": rs2, "funct3": f3, "funct7": f7,
           "imm": sx(imm_golden(imm, w)) if imm is not None else None}
    return {k: (v if k in ("format", "opcode") or k in has else None) for k, v in out.items()}


def parse_field(name, text):
    t = text.strip().lower().replace("_", "")
    if t in ("", "-", "n/a", "none"):
        return None
    if name == "format":
        return t.upper()
    if name in ("rd", "rs1", "rs2"):
        if t in ABI:
            return ABI.index(t)
        if t == "fp":
            return 8
        if re.fullmatch(r"x\d{1,2}", t):
            return int(t[1:])
        return "?"
    try:
        if name in ("opcode", "funct3", "funct7"):
            if re.fullmatch(r"(0b)?[01]+", t):
                return int(t[2:] if t.startswith("0b") else t, 2)
            return int(t, 0)
        return int(t, 0)
    except ValueError:
        return "?"


def decode_check(report):
    p = ROOT / "asm" / "decode.csv"
    if not p.exists():
        print(f"  {bad('FAIL')} decode     asm/decode.csv missing  ->  0/{DECODE_POINTS} pts")
        report["decode"] = {"points": 0, "max": DECODE_POINTS}
        return 0
    rows = [l for l in p.read_text(encoding="utf-8", errors="replace").splitlines()
            if l.strip() and not l.lstrip().startswith("#")]
    graded = right = 0
    for line in rows[1:]:
        cells = [x.strip() for x in line.split(",")]
        if len(cells) < 1 + len(FIELDS) or cells[0].lower() == "example":
            if cells and cells[0].lower() != "example":
                print(f"      {warn('decode')} row '{line[:40]}' needs {1 + len(FIELDS)} columns")
            continue
        try:
            w = int(cells[0], 16)
        except ValueError:
            continue
        graded += 1
        want = decode_golden(w)
        wrong = [f for i, f in enumerate(FIELDS) if parse_field(f, cells[1 + i]) != want[f]]
        if wrong:
            if graded - right <= 5:
                print(f"      FAIL {cells[0]}: check {', '.join(wrong)}")
        else:
            right += 1
    got = grade(right, graded, DECODE_POINTS) if graded == 10 else 0
    if graded != 10:
        print(f"      {warn('decode')} asm/decode.csv should have the 10 rows of sum10, found {graded}")
    tag = ok("PASS") if got == DECODE_POINTS else bad("FAIL")
    print(f"  {tag} decode     {right}/{graded} instructions  ->  {got}/{DECODE_POINTS} pts")
    report["decode"] = {"points": got, "max": DECODE_POINTS, "passed": right, "total": graded}
    return got


# ------------------------------------------------------------------------------------------ lint
def lint(sim, report):
    jobs = [("rtl/rv32i_pkg.sv", [], "pkg_lint_top"), ("rtl/alu.sv", [FROZEN_PKG], "alu"),
            ("rtl/imm_gen.sv", [FROZEN_PKG], "imm_gen")]
    warnings = []
    for f, libs, top in jobs:
        if not (ROOT / f).exists():
            warnings.append(f"{f} is missing")
            continue
        if sim == "verilator":
            extra = ["lib/kalam/pkg_lint_top.sv"] if top == "pkg_lint_top" else []
            cmd = ["verilator", "--lint-only", "-Wall", WAIVERS] + libs + [f] + extra + ["--top-module", top]
            rc, log = run(cmd)
            warnings += [l for l in log.splitlines()
                         if l.startswith("%Warning") or (l.startswith("%Error") and "Exiting due to" not in l)]
        else:
            rc, log = run(["iverilog", "-g2012", "-Wall", "-o", os.devnull] + libs + [f])
            warnings += [l for l in log.splitlines() if "warning" in l.lower() or "error" in l.lower()]
    for f, _, _ in jobs:
        p = ROOT / f
        if p.exists() and re.search(r"lint_off|lint_restore|pragma\s+translate",
                                    p.read_text(encoding="utf-8", errors="replace")):
            warnings.append(f"{f}: switching lint off is not allowed; fix the cause instead")
    n = len(warnings)
    got = LINT_POINTS if n == 0 else (LINT_POINTS // 2 if n <= 3 else 0)
    tag = ok("PASS") if n == 0 else bad("FAIL")
    print(f"  {tag} lint       {n} warning(s)  ->  {got}/{LINT_POINTS} pts")
    for w in warnings[:8]:
        print(f"      {w}")
    if sim != "verilator":
        print(f"      {warn('note')} the chip lints with Verilator -Wall; run with --sim verilator before you drop in")
    report["lint"] = {"points": got, "max": LINT_POINTS, "warnings": n}
    return got


# ------------------------------------------------------------------------------------------ documents
def has_placeholder(text):
    return bool(re.search(r"<[a-zA-Z][^>\n]*>|\[Your name\]|\[Date\]", text))


def specs_and_code(report):
    good = 0
    for doc, need in SPEC_DOCS.items():
        p = ROOT / doc
        if not p.exists():
            print(f"      {warn('spec')} {doc} missing")
            continue
        t = p.read_text(encoding="utf-8", errors="replace")
        miss = [h for h in need if h.lower() not in t.lower()]
        needs_r1 = "uarch" not in doc
        if miss or (needs_r1 and not re.search(r"\bR1\.", t)) or has_placeholder(t) or len(t.split()) < 80:
            why = (f"missing {', '.join(miss)}" if miss else "") or \
                  ("no R1. requirement" if needs_r1 and not re.search(r"\bR1\.", t) else "") or \
                  ("still has <placeholders>" if has_placeholder(t) else "too short: at least 80 words")
            print(f"      {warn('spec')} {doc} incomplete: {why}")
            continue
        good += 1
    sp = round(SPEC_POINTS * good / len(SPEC_DOCS))
    files = sorted((ROOT / "rtl").glob("*.sv"))
    clean = 0
    for p in files:
        t = p.read_text(encoding="utf-8", errors="replace")
        first = next((l for l in t.splitlines() if l.strip()), "")
        if first.strip().startswith("//") and "TODO" not in t:
            clean += 1
        else:
            print(f"      {warn('code')} {p.relative_to(ROOT)}: {'TODO left in file' if 'TODO' in t else 'add a header comment'}")
    cp = round(CODE_POINTS * clean / max(1, len(files)))
    got = sp + cp
    tag = ok("PASS") if got == SPEC_POINTS + CODE_POINTS else bad("FAIL")
    print(f"  {tag} specs+code {good}/{len(SPEC_DOCS)} documents, {clean}/{len(files)} clean files  ->  "
          f"{got}/{SPEC_POINTS + CODE_POINTS} pts")
    report["specs"] = {"points": got, "max": SPEC_POINTS + CODE_POINTS}
    return got


def debug_log(report):
    p = ROOT / "DEBUG.md"
    fields = ["Symptom", "Hypothesis", "Root cause", "Fix", "Proof", "Lesson"]
    valid = 0
    if p.exists():
        entries = re.split(r"^##\s+Bug", p.read_text(encoding="utf-8", errors="replace"), flags=re.M)[1:]
        for i, e in enumerate(entries, 1):
            if has_placeholder(e):
                print(f"      {warn('debug')} Bug entry {i} still has <placeholders>")
                continue
            short = [f for f in fields if not re.search(rf"^{f}\s*:\s*(\S+\s+){{2,}}\S+", e, flags=re.M | re.I)]
            if short:
                print(f"      {warn('debug')} Bug entry {i}: write at least 3 words for {', '.join(short)}")
            else:
                valid += 1
    else:
        print(f"      {warn('debug')} DEBUG.md missing")
    got = DEBUG_POINTS if valid >= 2 else (DEBUG_POINTS // 2 if valid == 1 else 0)
    tag = ok("PASS") if got == DEBUG_POINTS else bad("FAIL")
    print(f"  {tag} debug log  {valid} complete bug entr{'y' if valid == 1 else 'ies'} (need 2)  ->  "
          f"{got}/{DEBUG_POINTS} pts  (mentors also review it)")
    report["debug"] = {"points": got, "max": DEBUG_POINTS, "entries": valid}
    return got


def reflection(report):
    p = ROOT / "REFLECTION.md"
    answered = 0
    if p.exists():
        t = p.read_text(encoding="utf-8", errors="replace")
        for q in range(1, 5):
            m = re.search(rf"^{q}\.[^:\n]*:(.*?)(?=^\d\.|\Z)", t, flags=re.M | re.S)
            if m and len(m.group(1).split()) >= 10 and not has_placeholder(m.group(1)):
                answered += 1
            else:
                print(f"      {warn('reflect')} answer {q} needs at least 10 words")
        if re.search(r"^5\..*live\s*\d+.*lab\s*\d+.*reading\s*\d+", t, flags=re.M | re.I):
            answered += 1
        else:
            print(f"      {warn('reflect')} answer 5: fill in hours as numbers (live, lab, reading)")
    else:
        print(f"      {warn('reflect')} REFLECTION.md missing")
    got = round(REFL_POINTS * answered / 5)
    tag = ok("PASS") if got == REFL_POINTS else bad("FAIL")
    print(f"  {tag} reflection {answered}/5 answers  ->  {got}/{REFL_POINTS} pts")
    report["reflection"] = {"points": got, "max": REFL_POINTS}
    return got


def main():
    ap = argparse.ArgumentParser(description="DKSF Week 2 self-check")
    ap.add_argument("--sim", choices=["auto", "verilator", "iverilog"], default=None)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--only", nargs="*", default=None)
    a = ap.parse_args()
    only = set(a.only) if a.only else None

    print(c("\nDr. Kalam Silicon Forge  -  Week 2 self-check", "1"))
    print("The instruction set is the contract. Bug-free silicon starts with you.\n")
    sim = find_sim(a.sim)
    if not sim:
        print(bad("No SystemVerilog simulator found. Activate your Crucible environment and run again,"))
        print("or ask on the cohort GitHub issues / WhatsApp helpdesk 94456 83900.")
        sys.exit(2)
    print(f"Simulator: {sim}    seed: {a.seed}\n")

    report, total, maximum = {}, 0, 0
    total += score_tests(sim, a.seed, only, report)
    maximum += sum(t[3] for t in TESTS if not only or t[0] in only)
    for key, fn, mx in [("decode", lambda: decode_check(report), DECODE_POINTS),
                        ("lint", lambda: lint(sim, report), LINT_POINTS),
                        ("specs", lambda: specs_and_code(report), SPEC_POINTS + CODE_POINTS),
                        ("debug", lambda: debug_log(report), DEBUG_POINTS),
                        ("reflection", lambda: reflection(report), REFL_POINTS)]:
        if not only or key in only:
            total += fn()
            maximum += mx

    print(c(f"\nSCORE: {total} / {maximum}", "1"))
    if total == maximum:
        print(ok("All green. Now try --seed with other numbers, then push."))
    else:
        print("Fix the FAIL lines above, log every bug in DEBUG.md, and run again.")
    (ROOT / "dksf_report.json").write_text(json.dumps({"seed": a.seed, "simulator": sim, "score": total,
                                                        "max": maximum, "parts": report}, indent=2))
    sys.exit(0 if total == maximum else 1)


if __name__ == "__main__":
    main()
