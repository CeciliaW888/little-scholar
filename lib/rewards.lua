--[[--
Card packs, trophies and scholar ranks.
--]]--

local Rewards = {}

Rewards.CARDS = require("lib.cards_data")
Rewards.RARITY = {
    common = { label = "Common", stars = 1, chance = 50 },
    uncommon = { label = "Uncommon", stars = 2, chance = 27 },
    rare = { label = "Rare", stars = 3, chance = 14 },
    epic = { label = "Epic", stars = 4, chance = 7 },
    legendary = { label = "Legendary", stars = 5, chance = 2 },
}
Rewards.RARITY_ORDER = { "common", "uncommon", "rare", "epic", "legendary" }
-- A card you already have turns into stars instead.
Rewards.DUPLICATE_STARS = 5

local by_id, by_rarity = {}, {}
for _, card in ipairs(Rewards.CARDS) do
    by_id[card.id] = card
    by_rarity[card.rarity] = by_rarity[card.rarity] or {}
    table.insert(by_rarity[card.rarity], card)
end

function Rewards.card(id) return by_id[id] end

function Rewards.rarity_stars(card)
    return string.rep("★", Rewards.RARITY[card.rarity].stars)
end

-- One card a day keeps the album a daily treat; earned packs wait, never lost.
function Rewards.opened_today(store)
    return store.data.packs.last_open == os.date("%Y-%m-%d")
end

function Rewards.can_open(store)
    return store.data.packs.ready > 0 and not Rewards.opened_today(store)
end

--- Spend one pack. Returns the card and whether it is new, or nil when none may be opened.
function Rewards.open_pack(store, rng)
    rng = rng or math.random
    local packs = store.data.packs
    if not Rewards.can_open(store) then return nil end
    local roll, total, rarity = rng(100), 0, "common"
    for _, r in ipairs(Rewards.RARITY_ORDER) do
        total = total + Rewards.RARITY[r].chance
        if roll <= total then rarity = r break end
    end
    local pool = by_rarity[rarity]
    local card = pool[rng(#pool)]
    local cards = store.data.cards
    local is_new = (cards[card.id] or 0) == 0
    cards[card.id] = (cards[card.id] or 0) + 1
    if not is_new then store:add_stars(Rewards.DUPLICATE_STARS) end
    packs.ready, packs.opened = packs.ready - 1, packs.opened + 1
    packs.last_open = os.date("%Y-%m-%d")
    store:save()
    return card, is_new
end

Rewards.RANKS = {
    { stars = 0, name = "Little Learner" },
    { stars = 100, name = "Bright Spark" },
    { stars = 300, name = "Book Explorer" },
    { stars = 700, name = "Clever Thinker" },
    { stars = 1500, name = "Junior Scholar" },
    { stars = 3000, name = "Senior Scholar" },
    { stars = 6000, name = "Master Scholar" },
    { stars = 10000, name = "Grand Scholar" },
}

--- Current rank and the next one (nil at the top).
function Rewards.rank(stars)
    local current, nxt = Rewards.RANKS[1], nil
    for i, r in ipairs(Rewards.RANKS) do
        if stars >= r.stars then current, nxt = r, Rewards.RANKS[i + 1] end
    end
    return current, nxt
end

local function subject_right(name)
    return function(d) return d.subjects[name] and d.subjects[name].correct or 0 end
end

-- goal is reached when value(data) >= goal.
Rewards.TROPHIES = {
    { id = "first_round", name = "First Steps", text = "Finish your first round", goal = 1, value = function(d) return d.rounds end },
    { id = "rounds_20", name = "Busy Bee", text = "Finish 20 rounds", goal = 20, value = function(d) return d.rounds end },
    { id = "rounds_100", name = "Hard Worker", text = "Finish 100 rounds", goal = 100, value = function(d) return d.rounds end },
    { id = "perfect_1", name = "Perfect!", text = "Get every question right first time in a round", goal = 1, value = function(d) return d.perfect_rounds end },
    { id = "perfect_10", name = "Perfectionist", text = "Have 10 perfect rounds", goal = 10, value = function(d) return d.perfect_rounds end },
    { id = "run_10", name = "On a Roll", text = "Get 10 right in a row", goal = 10, value = function(d) return d.best_run end },
    { id = "run_25", name = "Unstoppable", text = "Get 25 right in a row", goal = 25, value = function(d) return d.best_run end },
    { id = "answers_100", name = "Century", text = "Answer 100 questions", goal = 100, value = function(d) return d.answered end },
    { id = "answers_500", name = "Question Crusher", text = "Answer 500 questions", goal = 500, value = function(d) return d.answered end },
    { id = "answers_2000", name = "Knowledge Mountain", text = "Answer 2000 questions", goal = 2000, value = function(d) return d.answered end },
    { id = "streak_3", name = "Three Days Strong", text = "Practise 3 days in a row", goal = 3, value = function(d) return d.streak.best end },
    { id = "streak_7", name = "Week Warrior", text = "Practise 7 days in a row", goal = 7, value = function(d) return d.streak.best end },
    { id = "streak_30", name = "Month Master", text = "Practise 30 days in a row", goal = 30, value = function(d) return d.streak.best end },
    { id = "english_100", name = "Word Wizard", text = "Get 100 English questions right", goal = 100, value = subject_right("english") },
    { id = "math_100", name = "Number Ninja", text = "Get 100 maths questions right", goal = 100, value = subject_right("math") },
    { id = "thinking_100", name = "Deep Thinker", text = "Get 100 thinking questions right", goal = 100, value = subject_right("thinking") },
    { id = "fixed_10", name = "Bounce Back", text = "Fix 10 mistakes", goal = 10, value = function(d) return d.fixed_mistakes end },
    { id = "challenge_1", name = "Brave Brain", text = "Score 8 or more in a Challenge round", goal = 1, value = function(d) return d.challenge_wins or 0 end },
    { id = "cards_12", name = "Collector", text = "Collect 12 different cards", goal = 12, value = function(d, store) return store:card_count() end },
    { id = "cards_48", name = "Complete Album", text = "Collect all 48 cards", goal = 48, value = function(d, store) return store:card_count() end },
}

--- Award any newly reached trophies; returns the list of new ones.
function Rewards.check_trophies(store)
    local d, new = store.data, {}
    for _, t in ipairs(Rewards.TROPHIES) do
        if not d.trophies[t.id] and t.value(d, store) >= t.goal then
            d.trophies[t.id] = os.time()
            table.insert(new, t)
        end
    end
    if #new > 0 then store:save() end
    return new
end

function Rewards.trophy_count(store)
    local n = 0
    for _ in pairs(store.data.trophies) do n = n + 1 end
    return n
end

return Rewards
