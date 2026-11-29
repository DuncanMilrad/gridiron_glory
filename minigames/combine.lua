-- Combine Building: three short drills played back to back.
--   40-yard dash   alternate LEFT / RIGHT to run
--   Bench press    press SPACE while the marker is in the green zone
--   Three-cone     press the arrow keys shown, as fast as possible
local Character = require 'character'
local UI = require 'minigames/ui'

local function clamp01(v) return math.max(0, math.min(1, v)) end

---------------------------------------------------------------------------
-- 40-yard dash
---------------------------------------------------------------------------
local TOP_SPEED = 10.6   -- yards per second

local dash = {
    name = "40-YARD DASH",
    label = "40-yard dash",
    lines = {
        "Alternate the LEFT and RIGHT arrow keys as fast as you can.",
        "The faster you alternate, the faster you run.",
    },
}

function dash:start()
    self.distance, self.speed, self.time = 0, 0, 0
    self.nextKey = nil
    self.finished = false
end

function dash:keypressed(key)
    if key ~= "left" and key ~= "right" then return end
    if self.nextKey == nil or key == self.nextKey then
        self.speed = math.min(TOP_SPEED, self.speed + 1.5)
        self.nextKey = key == "left" and "right" or "left"
    else
        self.speed = self.speed * 0.8   -- same key twice: stumble
    end
end

function dash:update(dt)
    self.time = self.time + dt
    self.speed = self.speed - self.speed * 1.1 * dt
    self.distance = self.distance + self.speed * dt
    if self.distance >= 40 then
        -- Trim the bit of time spent past the line this frame.
        if self.speed > 0 then self.time = self.time - (self.distance - 40) / self.speed end
        self.distance = 40
        self.finished = true
    elseif self.time >= 12 then
        self.time = 12
        self.finished = true
    end
end

function dash:result()
    -- 4.4 seconds or better is a perfect score; 7 seconds scores nothing.
    return string.format("%.2f s", self.time), clamp01((7.0 - self.time) / 2.6) * 100
end

function dash:draw(width, height, sprites)
    local trackX, trackW = 90, width - 180
    local trackY, trackH = height * 0.46, 120

    love.graphics.setColor(0.2, 0.62, 0.32)
    love.graphics.rectangle("fill", trackX - 40, trackY, trackW + 80, trackH)
    love.graphics.setFont(UI.font(15))
    for yard = 0, 40, 5 do
        local x = trackX + trackW * yard / 40
        love.graphics.setColor(1, 1, 1, yard % 10 == 0 and 0.95 or 0.5)
        love.graphics.rectangle("fill", x - 1, trackY, 2, trackH)
        if yard % 10 == 0 then
            love.graphics.printf(tostring(yard), x - 30, trackY + trackH + 6, 60, "center")
        end
    end
    love.graphics.setColor(UI.GOLD)
    love.graphics.rectangle("fill", trackX + trackW - 3, trackY, 6, trackH)

    local runnerX = trackX + trackW * self.distance / 40
    sprites.draw("right", runnerX, trackY + trackH / 2 - 6, 4, self.speed > 0.5)

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setFont(UI.font(56))
    love.graphics.printf(string.format("%.2f", self.time), 0, height * 0.2, width, "center")

    UI.key("LEFT", width / 2 - 44, height * 0.8, self.nextKey ~= "right")
    UI.key("RIGHT", width / 2 + 44, height * 0.8, self.nextKey ~= "left")
    love.graphics.setColor(1, 1, 1, 0.8)
    love.graphics.setFont(UI.font(15))
    love.graphics.printf("SPEED", width / 2 + 110, height * 0.8 - 28, 160, "left")
    UI.bar(width / 2 + 110, height * 0.8 - 8, 160, 18, self.speed / TOP_SPEED, UI.GREEN)
end

---------------------------------------------------------------------------
-- Bench press
---------------------------------------------------------------------------
local bench = {
    name = "BENCH PRESS",
    label = "Bench press (225 lb)",
    lines = {
        "Press SPACE while the marker is inside the green zone to lift.",
        "Three misses or 20 seconds and the set is over.",
    },
}

function bench:start()
    self.reps, self.strikes, self.timeLeft = 0, 0, 20
    self.pos, self.dir, self.speed = 0, 1, 0.9
    self.zoneCenter, self.zoneHalf = 0.5, 0.11
    self.lift, self.missFlash = 0, 0
    self.finished = false
end

