-- Drives every Little Scholar screen inside real KOReader. Test only.
local UIManager = require("ui/uimanager")

local function run()
    local Screen = require("device").screen
    package.path = "plugins/littlescholar.koplugin/?.lua;" .. package.path
    local path = "plugins/littlescholar.koplugin"
    local App = require("lib.app")
    local Rewards = require("lib.rewards")
    local Store = require("lib.store")
    local Bank = require("lib.bank")
    local MathGen = require("lib.mathgen")
    local app = App:new{ path = path }
    UIManager:show(app)
    local H, worst, over, screens = Screen:getHeight(), 0, {}, 0
    -- Kids should never have to scroll, except to read a long passage.
    local scrolled_questions = 0
    local function check(label)
        screens = screens + 1
        local h = app[1][1]:getSize().h
        worst = math.max(worst, h)
        if app.scrolls then
            local q = app.quiz and app.quiz:current()
            -- The trophy list is long by nature; scrolling a list is fine.
            local question_screen = label == "trophies" or label == "feedback" or label:match("^question") or label:match("^answer")
                or label:match("^en%d") or label:match("^ts%d")
            if label == "trophies" or (question_screen and q and q.passage) then
                scrolled_questions = scrolled_questions + 1
            else
                table.insert(over, label)
            end
        end
    end
    local function shot(name)
        app:paintTo(Screen.bb, 0, 0)
        Screen:shot("/out/" .. name .. ".png")
    end
    local d = app.store.data
    math.randomseed(11)
    check("home"); shot("home-new")

    for year = 1, 6 do
        for _, level in ipairs(Store.LEVELS) do
            for _, s in ipairs(Store.SUBJECTS) do d.settings.years[s] = year; d.settings.levels[s] = level end
            for _, s in ipairs(Store.SUBJECTS) do
                app:subject(s); check("subject " .. s .. year)
                if year == 3 and level == "challenge" and s == "thinking" then shot("subject") end
            end
            for _, kind in ipairs({ "mix", "puzzles", "english", "math", "thinking" }) do
                local sub = (kind ~= "mix" and kind ~= "puzzles") and kind or nil
                app:start(sub and "subject" or kind, sub, "all")
                repeat
                    local q = app.quiz:current()
                    if q.answer_mode == "number" then
                        app.typed = tostring(q.answer); app:draw_question("ui"); check("keypad")
                        app:mark(app.typed)
                    else
                        app.choice = q.answer; app:draw_question("ui"); check("question " .. (q.id or q.stem))
                        app:mark(q.answer)
                    end
                    assert(app.result.right, "right answer rejected")
                    check("feedback")
                until not app.quiz:next()
                app:results(); check("results")
            end
        end
    end
    -- Every written question on its question and answer screens.
    d.settings.years.english, d.settings.levels.english = 3, "normal"
    app:start("subject", "english", "all")
    local shots = { ["ts4-arguments-c19"] = "question", ["en5-reading-c17"] = "reading" }
    for _, subject in ipairs({ "english", "thinking" }) do
        for year = 1, 6 do
            for _, q in ipairs(Bank.load(path, subject, year).questions) do
                app.quiz.questions[1], app.quiz.index, app.quiz.attempt = q, 1, 1
                app.choice = nil; app:draw_question("ui"); check(q.id)
                if shots[q.id] then app.choice = q.answer; app:draw_question("ui"); shot(shots[q.id]) end
                app.result = { right = false, can_retry = false, stars = 0, run = 0, question = q }
                app:feedback(); check("answer " .. q.id)
                app.answered[1], app.quiz.index = { right = false, stars = 0, run = 0, question = q, chosen = q.answer % 4 + 1 }, 2; app.quiz.questions[2] = q
                app:review(1); check("answer review " .. q.id); app.quiz.index = 1
            end
        end
    end
    local money = MathGen.generate({ grade = 3, unit = "money", difficulty = 2 })
    app.quiz.questions[1] = money; app.typed = "3.5"; app:draw_question("ui"); shot("keypad")
    app.result = { right = true, can_retry = false, stars = 8, run = 5, question = money }; app:feedback(); shot("correct")
    app.result = { right = false, can_retry = true, stars = 0, run = 0, question = money }; app:feedback(); shot("try-again")

    while d.packs.ready > 0 do
        d.packs.last_open = nil -- the walkthrough skips ahead a day per card
        app:pack(); check("pack"); app:reveal(); check("reveal")
    end
    d.packs.ready = 2; app:home(); check("home with saved packs"); shot("home-saved")
    app:pack(); assert(app.store.data.packs.ready == 2, "second card opened on the same day")
    shot("reveal")
    d.buddy = next(d.cards)
    for p = 1, 4 do app:album(p); check("album " .. p) end
    app:album(1); shot("album")
    app:card(d.buddy, 1); check("card"); shot("card")
    app:trophies(); check("trophies"); shot("trophies")
    app:settings(); check("settings"); shot("settings")
    app:pick_year("math"); check("year picker"); shot("years")
    app:pick_level("thinking"); check("level picker"); shot("levels")
    app:home(); check("home after"); shot("home")
    -- Knowing a whole year suggests the next one; a single topic offers another go.
    d.settings.years.english = 4
    local bank = Bank.load(path, "english", 4)
    for _, q in ipairs(bank.questions) do d.known[q.id] = true end
    app:subject("english"); check("subject known"); shot("subject-known")
    app:start("subject", "english", "all")
    local ask = UIManager:getTopmostVisibleWidget(); assert(ask ~= app and ask.ok_callback, "no next-year offer")
    UIManager:forceRePaint(); Screen:shot("/out/finished.png"); UIManager:close(ask); ask.ok_callback()
    assert(app.store:year("english") == 5, "did not move up a year")
    d.settings.years.english = 4; app:start("subject", "english", bank.units[1].id)
    ask = UIManager:getTopmostVisibleWidget(); UIManager:close(ask); ask.ok_callback(); assert(app.quiz:count() == 10)
    d.known = {}
    -- Looking back is read-only and coming forward returns to the same place.
    app:start("mix")
    local function wrong(q)
        if q.answer_mode == "number" then return "99999" end
        return q.answer % #q.options + 1
    end
    for i = 1, app.quiz:count() - 1 do
        local q = app.quiz:current()
        app:mark(i % 2 == 0 and q.answer or wrong(q))
        if app.result.can_retry then app.quiz:give_up(); app.result.can_retry = false end
        app:next_question()
    end
    app.choice = 2; app:draw_question("ui")
    local stars, answered, at = d.stars, d.answered, app.quiz.index
    for i = at - 1, 1, -1 do
        app:look_back(i); check("look back"); shot(i % 2 == 0 and "look-back-right" or "look-back-wrong")
    end
    for i = 2, at do app:look_back(i) end
    assert(d.stars == stars and d.answered == answered and app.quiz.index == at, "looking back changed the round")
    assert(app.choice == 2 and app.result == nil, "came forward to the wrong place"); shot("came-forward")
    app:mark(app.quiz:current().answer); app:look_back(1); app:resume()
    assert(app.result and d.answered == answered + 1, "answer screen lost after looking back")
    -- The top bar says which year and level is on screen.
    d.settings.years.thinking, d.settings.levels.thinking = 6, "challenge"
    app:start("subject", "thinking", "all"); shot("title-subject")
    assert(app:round_title(app.quiz:current()) == "Thinking · Year 6 Challenge", app:round_title(app.quiz:current()))
    app:start("mix"); app.quiz.index = 3; app:draw_question("ui"); shot("title-mix")
    assert(app:round_title(app.quiz:current()) == "Today's mix · Thinking · Year 6 Challenge", app:round_title(app.quiz:current()))
    app:start("puzzles"); shot("title-puzzles")
    app.store:note_mistake(Bank.load(path, "english", 2).questions[1]); app:start("mistakes"); shot("title-mistakes")
    -- Back goes to the page the round was started from, with its stars saved.
    local went; local subject_page, home_page = app.subject, app.home
    app.subject = function(self, name) went = name; return subject_page(self, name) end
    app.home = function(self) went = "home"; return home_page(self) end
    for kind, page in pairs({ subject = "thinking", puzzles = "math", mix = "home", mistakes = "home" }) do
        app:start(kind, kind == "subject" and "thinking" or nil, "all"); went = nil
        app:mark(app.quiz:current().answer); app:back_from_round()
        assert(went == page, "back from " .. kind .. " went to " .. tostring(went))
        assert(Store.open().data.stars == d.stars, "stars lost going back")
    end
    app.subject, app.home = nil, nil
    -- Leaving a round halfway keeps the stars earned so far, even without closing the app.
    app:start("mistakes"); if not app.quiz or app.quiz.kind ~= "mistakes" then app:start("mix") end
    local before = d.stars
    app:mark(app.quiz:current().answer); shot("leave-round")
    assert(d.stars > before, "no stars for a right answer")
    app:leave_round(); assert(app[1] and Store.open().data.stars == d.stars, "stars lost when leaving a round")
    app.store:save()
    local again = Store.open()
    assert(again.data.answered == d.answered and again.data.answered > 800, "progress not saved")
    print("SAVED answered", again.data.answered, "stars", again.data.stars, "cards", again:card_count(), "trophies", Rewards.trophy_count(again))
    print("SCREENS", screens, "SCROLLING READING QUESTIONS", scrolled_questions, "OTHER SCROLLING SCREENS", #over)
    for i = 1, math.min(#over, 20) do print("  over:", over[i]) end
    assert(#over == 0, "screens that scroll but shouldn't")
end

UIManager:scheduleIn(3, function()
    local ok, err = xpcall(run, debug.traceback)
    print(ok and "WALK OK" or ("WALK FAILED " .. tostring(err)))
    io.stdout:flush()
    os.exit(ok and 0 or 1)
end)
