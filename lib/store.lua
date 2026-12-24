--[[--
Little Scholar's saved progress: settings, stars, streak, mistakes and cards.

Lives in KOReader's settings folder, so reinstalling the app keeps it. On first
run it imports the save of the earlier version of this app (kidlearn_au.lua):
stars, scores, streak, year levels and the mistakes list carry over.
--]]--

local DataStorage = require("datastorage")
local LuaSettings = require("luasettings")

local Store = {}
Store.__index = Store

Store.SUBJECTS = { "english", "math", "thinking" }
Store.LEVELS = { "normal", "medium", "challenge" }
Store.PACK_EVERY = 15
-- Mastery: this many right out of the last MASTERY_WINDOW first tries at one
-- step. A mastered step, and every easier one, then pays a single star, so
-- racing through easy questions stops being the quickest way to earn.
Store.MASTERY_WINDOW, Store.MASTERY_RIGHT = 20, 18
Store.TOP_STEP = 18 -- the hardest step always pays in full
local KEEP_DAYS = 60
local MAX_MISTAKES = 150
local MAX_RECENT = 40
-- A day only counts towards the streak after this many answers.
local STREAK_MIN = 5

local function num(v, default) return type(v) == "number" and v or default end

local function tbl(parent, key)
    if type(parent[key]) ~= "table" then parent[key] = {} end
    return parent[key]
end

function Store.day(t)
    return os.date("%Y-%m-%d", t or os.time())
end

local function day_time(key)
    local y, m, d = tostring(key):match("^(%d+)-(%d+)-(%d+)$")
    return y and os.time{ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 }
end

-- Fields a saved mistake needs to be asked again later.
local QUESTION_FIELDS = { "id", "subject", "grade", "unit", "unit_name", "difficulty", "answer_mode", "stem",
    "passage", "options", "answer", "unit_hint", "answer_format", "explain", "challenge" }

local function snapshot(q)
    local copy = {}
    for _, k in ipairs(QUESTION_FIELDS) do copy[k] = q[k] end
    return copy
end

function Store.open(dir)
    dir = dir or DataStorage:getSettingsDir()
    local self = setmetatable({ file = LuaSettings:open(dir .. "/littlescholar.lua") }, Store)
    self.data = self.file.data
    if not self.data.imported then
        self:import(dir .. "/kidlearn_au.lua")
        self.data.imported = true
    end
    self:tidy()
    return self
end

function Store:import(path)
    local f = io.open(path, "r")
    if not f then return end
    f:close()
    local old = LuaSettings:open(path).data
    local d = self.data
    local s = tbl(d, "settings")
    local os_ = type(old.settings) == "table" and old.settings or {}
    s.years, s.levels = os_.years, os_.levels
    s.daily_goal = os_.daily_goal
    s.second_try = os_.retry ~= false
    if not s.years and os_.grade then
        s.years = { english = os_.grade, math = os_.grade, thinking = os_.grade }
    end
    local total = type(old.total) == "table" and old.total or {}
    d.stars = num(total.points, 0)
    d.answered = num(total.answered, 0)
    d.correct = num(total.correct, 0)
    d.rounds = num(total.sessions, 0)
    d.perfect_rounds = num(total.perfect_sessions, 0)
    d.best_run = num(total.best_combo, 0)
    if type(old.by_subject) == "table" then
        local subjects = tbl(d, "subjects")
        for name, v in pairs(old.by_subject) do
            if type(v) == "table" then subjects[name] = { answered = num(v.answered, 0), correct = num(v.correct, 0) } end
        end
    end
    if type(old.streak) == "table" then
        d.streak = { current = num(old.streak.current, 0), best = num(old.streak.best, 0), last = old.streak.last_day }
    end
    if type(old.daily) == "table" then
        local days = tbl(d, "days")
        for key, v in pairs(old.daily) do
            if type(v) == "table" then days[key] = { answered = num(v.answered, 0), correct = num(v.correct, 0) } end
        end
    end
    if type(old.wrong) == "table" then
        local mistakes = tbl(d, "mistakes")
        for id, q in pairs(old.wrong) do
            if type(q) == "table" and q.stem then
                local m = snapshot(q)
                m.id = id
                m.fixed = num(q.mastery, 0)
                m.seen = num(q.last_seen, 0)
                mistakes[id] = m
            end
        end
    end
    if type(old.draw) == "table" then
        d.packs = { ready = num(old.draw.credits, 0), progress = math.min(num(old.draw.progress, 0), Store.PACK_EVERY - 1), opened = 0 }
    end
