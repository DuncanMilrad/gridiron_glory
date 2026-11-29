-- Press Room: a press conference. Reporters ask five questions; each answer
-- is worth 0-3 points and the room reacts. Running out of time counts as an
-- awkward "no comment".
local Character = require 'character'
local UI = require 'minigames/ui'

local QUESTION_COUNT = 5
local ANSWER_TIME = 12
local MAX_POINTS = 3

local REPORTERS = {
    { name = "Morgan Tate", outlet = "Gridiron Daily" },
    { name = "Lou Barrett", outlet = "Sports Wire" },
    { name = "Priya Nair", outlet = "Draft Insider" },
    { name = "Sam Ortega", outlet = "The Huddle" },
}

-- Each answer: { text, points, how the room reacts }
local QUESTIONS = {
    {
        "Scouts say your combine numbers speak for themselves. What do you say?",
        { "The numbers are a start. The tape and the work are what count.", 3, "Pens scribble. That's a quote they can use." },
        { "I just try to do my best out there.", 2, "Polite nods. Safe answer." },
        { "They say I'm the best in this class. Obviously.", 0, "A few eye-rolls in the back row." },
    },
    {
        "Is there a team you're hoping will call your name?",
        { "Whoever calls gets everything I've got.", 3, "Thirty-two fan bases just nodded along." },
        { "I'd rather not say.", 1, "The room waits for more. Nothing comes." },
        { "Anyone but a losing franchise.", 0, "Ouch. That one is going on a billboard." },
    },
    {
        "What is the biggest weakness in your game?",
        { "Reading disguised coverages. I'm in the film room on it every day.", 3, "Honest and specific. Coaches love that." },
        { "I work too hard, honestly.", 1, "Groans. They've heard that one before." },
        { "I don't have any.", 0, "Someone laughs out loud." },
    },
    {
        "A rival prospect called you overrated last week. Your response?",
        { "He's a great player. I'll let Sundays settle it.", 3, "Classy. No headline for the gossip pages." },
        { "No comment.", 2, "Disappointed sighs, but no damage done." },
        { "Who? Never heard of him.", 0, "The room goes 'ooooh'. Clip of the day." },
    },
    {
        "How do you bounce back from a bad game?",
        { "Own it, watch the film, fix it by Wednesday.", 3, "That's a professional answer." },
        { "I try to forget it and move on.", 2, "Fair enough. A few nods." },
        { "Usually it's the receivers' fault.", 0, "Every receiver in the league just took note." },
    },
    {
        "What will you do with your first paycheck?",
        { "Take care of my family, then get back to work.", 3, "Warm smiles all round." },
        { "Probably save most of it.", 2, "Sensible. Slightly boring." },
        { "Gold-plated everything.", 1, "Big laugh. Not sure it helped." },
    },
    {
        "Are you ready to start in week one?",
        { "I'll be ready for whatever role the coaches give me.", 3, "Team first. Exactly what GMs want to hear." },
        { "I think I need a year to learn.", 1, "Murmurs. Is that a lack of confidence?" },
        { "I should be starting already.", 0, "Veterans around the league raise an eyebrow." },
    },
    {
        "Who was your biggest influence growing up?",
        { "My high school coach. He taught me how to prepare.", 3, "Somewhere, a coach is tearing up." },
        { "Lots of people, really.", 2, "Vague, but harmless." },
        { "Me. I'm self-made.", 0, "Awkward silence." },
    },
}

local function shuffled(list)
    local out = {}
    for i, v in ipairs(list) do out[i] = v end
    for i = #out, 2, -1 do
        local j = love.math.random(i)
        out[i], out[j] = out[j], out[i]
    end
    return out
end

