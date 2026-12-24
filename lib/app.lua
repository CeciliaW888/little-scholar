--[[--
Little Scholar's full-screen window and all of its screens.

One window stays open and its body is rebuilt for each screen, which is far
kinder to an e-ink panel than opening a new window per question.
--]]--

local Blitbuffer = require("ffi/blitbuffer")
local ConfirmBox = require("ui/widget/confirmbox")
local Device = require("device")
local Event = require("ui/event")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InfoMessage = require("ui/widget/infomessage")
local InputContainer = require("ui/widget/container/inputcontainer")
local ScrollableContainer = require("ui/widget/container/scrollablecontainer")
local TitleBar = require("ui/widget/titlebar")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")

local Bank = require("lib.bank")
local MathGen = require("lib.mathgen")
local Quiz = require("lib.quiz")
local Rewards = require("lib.rewards")
local Store = require("lib.store")
local UI = require("lib.ui")

local Screen = Device.screen

local SUBJECT = {
    english = { name = "English", icon = "open_book" },
    math = { name = "Maths", icon = "abacus" },
    thinking = { name = "Thinking", icon = "brain" },
}
local LEVEL = {
    normal = { name = "Normal", hint = "Just right for everyday practice." },
    medium = { name = "Medium", hint = "A bit harder. Ready to stretch?" },
    challenge = { name = "Challenge yourself", hint = "Tough questions in the style of the OC and selective tests." },
}
local PRAISE = { "Brilliant!", "Great job!", "You got it!", "Super smart!", "Awesome!", "Nailed it!", "Fantastic!", "Way to go!" }
local PRAISE_ICON = { "party_popper", "glowing_star", "thumbs_up", "hundred_points", "sparkling_heart" }
local NUDGE = { "So close! Have another go.", "Nearly! Try once more.", "Good thinking. Try again!" }
local LETTERS = { "A", "B", "C", "D" }
local GOALS = { 5, 10, 15, 20 }
local PER_PAGE = 12

local App = InputContainer:extend{
    covers_fullscreen = true,
    path = nil,          -- plugin folder, for data and pictures
    from_launcher = false, -- opened from its own Library icon: closing exits to the Kindle
}