function bench:keypressed(key)
    if key ~= "space" then return end
    if math.abs(self.pos - self.zoneCenter) <= self.zoneHalf then
        self.reps = self.reps + 1
        self.lift = 1
        self.zoneHalf = math.max(0.05, self.zoneHalf * 0.96)
        self.speed = math.min(2.2, self.speed * 1.05)
        self.zoneCenter = 0.15 + love.math.random() * 0.7
    else
        self.strikes = self.strikes + 1
        self.missFlash = 0.3
        if self.strikes >= 3 then self.finished = true end
    end
end

function bench:update(dt)
    self.pos = self.pos + self.dir * self.speed * dt
    if self.pos >= 1 then self.pos, self.dir = 1, -1 end
    if self.pos <= 0 then self.pos, self.dir = 0, 1 end
    self.lift = math.max(0, self.lift - dt * 3)
    self.missFlash = math.max(0, self.missFlash - dt)
    self.timeLeft = self.timeLeft - dt
    if self.timeLeft <= 0 then
        self.timeLeft = 0
        self.finished = true
    end
end

function bench:result()
    return self.reps .. " reps", math.min(100, self.reps / 22 * 100)
end

function bench:draw(width, height, sprites)
    local cx, baseY = width / 2, height * 0.5

    -- Bench, lifter and barbell (the bar rises with each good rep).
    love.graphics.setColor(0.35, 0.36, 0.42)
    love.graphics.rectangle("fill", cx - 70, baseY + 30, 140, 16, 4, 4)
    love.graphics.rectangle("fill", cx - 60, baseY + 46, 10, 30)
    love.graphics.rectangle("fill", cx + 50, baseY + 46, 10, 30)
    sprites.draw("down", cx, baseY - 10, 6, false)
    local barY = baseY - 30 - self.lift * 46
    love.graphics.setColor(0.75, 0.77, 0.82)
    love.graphics.rectangle("fill", cx - 150, barY, 300, 8, 3, 3)
    love.graphics.setColor(0.12, 0.12, 0.15)
    for _, side in ipairs({ -1, 1 }) do
        love.graphics.rectangle("fill", cx + side * 130 - 9, barY - 30, 18, 68, 4, 4)
        love.graphics.rectangle("fill", cx + side * 152 - 7, barY - 22, 14, 52, 4, 4)
    end

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setFont(UI.font(56))
    love.graphics.printf(tostring(self.reps), 60, height * 0.3, 200, "center")
    love.graphics.setFont(UI.font(16))
    love.graphics.printf("REPS", 60, height * 0.3 + 64, 200, "center")

    love.graphics.printf("MISSES", width - 260, height * 0.3 + 64, 200, "center")
    for i = 1, 3 do
        love.graphics.setColor(i <= self.strikes and UI.RED or { 1, 1, 1, 0.25 })
        love.graphics.setFont(UI.font(44))
        love.graphics.printf("X", width - 260 + (i - 1) * 50 + 25, height * 0.3 + 4, 50, "center")
    end

    -- Timing meter
    local meterW, meterX, meterY = math.min(600, width - 120), 0, height * 0.76
    meterX = (width - meterW) / 2
    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle("fill", meterX, meterY, meterW, 30, 6, 6)
    love.graphics.setColor(UI.GREEN)
    love.graphics.rectangle("fill", meterX + (self.zoneCenter - self.zoneHalf) * meterW, meterY + 3,
        self.zoneHalf * 2 * meterW, 24, 4, 4)
    love.graphics.setColor(self.missFlash > 0 and UI.RED or { 1, 1, 1 })
    love.graphics.rectangle("fill", meterX + self.pos * meterW - 3, meterY - 8, 6, 46, 2, 2)

    love.graphics.setColor(1, 1, 1, 0.8)
    love.graphics.setFont(UI.font(15))
    love.graphics.printf("TIME", meterX, meterY + 48, 60, "left")
    UI.bar(meterX + 60, meterY + 50, meterW - 60, 14, self.timeLeft / 20)
end

---------------------------------------------------------------------------
-- Three-cone drill
---------------------------------------------------------------------------
local ARROWS = { "up", "down", "left", "right" }

local cone = {
    name = "THREE-CONE DRILL",
    label = "Three-cone drill",
    lines = {
        "Press the arrow key shown, as quickly as you can.",
        "A wrong key costs you half a second.",
    },
}

-- The real drill's path between cones A, B and C: A-B-A-B-C-B-A.
local CONES = { A = { 0, 1 }, B = { 0, 0 }, C = { 1, 0 } }
local ROUTE = { "A", "B", "A", "B", "C", "B", "A" }

