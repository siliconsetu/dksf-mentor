# DKSF Week 1 - Combinational logic in SystemVerilog

**Unleash the Human in You.** This week you build, break and fix your first circuits.
Every assignment is checked by a script, so you know your score before you push.

Name: [Your name]    College: [College]    Pair partner: [Partner name]

## How to work

1. Open this folder inside your Crucible environment.
2. Run the checker: `python dksf_check.py`
3. Read every FAIL line. Predict the cause *before* opening waveforms.
4. Fix, log the bug in `DEBUG.md`, run again. Repeat until SCORE is 100 / 100.
5. Try other seeds: `python dksf_check.py --seed 7` (the auto-grader uses a secret one).
6. Push to GitHub. The auto-grader runs the same checks and posts your score.

Check one part at a time: `python dksf_check.py --only adder`

## Assignments (100 points)

| Part | File(s) you edit | What to do | Points |
|---|---|---|---|
| A1 adder | `rtl/adder.sv` | Starter code hides a bug. Find it, log it, fix it. Tested exhaustively at 4 bits and with 1,000 random 32-bit cases. | 10 |
| A2 mux4 | `rtl/mux4.sv` | Write a 4-to-1, 8-bit mux with `always_comb` and `case`. | 8 |
| A2 decoder | `rtl/decoder.sv` | Starter code hides a bug the linter can see. Fix it without hiding the warning. | 8 |
| A2 comparator | `rtl/comparator.sv` | lt / eq / gt for unsigned **and** two's complement inputs. | 8 |
| A4 Gate Golf | `rtl/xor_n.sv`, `rtl/mux2_n.sv`, `rtl/fa_n.sv` | Build XOR, 2:1 mux and full adder from `nand2` only. Fewest gates tops the leaderboard. | 6 |
| A3 Tank level | `rtl/tank_level.sv`, `spec/tank_level.md` | Build Challenge below. | 15 |
| Lint | all `rtl/*.sv` | Zero warnings. Fix the cause; never switch a warning off. | 15 |
| Specs + code | `spec/*.md`, `rtl/*.sv` | One spec per block (adder, mux4, decoder, comparator, tank_level) using `spec/_template.md`; every RTL file has a header comment and no TODO left. | 10 |
| Debug log | `DEBUG.md` | At least 2 real bugs, every field filled. Mentors read these. | 10 |
| Reflection + Forge Code | `REFLECTION.md`, this README | Answer all 5 questions; sign the Forge Code below. | 10 |

Full points for a block only when **every** check passes; 90% or more of checks gives half.
Bug-free silicon is the standard.

## A3 Build Challenge: village water-tank level indicator

A 4-bit sensor (0-15) measures the water in a village tank. Your circuit drives 4 LEDs
on the panchayat office wall and switches the pump.

| level | state | led |
|---|---|---|
| 0-2 | EMPTY | 0001 |
| 3-6 | LOW | 0011 |
| 7-11 | HALF | 0111 |
| 12-15 | FULL | 1111 |

- `pump_on` = 1 only when the tank is EMPTY **and** `sensor_ok` = 1.
- If `sensor_ok` = 0: `fault` = 1, `pump_on` = 0, `led` = 1010, `state` = EMPTY.
  Never run a pump blind; a dry-running pump burns out and the village loses water.
- Use `tank_state_e` from `lib/tank_pkg.sv`.
- Write `spec/tank_level.md` **before** the RTL.

## Rules

- Do not edit `tb/`, `lib/` or `dksf_check.py`. The auto-grader uses its own copies.
- Your work, your words. AI tools and friends may explain; they may not write your code or logs.
- Only `nand2` in Gate Golf files: no `assign`, no `always`, no operators.

## Forge Code

> I will build honestly, own my bugs, test like lives depend on it, respect my teammates and others' work, and share what I learn. - [Your name], [Date]
