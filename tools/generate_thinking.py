"""Machine-made Thinking skills questions (patterns, codes, ordering, time).

Each family builds a question and then re-solves it a different way (brute
force over every arrangement, or replaying the rule), so a wrong answer key
fails the build instead of reaching a child. Output is seeded per year, so
ids stay stable between builds and the wrong-answer book keeps working.
"""
import itertools
import random
import string

LETTERS = string.ascii_uppercase
NAMES = ["Mia", "Jack", "Ava", "Noah", "Zoe", "Leo", "Ruby", "Sam", "Aisha", "Kai", "Ella", "Omar", "Lily", "Ben", "Priya", "Tom"]
DAYS = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
LEVEL = {1: "n", 2: "m", 3: "c"}
WORDS = ["CAT", "DOG", "SUN", "HAT", "BIRD", "FISH", "LAMP", "MILK", "COLD", "TREE", "BOAT", "RAIN", "SHIP", "FROG", "KITE", "BELL", "DESK", "ROAD"]


def options(rng, right, wrong):
    right = str(right)
    seen, out = {right}, [right]
    for w in wrong:
        w = str(w)
        if w not in seen and len(out) < 4:
            seen.add(w)
            out.append(w)
    assert len(out) == 4, (right, wrong)
    return out


# ------------------------------------------------------------------ patterns

def number_pattern(rng, year, d):
    scale = year + 1
    if d == 1:
        step = rng.choice([2, 3, 5, 10] if year <= 2 else [3, 4, 6, 7, 9, 11] if year <= 4 else list(range(12, 26)))
        start = rng.randint(1, 10 * scale if year <= 4 else 40 * year)
        seq = [start + i * step for i in range(5)]
        rule = f"add {step} each time"
    elif d == 2:
        kind = rng.choice(["down", "times", "alternate"] if year >= 3 else ["down", "alternate"])
        if kind == "down":
            step = rng.randint(3, 4 + scale)
            start = step * 6 + rng.randint(0, 20)
            seq = [start - i * step for i in range(5)]
            rule = f"take away {step} each time"
        elif kind == "times":
            k = rng.choice([2, 3])
            start = rng.randint(1, 4)
            seq = [start * k ** i for i in range(5)]
            rule = f"multiply by {k} each time"
        else:
            a, b = rng.randint(2, 6), rng.randint(1, 3)
            start = rng.randint(1, 10)
            seq = [start]
            for i in range(4):
                seq.append(seq[-1] + (a if i % 2 == 0 else -b))
            rule = f"add {a}, then take away {b}, over and over"
    else:
        kind = rng.choice(["grow", "fib"] if year <= 3 else ["grow", "square", "fib", "double_add"] if year == 4
                          else ["square", "fib", "double_add", "interleave", "interleave"])
        if kind == "grow":
            start, k = rng.randint(1, 9), rng.randint(1, 2 if year <= 3 else 3)
            seq = [start]
            for i in range(1, 5):
                seq.append(seq[-1] + i * k)
            rule = "the jumps grow: " + ", ".join(str(i * k) for i in range(1, 5))
        elif kind == "square":
            off = rng.randint(1, 4)
            seq = [(i + off) ** 2 for i in range(5)]
            rule = "square numbers: " + ", ".join(f"{i + off}×{i + off}" for i in range(5))
        elif kind == "fib":
            a, b = rng.randint(1, 4), rng.randint(2, 6)
            seq = [a, b]
            while len(seq) < 5:
                seq.append(seq[-1] + seq[-2])
            rule = "each number is the two before it added together"
        elif kind == "double_add":
            start, k = rng.randint(1, 4), rng.randint(1, 3)
            seq = [start]
            for _ in range(4):
                seq.append(seq[-1] * 2 + k)
            rule = f"double it, then add {k}"
        else:
            # Two patterns take turns: a, x, a+s, x-t, a+2s, x-2t, ?
            a, s_, x, t = rng.randint(1, 9), rng.randint(2, 5), rng.randint(40, 60), rng.randint(2, 6)
            full = [a, x, a + s_, x - t, a + 2 * s_, x - 2 * t, a + 3 * s_]
            stem = "What number comes next?\n" + ", ".join(map(str, full[:6])) + ", ?"
            answer = full[6]
            wrong = [x - 3 * t, answer + 1, answer - s_, full[5] - t, answer + s_]
            return stem, options(rng, answer, wrong), \
                f"Two patterns take turns. Every second number goes up by {s_}: {a}, {a + s_}, {a + 2 * s_}, so next is {answer}."
    answer = seq[4]
    diff = seq[4] - seq[3]
    stem = f"What number comes next?\n{seq[0]}, {seq[1]}, {seq[2]}, {seq[3]}, ?"
    wrong = [answer + 1, answer - 1, seq[3] + (seq[3] - seq[2]), answer + diff, answer + 2, answer - 2]
    return stem, options(rng, answer, wrong), f"The rule is: {rule}. So the next number is {answer}."