-- ctx.changeState(name, ...) and ctx.finish(id, score) come from main.lua.
return function(ctx)
    local press = {}
    local defaultFont
    local playerAnim
    local banner

    function press:enter()
        defaultFont = love.graphics.getFont()
        playerAnim = anim8.newAnimation(player.grid('1-4', 1), 0.2)
        playerAnim:gotoFrame(2)
        banner = banner or love.graphics.newImage('sprites/logo-small.png')
        self:restart()
    end

    function press:restart()
        self.questions = {}
        for i, q in ipairs(shuffled(QUESTIONS)) do
            if i > QUESTION_COUNT then break end
            table.insert(self.questions, {
                text = q[1],
                answers = shuffled({ q[2], q[3], q[4] }),
                reporter = REPORTERS[(i - 1) % #REPORTERS + 1],
            })
        end
        self.index = 1
        self.points = 0
        self.phase = "intro"
        self.flash = 0
        self:beginQuestion()
    end

    function press:beginQuestion()
        self.typed = 0            -- characters of the question revealed so far
        self.selected = 1
        self.timeLeft = ANSWER_TIME
        self.reaction = nil
    end

    function press:escape()
        ctx.changeState("game")
    end

    function press:score()
        return self.points / (QUESTION_COUNT * MAX_POINTS) * 100
    end

    local function answer(self, choice)
        local question = self.questions[self.index]
        local points, reaction
        if choice then
            points, reaction = question.answers[choice][2], question.answers[choice][3]
        else
            points, reaction = 1, "You freeze. The silence stretches. \"...No comment.\""
        end
        self.points = self.points + points
        self.reaction = { text = reaction, points = points }
        self.flash = 0.25
        self.phase = "reaction"
    end

    function press:update(dt)
        self.flash = math.max(0, self.flash - dt)
        if self.phase ~= "question" then return end

        local question = self.questions[self.index]
        if self.typed < #question.text then
            self.typed = math.min(#question.text, self.typed + dt * 45)
        else
            self.timeLeft = self.timeLeft - dt
            if self.timeLeft <= 0 then answer(self, nil) end
        end
    end

    function press:keypressed(key)
        local confirm = key == "space" or key == "return" or key == "kpenter"
        if self.phase == "intro" then
            if confirm then self.phase = "question" end
        elseif self.phase == "question" then
            local question = self.questions[self.index]
            if self.typed < #question.text then
                if confirm then self.typed = #question.text end   -- skip the typing
            elseif key == "up" then
                self.selected = (self.selected - 2) % 3 + 1
            elseif key == "down" then
                self.selected = self.selected % 3 + 1
            elseif key == "1" or key == "2" or key == "3" then
                answer(self, tonumber(key))
            elseif confirm then
                answer(self, self.selected)
            end
        elseif self.phase == "reaction" then
            if confirm then
                if self.index < #self.questions then
                    self.index = self.index + 1
                    self:beginQuestion()
                    self.phase = "question"
                else
                    self.phase = "summary"
                end
            end
        elseif self.phase == "summary" then
            if key == "return" or key == "kpenter" then
                ctx.finish("press", self:score())
            elseif key == "r" then
                self:restart()
            end
        end
    end

    local function headline(score)
        local name = Character.data.name
        if score >= 85 then return "\"" .. name .. " Wins Over the Room\"" end
        if score >= 60 then return "\"" .. name .. " Plays It Safe at the Podium\"" end
        if score >= 35 then return "\"Mixed Reviews for " .. name .. "\"" end
        return "\"" .. name .. " Stumbles Through Press Conference\""
    end

    local function drawRoom(width, height)
        -- Curtain and sponsor wall
        love.graphics.setColor(0.07, 0.09, 0.2)
        love.graphics.rectangle("fill", 0, 0, width, height)
        local bw, bh = banner:getWidth() * 2, banner:getHeight() * 2
        love.graphics.setColor(1, 1, 1, 0.55)
        local row = 0
        for y = 96, height * 0.5, bh + 22 do
            for x = -bw + (row % 2) * (bw / 2 + 20), width, bw + 40 do
                love.graphics.draw(banner, x, y, 0, 2, 2)
            end
            row = row + 1
        end

        -- Player behind the table
        local tableY = height * 0.5
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.setShader(Character.shader)
        playerAnim:draw(player.spriteSheet, width / 2, tableY - 40, 0, 7, 7, 6, 9)
        love.graphics.setShader()

        love.graphics.setColor(0.25, 0.16, 0.12)
        love.graphics.rectangle("fill", width / 2 - 260, tableY, 520, 60, 6, 6)
        love.graphics.setColor(0.36, 0.24, 0.17)
        love.graphics.rectangle("fill", width / 2 - 260, tableY, 520, 12, 6, 6)
        -- Microphones
        for _, dx in ipairs({ -70, -25, 25, 70 }) do
            love.graphics.setColor(0.7, 0.72, 0.78)
            love.graphics.rectangle("fill", width / 2 + dx - 2, tableY - 22, 4, 26)
            love.graphics.setColor(0.12, 0.12, 0.15)
            love.graphics.rectangle("fill", width / 2 + dx - 6, tableY - 36, 12, 16, 4, 4)
        end
    end

    function press:draw()
        local width, height = love.graphics.getDimensions()
        drawRoom(width, height)
        UI.header("PRESS CONFERENCE", "Question " .. self.index .. " of " .. #self.questions)

        -- Media buzz: points so far out of the points available so far.
        local asked = self.index - 1 + ((self.phase == "reaction" or self.phase == "summary") and 1 or 0)
        love.graphics.setColor(1, 1, 1, 0.85)
        love.graphics.setFont(UI.font(14))
        love.graphics.print("MEDIA BUZZ", 24, 20)
        UI.bar(24, 40, 180, 16, asked > 0 and self.points / (asked * MAX_POINTS) or 0.5,
            (asked == 0 or self.points / (asked * MAX_POINTS) >= 0.5) and UI.GREEN or UI.RED)

        if self.phase == "intro" then
            UI.card("PRESS CONFERENCE", {
                "Reporters will ask you five questions.",
                "Pick an answer with UP / DOWN and press ENTER.",
                "Stay humble and confident. Don't let the clock run out.",
            }, "Press SPACE to take the podium")
        elseif self.phase == "summary" then
            UI.results("PRESS CONFERENCE", {
                { "Points", self.points .. " / " .. QUESTION_COUNT * MAX_POINTS },
            }, self:score(), "Tomorrow's headline:  " .. headline(self:score()),
                "ENTER: continue      R: take the podium again")
        else
            local question = self.questions[self.index]
            local panelX, panelW = 40, width - 80
            local panelY = height * 0.5 + 76
            local panelH = height - panelY - 40
            UI.panel(panelX, panelY, panelW, panelH, 0.85)

            love.graphics.setColor(UI.GOLD)
            love.graphics.setFont(UI.font(15))
            love.graphics.print(question.reporter.name .. "  -  " .. question.reporter.outlet, panelX + 20, panelY + 12)
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.setFont(UI.font(19))
            love.graphics.printf(question.text:sub(1, math.floor(self.typed)), panelX + 20, panelY + 34, panelW - 40, "left")

            if self.phase == "question" and self.typed >= #question.text then
                love.graphics.setFont(UI.font(17))
                for i, option in ipairs(question.answers) do
                    local y = panelY + 76 + (i - 1) * 32
                    if i == self.selected then
                        love.graphics.setColor(UI.GOLD)
                        love.graphics.rectangle("fill", panelX + 14, y - 4, panelW - 28, 30, 6, 6)
                        love.graphics.setColor(UI.DARK)
                    else
                        love.graphics.setColor(1, 1, 1, 0.85)
                    end
                    love.graphics.print(i .. ".  " .. option[1], panelX + 24, y)
                end
                UI.bar(panelX + panelW - 200, panelY + 14, 180, 12, self.timeLeft / ANSWER_TIME,
                    self.timeLeft < 4 and UI.RED or UI.GOLD)
            elseif self.phase == "reaction" then
                local good = self.reaction.points >= 2
                love.graphics.setColor(good and UI.GREEN or UI.RED)
                love.graphics.setFont(UI.font(18))
                love.graphics.printf(self.reaction.text, panelX + 20, panelY + 84, panelW - 40, "left")
                love.graphics.setColor(1, 1, 1, 0.9)
                love.graphics.setFont(UI.font(15))
                love.graphics.printf("+" .. self.reaction.points .. " buzz", panelX + 20, panelY + 116, panelW - 40, "left")
                love.graphics.setColor(UI.GOLD)
                love.graphics.printf("Press SPACE to continue", panelX, panelY + panelH - 30, panelW - 20, "right")
            end

            UI.hint("Up/Down: choose    Enter: answer    Esc: leave")
        end

        -- Camera flash when an answer lands.
        if self.flash > 0 then
            love.graphics.setColor(1, 1, 1, self.flash * 1.6)
            love.graphics.rectangle("fill", 0, 0, width, height)
        end

        UI.done(defaultFont)
    end

    return press
end
