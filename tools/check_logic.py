"""Exercise Little Scholar's logic (saving, rounds, marking, rewards) outside KOReader.

KOReader modules the logic touches are replaced with small stand-ins, so this
runs in seconds. Needs `pip install lupa`. Pass a save file from the earlier version
(kidlearn_au.lua) to also test importing an old save.
"""
import json
import shutil
import sys
import tempfile
from pathlib import Path

from lupa.luajit21 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
lua = LuaRuntime(unpack_returned_tuples=True)


def to_lua(v):
    if isinstance(v, dict):
        return lua.table_from({k: to_lua(x) for k, x in v.items()})
    if isinstance(v, list):
        return lua.table_from([to_lua(x) for x in v])
    return v


lua.globals().py_json = lambda text: to_lua(json.loads(text))
lua.globals().ROOT = str(ROOT).replace("\\", "/")
work = Path(tempfile.mkdtemp())
lua.globals().WORK = str(work).replace("\\", "/")
if len(sys.argv) > 1:
    shutil.copy(sys.argv[1], work / "kidlearn_au.lua")

print(lua.execute(r'''
package.path = ROOT .. "/?.lua;" .. package.path
local function dump(v, ind)
    ind = ind or ""
    if type(v) == "table" then
        local out = { "{\n" }
        for k, x in pairs(v) do
            local key = type(k) == "number" and ("[" .. k .. "]") or string.format("[%q]", k)
            table.insert(out, ind .. "  " .. key .. " = " .. dump(x, ind .. "  ") .. ",\n")
        end
        return table.concat(out) .. ind .. "}"
    elseif type(v) == "string" then return string.format("%q", v) end
    return tostring(v)
end
package.preload["datastorage"] = function() return { getSettingsDir = function() return WORK end } end
package.preload["luasettings"] = function()
    local S = {}
    function S:open(path)
        local chunk = loadfile(path)
        return setmetatable({ path = path, data = chunk and chunk() or {} }, { __index = S })
    end
    function S:flush()
        local f = assert(io.open(self.path, "w")); f:write("return " .. dump(self.data) .. "\n"); f:close()
    end
    return S
end
package.preload["json"] = function() return { decode = py_json } end
package.preload["util"] = function() return { readFromFile = function(p)
    local f = io.open(p, "rb"); if not f then return nil end
    local s = f:read("*a"); f:close(); return s end } end

local Store = require("lib.store")
local Quiz = require("lib.quiz")
local Rewards = require("lib.rewards")
local report = {}
local function note(s) table.insert(report, s) end

local store = Store.open(WORK)
local d = store.data
note(string.format("start: stars %d, answered %d, streak %d, mistakes %d, packs %d, years E%d M%d T%d",
    d.stars, d.answered, d.streak.current, #store:mistakes(), d.packs.ready,
    store:year("english"), store:year("math"), store:year("thinking")))

assert(#Rewards.CARDS == 48, "need 48 cards")
for _, c in ipairs(Rewards.CARDS) do
    local f = io.open(ROOT .. "/art/cards/" .. c.id .. ".png"); assert(f, "missing art " .. c.id); f:close()
end

-- Every year, level and round kind builds a full round of unique questions,
-- and the right answer is always accepted.
local rounds, served = 0, { normal = { 0, 0, 0 }, challenge = { 0, 0, 0 } }
math.randomseed(3)
for year = 1, 6 do
    for _, level in ipairs(Store.LEVELS) do
        for _, s in ipairs(Store.SUBJECTS) do d.settings.years[s] = year; d.settings.levels[s] = level end
        for _, kind in ipairs({ "mix", "puzzles", "english", "math", "thinking" }) do
            local q = assert(Quiz.new({ store = store, path = ROOT }, (kind == "mix" or kind == "puzzles") and kind or "subject", kind))
            assert(q:count() >= 9, kind .. " round too short: " .. q:count())
            local seen = {}
            repeat
                local cur = q:current()
                local key = cur.stem .. (cur.passage or "") .. tostring(cur.options and cur.options[cur.answer])
                assert(not seen[key], "repeat in round: " .. cur.stem); seen[key] = true
                if (kind == "english" or kind == "thinking") and served[level] then
                    served[level][cur.difficulty] = served[level][cur.difficulty] + 1
                end
                local wrong = cur.answer_mode == "number" and "99999" or (cur.answer % #cur.options + 1)
                if q.index == 2 then
                    local r = q:answer(wrong); assert(not r.right and r.can_retry, "retry offered")
                    q:retry()
                end
                local r = q:answer(cur.answer_mode == "number" and tostring(cur.answer) or cur.answer)
                assert(r.right, "right answer rejected: " .. cur.stem)
            until not q:next()
            local res = q:finish()
            assert(res.right == res.total - 1, "first-try count")
            rounds = rounds + 1
        end
    end
end
local function share(l, i) local t = served[l]; return t[i] / (t[1] + t[2] + t[3]) end
note(string.format("%d rounds ok; Normal easy %.2f hard %.2f; Challenge hard %.2f easy %.2f",
    rounds, share("normal", 1), share("normal", 3), share("challenge", 3), share("challenge", 1)))
assert(share("normal", 3) == 0 and share("challenge", 1) == 0 and share("challenge", 3) > 0.65)

-- Harder questions pay more stars on a first try, doubled at a level not mastered yet.
assert(d.settings.years.math == 6 and d.settings.levels.math == "challenge")
for diff, want in ipairs({ 6, 8, 10 }) do
    d.packs.progress = 0
    local q = Quiz.new({ store = store, path = ROOT }, "puzzles")
    local cur = q:current()
    cur.difficulty, q.run = diff, 0
    local r = q:answer(cur.answer_mode == "number" and tostring(cur.answer) or cur.answer)
    assert(r.right and r.stars == want, "difficulty " .. diff .. " paid " .. r.stars)
end

-- Fractions and decimals typed on the keypad are marked by value.
assert(Quiz.is_right({ answer_mode = "number", answer = "0.5" }, "1/2"))
assert(Quiz.is_right({ answer_mode = "number", answer = "3.50" }, "3.5"))
assert(not Quiz.is_right({ answer_mode = "number", answer = "3" }, "1/0"))

-- Mistakes: each round above got one wrong, so the list fills; fixing twice clears.
local before = #store:mistakes()
assert(before > 0, "mistakes recorded")
-- Imported mistakes may already be half fixed, so count the right answers still owed.
local owed = 0
for _, m in ipairs(store:mistakes()) do owed = owed + 2 - (m.fixed or 0) end
local fixed_before, practice = d.fixed_mistakes, 0
while #store:mistakes() > 0 and practice < 100 do
    local q = Quiz.new({ store = store, path = ROOT }, "mistakes")
    repeat local c = q:current(); q:answer(c.answer_mode == "number" and tostring(c.answer) or c.answer) until not q:next()
    q:finish()
    practice = practice + 1
end
note(string.format("%d mistakes cleared in %d practice rounds (each needs 2 right answers)", before, practice))
assert(#store:mistakes() == 0 and d.fixed_mistakes - fixed_before == before)
assert(practice >= math.ceil(owed / 10), "a mistake left before getting its right answers")

-- Packs, cards and trophies.
-- One card a day: a second open on the same day is refused; a new day allows one more.
local opened, new, saved = 0, 0, d.packs.ready
assert(saved >= 2, "need two packs to test the daily limit")
d.packs.last_open = nil
local card, is_new = Rewards.open_pack(store)
assert(card and Rewards.opened_today(store) and not Rewards.can_open(store), "first card of the day")
assert(Rewards.open_pack(store) == nil and d.packs.ready == saved - 1, "second card the same day refused")
opened, new = 1, is_new and 1 or 0
while d.packs.ready > 0 do
    d.packs.last_open = "2000-01-01" -- pretend it is a new day
    local c, n = Rewards.open_pack(store)
    opened = opened + 1; if n then new = new + 1 end
end
local trophies = Rewards.check_trophies(store)
note(string.format("opened %d packs (%d new cards, %d collected); %d trophies; %d stars; rank %s",
    opened, new, store:card_count(), #trophies, d.stars, Rewards.rank(d.stars).name))
assert(opened > 0 and store:card_count() == new)

-- Saved data survives reopening; reset keeps settings.
store:save()
local again = Store.open(WORK)
assert(again.data.stars == d.stars and again.data.answered == d.answered, "save round trip")
again:reset()
assert(again.data.stars == 0 and again:year("english") == 6 and again.data.imported, "reset keeps settings")
note("save, reopen and reset ok")
-- Farming one easy step: it pays in full until mastered, then 1 star, no packs, no bonus.
do
    local s = Store.open(WORK); s:reset()
    local x, top = s.data, Store.SUBJECTS[1]
    x.settings.levels[top] = Store.LEVELS[1]; x.settings.years[top] = 1
    local function round()
        local q = assert(Quiz.new({ store = s, path = ROOT }, "subject", top, "all"))
        repeat q:answer(q:current().answer) until not q:next()
        return q:finish()
    end
    local a, b = round(), round(); assert(a.stars > 40 and #b.mastered == 1 and s:is_mastered(top))
    local packs, before = x.packs.ready * 100 + x.packs.progress, x.stars
    local c = round(); assert(c.stars == 10, "farmed round paid " .. c.stars)
    assert(x.packs.ready * 100 + x.packs.progress == packs, "farming earned pack progress")
    -- A hard round with four slips must beat a perfect round at a mastered level, and
    -- roughly match what a perfect round paid before stretching was rewarded (about 60).
    x.settings.levels[top], x.settings.years[top] = "challenge", 4
    local hard = Quiz.new({ store = s, path = ROOT }, "subject", top, "all")
    for i = 1, 10 do
        local q = hard:current()
        if i % 3 == 0 or i == 10 then hard:answer(q.answer % #q.options + 1); hard:retry() end
        hard:answer(q.answer); hard:next()
    end
    local h = hard:finish(); assert(h.right == 6 and h.stars >= 60, "hard round paid " .. h.stars)
    print("hard round, 6 of 10 right first time: " .. h.stars .. " stars; mastered level, 10 of 10: " .. c.stars)
    -- The prize is paid once for each step cleared, so skipping ahead is worth more.
    local other = Store.SUBJECTS[3]; x.settings.levels[other], x.settings.years[other] = "normal", 4
    local had, ready, won = x.stars, x.packs.ready, nil
    for _ = 1, 2 do
        local q = Quiz.new({ store = s, path = ROOT }, "subject", other, "all")
        repeat q:answer(q:current().answer) until not q:next()
        won = q:finish().mastered[1] or won
    end
    assert(won and won.prize == 500 and x.packs.ready >= ready + 1 and x.stars > had + 500, "prize for clearing 10 steps")
    x.settings.levels[other], x.settings.years[other] = "challenge", 3; assert(s:is_mastered(other) and s:steps_to_clear(other) == 0)
    x.settings.years[top] = 1
    x.settings.levels[top] = Store.LEVELS[2]; assert(not s:is_mastered(top) and round().stars > 40, "moving up pays again")
    -- A question is only retired after right answers on two different days; a miss starts again.
    x.known, x.recent = {}, {}
    local Bank = require("lib.bank")
    local real_day, day = Store.day, "2026-01-01"
    Store.day = function(t) return t and real_day(t) or day end
    local one = { id = "t1", subject = "english" }
    s:record_first_try(one, true); s:record_first_try(one, true); assert(not s:is_known(one), "twice in one day isn't enough")
    day = "2026-01-02"; s:record_first_try(one, false); s:record_first_try(one, true); assert(not s:is_known(one), "a miss starts again")
    day = "2026-01-03"; s:record_first_try(one, true); assert(s:is_known(one))
    s:record_first_try({ id = "m1", subject = "math" }, true); assert(x.known.m1 == nil)
    -- Play a whole year to the end, a few rounds a day, with some slips.
    x.known, x.settings.years.english = {}, 4
    local bank, days, rights, asked = Bank.load(ROOT, "english", 4), 0, {}, 0
    while true do
        days = days + 1; day = real_day(os.time{ year = 2026, month = 1, day = 3 + days, hour = 12 })
        local q, err
        for _ = 1, 4 do
            q, err = Quiz.new({ store = s, path = ROOT }, "subject", "english", "all")
            if not q then break end
            repeat
                local c = q:current(); asked = asked + 1; assert(not s:is_known(c), "known question asked")
                if math.random(6) == 1 then rights[c.id] = nil; q:answer(c.answer % #c.options + 1)
                else rights[c.id] = rights[c.id] or {}; rights[c.id][day] = true; q:answer(c.answer) end
            until not q:next()
        end
        if not q then assert(err == Quiz.ALL_DONE); break end
        assert(days < 200, "never finishes")
    end
    for _, c in ipairs(bank.questions) do
        local n = 0; for _ in pairs(rights[c.id]) do n = n + 1 end; assert(n >= 2, c.id .. " retired too early")
    end
    print(string.format("whole year known after %d questions over %d days", asked, days))
    local mix = assert(Quiz.new({ store = s, path = ROOT }, "mix")); assert(mix:count() >= 6, "mix still works")
    s:forget((Bank.questions(bank, "all", function() end))); assert(Quiz.new({ store = s, path = ROOT }, "subject", "english", "all"):count() == 10)
    Store.day = real_day; x.known = {}
    -- "Always pick the longest option" must do no better than about guessing.
    local hit, n = 0, 0
    for _, l in ipairs(Store.LEVELS) do for _, sub in ipairs({ Store.SUBJECTS[1], Store.SUBJECTS[3] }) do
        for year = 1, 6 do x.settings.levels[sub], x.settings.years[sub] = l, year
            for _ = 1, 10 do for _, q in ipairs(Quiz.new({ store = s, path = ROOT }, "subject", sub, "all").questions) do
                local best = 1; for i, o in ipairs(q.options) do if #o > #q.options[best] then best = i end end
                n = n + 1; if best == q.answer then hit = hit + 1 end
            end end end end end
    print(string.format("picking the longest answer scores %d%%", 100 * hit / n)); assert(hit / n < 0.36)
end
return table.concat(report, "\n")
'''))
print("LOGIC OK")
