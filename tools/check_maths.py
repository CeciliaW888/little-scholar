"""Stress-test the maths generator outside KOReader.

Each explanation states its working as equations, so every equation is
re-calculated in Python with exact fractions: a wrong sum cannot hide behind
the generator's own arithmetic. Needs `pip install lupa`.
"""
import random
import re
import sys
from collections import Counter
from fractions import Fraction
from pathlib import Path

from lupa.luajit21 import LuaRuntime

sys.stdout.reconfigure(encoding="utf-8")
ROOT = Path(__file__).resolve().parents[1]
PER_TOPIC = int(sys.argv[1]) if len(sys.argv) > 1 else 1500

lua = LuaRuntime()
gen = lua.execute((ROOT / "lib/mathgen.lua").read_text("utf-8"))
random.seed(7)
rng = lambda n: random.randint(1, int(n))

NUM = r"(?<![\w.])\$?\d[\d ]*(?:\.\d+)?(?:/\d+)?"
EQUATION = re.compile(rf"({NUM}(?:\s*[+\-×÷]\s*{NUM})+)\s*=\s*({NUM})")


def value(text):
    return Fraction(text.replace("$", "").replace(" ", ""))


def evaluate(expr):
    tokens = [t.strip() for t in re.split(r"\s+([+\-×÷])\s+", expr)]
    vals, ops = [value(tokens[0])], []
    for op, tok in zip(tokens[1::2], tokens[2::2]):
        v = value(tok)
        if op == "×": vals[-1] *= v
        elif op == "÷": vals[-1] /= v
        else: ops.append(op); vals.append(v)
    total = vals[0]
    for op, v in zip(ops, vals[1:]): total = total + v if op == "+" else total - v
    return total


problems, checked, samples = Counter(), Counter(), {}


def inspect(q, where):
    stem, explain = q.stem, q.explain
    text = stem + " || " + explain
    def bad(why): problems[(where, why, text[:230])] += 1
    for m in re.findall(r"\bnil\b|\bnan\b|\binf\b|%[sd]|\b\d+\.0\b", text): bad("odd text " + m)
    if re.search(r"[\u3000-\u9fff]", text): bad("Chinese text")
    for expr, result in EQUATION.findall(explain):
        checked["equations"] += 1
        if evaluate(expr) != value(result): bad(f"false equation {expr} = {result}")
    if q.answer_mode == "number":
        answer = value(str(q.answer).removesuffix(".0"))
        if answer < 0: bad("negative typed answer")
        if answer.denominator != 1 and not q.answer_format: bad("needs a decimal/fraction keypad")
        if len(str(q.answer)) > 8: bad("answer too long for keypad")
        direct = re.fullmatch(rf"({NUM}(?:\s*[+\-×÷]\s*{NUM})+) = \?", stem)
        if direct:
            checked["sums"] += 1
            if evaluate(direct[1]) != answer: bad(f"wrong answer {q.answer}")
        stated = {value(n.strip()) for n in re.findall(NUM, explain)}
        if answer not in stated and "pattern goes" not in explain: bad(f"answer {q.answer} not in explanation")
    else:
        options = list(q.options.values())
        if len(options) != 4 or len(set(options)) != 4: bad("options not four different")
        if not 1 <= q.answer <= 4: bad("bad answer index")
        try:
            vals = [value(o.replace("%", "").replace("°C", "")) for o in options]
            if len(set(vals)) != 4: bad(f"two options are equal {options}")
        except (ValueError, ZeroDivisionError):
            pass
    checked["questions"] += 1
    samples.setdefault(where, []).append((stem, [*q.options.values()] if q.options else None, q.answer, explain))


for grade in range(1, 7):
    for unit in gen.units(grade).values():
        for i in range(PER_TOPIC):
            opts = lua.table(grade=grade, unit=unit.id, difficulty=i % 3 + 1)
            inspect(gen.generate(opts, rng), f"Y{grade} {unit.name}")
    for _ in range(PER_TOPIC // 5):
        for q in gen.challenge_round(grade, 10, rng).values():
            inspect(q, f"Y{grade} challenge")

print(dict(checked), "| problems:", sum(problems.values()))
shown = Counter()
for (where, why, text), n in problems.most_common():
    key = (where, why.split()[0:3].__str__())
    if shown[key] < 2: print(f"  {n}x [{where}] {why}: {text!r}")
    shown[key] += 1
if "--samples" in sys.argv:
    for where, items in samples.items():
        print("\n==", where, "| distinct:", len({i[0] for i in items}))
        for stem, options, answer, explain in random.sample(items, 5):
            print("  ", stem.replace("\n", " / "), "|", options or "", "->", answer, "|", explain)
sys.exit(1 if problems else 0)
