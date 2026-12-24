--[[--
A round of questions: which questions to ask, whether an answer is right,
and how many stars it earns.
--]]--

local Bank = require("lib.bank")
local MathGen = require("lib.mathgen")

local Quiz = {}
Quiz.__index = Quiz

Quiz.SIZE = 10
-- Stars: right first time (more for harder questions, so stretching pays
-- better than farming easy ones), right on the second try, every 5 right in
-- a row, finishing a round, and a perfect round.
Quiz.ALL_DONE = "all done"
-- Levels not mastered yet pay `stretch` times as much and more for a second try.
-- A hard round has more slips and no perfect bonus, so without this it paid less
-- than an easy one. `clear` is paid once per step, so skipping ahead earns the lot.
Quiz.STARS = { first = { 3, 4, 5 }, mastered = 1, second = 1, run = 5, round = 5, perfect = 10,
    stretch = 2, stretch_second = 3, clear = 50 }

-- Each level leans on one difficulty and borrows a little from its
-- neighbour, so moving up a level is a step, not a cliff.
local MIX = {
    normal = { 70, 30, 0 },
    medium = { 15, 70, 15 },
    challenge = { 0, 20, 80 },
}

local function difficulty(rng, level)
    local roll, mix = rng(100), MIX[level] or MIX.normal
    if roll <= mix[1] then return 1 end
    if roll <= mix[1] + mix[2] then return 2 end
    return 3
end

-- Clever kids notice when the longest option tends to be right, so at most
-- about three in ten questions of a round may reward that trick.
local function longest_is_right(q)
    for i, option in ipairs(q.options) do
        if i ~= q.answer and #option >= #q.options[q.answer] then return false end
    end
    return true
end

