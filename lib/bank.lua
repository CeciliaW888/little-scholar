--[[--
Written question banks (English, Thinking skills): one generated JSON file per
subject and year level.
--]]--

local JSON = require("json")
local util = require("util")

local Bank = {}

local cache = {}

function Bank.load(plugin_path, subject, grade)
    local path = string.format("%s/data/%s/year%d.json", plugin_path, subject, grade)
    if cache[path] then return cache[path] end
    local content, err = util.readFromFile(path, "rb")
    if not content then return nil, err or ("cannot read " .. path) end
    local ok, data = pcall(JSON.decode, content)
    if not ok or type(data) ~= "table" or type(data.questions) ~= "table" then
        return nil, "the question file is damaged"
    end
    local bank = { units = data.units, questions = data.questions, by_unit = {} }
    local names = {}
    for _, unit in ipairs(data.units) do
        bank.by_unit[unit.id] = {}
        names[unit.id] = unit.name
    end
    for _, q in ipairs(data.questions) do
        q.subject = subject
        q.grade = grade
        q.answer_mode = "choice"
        q.unit_name = names[q.unit]
        table.insert(bank.by_unit[q.unit], q)
    end
    cache[path] = bank
    return bank
end

function Bank.units(plugin_path, subject, grade)
    local bank, err = Bank.load(plugin_path, subject, grade)
    if not bank then return nil, err end
    return bank.units
end

--- Pick a question, preferring unused ones at the requested difficulty.
-- `used` and `known` are never relaxed; `recent` and `avoid` are.
function Bank.pick(bank, opts)
    local pool = bank.questions
    if opts.unit and opts.unit ~= "all" then pool = bank.by_unit[opts.unit] or {} end
    -- Nearest difficulty first, so Challenge falls back to Medium before Normal.
    local tiers = { {}, {}, {}, {} }
    for _, q in ipairs(pool) do
        if not opts.used[q.id] and not opts.known(q) then
            if opts.recent[q.id] or (opts.avoid and opts.avoid(q)) then table.insert(tiers[4], q)
            else table.insert(tiers[math.min(3, math.abs((q.difficulty or 2) - opts.difficulty) + 1)], q) end
        end
    end
    for _, tier in ipairs(tiers) do
        if #tier > 0 then return tier[(opts.rng or math.random)(#tier)] end
    end
    return nil
end

--- The questions of a topic (or all of them), and how many are not known yet.
function Bank.questions(bank, unit, known)
    local pool, left = unit and unit ~= "all" and bank.by_unit[unit] or bank.questions, 0
    for _, q in ipairs(pool) do if not known(q) then left = left + 1 end end
    return pool, left
end

--- Copy a question with its options in a new order.
function Bank.shuffled(q, rng)
    rng = rng or math.random
    local copy = {}
    for k, v in pairs(q) do copy[k] = v end
    copy.options = {}
    for i, option in ipairs(q.options) do copy.options[i] = option end
    local right = q.options[q.answer]
    for i = #copy.options, 2, -1 do
        local j = rng(i)
        copy.options[i], copy.options[j] = copy.options[j], copy.options[i]
    end
    for i, option in ipairs(copy.options) do
        if option == right then copy.answer = i end
    end
    return copy
end

return Bank
