--[[--
Procedural maths questions for Australian primary school, Years 1 to 6.

Topics follow the broad shape of the Australian Curriculum v9 year levels.
Every generator takes (rng, d): rng(n) returns 1..n, and d is difficulty 1..3.
--]]--

local MathGen = {}

local seq = 0

local function ri(rng, a, b) return a + rng(b - a + 1) - 1 end
local function pick(rng, list) return list[rng(#list)] end

local NAMES = { "Mia", "Jack", "Ava", "Noah", "Zoe", "Leo", "Ruby", "Sam", "Aisha", "Kai" }
local function two_names(rng)
    local i = rng(#NAMES)
    return NAMES[i], NAMES[(i + rng(#NAMES - 1) - 1) % #NAMES + 1]
end

local function count_of(n, one, many)
    return string.format("%d %s", n, n == 1 and one or (many or one .. "s"))
end

--- 12345 -> "12 345": Australian schools use a thin gap, not a comma.
local function big(n)
    local s = tostring(n)
    if #s < 5 then return s end
    return (s:reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", ""))
end

local function dollars(cents)
    if cents % 100 == 0 then return "$" .. (cents / 100) end
    return string.format("$%d.%02d", math.floor(cents / 100), cents % 100)
end

local function clock(h, m)
    return string.format("%d:%02d", (h - 1) % 12 + 1, m)
end

local function gcd(a, b)
    while b ~= 0 do a, b = b, a % b end
    return a
end

local function frac(n, d)
    local g = gcd(n, d)
    n, d = n / g, d / g
    if d == 1 then return tostring(n) end
    return string.format("%d/%d", n, d)
end

-- Number answer. `format` ("decimal" or "fraction") unlocks the extra keys.
local function num(stem, answer, explain, hint, format)
    return { answer_mode = "number", type = "math_number", stem = stem, answer = answer,
        explain = explain, unit_hint = hint, answer_format = format }
end

-- Money typed in dollars, for example 4.50.
local function money(stem, cents, explain)
    local whole = cents % 100 == 0
    return num(stem, whole and cents / 100 or string.format("%d.%02d", math.floor(cents / 100), cents % 100),
        explain, "$", "decimal")
end

local function choice(rng, stem, correct, wrong, explain)
    correct = tostring(correct)
    local options, seen = { correct }, { [correct] = true }
    for _, w in ipairs(wrong) do
        w = tostring(w)
        if #options < 4 and not seen[w] then
            seen[w] = true
            table.insert(options, w)
        end
    end
    assert(#options == 4, "needs three different wrong answers: " .. stem)
    for i = 4, 2, -1 do
        local j = rng(i)
        options[i], options[j] = options[j], options[i]
    end
    local answer
    for i, o in ipairs(options) do if o == correct then answer = i end end
    return { answer_mode = "choice", type = "math_choice", stem = stem, options = options,
        answer = answer, explain = explain }
end

-- Fraction options where no two are worth the same (1/2 and 2/4 would both be right).
local function fraction_choice(rng, stem, n, d, candidates, explain)
    local kept, values = {}, { n / d }
    for _, c in ipairs(candidates) do
        local fresh = true
        for _, v in ipairs(values) do
            if math.abs(v - c[1] / c[2]) < 1e-9 then fresh = false end
        end
        if fresh then
            table.insert(values, c[1] / c[2])
            table.insert(kept, c[1] .. "/" .. c[2])
        end
    end
    return choice(rng, stem, n .. "/" .. d, kept, explain)
end

-- ---------------------------------------------------------------- number --

local function add(lo, hi, cap)
    return function(rng, d)
        local top = math.floor(lo + (hi - lo) * d / 3)
        local a, b = ri(rng, lo, top), ri(rng, lo, top)
        if cap and a + b > cap then b = math.max(1, cap - a) end
        if rng(3) == 1 then
            local x, y = two_names(rng)
            local thing = pick(rng, { "stickers", "shells", "marbles", "beads" })
            return num(string.format("%s has %s %s. %s has %s. How many do they have altogether?", x, big(a), thing, y, big(b)),
                a + b, string.format("%s + %s = %s.", big(a), big(b), big(a + b)), thing)
        end
        return num(string.format("%s + %s = ?", big(a), big(b)), a + b,
            string.format("%s + %s = %s.", big(a), big(b), big(a + b)))
    end
end

local function subtract(lo, hi)
    return function(rng, d)
        local top = math.floor(lo + (hi - lo) * d / 3)
        local a = ri(rng, math.max(lo + 1, math.floor(top / 2)), top)
        local b = ri(rng, lo, a - 1)
        if rng(3) == 1 then
            local x = pick(rng, NAMES)
            local thing = pick(rng, { "stickers", "cards", "marbles", "grapes" })
            return num(string.format("%s had %s %s and gave away %s. How many are left?", x, big(a), thing, big(b)),
                a - b, string.format("%s - %s = %s.", big(a), big(b), big(a - b)), thing)
        end
        return num(string.format("%s - %s = ?", big(a), big(b)), a - b,
            string.format("%s - %s = %s.", big(a), big(b), big(a - b)))
    end
end

local function either(...)
    local list = { ... }
    return function(rng, d) return pick(rng, list)(rng, d) end
end

local function count_on(max)
    return function(rng, d)
        local n = ri(rng, 10, max - 10)
        local kind = rng(3)
        if kind == 1 then
            return num(string.format("What number comes just after %s?", big(n)), n + 1, string.format("%s + 1 = %s.", big(n), big(n + 1)))
        elseif kind == 2 then
            return num(string.format("What number comes just before %s?", big(n)), n - 1, string.format("%s - 1 = %s.", big(n), big(n - 1)))
        end
        local step = max > 500 and pick(rng, { 10, 100 }) or pick(rng, { 2, 5, 10 })
        if n + step > max then n = n - step end
        return num(string.format("What number is %d more than %s?", step, big(n)), n + step, string.format("%s + %d = %s.", big(n), step, big(n + step)))
    end
end

local function place_value(digits)
    local names = { "ones", "tens", "hundreds", "thousands", "ten thousands", "hundred thousands" }
    return function(rng)
        local ds, n = {}, 0
        local order = { 1, 2, 3, 4, 5, 6, 7, 8, 9 }
        for i = 1, digits do
            local j = ri(rng, i, 9)
            order[i], order[j] = order[j], order[i]
            ds[i] = order[i]
            n = n * 10 + ds[i]
        end
        local k = rng(digits)
        local digit, place = ds[k], digits - k + 1
        if digits > 2 and rng(2) == 1 then
            local value = digit * 10 ^ (place - 1)
            return num(string.format("What is the value of the %d in %s?", digit, big(n)), value,
                string.format("The %d is in the %s place, so it is worth %s.", digit, names[place], big(value)))
        end
        return num(string.format("Which digit is in the %s place in %s?", names[place], big(n)), digit,
            string.format("In %s, the %s digit is %d.", big(n), names[place], digit))
    end
end

local function largest(lo, hi)
    return function(rng)
        local base, list, seen = ri(rng, lo, hi), {}, {}
        while #list < 4 do
            local n = math.max(1, base + ri(rng, -30, 30))
            if not seen[n] then seen[n] = true; table.insert(list, n) end
        end
        local small = rng(2) == 1
        table.sort(list, function(a, b) if small then return a < b end return a > b end)
        return choice(rng, string.format("Which number is the %s?", small and "smallest" or "largest"), big(list[1]),
            { big(list[2]), big(list[3]), big(list[4]) },
            string.format("In order: %s, %s, %s, %s.", big(list[1]), big(list[2]), big(list[3]), big(list[4])))
    end
end

local function rounding(places)
    return function(rng)
        local to = pick(rng, places)
        local n = ri(rng, to, to * 90)
        while n % to == 0 do n = n + 1 end
        local r = math.floor(n / to + 0.5) * to
        return num(string.format("Round %s to the nearest %s.", big(n), big(to)), r,
            string.format("%s is between %s and %s. It rounds to %s.", big(n), big(math.floor(n / to) * to), big((math.floor(n / to) + 1) * to), big(r)))
    end
end

local function pattern(steps)
    return function(rng, d)
        local step = pick(rng, steps)
        local start = step * ri(rng, 0, 5) + (d == 3 and rng(3) or 0)
        local down = d >= 2 and rng(2) == 1
        local s = {}
        for i = 0, 4 do s[i + 1] = start + i * step end
        if down then s = { s[5], s[4], s[3], s[2], s[1] } end
        local gap = ri(rng, 3, 5)
        local shown = {}
        for i = 1, 5 do shown[i] = i == gap and "?" or tostring(s[i]) end
        return num("What is the missing number?\n" .. table.concat(shown, ", "), s[gap],
            string.format("The pattern goes %s by %d each time.", down and "down" or "up", step))
    end
end

local function odd_even(rng)
    local odd = rng(2) == 1
    local right = ri(rng, 10, 98)
    if (right % 2 == 1) ~= odd then right = right + 1 end
    return choice(rng, string.format("Which number is %s?", odd and "odd" or "even"), right,
        { right + 1, right + 3, right + 5 },
        string.format("%d ends in %d, so it is %s.", right, right % 10, odd and "odd" or "even"))
end

local function equal_groups(facts, max)
    return function(rng, d)
        local a, b = pick(rng, facts), ri(rng, 2, math.min(max, 3 + d * 3))
        if d == 1 or rng(2) == 1 then
            local box = pick(rng, { "bag", "box", "plate" })
            local boxes = box == "box" and "boxes" or box .. "s"
            return num(string.format("There are %d %s with %d %s in each. How many altogether?", b, boxes, a, pick(rng, { "apples", "cookies", "toys" })),
                a * b, string.format("%d × %d = %d.", b, a, a * b))
        end
        return num(string.format("%d children share %d strawberries equally. How many does each child get?", a, a * b),
            b, string.format("%d ÷ %d = %d.", a * b, a, b), "each")
    end
end

local function times_table(facts)
    return function(rng, d)
        local a, b = pick(rng, facts), ri(rng, 2, d == 1 and 6 or 10)
        if d == 3 and rng(2) == 1 then
            return num(string.format("%d × ? = %d", a, a * b), b, string.format("%d × %d = %d.", a, b, a * b))
        end
        return num(string.format("%d × %d = ?", a, b), a * b, string.format("%d × %d = %d.", a, b, a * b))
    end
end

local function divide(facts)
    return function(rng, d)
        local a, b = pick(rng, facts), ri(rng, 2, d == 1 and 6 or 10)
        if rng(3) == 1 then
            return num(string.format("%d shells are shared equally into %d buckets. How many are in each bucket?", a * b, a),
                b, string.format("%d ÷ %d = %d.", a * b, a, b), "shells")
        end
        return num(string.format("%d ÷ %d = ?", a * b, a), b, string.format("%d ÷ %d = %d, because %d × %d = %d.", a * b, a, b, a, b, a * b))
    end
end

local function multiply(a_lo, a_hi, b_lo, b_hi)
    return function(rng, d)
        local a = ri(rng, a_lo, math.floor(a_lo + (a_hi - a_lo) * d / 3))
        local b = ri(rng, b_lo, b_hi)
        return num(string.format("%s × %d = ?", big(a), b), a * b, string.format("%s × %d = %s.", big(a), b, big(a * b)))
    end
end

local function times_ten(rng, d)
    local a, p = ri(rng, 3, 99), pick(rng, d == 1 and { 10 } or { 10, 100 })
    return num(string.format("%d × %d = ?", a, p), a * p,
        string.format("%d × %d = %s. Each digit moves %s.", a, p, big(a * p), p == 10 and "one place left" or "two places left"))
end

local function remainder(max_q)
    return function(rng)
        local b = ri(rng, 3, 9)
        local q, r = ri(rng, 3, max_q), ri(rng, 1, b - 1)
        local a = b * q + r
        if rng(2) == 1 then
            return num(string.format("What is the remainder?\n%d ÷ %d", a, b), r,
                string.format("%d × %d = %d, and %d - %d = %d left over.", b, q, b * q, a, b * q, r))
        end
        return num(string.format("%d children travel in cars. Each car holds %d children. How many cars are needed?", a, b), q + 1,
            string.format("%d cars hold %d children. %s still %s a seat, so %d + 1 = %d cars.", q, b * q,
                count_of(r, "child", "children"), r == 1 and "needs" or "need", q, q + 1), "cars")
    end
end

-- ------------------------------------------------------------- fractions --

local PART = { [2] = "half", [3] = "third", [4] = "quarter", [5] = "fifth", [8] = "eighth", [10] = "tenth" }

local function fraction_of(dens, unit_only, max)
    return function(rng, d)
        local den = pick(rng, dens)
        local each = ri(rng, 2, math.min(max, 2 + d * 3))
        local n = (unit_only or d == 1) and 1 or ri(rng, 1, den - 1)
        local total = den * each
        local name = n == 1 and "one " .. PART[den] or string.format("%d/%d", n, den)
        local explain = string.format("%d ÷ %d = %d.", total, den, each)
        if n > 1 then explain = explain .. string.format(" Then %d × %d = %d.", each, n, each * n) end
        return num(string.format("What is %s of %d?", name, total), each * n, explain)
    end
end

local function fraction_name(dens)
    return function(rng)
        local den = pick(rng, dens)
        local n = ri(rng, 1, den - 1)
        return fraction_choice(rng, string.format("A pizza is cut into %d equal slices. %s eaten. What fraction was eaten?", den,
                n == 1 and "1 slice is" or n .. " slices are"),
            n, den, { { den - n, den }, { n, den + 1 }, { den, n }, { n + 1, den + 2 }, { n, den + 2 } },
            string.format("%d out of %d equal slices is %d/%d.", n, den, n, den))
    end
end

local function unit_compare(rng)
    local dens = { 2, 3, 4, 5, 8, 10 }
    local i = ri(rng, 1, 3)
    local set = { dens[i], dens[i + 1], dens[i + 2], dens[i + 3] }
    return choice(rng, "Which fraction is the largest?", "1/" .. set[1], { "1/" .. set[2], "1/" .. set[3], "1/" .. set[4] },
        string.format("Fewer equal parts means bigger parts, so 1/%d is the largest.", set[1]))
end

local function equivalent(rng)
    local n, den
    repeat den = pick(rng, { 2, 3, 4, 5 }); n = ri(rng, 1, den - 1) until gcd(n, den) == 1
    local k = ri(rng, 2, 5)
    return num(string.format("What number makes these fractions equal?\n%d/%d = ?/%d", n, den, den * k), n * k,
        string.format("%d × %d = %d, so do the same on top: %d × %d = %d.", den, k, den * k, n, k, n * k))
end

local function add_fractions(related)
    return function(rng)
        local d1 = pick(rng, related and { 2, 3, 4, 5 } or { 4, 5, 6, 8, 10 })
        local k = related and ri(rng, 2, 3) or 1
        local d2 = d1 * k
        local n1 = ri(rng, 1, d1 - 1)
        local n2 = ri(rng, 1, d2 - 1)
        local top = n1 * k + n2
        local answer = frac(top, d2)
        local explain = k > 1 and string.format("%d/%d is the same as %d/%d. ", n1, d1, n1 * k, d2) or ""
        explain = explain .. string.format("%d + %d = %d, so the answer is %d/%d.", n1 * k, n2, top, top, d2)
        if answer ~= string.format("%d/%d", top, d2) then explain = explain .. " That equals " .. answer .. "." end
        return num(string.format("%d/%d + %d/%d = ?", n1, d1, n2, d2), answer, explain, nil, "fraction")
    end
end

-- -------------------------------------------------- decimals and percent --

local function dec(n, places)
    local s = string.format("%." .. places .. "f", n / 10 ^ places)
    return (s:gsub("0+$", ""):gsub("%.$", ""))
end

local function tenths(rng, d)
    local places = d == 1 and 1 or 2
    local n = ri(rng, 1, places == 1 and 9 or 99)
    while n % 10 == 0 do n = n + 1 end
    return num(string.format("Write %d/%d as a decimal.", n, 10 ^ places), dec(n, places),
        string.format("%s is %s.", count_of(n, places == 1 and "tenth" or "hundredth"), dec(n, places)), nil, "decimal")
end

local function decimal_order(rng)
    local whole = ri(rng, 0, 5)
    local t = ri(rng, 2, 8)
    local top = string.format("%d.%d", whole, t)
    return choice(rng, "Which decimal is the largest?", top,
        { string.format("%d.%d9", whole, t - 1), string.format("%d.0%d", whole, 9), string.format("%d.%d5", whole, t - 1) },
        string.format("Compare the tenths first. %s has the most tenths.", top))
end

local function decimal_add(places)
    return function(rng)
        local p = 10 ^ places
        local a, b = ri(rng, p, 9 * p), ri(rng, math.floor(p / 10) + 1, 5 * p)
        if rng(2) == 1 then
            return num(string.format("%s + %s = ?", dec(a, places), dec(b, places)), dec(a + b, places),
                string.format("%s + %s = %s.", dec(a, places), dec(b, places), dec(a + b, places)), nil, "decimal")
        end
        if b > a then a, b = b, a end
        if a == b then a = a + 1 end
        return num(string.format("%s - %s = ?", dec(a, places), dec(b, places)), dec(a - b, places),
            string.format("%s - %s = %s.", dec(a, places), dec(b, places), dec(a - b, places)), nil, "decimal")
    end
end

local function decimal_shift(rng)
    local n, p = ri(rng, 101, 989), pick(rng, { 10, 100 })
    if rng(2) == 1 then
        return num(string.format("%s × %d = ?", dec(n, 2), p), dec(n * p, 2),
            string.format("%s × %d = %s.", dec(n, 2), p, dec(n * p, 2)), nil, "decimal")
    end
    return num(string.format("%s ÷ %d = ?", dec(n, 1), p), dec(n, p == 10 and 2 or 3),
        string.format("%s ÷ %d = %s.", dec(n, 1), p, dec(n, p == 10 and 2 or 3)), nil, "decimal")
end

local function percent_of(list)
    return function(rng)
        local p = pick(rng, list)
        local total = (100 / gcd(p, 100)) * ri(rng, 1, 8) * (p == 50 and 5 or 1)
        local answer = total * p / 100
        return num(string.format("What is %d%% of %d?", p, total), answer, string.format("%d × %d ÷ 100 = %d.", total, p, answer))
    end
end

local function percent_name(rng)
    local facts = { { "1/2", "50%" }, { "1/4", "25%" }, { "3/4", "75%" }, { "1/10", "10%" }, { "1/5", "20%" }, { "3/10", "30%" } }
    local i = rng(#facts)
    local wrong = {}
    for j = 1, 3 do wrong[j] = facts[(i + j - 1) % #facts + 1][2] end
    return choice(rng, string.format("Which percentage is the same as %s?", facts[i][1]), facts[i][2], wrong,
        string.format("%s is the same as %s.", facts[i][1], facts[i][2]))
end

local function discount(rng)
    local p, price = pick(rng, { 10, 20, 25, 50 }), ri(rng, 2, 10) * 20
    local off = price * p / 100
    return num(string.format("A %s costs $%d. It is %d%% off. What is the sale price?", pick(rng, { "scooter", "jacket", "game", "tent" }), price, p),
        price - off, string.format("%d%% of $%d is $%d. Then %d - %d = %d.", p, price, off, price, off, price - off), "$")
end

-- ------------------------------------------------- money, time, measures --

local COINS = { { 5, "5c" }, { 10, "10c" }, { 20, "20c" }, { 50, "50c" }, { 100, "$1" }, { 200, "$2" } }

local function coins(kinds, max)
    return function(rng)
        local parts, total = {}, 0
        for i = 1, ri(rng, 2, max) do
            local c = COINS[ri(rng, kinds[1], kinds[2])]
            parts[i] = c[2]
            total = total + c[1]
        end
        local stem = "How much money is this?\n" .. table.concat(parts, " + ")
        if kinds[2] <= 4 then return num(stem, total, string.format("The coins add up to %d cents.", total), "cents") end
        return money(stem, total, string.format("The coins add up to %s.", dollars(total)))
    end
end

local function change(step, notes)
    return function(rng)
        local note = pick(rng, notes) * 100
        local price = ri(rng, 1, note / step - 1) * step
        return money(string.format("%s buys %s for %s and pays with $%d. How much change?", pick(rng, NAMES),
                pick(rng, { "a book", "a hat", "lunch", "a ball" }), dollars(price), note / 100),
            note - price, string.format("%s - %s = %s.", dollars(note), dollars(price), dollars(note - price)))
    end
end

local function shopping(rng)
    local price, n = ri(rng, 3, 19) * 50, ri(rng, 2, 6)
    return money(string.format("One pie costs %s. How much do %d pies cost?", dollars(price), n), price * n,
        string.format("%d × %s = %s.", n, dollars(price), dollars(price * n)))
end

local function clock_words(steps)
    local words = { [0] = "%s o'clock", [15] = "quarter past %s", [30] = "half past %s", [45] = "quarter to %s" }
    return function(rng)
        local h, m = rng(12), pick(rng, steps)
        local word = string.format(words[m], m == 45 and h % 12 + 1 or h)
        return choice(rng, string.format("Which clock shows %s?", word), clock(h, m),
            { clock(h, (m + 30) % 60), clock(h + 1, m), clock(h + 2, (m + 30) % 60), clock(h + 3, m) },
            string.format("%s is %s.", word:sub(1, 1):upper() .. word:sub(2), clock(h, m)))
    end
end

local function elapsed(step)
    return function(rng)
        local h, m = ri(rng, 1, 9), ri(rng, 0, 60 / step - 1) * step
        local len = ri(rng, 1, math.floor(90 / step)) * step
        local e = h * 60 + m + len
        local eh, em = math.floor(e / 60), e % 60
        if rng(2) == 1 then
            return num(string.format("A movie starts at %s pm and ends at %s pm. How many minutes does it go for?", clock(h, m), clock(eh, em)),
                len, string.format("From %s to %s is %d minutes.", clock(h, m), clock(eh, em), len), "minutes")
        end
        local a, b, c = e + step, e - step, e + 60
        local function at(x) return clock(math.floor(x / 60), x % 60) .. " pm" end
        return choice(rng, string.format("Sport starts at %s pm and goes for %d minutes. When does it finish?", clock(h, m), len), at(e),
            { at(a), at(b), at(c) }, string.format("%d minutes after %s is %s.", len, clock(h, m), clock(eh, em)))
    end
end

local function time24(rng)
    local h, m = ri(rng, 13, 23), ri(rng, 0, 11) * 5
    local right = string.format("%02d:%02d", h, m)
    if rng(2) == 1 then
        return choice(rng, string.format("What is %s pm in 24-hour time?", clock(h, m)), right,
            { string.format("%02d:%02d", h - 12, m), string.format("%02d:%02d", h - 2, m), string.format("%02d:%02d", h - 1, m) },
            string.format("Add 12 to the hour: %d + 12 = %d.", h - 12, h))
    end
    return choice(rng, string.format("What is %s in 12-hour time?", right), clock(h, m) .. " pm",
        { clock(h, m) .. " am", clock(h + 1, m) .. " pm", clock(h + 2, m) .. " pm" },
        string.format("Take 12 from the hour: %d - 12 = %d.", h, h - 12))
end

local DAYS = { "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday" }
local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }
local SEASON = { "summer", "summer", "autumn", "autumn", "autumn", "winter", "winter", "winter", "spring", "spring", "spring", "summer" }

local function calendar(rng)
    local kind = rng(4)
    if kind == 1 then
        local i, n = rng(7), ri(rng, 1, 3)
        local function day(k) return DAYS[(i + k - 1) % 7 + 1] end
        return choice(rng, string.format("Today is %s. What day will it be in %s?", DAYS[i], count_of(n, "day")), day(n),
            { day(n + 1), day(n + 2), day(n + 3) }, string.format("Count on %d from %s to get %s.", n, DAYS[i], day(n)))
    elseif kind == 2 then
        local i = rng(12)
        local function month(k) return MONTHS[(i + k - 1) % 12 + 1] end
        return choice(rng, string.format("Which month comes after %s?", MONTHS[i]), month(1), { month(2), month(-1), month(3) },
            string.format("%s comes after %s.", month(1), MONTHS[i]))
    elseif kind == 3 then
        local i = rng(12)
        local wrong = {}
        for _, s in ipairs({ "summer", "autumn", "winter", "spring" }) do if s ~= SEASON[i] then table.insert(wrong, s) end end
        return choice(rng, string.format("In Australia, what season is it in %s?", MONTHS[i]), SEASON[i], wrong,
            string.format("%s is in %s in Australia.", MONTHS[i], SEASON[i]))
    end
    local f = pick(rng, { { "days are in one week", 7 }, { "months are in one year", 12 }, { "hours are in one day", 24 },
        { "minutes are in one hour", 60 }, { "seasons are in one year", 4 }, { "days are in a fortnight", 14 } })
    return num("How many " .. f[1] .. "?", f[2], string.format("There %s.", "are " .. f[2] .. " " .. f[1]:gsub(" are", "")))
end

local function convert(list, max)
    return function(rng, d)
        local c = pick(rng, list)
        local n = ri(rng, 1, max)
        if d < 3 or c[4] then
            return num(string.format("How many %s are in %d %s?", c[2], n, n == 1 and c[1] or c[1] .. "s"), n * c[3],
                string.format("%d × %d = %s.", n, c[3], big(n * c[3])), c[2])
        end
        return num(string.format("How many %ss are in %s %s?", c[1], big(n * c[3]), c[2]), n,
            string.format("%s ÷ %d = %d.", big(n * c[3]), c[3], n), c[1] .. (n == 1 and "" or "s"))
    end
end
local CM, M, KM = { "centimetre", "millimetres", 10 }, { "metre", "centimetres", 100 }, { "kilometre", "metres", 1000 }
local KG, L, HR = { "kilogram", "grams", 1000 }, { "litre", "millilitres", 1000 }, { "hour", "minutes", 60 }

local function best_unit(rng)
    local f = pick(rng, {
        { "the length of a pencil", "centimetres", { "kilometres", "litres", "kilograms" } },
        { "the distance from Sydney to Perth", "kilometres", { "centimetres", "metres", "grams" } },
        { "the water in a bath", "litres", { "millilitres", "metres", "grams" } },
        { "the mass of a dog", "kilograms", { "litres", "metres", "millilitres" } },
        { "the mass of a strawberry", "grams", { "kilograms", "litres", "metres" } },
        { "the height of a door", "metres", { "kilometres", "grams", "litres" } },
        { "the medicine on a spoon", "millilitres", { "litres", "kilometres", "kilograms" } },
    })
    return choice(rng, "Which unit is best for measuring " .. f[1] .. "?", f[2], f[3], string.format("We would use %s for %s.", f[2], f[1]))
end

local function compare_length(rng)
    local a, b = ri(rng, 12, 40), ri(rng, 3, 11)
    local x, y = two_names(rng)
    return num(string.format("%s's ribbon is %d cm long. %s's ribbon is %d cm long. How much longer is %s's ribbon?", x, a, y, b, x),
        a - b, string.format("%d - %d = %d.", a, b, a - b), "cm")
end

local function perimeter_area(max, area_too)
    return function(rng)
        local w = ri(rng, 2, max - 1)
        local l = ri(rng, w + 1, max + 3)
        if area_too and rng(2) == 1 then
            return num(string.format("A rectangle is %d cm long and %d cm wide. What is its area?", l, w), l * w,
                string.format("%d × %d = %d.", l, w, l * w), "square cm")
        end
        return num(string.format("A rectangle is %d cm long and %d cm wide. What is its perimeter?", l, w), 2 * (l + w),
            string.format("%d + %d + %d + %d = %d.", l, w, l, w, 2 * (l + w)), "cm")
    end
end

local function triangle_area(rng)
    local b, h = ri(rng, 3, 12), ri(rng, 2, 6) * 2
    return num(string.format("A triangle has a base of %d cm and a height of %d cm. It is half of a rectangle. What is its area?", b, h),
        b * h / 2, string.format("%d × %d ÷ 2 = %d.", b, h, b * h / 2), "square cm")
end

local function box_volume(rng)
    local a, b, c = ri(rng, 2, 8), ri(rng, 2, 6), ri(rng, 2, 5)
    return num(string.format("A box is packed with 1 cm cubes. It is %d cubes long, %d wide and %d high. How many cubes fit?", a, b, c),
        a * b * c, string.format("%d × %d × %d = %d.", a, b, c, a * b * c), "cubes")
end

-- ------------------------------------------------- space, data, chance --

local function facts(list)
    return function(rng, d)
        local pool = {}
        for _, f in ipairs(list) do if (f[5] or 1) <= d then table.insert(pool, f) end end
        local f = pick(rng, pool)
        if type(f[2]) == "number" then return num(f[1], f[2], f[4]) end
        return choice(rng, f[1], f[2], f[3], f[4])
    end
end

local SHAPES_1 = facts({
    { "How many sides does a triangle have?", 3, nil, "A triangle has 3 sides." },
    { "How many sides does a square have?", 4, nil, "A square has 4 equal sides." },
    { "How many corners does a rectangle have?", 4, nil, "A rectangle has 4 corners." },
    { "Which shape is round with no corners?", "circle", { "square", "triangle", "rectangle" }, "A circle is round and has no corners." },
    { "Which shape has three corners?", "triangle", { "circle", "square", "rectangle" }, "A triangle has 3 corners." },
    { "Which shape has 4 equal sides?", "square", { "triangle", "circle", "oval" }, "All 4 sides of a square are the same length." },
    { "What shape is a soccer ball?", "sphere", { "cube", "cone", "cylinder" }, "A ball is a sphere." },
    { "What shape is a dice?", "cube", { "sphere", "cone", "cylinder" }, "A dice is a cube." },
    { "What shape is a can of soup?", "cylinder", { "cube", "cone", "sphere" }, "A can is a cylinder." },
    { "What shape is a party hat?", "cone", { "cube", "cylinder", "sphere" }, "A party hat is a cone." },
    { "Which one can roll?", "a ball", { "a brick", "a cereal box", "a book" }, "A ball is round, so it rolls." },
    { "How many wheels do 2 bicycles have?", 4, nil, "2 + 2 = 4 wheels." },
})
local SHAPES_2 = facts({
    { "How many sides does a pentagon have?", 5, nil, "A pentagon has 5 sides." },
    { "How many sides does a hexagon have?", 6, nil, "A hexagon has 6 sides." },
    { "How many sides does an octagon have?", 8, nil, "An octagon has 8 sides." },
    { "How many flat faces does a cube have?", 6, nil, "A cube has 6 square faces." },
    { "How many corners does a cube have?", 8, nil, "A cube has 8 corners." },
    { "How many edges does a cube have?", 12, nil, "A cube has 12 edges.", 2 },
    { "What shape are the faces of a cube?", "squares", { "circles", "triangles", "hexagons" }, "Every face of a cube is a square." },
    { "Which shape has 6 sides?", "hexagon", { "pentagon", "octagon", "square" }, "A hexagon has 6 sides." },
    { "Which shape has 5 sides?", "pentagon", { "hexagon", "octagon", "triangle" }, "A pentagon has 5 sides." },
    { "Which object has one flat circle face and one point?", "cone", { "cube", "cylinder", "sphere" }, "A cone has one flat circle and a point." },
    { "How many flat circle faces does a cylinder have?", 2, nil, "A cylinder has a circle at each end. That makes 2." },
    { "How many corners do a triangle and a square have altogether?", 7, nil, "3 + 4 = 7." },
    { "Which shape has exactly 4 equal sides and 4 square corners?", "square", { "triangle", "pentagon", "circle" }, "That is a square." },
})
local CHANCE_3 = facts({
    { "You toss a coin. How likely is it to land on heads?", "even chance", { "impossible", "certain", "very unlikely" }, "Heads and tails are equally likely." },
    { "How likely is it that Monday comes after Sunday?", "certain", { "impossible", "unlikely", "even chance" }, "Monday always comes after Sunday." },
    { "You roll a dice numbered 1 to 6. How likely are you to roll a 7?", "impossible", { "certain", "likely", "even chance" }, "There is no 7 on the dice." },
    { "A bag has 9 red balls and 1 blue ball. You take one without looking. Which colour is most likely?", "red", { "blue", "green", "both the same" }, "There are many more red balls." },
    { "A bag has 4 red balls and 4 blue balls. Which colour are you more likely to take?", "both the same", { "red", "blue", "neither can happen" }, "There are 4 of each, so the chances are the same." },
    { "How many different results can you get when you toss one coin?", 2, nil, "Heads or tails: 2 results." },
    { "How many different results can you get when you roll one dice numbered 1 to 6?", 6, nil, "1, 2, 3, 4, 5 or 6: 6 results." },
    { "A bag has only green balls. How likely are you to take a green one?", "certain", { "impossible", "unlikely", "even chance" }, "Every ball is green." },
    { "A spinner has 4 equal parts: 3 yellow and 1 purple. Which colour is least likely?", "purple", { "yellow", "orange", "both the same" }, "Only 1 of the 4 parts is purple.", 2 },
    { "A bag has 5 red balls. How likely are you to take a blue one?", "impossible", { "certain", "likely", "even chance" }, "There are no blue balls in the bag." },
})
local ANGLES_4 = facts({
    { "How many right angles does a rectangle have?", 4, nil, "All 4 corners of a rectangle are right angles." },
    { "How many right angles make a full turn?", 4, nil, "4 right angles make a full turn." },
    { "How many right angles make a straight line?", 2, nil, "2 right angles make a straight line." },
    { "What do we call an angle smaller than a right angle?", "acute", { "obtuse", "straight", "full turn" }, "An acute angle is smaller than a right angle." },
    { "What do we call an angle between a right angle and a straight line?", "obtuse", { "acute", "right", "full turn" }, "An obtuse angle is bigger than a right angle but less than a straight line." },
    { "The hands of a clock show 3:00. What angle do they make?", "right angle", { "straight angle", "acute angle", "full turn" }, "At 3:00 the hands make a right angle." },
    { "The hands of a clock show 6:00. What angle do they make?", "straight angle", { "right angle", "acute angle", "full turn" }, "At 6:00 the hands make a straight line." },
    { "How many lines of symmetry does a square have?", 4, nil, "A square has 4: two through the sides and two through the corners.", 2 },
    { "How many lines of symmetry does a rectangle have, if it is not a square?", 2, nil, "It folds in half 2 ways.", 2 },
    { "Which letter has a line of symmetry?", "A", { "F", "G", "J" }, "A looks the same on both sides of a middle line." },
    { "You face north and make a half turn. Which way do you face?", "south", { "east", "west", "north" }, "Half a turn from north is south." },
    { "You face north and make a quarter turn to the right. Which way do you face?", "east", { "west", "south", "north" }, "Turning right from north, you face east." },
    { "How many pairs of parallel sides does a rectangle have?", 2, nil, "The opposite sides are parallel, so there are 2 pairs.", 2 },
})

local function angle_type(rng)
    local kind = rng(3)
    local a = kind == 1 and ri(rng, 10, 85) or kind == 2 and ri(rng, 95, 175) or ri(rng, 190, 350)
    local name = ({ "acute", "obtuse", "reflex" })[kind]
    local wrong = {}
    for _, w in ipairs({ "acute", "obtuse", "reflex", "right" }) do if w ~= name then table.insert(wrong, w) end end
    return choice(rng, string.format("What type of angle is %d°?", a), name, wrong,
        ({ "Acute angles are less than 90°.", "Obtuse angles are between 90° and 180°.", "Reflex angles are between 180° and 360°." })[kind])
end

local function missing_angle(total, where)
    return function(rng)
        local a = ri(rng, 4, total / 5 - 5) * 5
        return num(string.format("Two angles %s. One is %d°. How big is the other?", where, a), total - a,
            string.format("%d - %d = %d.", total, a, total - a), "degrees")
    end
end
local function triangle_angle(rng)
    local a, b = ri(rng, 6, 16) * 5, ri(rng, 6, 16) * 5
    return num(string.format("A triangle has angles of %d° and %d°. How big is the third angle?", a, b), 180 - a - b,
        string.format("The angles in a triangle add to 180°. %d + %d = %d, and 180 - %d = %d.", a, b, a + b, a + b, 180 - a - b), "degrees")
end

local function chance_fraction(rng)
    local red, blue = ri(rng, 1, 6), ri(rng, 1, 6)
    if red == blue then blue = blue + 1 end
    local total = red + blue
    return fraction_choice(rng, string.format("A bag has %s and %s. You take one without looking. What is the chance it is red?",
            count_of(red, "red ball"), count_of(blue, "blue ball")), red, total,
        { { blue, total }, { red, blue }, { red, total + 1 }, { red, total + 2 }, { total, red } },
        string.format("%d of the %d balls %s red, so the chance is %d/%d.", red, total, red == 1 and "is" or "are", red, total))
end

local function tally(rng, d)
    local names = pick(rng, { { "dogs", "cats", "fish" }, { "apples", "bananas", "pears" }, { "soccer", "netball", "swimming" } })
    local v = { ri(rng, 3, 9) }
    repeat v[2] = ri(rng, 2, 9) until v[2] ~= v[1]
    repeat v[3] = ri(rng, 2, 9) until v[3] ~= v[1] and v[3] ~= v[2]
    local head = string.format("Children voted for a favourite.\n%s: %d, %s: %d, %s: %d\n", names[1], v[1], names[2], v[2], names[3], v[3])
    if d == 1 then
        return num(head .. "How many children voted altogether?", v[1] + v[2] + v[3],
            string.format("%d + %d + %d = %d.", v[1], v[2], v[3], v[1] + v[2] + v[3]))
    elseif d == 2 then
        local best = 1
        for i = 2, 3 do if v[i] > v[best] then best = i end end
        local wrong = { "all the same" }
        for i = 1, 3 do if i ~= best then table.insert(wrong, names[i]) end end
        return choice(rng, head .. "Which got the most votes?", names[best], wrong, string.format("%d is the largest number.", v[best]))
    end
    local hi, lo = math.max(v[1], v[2]), math.min(v[1], v[2])
    return num(head .. string.format("What is the difference between %s and %s?", names[1], names[2]), hi - lo,
        string.format("%d - %d = %d.", hi, lo, hi - lo))
end

local function mode_range(rng)
    local list = { ri(rng, 2, 9) }
    for i = 2, 4 do list[i] = list[i - 1] + rng(4) end
    local m = list[ri(rng, 1, 4)]
    table.insert(list, m)
    local lo, hi = list[1], list[4]
    for i = #list, 2, -1 do local j = rng(i); list[i], list[j] = list[j], list[i] end
    local text = table.concat(list, ", ")
    if rng(2) == 1 then
        return num("What is the mode (the most common number)?\n" .. text, m, string.format("%d appears most often.", m))
    end
    return num("What is the range?\n" .. text, hi - lo, string.format("Largest take away smallest: %d - %d = %d.", hi, lo, hi - lo))
end

-- ------------------------------------------------------- upper primary --

local function is_prime(n)
    if n < 2 then return false end
    for i = 2, math.floor(math.sqrt(n)) do if n % i == 0 then return false end end
    return true
end

local function factors(rng)
    local n = pick(rng, { 12, 16, 18, 20, 24, 28, 30, 32, 36, 40, 42, 48 })
    local yes, no = {}, {}
    for i = 2, n - 1 do
        if n % i == 0 then table.insert(yes, i) elseif i <= 15 then table.insert(no, i) end
    end
    if rng(2) == 1 then
        local i = rng(#no - 2)
        local right = pick(rng, yes)
        return choice(rng, string.format("Which number is a factor of %d?", n), right, { no[i], no[i + 1], no[i + 2] },
            string.format("%d × %d = %d, so %d is a factor.", right, n / right, n, right))
    end
    local f = ri(rng, 3, 9)
    local m = f * ri(rng, 4, 10)
    return choice(rng, string.format("Which number is a multiple of %d?", f), m, { m + 1, m - 1, m + 2 },
        string.format("%d × %d = %d.", f, m / f, m))
end

local function primes_squares(rng)
    if rng(3) == 1 then
        local n = ri(rng, 3, 12)
        return num(string.format("What is %d squared (%d²)?", n, n), n * n, string.format("%d × %d = %d.", n, n, n * n))
    end
    local prime = rng(2) == 1
    local right, wrong = nil, {}
    while not right or #wrong < 3 do
        local n = ri(rng, 4, 50)
        if is_prime(n) == prime then right = right or n
        elseif #wrong < 3 then
            local new = true
            for _, w in ipairs(wrong) do if w == n then new = false end end
            if new then table.insert(wrong, n) end
        end
    end
    local explain
    if prime then
        explain = string.format("%d has only two factors: 1 and %d.", right, right)
    else
        local f = 2
        while right % f ~= 0 do f = f + 1 end
        explain = string.format("%d × %d = %d, so it is not prime.", f, right / f, right)
    end
    return choice(rng, prime and "Which number is prime?" or "Which number is composite (not prime)?", right, wrong, explain)
end

local function order_ops(rng, d)
    local a, b, c = ri(rng, 2, 12), ri(rng, 2, 9), ri(rng, 2, 9)
    if d == 1 then
        return num(string.format("%d + %d × %d = ?", a, b, c), a + b * c,
            string.format("Multiply first: %d × %d = %d. Then %d + %d = %d.", b, c, b * c, a, b * c, a + b * c))
    elseif d == 2 then
        return num(string.format("(%d + %d) × %d = ?", a, b, c), (a + b) * c,
            string.format("Brackets first: %d + %d = %d. Then %d × %d = %d.", a, b, a + b, a + b, c, (a + b) * c))
    end
    local e = ri(rng, 2, 6)
    return num(string.format("%d × %d - %d ÷ %d = ?", b, c, e * 2, e), b * c - 2,
        string.format("%d × %d = %d and %d ÷ %d = 2. Then %d - 2 = %d.", b, c, b * c, e * 2, e, b * c, b * c - 2))
end

local function integers(rng)
    if rng(2) == 1 then
        local start, drop = ri(rng, 1, 6), ri(rng, 7, 14)
        local e = start - drop
        return choice(rng, string.format("It is %d°C. The temperature drops %d degrees. What is it now?", start, drop), e .. "°C",
            { -e .. "°C", (e - 1) .. "°C", (e + 1) == 0 and (e - 2) .. "°C" or (e + 1) .. "°C" },
            string.format("Count down %d from %d: go past 0 to %d.", drop, start, e))
    end
    local a = ri(rng, 2, 6)
    return choice(rng, "Which number is the largest?", -a, { -a - 1, -a - 3, -a - 5 },
        string.format("-%d is closest to zero, so it is the largest here.", a))
end

local function unknown(max)
    return function(rng)
        local a, b = ri(rng, 3, max), ri(rng, 3, max)
        if rng(2) == 1 then
            return num(string.format("? + %d = %d", a, a + b), b, string.format("%d - %d = %d.", a + b, a, b))
        end
        return num(string.format("? - %d = %d", a, b), a + b, string.format("%d + %d = %d.", b, a, a + b))
    end
end

-- -------------------------------------------------------------- topics --

local function u(id, name, fn) return { id = id, name = name, fn = fn } end

local TOPICS = {
    {
        u("count", "Counting", either(count_on(120), largest(20, 90))),
        u("add", "Adding", add(1, 10, 20)),
        u("sub", "Taking away", subtract(1, 20)),
        u("pattern", "Patterns", pattern({ 2, 5, 10 })),
        u("groups", "Equal groups", equal_groups({ 2, 5 }, 5)),
        u("time", "Time", either(clock_words({ 0, 30 }), calendar)),
        u("money", "Coins", coins({ 1, 4 }, 3)),
        u("shape", "Shapes", SHAPES_1),
        u("data", "Graphs and data", tally),
        u("place", "Tens and ones", place_value(2)),
    },
    {
        u("count", "Big numbers", either(count_on(1000), place_value(3), largest(150, 900))),
        u("add", "Adding", add(8, 60, 100)),
        u("sub", "Subtracting", subtract(5, 99)),
        u("groups", "Groups, sharing", equal_groups({ 2, 3, 5, 10 }, 10)),
        u("fraction", "Fractions", either(fraction_of({ 2, 4, 8 }, true, 5), fraction_name({ 2, 4, 8 }))),
        u("time", "Time", either(clock_words({ 0, 15, 30, 45 }), calendar)),
        u("money", "Money", coins({ 3, 6 }, 4)),
        u("shape", "Shapes", SHAPES_2),
        u("pattern", "Patterns", either(pattern({ 2, 3, 5, 10 }), unknown(12))),
        u("measure", "Length and data", either(compare_length, tally)),
    },
    {
        u("place", "Place value", either(place_value(4), largest(1000, 9000), odd_even)),
        u("addsub", "Add and subtract", either(add(50, 450, 999), subtract(40, 900))),
        u("times", "Times tables", times_table({ 2, 3, 4, 5, 10 })),
        u("divide", "Division", divide({ 2, 3, 4, 5, 10 })),
        u("fraction", "Fractions", either(fraction_of({ 2, 3, 4, 5, 10 }, true, 8), unit_compare, fraction_name({ 3, 4, 5, 8, 10 }))),
        u("money", "Money", either(change(50, { 5, 10 }), coins({ 1, 6 }, 4))),
        u("measure", "Measuring", either(convert({ CM, M }, 9), best_unit)),
        u("time", "Time", either(elapsed(5), convert({ HR }, 5))),
        u("chance", "Chance, data", either(CHANCE_3, tally)),
        u("pattern", "Patterns", either(pattern({ 3, 4, 5, 10 }), unknown(60))),
    },
    {
        u("decimal", "Decimals", either(tenths, decimal_order)),
        u("addsub", "Add and subtract", either(add(200, 4000), subtract(150, 8000))),
        u("times", "Times tables", times_table({ 3, 4, 6, 7, 8, 9 })),
        u("divide", "Division", divide({ 3, 4, 6, 7, 8, 9 })),
        u("multiply", "Multiplying", either(multiply(12, 99, 3, 9), times_ten)),
        u("fraction", "Fractions", either(equivalent, fraction_of({ 3, 4, 5, 8 }, false, 8))),
        u("money", "Money", either(change(5, { 10, 20 }), shopping, rounding({ 10, 100 }))),
        u("area", "Perimeter, area", perimeter_area(8, true)),
        u("time", "Time and units", either(elapsed(5), convert({ KM, KG, L, M }, 9))),
        u("angle", "Angles, symmetry", ANGLES_4),
    },
    {
        u("factor", "Factors", factors),
        u("decimal", "Decimals", either(decimal_add(1), decimal_add(2), decimal_order)),
        u("multiply", "Multiplying", multiply(21, 320, 4, 25)),
        u("divide", "Division", either(remainder(20), divide({ 6, 7, 8, 9 }))),
        u("fraction", "Fractions", either(add_fractions(false), equivalent, fraction_of({ 3, 4, 5, 8, 10 }, false, 12))),
        u("percent", "Percentages", either(percent_name, percent_of({ 10, 25, 50 }))),
        u("area", "Perimeter, area", perimeter_area(15, true)),
        u("time", "24-hour time", either(time24, elapsed(5))),
        u("angle", "Angles", either(angle_type, missing_angle(90, "fit together to make a right angle"))),
        u("chance", "Chance, rounding", either(chance_fraction, rounding({ 100, 1000 }))),
    },
    {
        u("integer", "Below zero", integers),
        u("prime", "Primes, squares", primes_squares),
        u("order", "Order of steps", order_ops),
        u("fraction", "Fractions", either(add_fractions(true), fraction_of({ 3, 4, 5, 8, 10 }, false, 20))),
        u("decimal", "Decimals", either(decimal_shift, decimal_add(2))),
        u("percent", "Percentages", either(percent_of({ 10, 20, 25, 50, 75 }), discount)),
        u("convert", "Metric units", either(convert({ KM, KG, L, CM }, 25), best_unit)),
        u("area", "Area, volume", either(triangle_area, box_volume, perimeter_area(20, true))),
        u("angle", "Angles", either(triangle_angle, missing_angle(180, "sit on a straight line"), missing_angle(360, "go around a point"))),
        u("data", "Data and chance", either(mode_range, chance_fraction)),
    },
}

-- ---------------------------------------------------- brain challenges --

local CHALLENGES = {
    { "Logic", function(rng, g)
        local cows, hens = ri(rng, 1, g + 2), ri(rng, 1, g + 3)
        return num(string.format("A farmer sees hens and cows: %d heads and %d legs. How many cows are there?", cows + hens, cows * 4 + hens * 2), cows,
            string.format("If all were hens there would be %d legs. The %d extra legs make %s.", (cows + hens) * 2, cows * 2, count_of(cows, "cow")), "cows")
    end },
    { "Logic", function(rng, g)
        local front, back = ri(rng, 2, g + 5), ri(rng, 2, g + 5)
        local x = pick(rng, NAMES)
        return num(string.format("%s is number %d from the front of a line and number %d from the back. How many people are in the line?", x, front, back),
            front + back - 1, string.format("%d + %d counts %s twice, so take away 1: %d.", front, back, x, front + back - 1), "people")
    end },
    { "Logic", function(rng)
        local s = { "Kim", "Ben", "Lily", "Omar" }
        for i = 4, 2, -1 do local j = rng(i); s[i], s[j] = s[j], s[i] end
        return choice(rng, string.format("%s is taller than %s. %s is taller than %s. %s is taller than %s. Who is the shortest?", s[1], s[2], s[3], s[4], s[2], s[3]),
            s[4], { s[1], s[2], s[3] }, string.format("From tallest: %s, %s, %s, %s.", s[1], s[2], s[3], s[4]))
    end },
    { "Patterns", function(rng, g)
        local a, k = ri(rng, 1, 5), g <= 2 and 1 or ri(rng, 1, 3)
        local s = { a }
        for i = 2, 5 do s[i] = s[i - 1] + (i - 1) * k end
        return num(string.format("What comes next?\n%d, %d, %d, %d, ?", s[1], s[2], s[3], s[4]), s[5],
            string.format("The jumps grow: %d, %d, %d, then %d. So %d + %d = %d.", k, 2 * k, 3 * k, 4 * k, s[4], 4 * k, s[5]))
    end },
    { "Patterns", function(rng)
        local shapes = pick(rng, { { "red", "blue", "green" }, { "star", "moon", "sun" }, { "clap", "stomp", "jump" } })
        local n = ri(rng, 8, 20)
        return choice(rng, string.format("The pattern is %s, %s, %s, over and over. What is number %d?", shapes[1], shapes[2], shapes[3], n),
            shapes[(n - 1) % 3 + 1], { shapes[n % 3 + 1], shapes[(n + 1) % 3 + 1], "none of these" },
            string.format("The pattern repeats every 3, so number %d is %s.", n, shapes[(n - 1) % 3 + 1]))
    end },
    { "Counting", function(rng, g)
        local a, b = ri(rng, 2, g <= 2 and 3 or 6), ri(rng, 2, g <= 2 and 3 or 5)
        return num(string.format("You have %d shirts and %d hats. How many different outfits of one shirt and one hat can you make?", a, b), a * b,
            string.format("Each shirt goes with %d hats: %d × %d = %d.", b, a, b, a * b), "outfits")
    end },
    { "Space", function(rng, g)
        local gaps, m = ri(rng, 3, g + 5), g <= 2 and 2 or ri(rng, 2, 5)
        return num(string.format("Trees are planted in a straight line, %d metres apart. The line is %d metres long with a tree at each end. How many trees?", m, gaps * m),
            gaps + 1, string.format("There are %d gaps, and one more tree than gaps: %d + 1 = %d.", gaps, gaps, gaps + 1), "trees")
    end },
    { "Number sense", function(rng, g)
        local small, gap = ri(rng, 2, g * 5), ri(rng, 1, g * 2)
        local big_n = small + gap
        return num(string.format("Two numbers add to %d. One is %d more than the other. What is the larger number?", small + big_n, gap), big_n,
            string.format("%d + %d = %d, and %d - %d = %d.", small, big_n, small + big_n, big_n, small, gap))
    end },
    { "Number sense", function(rng, g)
        local n, a = ri(rng, 2, g * 4), ri(rng, 2, g * 3)
        return num(string.format("I think of a number. I double it, then add %d. I get %d. What was my number?", a, 2 * n + a), n,
            string.format("Work backwards: %d - %d = %d, and half of %d is %d.", 2 * n + a, a, 2 * n, 2 * n, n))
    end },
    { "Balance", function(rng, g)
        local a, b = ri(rng, 2, 4 + g), ri(rng, 2, 4 + g)
        return num(string.format("★ + ★ = %d\n★ + ● = %d\nWhat is ●?", 2 * a, a + b), b,
            string.format("★ is %d. Then %d - %d = %d.", a, a + b, a, b))
    end },
    { "Sharing", function(rng, g)
        local x, y = two_names(rng)
        local move, small = ri(rng, 1, g + 1), ri(rng, 2, g * 4)
        return num(string.format("%s has %d marbles and %s has %d. How many should %s give %s so they have the same?", x, small + 2 * move, y, small, x, y),
            move, string.format("The difference is %d. Give away half of it: %d.", 2 * move, move), "marbles")
    end },
    { "Planning", function(rng, g)
        local cuts = ri(rng, 2, g + 3)
        return num(string.format("You cut a rope into %d pieces. How many cuts do you make?", cuts + 1), cuts,
            string.format("The last cut makes two pieces, so %d pieces need %d cuts.", cuts + 1, cuts), "cuts")
    end },
    -- The third field is the lowest year a puzzle suits; OC and selective
    -- tests lean on multi-step reasoning like this.
    { "Working backwards", function(rng, g)
        local x = pick(rng, NAMES)
        local start, extra = 2 * ri(rng, 3, 4 + 2 * g), ri(rng, 2, 3 + g)
        return num(string.format("%s had some stickers and gave half of them away. Then %s was given %d more and had %d. How many stickers did %s start with?",
            x, x, extra, start / 2 + extra, x), start,
            string.format("Undo each step: %d - %d = %d, then double it: %d × 2 = %d.", start / 2 + extra, extra, start / 2, start / 2, start), "stickers")
    end, 2 },
    { "Ages", function(rng, g)
        local k = ri(rng, 2, 3 + g)
        local x = pick(rng, NAMES)
        return num(string.format("In %d years, %s's age will be double what it was %d years ago. How old is %s now?", k, x, k, x), 3 * k,
            string.format("The two ages are %d years apart, and the older is twice the younger, so the younger age is %d. Now %s is %d + %d = %d.",
                2 * k, 2 * k, x, 2 * k, k, 3 * k), "years old")
    end, 4 },
    { "Averages", function(rng, g)
        local n = g <= 4 and 3 or 4
        -- At least 13, so even three scores 4 above it leave a positive last score.
        local avg = ri(rng, 13, 13 + 2 * g)
        local scores, sum = {}, 0
        for i = 1, n - 1 do scores[i] = avg + ri(rng, -4, 4); sum = sum + scores[i] end
        local last = avg * n - sum
        return num(string.format("The average of %d scores is %d. The first %d scores are %s. What is the last score?",
            n, avg, n - 1, table.concat(scores, ", ")), last,
            string.format("The total must be %d × %d = %d. The others add to %d, so the last is %d - %d = %d.", n, avg, avg * n, sum, avg * n, sum, last))
    end, 4 },
    { "Consecutive numbers", function(rng, g)
        local a = ri(rng, 3, 10 * g)
        return num(string.format("Three numbers in a row (like 4, 5, 6) add up to %d. What is the largest of them?", 3 * a + 3), a + 2,
            string.format("The middle number is %d ÷ 3 = %d, so the numbers are %d, %d and %d.", 3 * a + 3, a + 1, a, a + 1, a + 2))
    end, 3 },
    { "Handshakes", function(rng, g)
        local n = ri(rng, 3, 3 + g)
        return num(string.format("%d friends meet, and each one shakes hands with every other friend once. How many handshakes are there?", n),
            n * (n - 1) / 2, string.format("Each person shakes %d hands, but that counts every handshake twice: %d × %d ÷ 2 = %d.", n - 1, n, n - 1, n * (n - 1) / 2), "handshakes")
    end, 3 },
    { "Fewest coins", function(rng, g)
        local values = { 200, 100, 50, 20, 10, 5 }
        local names = { ["200"] = "$2", ["100"] = "$1", ["50"] = "50c", ["20"] = "20c", ["10"] = "10c", ["5"] = "5c" }
        local cents = 5 * ri(rng, 5, 20 + 20 * g)
        local left, used, count = cents, {}, 0
        for _, v in ipairs(values) do
            local k = math.floor(left / v)
            if k > 0 then
                table.insert(used, k .. " × " .. names[tostring(v)])
                count, left = count + k, left - k * v
            end
        end
        return num(string.format("What is the smallest number of Australian coins that make exactly %s?", dollars(cents)), count,
            string.format("Use the biggest coins first: %s. That is %s.", table.concat(used, ", "), count_of(count, "coin")), "coins")
    end, 2 },
    { "Speed", function(rng, g)
        local speed, hours = pick(rng, { 10, 12, 15, 20, 30, 40, 60 }), ri(rng, 2, 3 + math.floor(g / 2))
        return num(string.format("A cyclist rides at a steady %d km each hour. How many hours does it take to ride %d km?", speed, speed * hours), hours,
            string.format("%d ÷ %d = %d hours.", speed * hours, speed, hours), "hours")
    end, 3 },
    { "Page numbers", function(rng, g)
        local n = ri(rng, 12, g >= 5 and 150 or 99)
        local digits = n <= 9 and n or (n <= 99 and 9 + 2 * (n - 9) or 9 + 180 + 3 * (n - 99))
        local working = n <= 99 and string.format("Pages 1-9 use 9 digits and pages 10-%d use %d × 2 = %d. Total: 9 + %d = %d.", n, n - 9, 2 * (n - 9), 2 * (n - 9), digits)
            or string.format("Pages 1-9 use 9 digits, 10-99 use 90 × 2 = 180, and 100-%d use %d × 3 = %d. Total: 9 + 180 + %d = %d.", n, n - 99, 3 * (n - 99), 3 * (n - 99), digits)
        return num(string.format("A book's pages are numbered from 1 to %d. How many digits are printed altogether?", n), digits, working, "digits")
    end, 4 },
    { "Sharing in a ratio", function(rng, g)
        local pair = pick(rng, { { 1, 2 }, { 2, 3 }, { 1, 3 }, { 3, 4 }, { 2, 5 } })
        local a, b = pair[1], pair[2]
        local part = ri(rng, 2, 4 + g)
        local x, y = two_names(rng)
        local total = (a + b) * part
        return money(string.format("%s and %s share $%d in the ratio %d : %d. How much does %s get?", x, y, total, a, b, y), b * part * 100,
            string.format("There are %d + %d = %d parts, so one part is $%d ÷ %d = $%d. %s gets %d × $%d = $%d.", a, b, a + b, total, a + b, part, y, b, part, b * part))
    end, 5 },
    { "Fractions of the rest", function(rng, g)
        local x = pick(rng, NAMES)
        local whole = 12 * ri(rng, 1, 2 + g)
        local first, second = whole / 2, whole / 2 / 3
        return num(string.format("%s had %d lollies, ate half of them, then gave away a third of what was left. How many lollies are left?", x, whole), whole - first - second,
            string.format("Half of %d is %d, leaving %d. A third of %d is %d, so %d - %d = %d are left.", whole, first, whole - first, whole - first, second, whole - first, second, whole - first - second), "lollies")
    end, 4 },
}

-- ----------------------------------------------------------------- API --

local function finish(q, grade, unit, difficulty)
    seq = seq + 1
    q.id = string.format("math:%d:%s:%d:%d", grade, unit.id, os.time(), seq)
    q.subject = "math"
    q.grade = grade
    q.unit = unit.id
    q.unit_name = unit.name
    q.difficulty = difficulty
    return q
end

function MathGen.units(grade)
    return TOPICS[grade]
end

function MathGen.generate(opts, rng)
    rng = rng or math.random
    local topics = TOPICS[opts.grade]
    local topic
    for _, t in ipairs(topics) do if t.id == opts.unit then topic = t end end
    topic = topic or pick(rng, topics)
    return finish(topic.fn(rng, opts.difficulty or 2), opts.grade, topic, opts.difficulty or 2)
end

--- Different puzzle types, in random order, scaled to the year level.
function MathGen.challenge_round(grade, count, rng)
    local order, questions = {}, {}
    for i, c in ipairs(CHALLENGES) do
        if (c[3] or 1) <= grade then table.insert(order, i) end
    end
    for i = #order, 2, -1 do local j = rng(i); order[i], order[j] = order[j], order[i] end
    for i = 1, math.min(count, #order) do
        local c = CHALLENGES[order[i]]
        local q = finish(c[2](rng, grade), grade, { id = "challenge", name = "Challenge" }, 3)
        q.challenge = true
        q.competency = c[1]
        questions[i] = q
    end
    return questions
end

return MathGen
