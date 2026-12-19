#!/usr/bin/env python3
"""
DKSF Week 1 self-check  -  Dr. Kalam Silicon Forge, Cohort 1
=============================================================
Run it from the dksf-week1 folder, inside your Crucible environment:

    python dksf_check.py                 # check everything, show score out of 100
    python dksf_check.py --only adder    # check one part (adder, mux4, decoder,
                                         #   comparator, gate_golf, tank_level,
                                         #   lint, specs, debug, reflection)
    python dksf_check.py --seed 42       # different random tests

The auto-grader runs this same script on every push, with a secret seed.
Passing here with the default seed does not guarantee full marks: make your
design correct for ALL inputs, not just the ones you have seen.

Needs only Python 3.8+ (no extra packages) and a SystemVerilog simulator
(Verilator or Icarus Verilog). Choose one with --sim or the DKSF_SIM variable;
by default the script uses whichever it finds first.
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
BUILD = ROOT / ".dksf_build"

# name, testbench top, files, points
TESTS = [
    ("adder",      "tb_adder",      ["rtl/adder.sv"], 10),
    ("mux4",       "tb_mux4",       ["rtl/mux4.sv"], 8),
    ("decoder",    "tb_decoder",    ["rtl/decoder.sv"], 8),
    ("comparator", "tb_comparator", ["rtl/comparator.sv"], 8),
    ("gate_golf",  "tb_gate_golf",  ["lib/nand2.sv", "rtl/xor_n.sv", "rtl/mux2_n.sv", "rtl/fa_n.sv"], 6),
    ("tank_level", "tb_tank_level", ["lib/tank_pkg.sv", "rtl/tank_level.sv"], 15),
]
LINT_POINTS, SPEC_POINTS, CODE_POINTS, DEBUG_POINTS, REFL_POINTS, FORGE_POINTS = 15, 6, 4, 10, 6, 4
SPEC_BLOCKS = ["adder", "mux4", "decoder", "comparator", "tank_level"]
GATE_FILES = ["rtl/xor_n.sv", "rtl/mux2_n.sv", "rtl/fa_n.sv"]
BEST_GATES = {"xor_n": 4, "mux2_n": 4, "fa_n": 9}

USE_COLOR = sys.stdout.isatty() and os.name != "nt"


def c(text, code):
    return f"\033[{code}m{text}\033[0m" if USE_COLOR else text


def ok(t): return c(t, "32")
def bad(t): return c(t, "31")
def warn(t): return c(t, "33")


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


def simulate(sim, top, files, seed):
    out_dir = BUILD / top
    if out_dir.exists():
        shutil.rmtree(out_dir, ignore_errors=True)
    out_dir.mkdir(parents=True, exist_ok=True)
    srcs = [str(ROOT / f) for f in files] + [str(ROOT / "tb" / f"{top}.sv")]
    if sim == "verilator":
        rc, log = run(["verilator", "--binary", "--timing", "-Wno-fatal", "-Wno-lint", "-Wno-style",
                       "--top-module", top, "--Mdir", str(out_dir), "-o", "simv"] + srcs, timeout=600)
        exe = out_dir / ("simv.exe" if os.name == "nt" else "simv")
        if rc != 0 or not exe.exists():
            return None, log
        rc, log2 = run([str(exe), f"+seed={seed}"], timeout=120)
        return log2, log
    rc, log = run(["iverilog", "-g2012", "-s", top, "-o", str(out_dir / "simv.vvp")] + srcs)
    if rc != 0:
        return None, log
    rc, log2 = run(["vvp", "-n", str(out_dir / "simv.vvp"), f"+seed={seed}"], timeout=120)
    return log2, log


def strip_comments(src):
    src = re.sub(r"/\*.*?\*/", "", src, flags=re.S)
    return re.sub(r"//[^\n]*", "", src)


def gate_golf_rules():
    """Gate Golf files may only instantiate nand2. Returns (problems, counts)."""
    problems, counts = [], {}
    for f in GATE_FILES:
        p = ROOT / f
        if not p.exists():
            problems.append(f"{f} is missing")
            continue
        body = strip_comments(p.read_text(encoding="utf-8", errors="replace"))
        name = Path(f).stem
        counts[name] = len(re.findall(r"\bnand2\s+\w+\s*\(", body))
        if re.search(r"\b(assign|always|always_comb|always_ff|initial)\b", body):
            problems.append(f"{f}: uses assign/always; only nand2 instances are allowed")
        inner = re.sub(r"\bmodule\b.*?\);", "", body, count=1, flags=re.S)  # drop the port list
        if re.search(r"[&|^~?+]", inner):
            problems.append(f"{f}: uses a logic operator; build it from nand2 only")
        for inst in re.findall(r"\b([A-Za-z_]\w*)\s+\w+\s*\(", inner):
            if inst not in ("nand2", "logic", "wire", "endmodule"):
                problems.append(f"{f}: instantiates '{inst}'; only nand2 is allowed")
        if counts[name] == 0:
            problems.append(f"{f}: no nand2 gates yet")
    return problems, counts


def score_tests(sim, seed, only, report):
    total = 0
    for name, top, files, pts in TESTS:
        if only and name not in only:
            continue
        missing = [f for f in files if not (ROOT / f).exists()]
        if missing:
            print(f"  {bad('FAIL')} {name:<11} missing file(s): {', '.join(missing)}")
            report[name] = {"points": 0, "max": pts, "note": "missing files"}
            continue
        log, build_log = simulate(sim, top, files, seed)
        if log is None:
            first = "\n".join(l for l in build_log.splitlines() if l.strip())[:900]
            print(f"  {bad('FAIL')} {name:<11} does not compile:\n{first}")
            report[name] = {"points": 0, "max": pts, "note": "compile error"}
            continue
        m = re.search(r"RESULT \w+ passed=(\d+) total=(\d+)", log)
        if not m:
            print(f"  {bad('FAIL')} {name:<11} test did not finish. Log:\n{log[-600:]}")
            report[name] = {"points": 0, "max": pts, "note": "no result"}
            continue
        passed, tot = int(m.group(1)), int(m.group(2))
        got = pts if passed == tot else (pts // 2 if passed >= 0.9 * tot else 0)
        extra = ""
        if name == "gate_golf":
            problems, counts = gate_golf_rules()
            if problems:
                got = 0
            extra = "  gates: " + ", ".join(f"{k}={v} (best {BEST_GATES[k]})" for k, v in counts.items())
            for p in problems:
                print(f"      {bad('rule')} {p}")
        if name == "tank_level" and re.search(r"FAIL sensor_ok=0 .*pump_on=1", log):
            got = 0
            print(f"      {bad('SAFETY')} pump runs while the sensor is faulty: 0 points. Never run a pump blind.")
        tag = ok("PASS") if got == pts else bad("FAIL")
        print(f"  {tag} {name:<11} {passed}/{tot} checks  ->  {got}/{pts} pts{extra}")
        for line in [l for l in log.splitlines() if l.startswith("FAIL")][:5]:
            print(f"      {line}")
        report[name] = {"points": got, "max": pts, "passed": passed, "total": tot}
        total += got
    return total


def lint(sim, report):
    rtl = sorted(str(p.relative_to(ROOT)) for p in (ROOT / "rtl").glob("*.sv"))
    warnings = []
    for f in rtl:
        libs = ["lib/tank_pkg.sv"] if "tank" in f else (["lib/nand2.sv"] if f in GATE_FILES else [])
        if sim == "verilator":
            top = Path(f).stem
            rc, log = run(["verilator", "--lint-only", "-Wall", "--top-module", top] + libs + [f])
            warnings += [l for l in log.splitlines()
                         if l.startswith("%Warning") or (l.startswith("%Error") and "Exiting due to" not in l)]
        else:
            rc, log = run(["iverilog", "-g2012", "-Wall", "-o", os.devnull] + libs + [f])
            warnings += [l for l in log.splitlines() if "warning" in l.lower() or "error" in l.lower()]
    for f in rtl:
        if re.search(r"lint_off|lint_restore|pragma\s+translate", (ROOT / f).read_text(encoding="utf-8", errors="replace")):
            warnings.append(f"{f}: switching lint off is not allowed; fix the cause instead")
    n = len(warnings)
    got = LINT_POINTS if n == 0 else (LINT_POINTS // 2 if n <= 3 else 0)
    tag = ok("PASS") if n == 0 else bad("FAIL")
    print(f"  {tag} lint        {n} warning(s)  ->  {got}/{LINT_POINTS} pts")
    for w in warnings[:8]:
        print(f"      {w}")
    report["lint"] = {"points": got, "max": LINT_POINTS, "warnings": n}
    return got


def has_placeholder(text):
    return bool(re.search(r"<[a-zA-Z][^>\n]*>|\[Your name\]|\[Date\]", text))


def specs_and_code(report):
    good = 0
    for b in SPEC_BLOCKS:
        p = ROOT / "spec" / f"{b}.md"
        need = ["## Ports", "## Behaviour", "## Corner cases"]
        if not p.exists():
            print(f"      {warn('spec')} spec/{b}.md missing")
            continue
        t = p.read_text(encoding="utf-8", errors="replace")
        miss = [h for h in need if h.lower() not in t.lower()]
        if miss or not re.search(r"\bR1\.", t) or has_placeholder(t):
            why = (f"missing {', '.join(miss)}" if miss else "") or ("no R1. requirement" if not re.search(r"\bR1\.", t) else "still has <placeholders>")
            print(f"      {warn('spec')} spec/{b}.md incomplete: {why}")
            continue
        good += 1
    sp = round(SPEC_POINTS * good / len(SPEC_BLOCKS))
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
    print(f"  {tag} specs+code  {good}/{len(SPEC_BLOCKS)} specs, {clean}/{len(files)} clean files  ->  {got}/{SPEC_POINTS + CODE_POINTS} pts")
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
    print(f"  {tag} debug log   {valid} complete bug entr{'y' if valid == 1 else 'ies'} (need 2)  ->  {got}/{DEBUG_POINTS} pts  (mentors also review it)")
    report["debug"] = {"points": got, "max": DEBUG_POINTS, "entries": valid}
    return got


def reflection_and_forge(report):
    got = 0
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
    got += round(REFL_POINTS * answered / 5)
    r = ROOT / "README.md"
    forge = False
    if r.exists():
        t = r.read_text(encoding="utf-8", errors="replace")
        forge = "i will build honestly" in t.lower() and "[Your name]" not in t and "[Date]" not in t
    if forge:
        got += FORGE_POINTS
    else:
        print(f"      {warn('forge')} sign the Forge Code in README.md with your name and date")
    mx = REFL_POINTS + FORGE_POINTS
    tag = ok("PASS") if got == mx else bad("FAIL")
    print(f"  {tag} reflection  {answered}/5 answers, Forge Code {'signed' if forge else 'not signed'}  ->  {got}/{mx} pts")
    report["reflection"] = {"points": got, "max": mx}
    return got


def main():
    ap = argparse.ArgumentParser(description="DKSF Week 1 self-check")
    ap.add_argument("--sim", choices=["auto", "verilator", "iverilog"], default=None)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--only", nargs="*", default=None)
    a = ap.parse_args()
    only = set(a.only) if a.only else None

    print(c("\nDr. Kalam Silicon Forge  -  Week 1 self-check", "1"))
    print("Unleash the Human in You. Bug-free silicon starts with you.\n")
    sim = find_sim(a.sim)
    if not sim:
        print(bad("No SystemVerilog simulator found. Activate your Crucible environment and run again,"))
        print("or ask on the cohort GitHub issues / WhatsApp helpdesk 94456 83900.")
        sys.exit(2)
    print(f"Simulator: {sim}    seed: {a.seed}\n")

    report, total, maximum = {}, 0, 0
    total += score_tests(sim, a.seed, only, report)
    maximum += sum(t[3] for t in TESTS if not only or t[0] in only)
    for key, fn, mx in [("lint", lambda: lint(sim, report), LINT_POINTS),
                        ("specs", lambda: specs_and_code(report), SPEC_POINTS + CODE_POINTS),
                        ("debug", lambda: debug_log(report), DEBUG_POINTS),
                        ("reflection", lambda: reflection_and_forge(report), REFL_POINTS + FORGE_POINTS)]:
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
