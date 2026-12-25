#!/usr/bin/env python3
"""Run the DKSF Week 2 SystemVerilog examples.

    python examples/run_examples.py              every example: lint it, then simulate its testbench
    python examples/run_examples.py ex04         one example
    python examples/run_examples.py --lint-bad   lint the broken files in examples/lint_bad/ and show
                                                 the warning each one gets
    python examples/run_examples.py --sim iverilog   use Icarus Verilog instead of Verilator

Run it from the dksf-week2 folder (or anywhere: paths are found from this file).
"""
import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
BUILD = HERE.parent / ".dksf_build" / "examples"     # next to the self-check's own build files
EXAMPLES = ["ex01_module_assign", "ex02_always_case", "ex03_struct", "ex04_bits", "ex05_signed",
            "ex06_lint_clean"]
NEEDS_PKG = {"ex02_always_case", "ex03_struct"}


def run(cmd, timeout=300):
    try:
        p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=timeout)
        return p.returncode, p.stdout
    except FileNotFoundError as e:
        return 127, str(e)


def pick_sim(choice):
    order = ["verilator", "iverilog"] if choice == "auto" else [choice]
    for s in order:
        if shutil.which(s) and (s != "iverilog" or shutil.which("vvp")):
            return s
    return None


def sources(name):
    return ([str(HERE / "ex_pkg.sv")] if name in NEEDS_PKG else []) + [str(HERE / f"{name}.sv")]


def lint(name):
    """Verilator -Wall on the block alone, as the chip lints. Returns (ok, text)."""
    if not shutil.which("verilator"):
        return None, "verilator not found: lint skipped"
    rc, log = run(["verilator", "--lint-only", "-Wall", str(HERE / "lint_waivers.vlt")] + sources(name) + ["--top-module", name])
    lines = [l for l in log.splitlines() if l.startswith("%")]
    return rc == 0 and not lines, "\n".join(lines)


def simulate(sim, name):
    tb = HERE / "tb" / f"tb_{name[:4]}.sv"
    top = tb.stem
    out = BUILD / name
    shutil.rmtree(out, ignore_errors=True)
    out.mkdir(parents=True, exist_ok=True)
    srcs = sources(name) + [str(tb)]
    if sim == "verilator":
        rc, log = run(["verilator", "--binary", "--timing", "-Wno-fatal", "-Wno-lint", "-Wno-style",
                       "-Wno-TIMESCALEMOD", "--top-module", top, "--Mdir", str(out), "-o", "simv"] + srcs, 600)
        exe = out / "simv"
        if rc != 0 or not exe.exists():
            return None, log
        return run([str(exe)])[1], log
    rc, log = run(["iverilog", "-g2012", "-s", top, "-o", str(out / "simv.vvp")] + srcs)
    if rc != 0:
        return None, log
    return run(["vvp", "-n", str(out / "simv.vvp")])[1], log


def main():
    ap = argparse.ArgumentParser(description="Run the DKSF Week 2 SystemVerilog examples")
    ap.add_argument("only", nargs="*", help="examples to run, e.g. ex01 ex05 (default: all)")
    ap.add_argument("--sim", choices=["auto", "verilator", "iverilog"], default="auto")
    ap.add_argument("--lint-bad", action="store_true", help="show the warnings of examples/lint_bad/*.sv")
    a = ap.parse_args()

    if a.lint_bad:
        if not shutil.which("verilator"):
            sys.exit("verilator not found: install it with  igny tool install verilator")
        for f in sorted((HERE / "lint_bad").glob("*.sv")):
            rc, log = run(["verilator", "--lint-only", "-Wall", str(f), "--top-module", f.stem])
            print(f"== {f.name}  (deliberately broken; the first comment line says how to fix it)")
            for l in log.splitlines():
                if l.startswith("%Warning") or l.startswith("%Error:"):
                    print("   " + l.replace(str(HERE) + os.sep, ""))
        return

    sim = pick_sim(a.sim)
    if not sim:
        sys.exit("no simulator found: install Verilator (igny tool install verilator) or Icarus Verilog")
    names = [n for n in EXAMPLES if not a.only or any(n.startswith(o) for o in a.only)]
    if not names:
        sys.exit(f"no example matches {a.only}; choose from {', '.join(n[:4] for n in EXAMPLES)}")
    bad = 0
    for n in names:
        ok, text = lint(n)
        lint_s = "lint clean" if ok else ("lint skipped" if ok is None else "LINT WARNINGS")
        log, build_log = simulate(sim, n)
        if log is None:
            print(f"{n:20s} {lint_s:14s} COMPILE ERROR")
            print("\n".join(l for l in build_log.splitlines() if "rror" in l)[:2000])
            bad += 1
            continue
        result = [l for l in log.splitlines() if l.startswith(("PASS", "FAIL"))]
        print(f"{n:20s} {lint_s:14s} " + ("; ".join(result) if result else "no PASS/FAIL line"))
        if not ok and ok is not None:
            print("   " + text.replace("\n", "\n   "))
        bad += 0 if (result and result[-1].startswith("PASS") and ok is not False) else 1
    print(f"\n{len(names) - bad} of {len(names)} examples clean and passing ({sim})")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