function cone:start()
    self.sequence = {}
    for i = 1, 14 do
        local dir
        repeat dir = ARROWS[love.math.random(#ARROWS)] until dir ~= self.sequence[i - 1]
        self.sequence[i] = dir
    end
    self.index, self.time, self.shake = 1, 0, 0
    self.finished = false
end

function cone:keypressed(key)
    if key ~= "up" and key ~= "down" and key ~= "left" and key ~= "right" then return end
    if key == self.sequence[self.index] then
        self.index = self.index + 1
        if self.index > #self.sequence then self.finished = true end
    else
        self.time = self.time + 0.5
        self.shake = 0.3
    end
end

function cone:update(dt)
    self.time = self.time + dt
    self.shake = math.max(0, self.shake - dt)
    if self.time >= 20 then
        self.time = 20
        self.finished = true
    end
end

function cone:result()
    return string.format("%.2f s", self.time), clamp01((11 - self.time) / 6) * 100
end

function cone:draw(width, height, sprites)
    -- Course diagram with the runner following the route.
    local size = 170
    local ox, oy = width * 0.2 - size / 2, height * 0.42
    local function point(name)
        return ox + CONES[name][1] * size, oy + CONES[name][2] * size
    end
    love.graphics.setColor(1, 1, 1, 0.3)
    love.graphics.setLineWidth(3)
    for i = 1, #ROUTE - 1 do
        local x1, y1 = point(ROUTE[i])
        local x2, y2 = point(ROUTE[i + 1])
        love.graphics.line(x1, y1, x2, y2)
    end
    love.graphics.setLineWidth(1)
    for name in pairs(CONES) do
        local x, y = point(name)
        love.graphics.setColor(0.95, 0.5, 0.15)
        love.graphics.polygon("fill", x, y - 14, x + 10, y + 8, x - 10, y + 8)
    end

    local progress = (self.index - 1) / #self.sequence * (#ROUTE - 1)
    local leg = math.min(#ROUTE - 1, math.floor(progress) + 1)
    local t = progress - (leg - 1)
    local x1, y1 = point(ROUTE[leg])
    local x2, y2 = point(ROUTE[leg + 1])
    local facing = math.abs(x2 - x1) > math.abs(y2 - y1) and (x2 > x1 and "right" or "left")
        or (y2 > y1 and "down" or "up")
    sprites.draw(facing, x1 + (x2 - x1) * t, y1 + (y2 - y1) * t - 10, 3, not self.finished)

    -- Current arrow, then the next few.
    local cx, cy = width * 0.56, height * 0.5
    local jitter = self.shake > 0 and math.sin(self.shake * 80) * 8 or 0
    love.graphics.setColor(self.shake > 0 and UI.RED or { 0, 0, 0, 0.6 })
    love.graphics.rectangle("fill", cx - 80 + jitter, cy - 80, 160, 160, 16, 16)
    if self.sequence[self.index] then
        love.graphics.setColor(UI.GOLD)
        UI.arrow(self.sequence[self.index], cx + jitter, cy, 100)
    end
    for i = 1, 4 do
        local dir = self.sequence[self.index + i]
        if dir then
            love.graphics.setColor(1, 1, 1, 0.6 - i * 0.12)
            UI.arrow(dir, cx + 80 + i * 62, cy, 38)
        end
    end

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setFont(UI.font(44))
    love.graphics.printf(string.format("%.2f", self.time), 0, height * 0.2, width, "center")
    love.graphics.setFont(UI.font(16))
    love.graphics.setColor(1, 1, 1, 0.8)
    love.graphics.printf(math.min(self.index - 1, #self.sequence) .. " / " .. #self.sequence,
        cx - 80, cy + 92, 160, "center")
end

---------------------------------------------------------------------------
-- The event: intro card -> countdown -> drill -> result, three times
---------------------------------------------------------------------------
local DRILLS = { dash, bench, cone }

-- ctx.changeState(name, ...) and ctx.finish(id, score) come from main.lua.
return function(ctx)
    local combine = {}
    local sprites = {}
    local defaultFont

    function combine:enter()
        defaultFont = love.graphics.getFont()

        -- Own copies of the player's animations so the campus ones aren't disturbed.
        sprites.anims = {}
        for row, dir in ipairs({ "down", "left", "right", "up" }) do
            sprites.anims[dir] = anim8.newAnimation(player.grid('1-4', row), 0.12)
        end
        sprites.draw = function(dir, x, y, scale, moving)
            local anim = sprites.anims[dir]
            if not moving then anim:gotoFrame(2) end
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.setShader(Character.shader)
            anim:draw(player.spriteSheet, x, y, 0, scale, scale, 6, 9)
            love.graphics.setShader()
        end

        self:restart()
    end

    function combine:restart()
        self.index = 1
        self.phase = "intro"
        self.results = {}
        self.countdown = 0
    end

    function combine:escape()
        ctx.changeState("game")
    end

    function combine:update(dt)
        for _, anim in pairs(sprites.anims) do anim:update(dt) end
        local drill = DRILLS[self.index]

        if self.phase == "countdown" then
            self.countdown = self.countdown - dt
            if self.countdown <= 0 then self.phase = "play" end
        elseif self.phase == "play" then
            drill:update(dt)
            if drill.finished then
                local text, score = drill:result()
                self.results[self.index] = { label = drill.label, text = text, score = score }
                self.phase = "result"
            end
        end
    end

    function combine:overall()
        local total = 0
        for _, result in ipairs(self.results) do total = total + result.score end
        return total / #DRILLS
    end

    function combine:keypressed(key)
        local confirm = key == "space" or key == "return" or key == "kpenter"
        if self.phase == "intro" then
            if confirm then
                DRILLS[self.index]:start()
                self.countdown = 1.8
                self.phase = "countdown"
            end
        elseif self.phase == "play" then
            DRILLS[self.index]:keypressed(key)
        elseif self.phase == "result" then
            if confirm then
                if self.index < #DRILLS then
                    self.index = self.index + 1
                    self.phase = "intro"
                else
                    self.phase = "summary"
                end
            end
        elseif self.phase == "summary" then
            if key == "return" or key == "kpenter" then
                ctx.finish("combine", self:overall())
            elseif key == "r" then
                self:restart()
            end
        end
    end

    function combine:draw()
        local width, height = love.graphics.getDimensions()
        local drill = DRILLS[self.index]

        -- Gym backdrop
        love.graphics.setColor(0.09, 0.1, 0.17)
        love.graphics.rectangle("fill", 0, 0, width, height)
        love.graphics.setColor(0.13, 0.15, 0.24)
        love.graphics.rectangle("fill", 0, height * 0.4, width, height * 0.6)
        love.graphics.setColor(0.98, 0.78, 0.2, 0.25)
        love.graphics.rectangle("fill", 0, height * 0.4 - 4, width, 4)

        UI.header("NFL COMBINE", "Drill " .. self.index .. " of " .. #DRILLS .. ":  " .. drill.name)

        if self.phase == "intro" then
            UI.card(drill.name, drill.lines, "Press SPACE to start")
        elseif self.phase == "summary" then
            local rows = {}
            for _, result in ipairs(self.results) do
                table.insert(rows, { result.label, result.text .. "   (" .. math.floor(result.score + 0.5) .. ")" })
            end
            UI.results("COMBINE RESULTS", rows, self:overall(), nil, "ENTER: continue      R: run it again")
        else
            drill:draw(width, height, sprites)

            if self.phase == "countdown" then
                local n = math.ceil(self.countdown / 0.6)
                love.graphics.setColor(0, 0, 0, 0.45)
                love.graphics.rectangle("fill", 0, 0, width, height)
                love.graphics.setColor(UI.GOLD)
                love.graphics.setFont(UI.font(96))
                love.graphics.printf(tostring(math.max(1, n)), 0, height / 2 - 60, width, "center")
            elseif self.phase == "result" then
                local result = self.results[self.index]
                local cardW, cardH = 420, 150
                local x, y = (width - cardW) / 2, height * 0.16
                UI.panel(x, y, cardW, cardH, 0.96)
                love.graphics.setColor(UI.GOLD)
                love.graphics.setFont(UI.font(40))
                love.graphics.printf(result.text, x, y + 18, cardW, "center")
                love.graphics.setColor(1, 1, 1, 0.9)
                love.graphics.setFont(UI.font(17))
                love.graphics.printf("Drill score " .. math.floor(result.score + 0.5) .. " / 100", x, y + 72, cardW, "center")
                love.graphics.setColor(UI.GOLD)
                love.graphics.printf("Press SPACE to continue", x, y + 108, cardW, "center")
            else
                UI.hint("Esc: leave the combine")
            end
        end

        UI.done(defaultFont)
    end

    return combine
end