local function from_bank(ctx, subject, unit, count)
    local year = ctx.store:year(subject)
    local bank, err = Bank.load(ctx.path, subject, year)
    if not bank then return nil, err end
    local recent, used, out = {}, {}, {}
    local tells, max_tells = 0, math.ceil(count * 0.3)
    for _, id in ipairs(ctx.store.data.recent) do recent[id] = true end
    local start = ctx.rng(#bank.units)
    for i = 1, count do
        local target = unit
        if not target or target == "all" then target = bank.units[(start + i - 2) % #bank.units + 1].id end
        local opts = {
            unit = target, difficulty = difficulty(ctx.rng, ctx.store:level(subject)),
            recent = recent, used = used, rng = ctx.rng,
            known = function(x) return ctx.store:is_known(x) end,
            avoid = function(x) return ctx.store:right_today(x) or (tells >= max_tells and longest_is_right(x)) end,
        }
        local q = Bank.pick(bank, opts)
        if not q and (not unit or unit == "all") then
            opts.unit = "all" -- this topic is used up, so borrow from the others
            q = Bank.pick(bank, opts)
        end
        if q then
            if longest_is_right(q) then tells = tells + 1 end
            used[q.id] = true
            table.insert(out, Bank.shuffled(q, ctx.rng))
        end
    end
    return out
end

local function from_maths(ctx, unit, count)
    local year, level = ctx.store:year("math"), ctx.store:level("math")
    local topics = MathGen.units(year)
    local mixed = not unit or unit == "all"
    -- Mixed practice on Challenge swaps every second question for a
    -- multi-step puzzle of the kind the OC and selective tests use.
    local puzzles = (mixed and level == "challenge") and MathGen.challenge_round(year, count, ctx.rng) or {}
    local start, stems, out = ctx.rng(#topics), {}, {}
    for i = 1, count do
        local q = (i % 2 == 0) and puzzles[i / 2] or nil
        if not q then
            local topic = mixed and topics[(start + i - 2) % #topics + 1].id or unit
            for _ = 1, 20 do
                q = MathGen.generate({ grade = year, unit = topic, difficulty = difficulty(ctx.rng, level) }, ctx.rng)
                if not stems[q.stem] then break end
            end
        end
        stems[q.stem] = true
        table.insert(out, q)
    end
    return out
end

local function subject_questions(ctx, subject, unit, count)
    if subject == "math" then return from_maths(ctx, unit, count) end
    return from_bank(ctx, subject, unit, count)
end

--- Build a round. kind: "subject" (with subject, unit), "mix", "puzzles" or "mistakes".
function Quiz.new(ctx, kind, subject, unit)
    ctx.rng = ctx.rng or math.random
    local questions, err
    if kind == "mix" then
        local parts = {}
        for i, s in ipairs({ "english", "math", "thinking" }) do
            parts[i], err = subject_questions(ctx, s, "all", i == 1 and 4 or 3)
            if not parts[i] then return nil, err end
        end
        questions = {}
        for i = 1, 4 do
            for _, list in ipairs(parts) do table.insert(questions, list[i]) end
        end
    elseif kind == "puzzles" then
        questions = MathGen.challenge_round(ctx.store:year("math"), Quiz.SIZE, ctx.rng)
        subject = "math"
    elseif kind == "mistakes" then
        questions = {}
        for i, m in ipairs(ctx.store:mistakes()) do
            if i > Quiz.SIZE then break end
            local q = {}
            for k, v in pairs(m) do q[k] = v end
            q.from_mistakes = true
            table.insert(questions, q)
        end
    else
        questions, err = subject_questions(ctx, subject, unit, Quiz.SIZE)
    end
    if not questions then return nil, err end
    if #questions == 0 then return nil, Quiz.ALL_DONE end
    return setmetatable({
        kind = kind, subject = subject, unit = unit, store = ctx.store,
        questions = questions, index = 1, attempt = 1,
        run = 0, best_run = 0, right_first = 0, stars = 0, packs = 0, fixed = 0,
        easy = 0, mastered = {},
        second_try = ctx.store.data.settings.second_try,
    }, Quiz)
end

local function as_number(v)
    if type(v) == "string" then
        local n, d = v:match("^%s*(%d+)/(%d+)%s*$")
        if n then return tonumber(d) ~= 0 and tonumber(n) / tonumber(d) or nil end
    end
    return tonumber(v)
end

function Quiz.is_right(q, value)
    if q.answer_mode == "number" then
        local a, b = as_number(value), as_number(q.answer)
        return a ~= nil and b ~= nil and math.abs(a - b) < 1e-9
    end
    return value == q.answer
end

function Quiz:current() return self.questions[self.index] end
function Quiz:count() return #self.questions end

--- Mark an answer. The result says what to show next.
function Quiz:answer(value)
    local q = self:current()
    local right = Quiz.is_right(q, value)
    local store, gained = self.store, 0
    if self.attempt == 1 then
        local easy = not q.from_mistakes and store:is_mastered(q.subject)
        self.stretch = not q.from_mistakes and not easy
        if store:record_first_try(q, right, easy) then self.packs = self.packs + 1 end
        local cleared = not q.from_mistakes and store:track_mastery(q.subject, right)
        if cleared then
            local prize = cleared * Quiz.STARS.clear
            store:add_stars(prize)
            store.data.packs.ready = store.data.packs.ready + 1
            self.stars, self.packs = self.stars + prize, self.packs + 1
            table.insert(self.mastered, { subject = q.subject, year = store:year(q.subject), level = store:level(q.subject), prize = prize })
        end
        if right then
            self.right_first = self.right_first + 1
            self.run = self.run + 1
            self.best_run = math.max(self.best_run, self.run)
            local level = math.max(1, math.min(3, tonumber(q.difficulty) or 1))
            gained = easy and Quiz.STARS.mastered
                or Quiz.STARS.first[level] * (self.stretch and Quiz.STARS.stretch or 1) + (self.run % 5 == 0 and Quiz.STARS.run or 0)
            if easy then self.easy = self.easy + 1 end
        else
            self.run = 0
        end
    elseif right then
        gained = self.stretch and Quiz.STARS.stretch_second or Quiz.STARS.second
    end
    if right then
        if q.from_mistakes and store:note_fixed(q) then self.fixed = self.fixed + 1 end
    elseif self.attempt == 1 or not q.from_mistakes then
        store:note_mistake(q)
    end
    store:add_stars(gained)
    self.stars = self.stars + gained
    local done = right or self.attempt >= 2 or not self.second_try
    return { right = right, stars = gained, can_retry = not done, run = self.run, question = q }
end

function Quiz:retry() self.attempt = 2 end
function Quiz:give_up() self.attempt = 2 end

function Quiz:next()
    self.index, self.attempt = self.index + 1, 1
    return self.index <= #self.questions
end

--- Close the round: round bonuses and lifetime records.
function Quiz:finish()
    local d = self.store.data
    local perfect = self.right_first == #self.questions
    -- Round bonuses would otherwise make mastered rounds worth farming.
    local bonus = self.easy * 2 > #self.questions and 0 or Quiz.STARS.round + (perfect and Quiz.STARS.perfect or 0)
    self.store:add_stars(bonus)
    self.stars = self.stars + bonus
    d.rounds = d.rounds + 1
    if perfect then d.perfect_rounds = d.perfect_rounds + 1 end
    d.best_run = math.max(d.best_run, self.best_run)
    if self.kind == "subject" and self.store:level(self.subject) == "challenge" and self.right_first >= 8 then
        d.challenge_wins = (d.challenge_wins or 0) + 1
    end
    self.store:save()
    return { right = self.right_first, total = #self.questions, stars = self.stars, perfect = perfect,
        packs = self.packs, fixed = self.fixed, best_run = self.best_run,
        mastered = self.mastered }
end

return Quiz
