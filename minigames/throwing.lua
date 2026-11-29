-- Training Field: throwing practice on the football field map.
-- A receiver runs a route; move the target with the arrow keys and press
-- SPACE to throw. The ball takes time to get there, so throw to where the
-- receiver is going to be. Ten throws.
local Character = require 'character'
local UI = require 'minigames/ui'

local THROWS = 10
local FIELD_H = 640          -- the field map is 640px tall
local VIEW_X = 190           -- left edge of the part of the field we show
local QB_X, QB_Y = 110, 320
local START_X = 200          -- line of scrimmage
local CATCH_RADIUS = 42
local BALL_SPEED = 640
local AIM_SPEED = 440
local LANES = { 130, 220, 420, 510 }

-- Routes as legs relative to the previous point. `m` is +1 or -1 so that
-- positive values break toward the middle of the field.
local ROUTES = {
    { name = "Go",    legs = function(m) return { { 650, 0 } } end },
    { name = "Slant", legs = function(m) return { { 110, 0 }, { 330, 210 * m } } end },
    { name = "Out",   legs = function(m) return { { 300, 0 }, { 0, -90 * m } } end },
    { name = "Post",  legs = function(m) return { { 280, 0 }, { 260, 170 * m } } end },
    { name = "Curl",  legs = function(m) return { { 400, 0 }, { -80, 0 } } end },
}