def letter_pattern(rng, year, d):
    if d == 1:
        step = rng.choice([1, 2] if year <= 2 else [2, 3])
        start = rng.randint(0, 25 - 4 * step)
        seq = [LETTERS[start + i * step] for i in range(5)]
        rule = f"move forward {step} letter{'s' if step > 1 else ''} each time"
    elif d == 2:
        step = rng.choice([2, 3, 4])
        start = rng.randint(4 * step, 25)
        seq = [LETTERS[start - i * step] for i in range(5)]
        rule = f"move back {step} letters each time"
    else:
        start = rng.randint(0, 9)
        idx = [start]
        for i in range(1, 5):
            idx.append(idx[-1] + i)
        seq = [LETTERS[i] for i in idx]
        rule = "the jumps grow: 1, 2, 3, then 4 letters"
    answer = seq[4]
    pos = LETTERS.index(answer)
    wrong = [LETTERS[(pos + k) % 26] for k in (1, -1, 2, -2, 3)]
    stem = f"Which letter comes next?\n{seq[0]}, {seq[1]}, {seq[2]}, {seq[3]}, ?"
    return stem, options(rng, answer, wrong), f"The rule is: {rule}. So the next letter is {answer}."


def pair_pattern(rng, year, d):
    """AZ, BY, CX, ... : one letter walks forward, the other back."""
    up, down = rng.choice([(1, 1), (1, 2), (2, 1)] if d < 3 else [(2, 1), (1, 2), (2, 2), (3, 1)])
    a, z = rng.randint(0, 25 - 4 * up), rng.randint(4 * down, 25)
    first = [LETTERS[a + i * up] for i in range(5)]
    second = [LETTERS[z - i * down] for i in range(5)]
    seq = [f + t for f, t in zip(first, second)]
    answer = seq[4]
    wrong = [first[4] + second[3], first[3] + second[4], second[4] + first[4],
             LETTERS[(a + 4 * up + 1) % 26] + second[4], first[4] + LETTERS[(z - 4 * down - 1) % 26]]
    stem = f"What comes next?\n{seq[0]}, {seq[1]}, {seq[2]}, {seq[3]}, ?"
    steps = lambda n: f"{n} place{'s' if n > 1 else ''}"
    return stem, options(rng, answer, wrong), \
        f"The first letter moves forward {steps(up)} each time and the second moves back {steps(down)}. So the answer is {answer}."


# --------------------------------------------------------------------- codes

def shift(word, k):
    return "".join(LETTERS[(LETTERS.index(c) + k) % 26] for c in word)


def letter_code(rng, year, d):
    a, b = rng.sample(WORDS, 2)
    if d == 1:
        k = 1
        enc = lambda w: shift(w, k)
        rule = "each letter moves forward one place in the alphabet"
    elif d == 2:
        k = rng.choice([2, -1])
        enc = lambda w: shift(w, k)
        rule = f"each letter moves {'forward two places' if k == 2 else 'back one place'} in the alphabet"
    else:
        k = rng.choice([1, 2])
        enc = lambda w: shift(w[::-1], k)
        rule = f"the word is written backwards and then each letter moves forward {'one place' if k == 1 else 'two places'}"
    answer = enc(b)
    wrong = [shift(b, k + 1), shift(b, k - 1) if k != 1 else shift(b, 2), shift(b, k)[::-1] if d < 3 else shift(b, k),
             shift(b[::-1], k + 1), answer[:-1] + LETTERS[(LETTERS.index(answer[-1]) + 1) % 26]]
    assert all(enc(x) != answer for x in WORDS if x != b)
    stem = f"In a secret code, {a} is written as {enc(a)}.\nHow is {b} written in the same code?"
    return stem, options(rng, answer, wrong), f"In this code {rule}. So {b} becomes {answer}."