end

function Store:tidy()
    local d = self.data
    local s = tbl(d, "settings")
    s.daily_goal = num(s.daily_goal, 10)
    if s.second_try == nil then s.second_try = true end
    local years, levels = tbl(s, "years"), tbl(s, "levels")
    for _, subject in ipairs(Store.SUBJECTS) do
        local y = math.floor(num(tonumber(years[subject]), 2))
        years[subject] = math.max(1, math.min(6, y))
        local ok = false
        for _, l in ipairs(Store.LEVELS) do ok = ok or levels[subject] == l end
        if not ok then levels[subject] = "normal" end
    end
    for _, k in ipairs({ "stars", "answered", "correct", "rounds", "perfect_rounds", "best_run", "fixed_mistakes" }) do
        d[k] = num(d[k], 0)
    end
    local subjects = tbl(d, "subjects")
    for _, subject in ipairs(Store.SUBJECTS) do
        local v = tbl(subjects, subject)
        v.answered, v.correct = num(v.answered, 0), num(v.correct, 0)
    end
    local streak = tbl(d, "streak")
    streak.current, streak.best = num(streak.current, 0), num(streak.best, 0)
    local packs = tbl(d, "packs")
    packs.ready, packs.progress, packs.opened = num(packs.ready, 0), num(packs.progress, 0), num(packs.opened, 0)
    tbl(d, "cards")
    tbl(d, "trophies")
    tbl(d, "mastered")
    tbl(d, "known")
    tbl(d, "mistakes")
    if type(d.recent) ~= "table" then d.recent = {} end
    local cutoff = os.time() - KEEP_DAYS * 86400
    local days = tbl(d, "days")
    for key in pairs(days) do
        local t = day_time(key)
        if not t or t < cutoff then days[key] = nil end
    end
    self:trim_mistakes()
end

function Store:save()
    self.file:flush()
end

function Store:year(subject) return self.data.settings.years[subject] end
function Store:level(subject) return self.data.settings.levels[subject] end

function Store:set_year(subject, year)
    self.data.settings.years[subject] = year
    self:save()
end

--- Year and level as one ladder: 1 is the easiest step, TOP_STEP the hardest.
function Store:step(subject, level)
    level = level or self:level(subject)
    for i, l in ipairs(Store.LEVELS) do
        if l == level then return (self:year(subject) - 1) * #Store.LEVELS + i end
    end
end

function Store:is_mastered(subject, level)
    local step = self:step(subject, level)
    return step < Store.TOP_STEP and step <= num(self.data.mastered[subject], 0)
end

--- How many steps mastering this level would clear; 0 once it is mastered.
function Store:steps_to_clear(subject, level)
    return math.max(0, self:step(subject, level) - num(self.data.mastered[subject], 0))
end

--- Track accuracy at the current step. Returns the number of steps cleared when it has just been mastered.
function Store:track_mastery(subject, right)
    if self:is_mastered(subject) then return false end
    local step = self:step(subject)
    local marks = tbl(tbl(self.data, "marks"), subject)
    marks[step] = ((marks[step] or "") .. (right and "1" or "0")):sub(-Store.MASTERY_WINDOW)
    local _, good = marks[step]:gsub("1", "")
    if #marks[step] < Store.MASTERY_WINDOW or good < Store.MASTERY_RIGHT or step >= Store.TOP_STEP then return false end
    local cleared = self:steps_to_clear(subject)
    self.data.mastered[subject] = step
    marks[step] = nil
    return cleared
end

function Store:set_level(subject, level)
    self.data.settings.levels[subject] = level
    self:save()
end