-- ctx.changeState(name, ...) and ctx.finish(id, score) come from main.lua.
return function(ctx)
    local throwing = {}
    local defaultFont
    local field
    local anims = {}

    function throwing:enter()
        defaultFont = love.graphics.getFont()
        field = field or sti('maps/football_map.lua')
        for row, dir in ipairs({ "down", "left", "right", "up" }) do
            anims[dir] = anim8.newAnimation(player.grid('1-4', row), 0.12)
        end
        self:restart()
    end

    function throwing:restart()
        self.rep = 0
        self.results = {}       -- true / false per throw
        self.phase = "intro"
        self.aim = { x = 480, y = QB_Y }
    end

    function throwing:escape()
        ctx.changeState("game")
    end

    function throwing:completions()
        local n = 0
        for _, caught in ipairs(self.results) do
            if caught then n = n + 1 end
        end
        return n
    end

    function throwing:score()
        return self:completions() / THROWS * 100
    end

    -- Width of the visible field, in field pixels.
    local function viewWidth()
        local width, height = love.graphics.getDimensions()
        return width / (height / FIELD_H)
    end

    function throwing:nextRep()
        self.rep = self.rep + 1
        local laneY = LANES[love.math.random(#LANES)]
        local toMiddle = laneY < FIELD_H / 2 and 1 or -1
        local route = ROUTES[love.math.random(#ROUTES)]
        local maxX = viewWidth() - 40

        local points = { { START_X, laneY } }
        for _, leg in ipairs(route.legs(toMiddle)) do
            local last = points[#points]
            table.insert(points, {
                math.min(maxX, last[1] + leg[1]),
                math.max(40, math.min(FIELD_H - 40, last[2] + leg[2])),
            })
        end

        self.routeName = route.name
        self.receiver = {
            x = START_X, y = laneY, points = points, leg = 1,
            speed = 170 + self.rep * 5, facing = "right", done = false,
        }
        self.ball = nil
        self.wait = 0.9          -- "Set..." before the snap
        self.idle = 0            -- time since the route ended without a throw
        self.phase = "ready"
    end

    local function finishRep(self, caught, message)
        table.insert(self.results, caught)
        self.message = message
        self.caught = caught
        self.wait = 1.3
        self.phase = "result"
    end

    local function moveReceiver(receiver, dt)
        local target = receiver.points[receiver.leg + 1]
        if not target then
            receiver.done = true
            return
        end
        local dx, dy = target[1] - receiver.x, target[2] - receiver.y
        local dist = math.sqrt(dx * dx + dy * dy)
        local step = receiver.speed * dt
        if dist <= step then
            receiver.x, receiver.y = target[1], target[2]
            receiver.leg = receiver.leg + 1
        else
            receiver.x = receiver.x + dx / dist * step
            receiver.y = receiver.y + dy / dist * step
            if math.abs(dx) > math.abs(dy) then
                receiver.facing = dx > 0 and "right" or "left"
            else
                receiver.facing = dy > 0 and "down" or "up"
            end
        end
    end

    function throwing:update(dt)
        for _, anim in pairs(anims) do anim:update(dt) end
        if self.phase == "intro" or self.phase == "summary" then return end

        -- The target can be moved at any time, even before the snap.
        local aim = self.aim
        if love.keyboard.isDown("right") then aim.x = aim.x + AIM_SPEED * dt end
        if love.keyboard.isDown("left") then aim.x = aim.x - AIM_SPEED * dt end
        if love.keyboard.isDown("down") then aim.y = aim.y + AIM_SPEED * dt end
        if love.keyboard.isDown("up") then aim.y = aim.y - AIM_SPEED * dt end
        aim.x = math.max(START_X + 30, math.min(viewWidth() - 20, aim.x))
        aim.y = math.max(30, math.min(FIELD_H - 30, aim.y))

        if self.phase == "ready" then
            self.wait = self.wait - dt
            if self.wait <= 0 then self.phase = "live" end
        elseif self.phase == "live" then
            moveReceiver(self.receiver, dt)

            local ball = self.ball
            if ball then
                ball.t = ball.t + dt / ball.duration
                if ball.t >= 1 then
                    local dx, dy = self.receiver.x - ball.tx, self.receiver.y - ball.ty
                    if math.sqrt(dx * dx + dy * dy) <= CATCH_RADIUS then
                        finishRep(self, true, "COMPLETE!")
                    else
                        finishRep(self, false, "INCOMPLETE")
                    end
                end
            elseif self.receiver.done then
                self.idle = self.idle + dt
                if self.idle >= 0.8 then finishRep(self, false, "TOO SLOW - SACKED") end
            end
        elseif self.phase == "result" then
            self.wait = self.wait - dt
            if self.wait <= 0 then
                if self.rep >= THROWS then
                    self.phase = "summary"
                else
                    self:nextRep()
                end
            end
        end
    end

    function throwing:keypressed(key)
        local confirm = key == "space" or key == "return" or key == "kpenter"
        if self.phase == "intro" then
            if confirm then self:nextRep() end
        elseif self.phase == "live" then
            if key == "space" and not self.ball then
                local dx, dy = self.aim.x - QB_X, self.aim.y - QB_Y
                local dist = math.sqrt(dx * dx + dy * dy)
                self.ball = { tx = self.aim.x, ty = self.aim.y, t = 0, duration = math.max(0.25, dist / BALL_SPEED) }
            end
        elseif self.phase == "summary" then
            if key == "return" or key == "kpenter" then
                ctx.finish("training", self:score())
            elseif key == "r" then
                self:restart()
            end
        end
    end

    local function drawSprite(dir, x, y, moving, shader)
        local anim = anims[dir]
        if not moving then anim:gotoFrame(2) end
        if shader then love.graphics.setShader(Character.shader) end
        anim:draw(player.spriteSheet, x, y, 0, 3, 3, 6, 9)
        love.graphics.setShader()
    end

    function throwing:draw()
        local width, height = love.graphics.getDimensions()
        local scale = height / FIELD_H

        love.graphics.push()
        love.graphics.scale(scale)

        -- Field
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.push()
        love.graphics.translate(-VIEW_X, 0)
        field:drawLayer(field.layers["Tile Layer 1"])
        love.graphics.pop()

        if self.receiver then
            local receiver, aim, ball = self.receiver, self.aim, self.ball

            -- Route preview before the snap
            if self.phase == "ready" then
                love.graphics.setColor(1, 1, 1, 0.5)
                love.graphics.setLineWidth(3)
                for i = 1, #receiver.points - 1 do
                    local a, b = receiver.points[i], receiver.points[i + 1]
                    love.graphics.line(a[1], a[2], b[1], b[2])
                end
            end

            -- Target: the ring is the catch radius
            if not ball then
                love.graphics.setColor(0.98, 0.78, 0.2, 0.35)
                love.graphics.setLineWidth(2)
                love.graphics.line(QB_X, QB_Y, aim.x, aim.y)
            end
            love.graphics.setColor(0.98, 0.78, 0.2, 0.9)
            love.graphics.setLineWidth(3)
            love.graphics.circle("line", aim.x, aim.y, CATCH_RADIUS)
            love.graphics.line(aim.x - 10, aim.y, aim.x + 10, aim.y)
            love.graphics.line(aim.x, aim.y - 10, aim.x, aim.y + 10)
            love.graphics.setLineWidth(1)

            -- Receiver (tinted practice bib) and quarterback
            love.graphics.setColor(1, 0.85, 0.45, 1)
            drawSprite(receiver.facing, receiver.x, receiver.y, self.phase == "live" and not receiver.done, false)
            love.graphics.setColor(1, 1, 1, 1)
            drawSprite("right", QB_X, QB_Y, false, true)

            -- Ball in flight: shadow on the ground, ball lifted along an arc
            if ball and self.phase == "live" then
                local bx = QB_X + (ball.tx - QB_X) * ball.t
                local by = QB_Y + (ball.ty - QB_Y) * ball.t
                local lift = math.sin(ball.t * math.pi)
                love.graphics.setColor(0, 0, 0, 0.3)
                love.graphics.ellipse("fill", bx, by + 6, 9, 5)
                love.graphics.setColor(0.55, 0.28, 0.15)
                love.graphics.ellipse("fill", bx, by - lift * 60, 9 + lift * 4, 6 + lift * 3)
                love.graphics.setColor(1, 1, 1)
                love.graphics.rectangle("fill", bx - 3, by - lift * 60 - 1, 6, 2)
            end
        end
        love.graphics.pop()

        -- HUD
        UI.panel(0, 0, width, 92, 0.55)
        UI.header("THROWING PRACTICE", self.receiver and
            ("Throw " .. math.min(self.rep, THROWS) .. " of " .. THROWS .. "   -   Route: " .. self.routeName) or nil)
        for i = 1, THROWS do
            local caught = self.results[i]
            if caught == nil then
                love.graphics.setColor(1, 1, 1, 0.3)
            else
                love.graphics.setColor(caught and UI.GREEN or UI.RED)
            end
            love.graphics.circle("fill", width - 30 - (THROWS - i) * 22, 30, 8)
        end

        -- Snap count / result call-out on a dark pill so it reads over the turf
        local callout, color
        if self.phase == "ready" then
            callout, color = "SET...", { 1, 1, 1 }
        elseif self.phase == "result" then
            callout, color = self.message, self.caught and UI.GREEN or UI.RED
        end
        if callout then
            local font = UI.font(38)
            local pillW = font:getWidth(callout) + 48
            UI.panel((width - pillW) / 2, 102, pillW, 58, 0.75)
            love.graphics.setColor(color)
            love.graphics.setFont(font)
            love.graphics.printf(callout, 0, 108, width, "center")
        end

        if self.phase == "intro" then
            UI.card("THROWING PRACTICE", {
                "A receiver runs a route. Move the target with the ARROW keys.",
                "Press SPACE to throw. The ball takes time to arrive,",
                "so throw to where the receiver is going to be.",
            }, "Press SPACE to start")
        elseif self.phase == "summary" then
            UI.results("THROWING PRACTICE", {
                { "Completions", self:completions() .. " / " .. THROWS },
            }, self:score(), nil, "ENTER: head to the draft      R: throw again")
        else
            UI.panel(0, height - 38, width, 38, 0.55)
            UI.hint("Arrows: move target    Space: throw    Esc: leave")
        end

        UI.done(defaultFont)
    end

    return throwing
end