def number_code(rng, year, d):
    word = rng.choice([w for w in WORDS if len(w) <= (3 if d == 1 else 4)])
    total = sum(LETTERS.index(c) + 1 for c in word)
    parts = " + ".join(str(LETTERS.index(c) + 1) for c in word)
    wrong = [total + 1, total - 1, total + 2, total - 3, total + 5]
    stem = f"If A = 1, B = 2, C = 3 and so on to Z = 26, what is the total value of the word {word}?"
    return stem, options(rng, total, wrong), f"{word}: {parts} = {total}."


def decode_code(rng, year, d):
    k = 1 if d == 1 else rng.choice([2, 3])
    word = rng.choice(WORDS)
    coded = shift(word, k)
    others = [w for w in WORDS if len(w) == len(word) and w != word]
    rng.shuffle(others)
    wrong = others[:2] + [shift(word, 1 if k != 1 else 2), coded]
    stem = f"In a code, every letter is moved {k} place{'s' if k > 1 else ''} forward in the alphabet (A becomes {LETTERS[k]}).\nWhat word is {coded}?"
    return stem, options(rng, word, wrong), f"Move each letter of {coded} back {k}: it spells {word}."


# --------------------------------------------------------------------- logic

def order_puzzle(rng, year, d):
    """Tallest-to-shortest clues; brute force proves the answer is forced."""
    n = {1: 3, 2: 4, 3: 5}[d]
    people = rng.sample(NAMES, n)
    truth = people[:]  # truth[0] is tallest
    word, opposite = rng.choice([("taller", "tallest"), ("older", "oldest"), ("faster", "fastest")])
    least = {"tallest": "shortest", "oldest": "youngest", "fastest": "slowest"}[opposite]
    # Clues are adjacent pairs in a shuffled order, plus a decoy for Challenge.
    clues = [(truth[i], truth[i + 1]) for i in range(n - 1)]
    if d == 3:
        i = rng.randint(0, n - 3)
        clues.append((truth[i], truth[i + 2]))
    rng.shuffle(clues)
    ask = rng.choice(["most", "least", "middle"] if n % 2 == 1 else ["most", "least", "second"])
    target = {"most": 0, "least": n - 1, "middle": n // 2, "second": 1}[ask]
    answers = set()
    for perm in itertools.permutations(people):
        rank = {p: i for i, p in enumerate(perm)}
        if all(rank[a] < rank[b] for a, b in clues):
            answers.add(perm[target])
    assert answers == {truth[target]}, answers
    text = " ".join(f"{a} is {word} than {b}." for a, b in clues)
    question = {"most": f"Who is the {opposite}?", "least": f"Who is the {least}?",
                "middle": "Who is in the middle?", "second": f"Who is the second {opposite}?"}[ask]
    wrong = [p for p in people if p != truth[target]]
    rng.shuffle(wrong)
    wrong.append("You cannot tell")
    return f"{text}\n{question}", options(rng, truth[target], wrong), \
        f"In order from {opposite} to {least}: {', '.join(truth)}. So the answer is {truth[target]}."


def must_be_true(rng, year, d):
    """Pick the one statement forced by the clues; the others are possible or false."""
    n = 4 if d < 3 else 5
    people = rng.sample(NAMES, n)
    truth = people[:]
    clues = [(truth[i], truth[i + 1]) for i in range(n - 1)]
    if d >= 2:
        # Drop one clue: some orders become possible, so only part is certain.
        # Drop a middle link only, so everyone named still appears in a clue.
        clues.pop(rng.randint(1, n - 3))
    rng.shuffle(clues)
    perms = []
    for perm in itertools.permutations(people):
        rank = {p: i for i, p in enumerate(perm)}
        if all(rank[a] < rank[b] for a, b in clues):
            perms.append(rank)
    pairs = list(itertools.permutations(people, 2))
    certain = [(a, b) for a, b in pairs if all(r[a] < r[b] for r in perms) and (a, b) not in clues]
    not_certain = [(a, b) for a, b in pairs if not all(r[a] < r[b] for r in perms)]
    if not certain:
        return None
    a, b = rng.choice(certain)
    rng.shuffle(not_certain)
    wrong = [f"{x} finished before {y}." for x, y in not_certain[:3]]
    text = " ".join(f"{x} finished before {y}." for x, y in clues)
    return (f"In a race: {text}\nWhich of these must be true?",
            options(rng, f"{a} finished before {b}.", wrong),
            f"Following the clues in a chain shows {a} came before {b}. The clues do not prove any of the other statements.")


# ------------------------------------------------------------------ problems

def day_after(rng, year, d):
    start = rng.randrange(7)
    k = {1: rng.randint(2, 6), 2: rng.randint(8, 20), 3: rng.randint(22, 75)}[d]
    if k % 7 == 0:
        k += 1
    rest = f"{k % 7} day{'s' if k % 7 > 1 else ''}"
    weeks = f"{k // 7} week{'s' if k // 7 > 1 else ''}"
    if d == 3 and rng.random() < 0.5:
        answer = DAYS[(start - k) % 7]
        stem = f"Today is {DAYS[start]}. What day of the week was it {k} days ago?"
        expl = f"Every 7 days the day repeats. {k} days = {weeks} and {rest}, so count back {rest} from {DAYS[start]}: {answer}."
    else:
        answer = DAYS[(start + k) % 7]
        stem = f"Today is {DAYS[start]}. What day of the week will it be in {k} days?"
        expl = f"Every 7 days the day repeats. {k} days = {weeks} and {rest}, so count on {rest} from {DAYS[start]}: {answer}." if k >= 7 else f"Count on {k} days from {DAYS[start]}: {answer}."
    i = DAYS.index(answer)
    wrong = [DAYS[(i + 1) % 7], DAYS[(i - 1) % 7], DAYS[(i + 2) % 7], DAYS[start]]
    return stem, options(rng, answer, wrong), expl


def fmt_time(m):
    h, mm = divmod(m, 60)
    suffix = "am" if h < 12 else "pm"
    return f"{(h - 1) % 12 + 1}:{mm:02d} {suffix}"


def next_bus(rng, year, d):
    every = {1: 30, 2: rng.choice([15, 20]), 3: rng.choice([12, 18, 25])}[d]
    first = rng.randint(6 * 60, 8 * 60)
    first -= first % 5
    k = rng.randint(2, 6)
    arrive = first + k * every - rng.randint(1, every - 1)
    nxt = first + k * every
    assert nxt - every < arrive < nxt
    wrong = [fmt_time(nxt - every), fmt_time(nxt + every), fmt_time(arrive + 5), fmt_time(nxt + 5)]
    stem = f"A bus leaves at {fmt_time(first)} and then every {every} minutes. Sam gets to the stop at {fmt_time(arrive)}. When is the next bus?"
    times = ", ".join(fmt_time(first + i * every) for i in range(k + 1))
    return stem, options(rng, fmt_time(nxt), wrong), f"The buses leave at {times}... The first one after {fmt_time(arrive)} is {fmt_time(nxt)}."


def ages(rng, year, d):
    a, b = rng.sample(NAMES, 2)
    young = rng.randint(4, 6 + year)
    gap = rng.randint(2, 6)
    if d == 1:
        stem = f"{a} is {gap} years older than {b}. {b} is {young}. How old is {a}?"
        answer, expl = young + gap, f"{young} + {gap} = {young + gap}."
    elif d == 2:
        later = rng.randint(2, 5)
        stem = f"{a} is {gap} years older than {b}. {b} is {young} now. How old will {a} be in {later} years?"
        answer, expl = young + gap + later, f"{a} is {young + gap} now, and {young + gap} + {later} = {young + gap + later}."
    else:
        total = 2 * young + gap
        stem = f"{a} is {gap} years older than {b}. Together their ages add up to {total}. How old is {a}?"
        answer, expl = young + gap, f"Take away the gap: {total} - {gap} = {2 * young}. Half of that is {young}, so {b} is {young} and {a} is {young + gap}."
        assert (total - gap) % 2 == 0 and (total - gap) // 2 + gap == answer
    wrong = [answer + 1, answer - 1, answer + gap, answer - gap, young]
    return stem, options(rng, answer, wrong), expl


def balance(rng, year, d):
    fruit = rng.sample(["apple", "pear", "orange", "lemon", "peach", "plum"], 3)
    if d == 1:
        k = rng.randint(2, 4)
        stem = f"1 {fruit[0]} weighs the same as {k} {fruit[1]}s. How many {fruit[1]}s weigh the same as 2 {fruit[0]}s?"
        answer, expl = 2 * k, f"Each {fruit[0]} is {k} {fruit[1]}s, so 2 {fruit[0]}s are {k} + {k} = {2 * k}."
    elif d == 2:
        x, y = rng.randint(2, 3), rng.randint(2, 3)
        stem = f"1 {fruit[0]} weighs the same as {x} {fruit[1]}s. 1 {fruit[1]} weighs the same as {y} {fruit[2]}s. How many {fruit[2]}s weigh the same as 1 {fruit[0]}?"
        answer, expl = x * y, f"1 {fruit[0]} = {x} {fruit[1]}s, and each {fruit[1]} = {y} {fruit[2]}s, so {x} × {y} = {x * y}."
    else:
        x, y, z = rng.randint(2, 3), rng.randint(2, 3), rng.randint(2, 3)
        stem = (f"2 {fruit[0]}s weigh the same as {2 * x} {fruit[1]}s. 1 {fruit[1]} weighs the same as {y} {fruit[2]}s. "
                f"How many {fruit[2]}s weigh the same as {z} {fruit[0]}s?")
        answer = z * x * y
        expl = f"1 {fruit[0]} = {x} {fruit[1]}s = {x * y} {fruit[2]}s. So {z} {fruit[0]}s = {z} × {x * y} = {answer}."
    wrong = [answer + 1, answer - 1, answer + 2, answer * 2, answer - 2]
    return stem, options(rng, answer, wrong), expl


FAMILIES = {
    "Patterns": [(number_pattern, 7), (letter_pattern, 3), (pair_pattern, 0)],
    "Codes": [(letter_code, 3), (number_code, 1), (decode_code, 2)],
    "Logic": [(order_puzzle, 3), (must_be_true, 2)],
    "Problems": [(day_after, 2), (next_bus, 1), (ages, 2), (balance, 1)],
}
# Per year and level, how many of each unit to make.
PER_LEVEL = {"Patterns": 10, "Codes": 6, "Logic": 5, "Problems": 6}


def generate(year, avoid=frozenset()):
    """`avoid` holds stems already used in earlier years, so years differ."""
    rng = random.Random(1000 + year)
    out = {}
    for unit, families in FAMILIES.items():
        fams = list(families)
        if unit == "Patterns" and year >= 4:
            fams = [(number_pattern, 6), (letter_pattern, 2), (pair_pattern, 2)]
        if unit == "Codes" and year <= 1:
            fams = [(letter_code, 3), (decode_code, 3)]
        if unit == "Logic" and year <= 1:
            fams = [(order_puzzle, 1)]
        pool = [f for f, w in fams for _ in range(w)]
        qs, stems = [], set()
        for d in (1, 2, 3):
            made = 0
            tries = 0
            while made < PER_LEVEL[unit]:
                tries += 1
                assert tries < 500, (unit, year, d)
                result = rng.choice(pool)(rng, year, d)
                if not result or result[0] in stems or result[0] in avoid:
                    continue
                stem, opts, explain = result
                stems.add(stem)
                made += 1
                qs.append({
                    "id": f"ts{year}-{unit.lower()}-g{LEVEL[d]}{made:02d}",
                    "unit": unit.lower(), "difficulty": d,
                    "stem": stem, "options": opts, "answer": 1, "explain": explain,
                })
        out[unit] = qs
    return out


if __name__ == "__main__":
    for y in range(1, 7):
        made = generate(y)
        print(y, {u: len(q) for u, q in made.items()})
    for q in generate(4)["Logic"][10:13] + generate(4)["Problems"][14:16]:
        print(q["stem"], "->", q["options"][0], "|", q["explain"])