function Store:today()
    local entry = tbl(tbl(self.data, "days"), Store.day())
    entry.answered, entry.correct = num(entry.answered, 0), num(entry.correct, 0)
    return entry
end

local function update_streak(streak, today)
    if streak.last == today then return end
    local last_t, today_t = day_time(streak.last or ""), day_time(today)
    -- A clock set backwards must not wipe a streak.
    if last_t and today_t < last_t then return end
    if last_t and math.floor((today_t - last_t) / 86400 + 0.5) == 1 then
        streak.current = streak.current + 1
    else
        streak.current = 1
    end
    streak.last = today
    streak.best = math.max(streak.best, streak.current)
end

-- One right answer may be a lucky guess, so a question only counts as known after
-- first-try right answers on two different days. Until then `known` holds the day
-- of the first one; a wrong answer starts again. Maths is generated, so it never runs out.
local function track_known(known, q, correct)
    if not q.id or q.subject == "math" then return end
    if not correct then known[q.id] = nil
    elseif not known[q.id] then known[q.id] = Store.day()
    elseif known[q.id] ~= Store.day() then known[q.id] = true end
end

function Store:is_known(q) return self.data.known[q.id] == true end
function Store:right_today(q) return self.data.known[q.id] == Store.day() end

--- Let these questions be asked again.
function Store:forget(questions)
    for _, q in ipairs(questions) do self.data.known[q.id] = nil end
    self:save()
end

--- Record a first attempt. Returns true when it earned a new card pack;
-- questions at a mastered step don't count towards packs.
function Store:record_first_try(q, correct, no_pack)
    local d = self.data
    local today = self:today()
    local subject = tbl(d.subjects, q.subject or "english")
    track_known(d.known, q, correct)
    d.answered, today.answered = d.answered + 1, today.answered + 1
    subject.answered = num(subject.answered, 0) + 1
    if correct then
        d.correct, today.correct = d.correct + 1, today.correct + 1
        subject.correct = num(subject.correct, 0) + 1
    end
    if today.answered >= STREAK_MIN then update_streak(d.streak, Store.day()) end
    if q.id then
        for i = #d.recent, 1, -1 do if d.recent[i] == q.id then table.remove(d.recent, i) end end
        table.insert(d.recent, q.id)
        while #d.recent > MAX_RECENT do table.remove(d.recent, 1) end
    end
    if no_pack then return false end
    local packs = d.packs
    packs.progress = packs.progress + 1
    if packs.progress >= Store.PACK_EVERY then
        packs.progress = 0
        packs.ready = packs.ready + 1
        return true
    end
    return false
end

function Store:add_stars(n)
    self.data.stars = self.data.stars + n
end

-- A mistake leaves the list after being answered right on two separate rounds.
function Store:note_mistake(q)
    if not q.id then return end
    local m = self.data.mistakes[q.id] or snapshot(q)
    m.fixed, m.seen = 0, os.time()
    self.data.mistakes[q.id] = m
    self:trim_mistakes()
end

function Store:note_fixed(q)
    local m = q.id and self.data.mistakes[q.id]
    if not m then return false end
    m.fixed, m.seen = num(m.fixed, 0) + 1, os.time()
    if m.fixed >= 2 then
        self.data.mistakes[q.id] = nil
        self.data.fixed_mistakes = self.data.fixed_mistakes + 1
        return true
    end
    return false
end

function Store:mistakes()
    local list = {}
    for _, m in pairs(self.data.mistakes) do table.insert(list, m) end
    table.sort(list, function(a, b) return num(a.seen, 0) < num(b.seen, 0) end)
    return list
end

function Store:trim_mistakes()
    local list = self:mistakes()
    for i = 1, #list - MAX_MISTAKES do self.data.mistakes[list[i].id] = nil end
end

function Store:card_count()
    local n = 0
    for _, c in pairs(self.data.cards) do if num(c, 0) > 0 then n = n + 1 end end
    return n
end

function Store:reset()
    local settings = self.data.settings
    for k in pairs(self.data) do self.data[k] = nil end
    self.data.settings, self.data.imported = settings, true
    self:tidy()
    self:save()
end

return Store