function App:init()
    self.dimen = Geom:new{ x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    self.store = Store.open()
    if Device:hasKeys() then self.key_events.Close = { { Device.input.group.Back } } end
    self:home()
end

-- ------------------------------------------------------------------ frame --

function App:icon(name, size)
    return UI.image(string.format("%s/art/icons/%s.png", self.path, name), size)
end

function App:confetti(width)
    return UI.banner(self.path .. "/art/icons/confetti.png", width, math.floor(width * 0.18))
end

function App:card_image(id, size)
    return UI.image(string.format("%s/art/cards/%s.png", self.path, id or "back"), size)
end

--- Show a screen. build(width) returns its content; if that is taller than
-- the screen it is rebuilt narrower (room for a scrollbar) and scrolls.
function App:show(title, build, refresh)
    local bar = TitleBar:new{
        fullscreen = true, width = Screen:getWidth(), align = "left", title = title,
        title_face = Font:getFace("smalltfont", 24), close_callback = function() self:close() end,
        show_parent = self,
    }
    local room = Screen:getHeight() - bar:getSize().h - 2 * UI.GAP
    local width = UI.page_width()
    local body = build(width)
    self.scrolls = body:getSize().h > room
    if self.scrolls then
        body = ScrollableContainer:new{
            dimen = Geom:new{ w = width, h = room }, show_parent = self,
            build(width - ScrollableContainer:getScrollbarWidth()),
        }
    end
    self[1] = FrameContainer:new{
        width = Screen:getWidth(), height = Screen:getHeight(), padding = 0, bordersize = 0,
        background = Blitbuffer.COLOR_WHITE,
        VerticalGroup:new{ align = "center", bar, UI.space(), body },
    }
    UIManager:setDirty(self, refresh or "flashui")
end

function App:close()
    self.store:save()
    UIManager:close(self)
    if self.from_launcher then
        UIManager:nextTick(function() UIManager:broadcastEvent(Event:new("Exit")) end)
    end
end

function App:onClose()
    self:close()
    return true
end

function App:tell(text)
    UIManager:show(InfoMessage:new{ text = text, timeout = 4 })
end

--- A big picture button.
function App:tile(icon, label, width, callback, o)
    o = o or {}
    local inner = width - 2 * UI.px(10)
    local content = UI.column(
        o.image or self:icon(icon, UI.px(o.icon_size or 64)),
        UI.space(UI.px(4)),
        UI.para(label, inner, { size = o.size or 21, bold = true, align = "center" })
    )
    return UI.tappable(UI.box(content, width, { padding = UI.px(10), border = UI.px(2) }), callback)
end

--- A low picture button: picture on the left, words on the right.
function App:wide_tile(icon, label, width, callback, image)
    local pic = UI.px(50)
    local inner = width - pic - UI.HGAP - 2 * UI.px(10) - 2 * UI.px(2)
    return UI.tappable(UI.box(HorizontalGroup:new{ align = "center",
        image or self:icon(icon, pic), HorizontalSpan:new{ width = UI.HGAP },
        UI.para(label, inner, { size = 19, bold = true }),
    }, width, { padding = UI.px(10), border = UI.px(2) }), callback)
end

-- ------------------------------------------------------------------- home --

function App:hoot_says()
    local d, today = self.store.data, self.store:today()
    local goal = d.settings.daily_goal
    if Rewards.can_open(self.store) then
        return "Hoot! Today's card is waiting for you. Open it!"
    elseif today.answered == 0 then
        return "Hoot hoot! Ready to learn something new today?"
    elseif today.answered < goal then
        local left = goal - today.answered
        return string.format("Hoot! %d more question%s to reach today's goal.", left, left == 1 and "" or "s")
    end
    return "Hoot! Today's goal is done. You're a superstar!"
end

function App:home()
    local d = self.store.data
    local today = self.store:today()
    local rank, next_rank = Rewards.rank(d.stars)
    local mistakes = #self.store:mistakes()
    self:show("Little Scholar", function(w)
        local owl = UI.px(110)
        local bubble = UI.box(UI.para(self:hoot_says(), w - owl - UI.HGAP - 2 * UI.px(16), { size = 21, bold = true }),
            w - owl - UI.HGAP, { padding = UI.px(14) })
        local hoot = HorizontalGroup:new{ align = "center", self:icon("owl", owl), HorizontalSpan:new{ width = UI.HGAP }, bubble }

        local to_next = next_rank and string.format("%d more stars to become a %s", next_rank.stars - d.stars, next_rank.name)
            or "You reached the top rank!"
        local progress = next_rank and (d.stars - rank.stars) / (next_rank.stars - rank.stars) or 1
        local inner = w - 2 * UI.px(16)
        local stats = UI.box(UI.column(
            UI.text(rank.name, { size = 25, bold = true }),
            UI.space(UI.px(4)),
            HorizontalGroup:new{ align = "center",
                UI.text(string.format("★ %d", d.stars), { size = 21, bold = true }),
                HorizontalSpan:new{ width = UI.px(24) },
                self:icon("fire", UI.px(28)),
                UI.text(string.format(" %d day%s", d.streak.current, d.streak.current == 1 and "" or "s"), { size = 21, bold = true }),
                HorizontalSpan:new{ width = UI.px(24) },
                UI.text(string.format("Today %d/%d", math.min(today.answered, d.settings.daily_goal), d.settings.daily_goal), { size = 21, bold = true }),
            },
            UI.space(UI.px(6)),
            UI.bar(progress, inner),
            UI.space(UI.px(2)),
            UI.text(to_next, { size = 16, color = UI.GREY })
        ), w, { padding = UI.px(12) })

        local pack_label
        if Rewards.can_open(self.store) then
            pack_label = "Open today's card!"
        elseif d.packs.ready > 0 then
            pack_label = string.format("Next card tomorrow (%d saved)", d.packs.ready)
        else
            pack_label = string.format("Next card: %d to go", Store.PACK_EVERY - d.packs.progress)
        end
        local buddy = d.buddy and Rewards.card(d.buddy) and self:card_image(d.buddy, UI.px(50))
        return UI.column(
            hoot, UI.space(),
            stats, UI.space(),
            UI.button("▶  Today's mix: English, maths and thinking", w, function() self:start("mix") end, { height = 72, size = 23 }),
            UI.space(),
            UI.row(w, {
                function(cw) return self:tile("open_book", "English", cw, function() self:subject("english") end, { icon_size = 80, size = 24 }) end,
                function(cw) return self:tile("abacus", "Maths", cw, function() self:subject("math") end, { icon_size = 80, size = 24 }) end,
                function(cw) return self:tile("brain", "Thinking", cw, function() self:subject("thinking") end, { icon_size = 80, size = 24 }) end,
            }),
            UI.space(),
            UI.row(w, {
                function(cw) return self:wide_tile("wrapped_gift", pack_label, cw, function() self:pack() end) end,
                function(cw) return self:wide_tile("glowing_star", string.format("My cards %d/48", self.store:card_count()), cw,
                    function() self:album(1) end, buddy) end,
            }),
            UI.space(),
            UI.row(w, {
                function(cw) return self:wide_tile("trophy", string.format("Trophies %d/%d", Rewards.trophy_count(self.store), #Rewards.TROPHIES), cw, function() self:trophies() end) end,
                function(cw) return self:wide_tile("thinking_face", string.format("Fix mistakes (%d)", mistakes), cw, function()
                    if mistakes == 0 then return self:tell("No mistakes to fix. Well done!") end
                    self:start("mistakes")
                end) end,
            }),
            UI.space(),
            UI.button("⚙  Grown-ups: settings", w, function() self:settings() end, { size = 19, height = 48 })
        )
    end)
end

-- --------------------------------------------------------------- subjects --

function App:subject(name)
    local store = self.store
    local year, level = store:year(name), store:level(name)
    local topics, err
    if name == "math" then topics = MathGen.units(year) else topics, err = Bank.units(self.path, name, year) end
    if not topics then return self:tell("Could not load the questions: " .. tostring(err)) end
    local pool, left
    if name ~= "math" then
        pool, left = Bank.questions(Bank.load(self.path, name, year), "all", function(q) return store:is_known(q) end)
    end
    self:show(SUBJECT[name].name, function(w)
        local half = math.floor((w - UI.HGAP) / 2)
        local content = UI.column(
            HorizontalGroup:new{ align = "center",
                self:icon(SUBJECT[name].icon, UI.px(56)), HorizontalSpan:new{ width = UI.HGAP },
                UI.text(string.format("Year %d · %s", year, LEVEL[level].name), { size = 26, bold = true }) },
            UI.para(self:level_hint(name, level), w, { size = 17, color = UI.GREY, align = "center" }),
            pool and UI.text(string.format("Year %d: you know %d of %d questions", year, #pool - left, #pool), { size = 17, bold = true, max_width = w }) or UI.space(0),
            UI.space(),
            UI.row(w, {
                function(cw) return UI.button("Change year", cw, function() self:pick_year(name) end, { size = 20 }) end,
                function(cw) return UI.button("Change level", cw, function() self:pick_level(name) end, { size = 20 }) end,
            }),
            UI.space(),
            UI.button("▶  Mixed practice (all topics)", w, function() self:start("subject", name, "all") end, { height = 60, size = 23 })
        )
        if name == "math" then
            table.insert(content, UI.space())
            table.insert(content, UI.button("★  Brain teasers", w, function() self:start("puzzles") end, { height = 54, size = 22 }))
        end
        table.insert(content, UI.space())
        for i = 1, #topics, 2 do
            local row = { function(cw) return UI.button(topics[i].name, cw, function() self:start("subject", name, topics[i].id) end, { size = 19, height = 48 }) end }
            if topics[i + 1] then
                table.insert(row, function(cw) return UI.button(topics[i + 1].name, cw, function() self:start("subject", name, topics[i + 1].id) end, { size = 19, height = 48 }) end)
            end
            table.insert(content, #row == 2 and UI.row(w, row) or row[1](half))
            table.insert(content, UI.space(UI.px(6)))
        end
        table.insert(content, UI.button("⌂  Home", w, function() self:home() end, { size = 20, height = 48 }))
        return content
    end)
end

function App:level_hint(name, level)
    if self.store:is_mastered(name, level) then
        return "Mastered! 1 star a question now. Move up to earn more."
    end
    local prize = self.store:step(name, level) < Store.TOP_STEP
        and string.format(" Master it for %d bonus stars and a card pack!", self.store:steps_to_clear(name, level) * Quiz.STARS.clear) or ""
    return LEVEL[level].hint .. " ★ Double stars!" .. prize
end

function App:pick_level(name)
    self:show(SUBJECT[name].name .. ": choose a level", function(w)
        local content = UI.column()
        for _, level in ipairs(Store.LEVELS) do
            local current = self.store:level(name) == level
            local inner = w - 2 * UI.px(16)
            local option = UI.box(UI.column(
                UI.text((current and "✓  " or "") .. LEVEL[level].name, { size = 26, bold = true, max_width = inner }),
                UI.space(UI.px(4)),
                UI.para(self:level_hint(name, level), inner, { size = 19, align = "center" })
            ), w, { padding = UI.px(16), border = UI.px(current and 4 or 2) })
            table.insert(content, UI.tappable(option, function()
                self.store:set_level(name, level)
                self:subject(name)
            end))
            table.insert(content, UI.space())
        end
        table.insert(content, UI.button("Back", w, function() self:subject(name) end, { size = 20, height = 48 }))
        return content
    end)
end

function App:pick_year(name)
    self:show(SUBJECT[name].name .. ": choose a year", function(w)
        local content = UI.column()
        for year = 1, 6 do
            local step = (year - 1) * #Store.LEVELS + (self.store:step(name) - 1) % #Store.LEVELS + 1
            local done = step < Store.TOP_STEP and step <= (self.store.data.mastered[name] or 0)
            local label = (self.store:year(name) == year and "✓  " or "") .. "Year " .. year
                .. (done and "   (mastered: 1 star)" or "   ★ Double stars")
            table.insert(content, UI.button(label, w, function() self.store:set_year(name, year); self:subject(name) end, { align = "left" }))
            table.insert(content, UI.space())
        end
        table.insert(content, UI.button("Back", w, function() self:subject(name) end, { size = 20, height = 48 }))
        return content
    end)
end

-- ------------------------------------------------------------------ rounds --

function App:start(kind, subject, unit)
    local quiz, err = Quiz.new({ store = self.store, path = self.path }, kind, subject, unit)
    if err == Quiz.ALL_DONE then return self:finished(subject, unit) end
    if not quiz then return self:tell("Can't start: " .. tostring(err)) end
    self.quiz, self.answered, self.round = quiz, {}, { kind = kind, subject = subject, unit = unit }
    self.rank_before = Rewards.rank(self.store.data.stars).name
    self:question()
end

--- Every question here is known. After a whole year, suggest the next one.
function App:finished(subject, unit)
    local year, whole = self.store:year(subject), not unit or unit == "all"
    local function again()
        self.store:forget((Bank.questions(Bank.load(self.path, subject, year), unit, function() end)))
        self:start("subject", subject, unit)
    end
    if whole and year < 6 then
        UIManager:show(ConfirmBox:new{
            text = string.format("Wow! You know every Year %d %s question!\n\nReady for Year %d?", year, SUBJECT[subject].name, year + 1),
            ok_text = string.format("Go to Year %d", year + 1), cancel_text = "Not yet",
            ok_callback = function() self.store:set_year(subject, year + 1); self:subject(subject) end,
            other_buttons = { { { text = "Do them again", callback = again } } },
        })
    else
        UIManager:show(ConfirmBox:new{
            text = "Wow! You know every question here!\n\nWould you like to do them again?",
            ok_text = "Do them again", cancel_text = "Not now", ok_callback = again,
        })
    end
end

-- Mistakes come from any earlier level and brain teasers ignore it, so those show only the year.
function App:round_title(q)
    local kind, name = self.quiz.kind, SUBJECT[q.subject].name
    local year = string.format("Year %d", q.grade or self.store:year(q.subject))
    local level = LEVEL[self.store:level(q.subject)].name:match("%S+")
    if kind == "mix" then return string.format("Today's mix · %s · %s %s", name, year, level) end
    if kind == "puzzles" then return "Brain teasers · " .. year end
    if kind == "mistakes" then return string.format("Fix my mistakes · %s · %s", name, year) end
    return string.format("%s · %s %s", name, year, level)
end

-- A round is otherwise only saved when it finishes.
function App:leave_round()
    self.store:save()
    self:home()
end

--- To the page the round was started from.
function App:back_from_round()
    local q = self.quiz
    self.store:save()
    if q.kind == "subject" or q.kind == "puzzles" then self:subject(q.subject) else self:home() end
end

-- Back to the question in play, exactly as it was left.
function App:resume()
    if self.result then self:feedback() else self:draw_question("flashui") end
end

--- Look at an answered question again. Read-only, so a round can't be replayed for stars.
function App:look_back(index)
    if index >= self.quiz.index then return self:resume() end
    self:review(index)
end

function App:next_question()
    if self.quiz:next() then self:question() else self:results() end
end

--- `past` is the number of an earlier question being looked at, if any.
function App:quiz_header(w, past)
    local q = self.quiz
    local shown = past or q.index
    local function part(share) return math.floor(w * share) end
    local forward
    if past then
        forward = function() self:look_back(past + 1) end
    elseif self.result and not self.result.can_retry and q.index < q:count() then
        forward = function() self:next_question() end
    end
    local function step(text, callback)
        return UI.button(text, part(0.08), callback, { size = 18, height = 40, enabled = callback ~= nil })
    end
    return UI.column(
        HorizontalGroup:new{ align = "center",
            UI.button("↩ Back", part(0.15), function() self:back_from_round() end, { size = 17, height = 40 }),
            HorizontalSpan:new{ width = part(0.01) },
            UI.button("⌂ Home", part(0.16), function() self:leave_round() end, { size = 17, height = 40 }),
            HorizontalSpan:new{ width = part(0.02) },
            step("◀", shown > 1 and function() self:look_back(shown - 1) end or nil),
            UI.center(UI.text(string.format("%d of %d", shown, q:count()), { size = 19, bold = true }), part(0.18)),
            step("▶", forward),
            UI.center(HorizontalGroup:new{ align = "center", self:icon("fire", UI.px(28)),
                UI.text(" " .. q.run, { size = 19, bold = true }) }, part(0.13)),
            UI.center(UI.text(string.format("★ %d", self.store.data.stars), { size = 19, bold = true }), part(0.19)),
        },
        UI.space(UI.px(6)),
        UI.bar((q.index - 1) / q:count(), w)
    )
end

function App:question_box(q, w)
    local inner = w - 2 * UI.px(18)
    local tag = q.challenge and ("Brain teaser · " .. (q.competency or "")) or (q.unit_name or "")
    local box = UI.column(UI.text(tag, { size = 17, color = UI.GREY, max_width = inner }), UI.space(UI.px(6)))
    if q.passage and q.passage ~= "" then
        table.insert(box, UI.box(UI.column(
            UI.text("Read this", { size = 17, bold = true }), UI.space(UI.px(4)),
            UI.para(q.passage, inner - 2 * UI.px(14), { size = 19 })
        ), inner, { padding = UI.px(12) }))
        table.insert(box, UI.space())
    end
    table.insert(box, UI.para(q.stem, inner, { size = 27, line_height = 0.35 }))
    return UI.box(box, w, { padding = UI.px(18) })
end

function App:question()
    self.choice, self.typed, self.result = nil, "", nil
    self:draw_question("flashui")
end

function App:draw_question(refresh)
    local q = self.quiz:current()
    self:show(self:round_title(q), function(w)
        local content = UI.column(self:quiz_header(w), UI.space(), self:question_box(q, w), UI.space())
        if q.answer_mode == "number" then
            table.insert(content, self:keypad(q, w))
        else
            for i, option in ipairs(q.options) do
                local chosen = self.choice == i
                table.insert(content, UI.button((chosen and "▶ " or "") .. LETTERS[i] .. ".  " .. option, w, function()
                    self.choice = i
                    self:draw_question("ui")
                end, { align = "left", height = 58, background = chosen and UI.LIGHT or nil }))
                table.insert(content, UI.space())
            end
            table.insert(content, UI.button("Check my answer", w, function() self:mark(self.choice) end,
                { height = 58, size = 24, enabled = self.choice ~= nil }))
        end
        return content
    end, refresh)
end

function App:keypad(q, w)
    local extra = q.answer_format == "decimal" and "." or (q.answer_format == "fraction" and "/" or "")
    local shown = self.typed == "" and "?" or self.typed
    if q.unit_hint == "$" then shown = "$" .. shown elseif q.unit_hint then shown = shown .. " " .. q.unit_hint end
    local press = function(key)
        return function()
            if key == "del" then
                self.typed = self.typed:sub(1, -2)
            elseif #self.typed < 8 then
                self.typed = self.typed .. key
            end
            self:draw_question("ui")
        end
    end
    local keys = { "1", "2", "3", "4", "5", "6", "7", "8", "9", extra, "0", "del" }
    local pad = UI.column(UI.box(UI.text("Your answer:  " .. shown, { size = 26, bold = true }), w, { padding = UI.px(10) }), UI.space())
    for r = 0, 3 do
        local row = {}
        for c = 1, 3 do
            local key = keys[r * 3 + c]
            table.insert(row, function(cw)
                local label = key == "del" and "⌫" or key
                return UI.button(label == "" and " " or label, cw, label ~= "" and press(key) or nil,
                    { size = 28, height = 58, enabled = label ~= "" })
            end)
        end
        table.insert(pad, UI.row(w, row))
        table.insert(pad, UI.space(UI.px(6)))
    end
    table.insert(pad, UI.button("Check my answer", w, function() self:mark(self.typed) end,
        { height = 58, size = 24, enabled = self.typed ~= "" }))
    return pad
end

local function answer_text(q, value)
    value = value or q.answer
    if q.answer_mode == "number" then
        local a = tostring(value)
        if q.unit_hint == "$" then return "$" .. a end
        return a .. (q.unit_hint and (" " .. q.unit_hint) or "")
    end
    return LETTERS[value] .. ". " .. (q.options[value] or "")
end

function App:mark(value)
    if value == nil then return end
    self.result = self.quiz:answer(value)
    self.result.chosen = value
    self.answered[self.quiz.index] = self.result
    self:feedback()
end

--- An answered question with every option, the right one and the one picked both marked.
function App:review(past)
    local r = self.answered[past]
    local q = r.question
    self:show(self:round_title(q), function(w)
        local inner = w - 2 * UI.px(12)
        local answers = VerticalGroup:new{ align = "left" }
        if q.answer_mode == "number" then
            table.insert(answers, UI.para((r.right and "✓  " or "✗  ") .. "You said:  " .. answer_text(q, r.chosen), inner, { size = 22, bold = true }))
            if not r.right then
                table.insert(answers, UI.space(UI.px(8)))
                table.insert(answers, UI.para("✓  The answer is:  " .. answer_text(q), inner, { size = 22, bold = true }))
            end
        end
        for i, option in ipairs(q.options or {}) do
            local right, picked = i == q.answer, i == r.chosen
            if i > 1 then table.insert(answers, UI.space(UI.px(5))) end
            table.insert(answers, UI.para(string.format("%s%s.  %s%s", right and "✓  " or (picked and "✗  " or ""), LETTERS[i], option,
                picked and "  (you)" or ""), inner, { size = 21, bold = right or picked }))
        end
        if q.explain and q.explain ~= "" then
            table.insert(answers, UI.space(UI.px(8)))
            table.insert(answers, UI.para(q.explain, inner, { size = 19 }))
        end
        return UI.column(self:quiz_header(w, past), UI.space(), self:question_box(q, w), UI.space(),
            UI.box(answers, w, { padding = UI.px(12), border = UI.px(3) }), UI.space(),
            UI.button("Continue where I was  ▶", w, function() self:resume() end, { height = 56, size = 24 }))
    end)
end

function App:feedback()
    local r, q = self.result, self.result.question
    self:show(self:round_title(q), function(w)
        local inner = w - UI.px(110) - UI.HGAP - 2 * UI.px(16)
        local icon, title, lines
        if r.right then
            icon, title = PRAISE_ICON[math.random(#PRAISE_ICON)], PRAISE[math.random(#PRAISE)]
            lines = { string.format("+%d ★", r.stars) }
            if r.run > 0 and r.run % 5 == 0 then
                icon = "fire"
                table.insert(lines, string.format("%d in a row! Bonus stars!", r.run))
            end
        elseif r.can_retry then
            icon, title, lines = "thinking_face", NUDGE[math.random(#NUDGE)], { "Read it again slowly. You can do it!" }
        else
            icon, title, lines = "light_bulb", "Let's learn this one", { "The answer is:  " .. answer_text(q) }
        end
        local text = UI.column(UI.text(title, { size = 30, bold = true, max_width = inner }))
        for _, line in ipairs(lines) do
            table.insert(text, UI.space(UI.px(4)))
            table.insert(text, UI.para(line, inner, { size = 22, bold = true }))
        end
        if not r.can_retry and q.explain and q.explain ~= "" then
            table.insert(text, UI.space(UI.px(8)))
            table.insert(text, UI.para(q.explain, inner, { size = 19 }))
        end
        local message = UI.box(HorizontalGroup:new{ align = "center",
            self:icon(icon, UI.px(110)), HorizontalSpan:new{ width = UI.HGAP }, text }, w, { padding = UI.px(16), border = UI.px(3) })
        local content = UI.column(self:quiz_header(w), UI.space(), self:question_box(q, w), UI.space(), message, UI.space())
        if r.can_retry then
            table.insert(content, UI.row(w, {
                function(cw) return UI.button("Try again", cw, function() self.quiz:retry(); self:question() end, { height = 62, size = 23 }) end,
                function(cw) return UI.button("Show me", cw, function()
                    self.quiz:give_up()
                    self.result.can_retry = false
                    self:feedback()
                end, { height = 62, size = 23 }) end,
            }))
        else
            local last = self.quiz.index >= self.quiz:count()
            table.insert(content, UI.button(last and "See my results  ▶" or "Next question  ▶", w,
                function() self:next_question() end, { height = 62, size = 24 }))
        end
        return content
    end)
end

function App:results()
    local s = self.quiz:finish()
    local trophies = Rewards.check_trophies(self.store)
    local rank = Rewards.rank(self.store.data.stars).name
    local icon = s.perfect and "trophy" or (s.right >= 7 and "glowing_star" or "flexed_biceps")
    local headline = s.perfect and "Perfect round!" or (s.right >= 7 and "Great work!" or "Good effort. Keep going!")
    self:show("Round complete", function(w)
        local party = s.right >= 7 or rank ~= self.rank_before
        local content = UI.column(
            party and self:confetti(w) or UI.space(0),
            self:icon(icon, UI.px(party and 120 or 150)), UI.space(),
            UI.text(headline, { size = 32, bold = true, max_width = w }),
            UI.space(),
            UI.text(string.format("%d out of %d right first time", s.right, s.total), { size = 24 }),
            UI.text(string.format("+%d stars this round", s.stars), { size = 24, bold = true }),
            UI.space()
        )
        local extras = {}
        if rank ~= self.rank_before then table.insert(extras, { "glowing_star", "New rank: " .. rank .. "!" }) end
        if s.packs > 0 then table.insert(extras, { "wrapped_gift", s.packs == 1 and "You earned a card pack!" or string.format("You earned %d card packs!", s.packs) }) end
        for _, m in ipairs(s.mastered) do
            table.insert(extras, { "trophy", "Mastered: " .. string.format("Year %d %s %s", m.year, SUBJECT[m.subject].name, LEVEL[m.level].name) .. string.format("! +%d stars and a card pack. Move up for more!", m.prize) })
        end
        if s.fixed > 0 then table.insert(extras, { "flexed_biceps", string.format("You fixed %d mistake%s for good!", s.fixed, s.fixed == 1 and "" or "s") }) end
        if #trophies > 0 then
            local names = {}
            for _, t in ipairs(trophies) do table.insert(names, t.name) end
            table.insert(extras, { "1st_place_medal", (#names == 1 and "New trophy: " or "New trophies: ") .. table.concat(names, ", ") })
        end
        for _, e in ipairs(extras) do
            table.insert(content, UI.box(HorizontalGroup:new{ align = "center", self:icon(e[1], UI.px(46)),
                HorizontalSpan:new{ width = UI.HGAP }, UI.para(e[2], w - UI.px(46) - UI.HGAP - 2 * UI.px(8), { size = 19, bold = true }) },
                w, { padding = UI.px(8) }))
            table.insert(content, UI.space())
        end
        if Rewards.can_open(self.store) then
            table.insert(content, UI.button("Open today's card  ▶", w, function() self:pack() end, { height = 66, size = 23 }))
            table.insert(content, UI.space())
        end
        table.insert(content, UI.row(w, {
            function(cw) return UI.button("Play again", cw, function()
                local r = self.round
                if r.kind == "mistakes" and #self.store:mistakes() == 0 then return self:home() end
                self:start(r.kind, r.subject, r.unit)
            end, { height = 60 }) end,
            function(cw) return UI.button("⌂  Home", cw, function() self:home() end, { height = 60 }) end,
        }))
        return content
    end)
end

-- ------------------------------------------------------------------- cards --

function App:pack()
    local packs = self.store.data.packs
    if packs.ready <= 0 then
        return self:tell(string.format("Answer %d more questions to earn your next card pack!", Store.PACK_EVERY - packs.progress))
    end
    if Rewards.opened_today(self.store) then
        return self:tell(string.format("You've opened today's card! Come back tomorrow for the next one.\n\nCard packs saved: %d", packs.ready))
    end
    self:show("Card pack", function(w)
        return UI.column(
            UI.space(UI.px(40)),
            UI.text("A mystery card!", { size = 32, bold = true }),
            UI.space(),
            UI.tappable(self:card_image(nil, UI.px(320)), function() self:reveal() end),
            UI.space(),
            UI.text("Tap the card to open it", { size = 24 }),
            UI.space(UI.px(40)),
            UI.button("⌂  Home", w, function() self:home() end, { size = 20, height = 48 })
        )
    end)
end

function App:reveal()
    local card, is_new = Rewards.open_pack(self.store)
    if not card then return self:home() end
    local new_trophies = Rewards.check_trophies(self.store)
    self:show("Card pack", function(w)
        local content = UI.column(
            is_new and self:confetti(w) or UI.space(0),
            UI.text(is_new and "NEW CARD!" or "You found another one!", { size = 32, bold = true }),
            UI.space(),
            UI.box(UI.column(
                self:card_image(card.id, UI.px(is_new and 230 or 280)),
                UI.text(card.name, { size = 28, bold = true, max_width = w }),
                UI.text(Rewards.rarity_stars(card) .. "  " .. Rewards.RARITY[card.rarity].label, { size = 22 })
            ), w, { padding = UI.px(16), border = UI.px(3) }),
            UI.space(),
            UI.box(UI.para("Did you know? " .. card.fact, w - 2 * UI.px(16), { size = 21 }), w, { padding = UI.px(16) }),
            UI.space()
        )
        if not is_new then
            table.insert(content, UI.text(string.format("+%d stars for a double", Rewards.DUPLICATE_STARS), { size = 22, bold = true }))
            table.insert(content, UI.space())
        end
        for _, t in ipairs(new_trophies) do
            table.insert(content, UI.text("New trophy: " .. t.name .. "!", { size = 22, bold = true }))
            table.insert(content, UI.space())
        end
        local saved = self.store.data.packs.ready
        table.insert(content, UI.text(saved > 0 and string.format("Come back tomorrow for your next card! (%d saved)", saved)
            or "Come back tomorrow for your next card!", { size = 19, color = UI.GREY, max_width = w }))
        table.insert(content, UI.space())
        local buttons = {}
        table.insert(buttons, function(cw) return UI.button("My cards", cw, function() self:album(1) end, { height = 60 }) end)
        table.insert(buttons, function(cw) return UI.button("⌂  Home", cw, function() self:home() end, { height = 60 }) end)
        table.insert(content, UI.row(w, buttons))
        return content
    end)
end

function App:album(page)
    local cards, owned = Rewards.CARDS, self.store.data.cards
    local pages = math.ceil(#cards / PER_PAGE)
    page = math.max(1, math.min(pages, page))
    self:show("My cards", function(w)
        local content = UI.column(
            UI.text(string.format("%d of %d cards collected", self.store:card_count(), #cards), { size = 24, bold = true }),
            UI.space()
        )
        local first = (page - 1) * PER_PAGE
        for r = 0, PER_PAGE / 3 - 1 do
            local row = {}
            for c = 1, 3 do
                local card = cards[first + r * 3 + c]
                if card then
                    table.insert(row, function(cw)
                        local have = (owned[card.id] or 0) > 0
                        local label = (have and (card.name:gsub(" the .*", "")) or "???") .. "  " .. Rewards.rarity_stars(card)
                        local cell = UI.column(
                            self:card_image(have and card.id or nil, UI.px(86)),
                            UI.text(label, { size = 16, bold = true, max_width = cw - UI.px(12) })
                        )
                        return UI.tappable(UI.box(cell, cw, { padding = UI.px(6) }), function()
                            if have then self:card(card.id, page) else self:tell("Keep learning to find this card!") end
                        end)
                    end)
                end
            end
            if #row > 0 then
                while #row < 3 do table.insert(row, function(cw) return HorizontalSpan:new{ width = cw } end) end
                table.insert(content, UI.row(w, row))
                table.insert(content, UI.space())
            end
        end
        table.insert(content, UI.row(w, {
            function(cw) return UI.button("◀", cw, function() self:album(page - 1) end, { enabled = page > 1, size = 26 }) end,
            function(cw) return UI.center(UI.text(string.format("Page %d of %d", page, pages), { size = 20 }), cw) end,
            function(cw) return UI.button("▶", cw, function() self:album(page + 1) end, { enabled = page < pages, size = 26 }) end,
        }))
        table.insert(content, UI.space())
        table.insert(content, UI.button("⌂  Home", w, function() self:home() end, { size = 20, height = 48 }))
        return content
    end)
end

function App:card(id, page)
    local card = Rewards.card(id)
    local d = self.store.data
    self:show(card.name, function(w)
        local is_buddy = d.buddy == id
        return UI.column(
            self:card_image(id, UI.px(340)),
            UI.text(card.name, { size = 30, bold = true, max_width = w }),
            UI.text(Rewards.rarity_stars(card) .. "  " .. Rewards.RARITY[card.rarity].label, { size = 22 }),
            UI.text(string.format("You have %d", d.cards[id] or 0), { size = 19, color = UI.GREY }),
            UI.space(),
            UI.box(UI.para("Did you know? " .. card.fact, w - 2 * UI.px(16), { size = 22 }), w, { padding = UI.px(16) }),
            UI.space(),
            UI.button(is_buddy and "✓  This is my buddy" or "♥  Make this my buddy", w, function()
                d.buddy = id
                self.store:save()
                self:card(id, page)
            end, { height = 60, enabled = not is_buddy }),
            UI.space(),
            UI.button("◀  Back to my cards", w, function() self:album(page) end, { size = 20, height = 48 })
        )
    end)
end

-- ---------------------------------------------------------------- trophies --

function App:trophies()
    local d = self.store.data
    self:show("Trophies", function(w)
        local rank = Rewards.rank(d.stars)
        local ladder = UI.column(UI.text("Scholar ranks", { size = 24, bold = true }), UI.space(UI.px(6)))
        for _, r in ipairs(Rewards.RANKS) do
            local mark = d.stars >= r.stars and (r == rank and "▶ " or "✓ ") or "   "
            table.insert(ladder, UI.text(string.format("%s%s  (%d ★)", mark, r.name, r.stars),
                { size = 20, bold = r == rank, color = d.stars >= r.stars and nil or UI.GREY }))
        end
        local content = UI.column(UI.box(ladder, w, { padding = UI.px(14) }), UI.space())
        local inner = w - UI.px(56) - UI.HGAP - 2 * UI.px(12)
        for _, t in ipairs(Rewards.TROPHIES) do
            local got = d.trophies[t.id] ~= nil
            local value = math.min(t.value(d, self.store), t.goal)
            local text = UI.column(
                UI.text(t.name, { size = 21, bold = true, max_width = inner }),
                UI.para(t.text .. (got and "" or string.format("  (%d/%d)", value, t.goal)), inner, { size = 17, color = UI.GREY })
            )
            local pic = got and self:icon("1st_place_medal", UI.px(56)) or UI.center(UI.text("?", { size = 30, color = UI.GREY }), UI.px(56), UI.px(56))
            table.insert(content, UI.box(HorizontalGroup:new{ align = "center", pic, HorizontalSpan:new{ width = UI.HGAP }, text },
                w, { padding = UI.px(12) }))
            table.insert(content, UI.space(UI.px(6)))
        end
        table.insert(content, UI.button("⌂  Home", w, function() self:home() end, { size = 20, height = 48 }))
        return content
    end)
end

-- ---------------------------------------------------------------- settings --

function App:settings()
    local s = self.store.data.settings
    self:show("Settings (for grown-ups)", function(w)
        local function count(subject)
            local n = 0
            for year = 1, 6 do
                local bank = Bank.load(self.path, subject, year)
                n = n + (bank and #bank.questions or 0)
            end
            return n
        end
        return UI.column(
            UI.button(string.format("Daily goal: %d questions", s.daily_goal), w, function()
                for i, g in ipairs(GOALS) do
                    if g == s.daily_goal then s.daily_goal = GOALS[i % #GOALS + 1] break end
                end
                if not s.daily_goal then s.daily_goal = 10 end
                self.store:save()
                self:settings()
            end, { align = "left" }),
            UI.space(),
            UI.button("Second try after a mistake: " .. (s.second_try and "On" or "Off"), w, function()
                s.second_try = not s.second_try
                self.store:save()
                self:settings()
            end, { align = "left" }),
            UI.space(),
            UI.para("Year and level are set on each subject's page.", w, { size = 18, color = UI.GREY }),
            UI.space(),
            UI.button("About Little Scholar", w, function()
                UIManager:show(InfoMessage:new{ text = string.format(
                    "Little Scholar\n\nEnglish: %d questions\nThinking skills: %d questions\nMaths: new questions every time\n48 animal cards to collect\n\nWorks fully offline. Progress is saved only on this Kindle.",
                    count("english"), count("thinking")) })
            end, { align = "left" }),
            UI.space(),
            UI.button("Reset all progress", w, function()
                UIManager:show(ConfirmBox:new{
                    text = "Delete all stars, cards, trophies and streaks?\n\nThis can't be undone.",
                    ok_text = "Delete everything", cancel_text = "Cancel",
                    ok_callback = function() self.store:reset(); self:settings() end,
                })
            end, { align = "left" }),
            UI.space(),
            UI.button("⌂  Home", w, function() self:home() end, { size = 20, height = 48 })
        )
    end)
end

return App
