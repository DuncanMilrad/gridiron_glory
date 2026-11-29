-- The campus: the hub map the player walks around between events.
-- Loads maps/campus_map.lua and reads its object layers:
--   Collisions  rectangles the player can't walk through
--   Buildings   where each building image is drawn (named by event id)
--   Doors       the zone in front of each door where E enters the event
--   Spawns      points named player / scout / reporter / coach
local Character = require 'character'
local Progress = require 'progress'

local GOLD = { 0.98, 0.78, 0.2 }
local ICON = { lock = 1, check = 2, alert = 3 }
local INTERACT_RANGE = 80

-- Which NPC stands outside which building, and what they say in each state.
local NPC_SETUP = {
    {
        building = "combine", spawn = "scout", name = "Scout Daniels",
        sheet = "sprites/scout-sheet.png", avatar = "sprites/scout_avatar.png",
        scripts = { brief = "ScoutIntro", done = "ScoutDone" },
    },
    {
        building = "press", spawn = "reporter", name = "Morgan Tate",
        sheet = "sprites/reporter-sheet.png", avatar = "sprites/reporter_avatar.png",
        scripts = { locked = "ReporterLocked", brief = "ReporterIntro", done = "ReporterDone" },
    },
    {
        building = "training", spawn = "coach", name = "Coach Reyes",
        sheet = "sprites/coach-sheet.png", avatar = "sprites/coach_avatar.png",
        scripts = { locked = "CoachLocked", brief = "CoachInterview", done = "CoachDone" },
    },
}

-- ctx.changeState(name, ...) comes from main.lua.
return function(ctx)
    local campus = {}
    local map
    local solids = {}
    local buildings = {}      -- by event id
    local spawns = {}
    local npcs = {}
    local icons, iconQuads
    local nearbyNPC, nearbyDoor
    local toast = { text = nil, timer = 0 }
    local time = 0
    local defaultFont

    ---------------------------------------------------------------------
    -- Setup
    ---------------------------------------------------------------------

    function campus:load()
        defaultFont = love.graphics.getFont()
        map = sti('maps/campus_map.lua')
        gameMap = map

        for _, o in ipairs(map.layers["Collisions"].objects) do
            table.insert(solids, { x = o.x, y = o.y, w = o.width, h = o.height })
        end

        for _, o in ipairs(map.layers["Buildings"].objects) do
            local image = love.graphics.newImage('sprites/building-' .. o.name .. '.png')
            local frameW, frameH = image:getWidth() / 2, image:getHeight()
            buildings[o.name] = {
                id = o.name,
                x = o.x, y = o.y, w = o.width, h = o.height,
                image = image,
                scale = o.width / frameW,
                closed = love.graphics.newQuad(0, 0, frameW, frameH, image:getDimensions()),
                open = love.graphics.newQuad(frameW, 0, frameW, frameH, image:getDimensions()),
            }
            table.insert(solids, { x = o.x, y = o.y, w = o.width, h = o.height })
        end

        for _, o in ipairs(map.layers["Doors"].objects) do
            buildings[o.name].door = { x = o.x, y = o.y, w = o.width, h = o.height }
        end

        for _, o in ipairs(map.layers["Spawns"].objects) do
            spawns[o.name] = { x = o.x, y = o.y }
        end

        icons = love.graphics.newImage('sprites/icons.png')
        iconQuads = {}
        for i = 1, 3 do
            iconQuads[i] = love.graphics.newQuad((i - 1) * 12, 0, 12, 12, icons:getDimensions())
        end

        for _, setup in ipairs(NPC_SETUP) do
            local spawn = spawns[setup.spawn]
            local npc = NPC.new(setup.sheet, spawn.x, spawn.y, 16, 0)
            npc.building = setup.building
            npc.scripts = setup.scripts
            narrator:bindNPC(npc, narrator:newCharacter(setup.name, setup.avatar), setup.scripts.brief)
            table.insert(npcs, npc)
        end

        self:reset()
    end

    -- Put the player and NPCs back where they start.
    function campus:reset()
        player.x, player.y = spawns.player.x, spawns.player.y
        player.anim = player.animations.right
        player.anim:gotoFrame(2)

        for _, npc in ipairs(npcs) do
            npc.x, npc.y = npc.originX, npc.originY
            npc.targetX, npc.targetY = npc.originX, npc.originY
            npc.state = "paused"
            npc.pauseTimer = 0
            npc.pauseDuration = 1
            npc.anim = npc.animations.down
            npc.anim:gotoFrame(2)
            npc.isTalking = false
        end

        nearbyNPC, nearbyDoor = nil, nil
        toast.text = nil
        cam:lookAt(player.x, player.y)
    end

    local function showToast(text)
        toast.text = text
        toast.timer = 4
    end

    -- info.completed is set when the player comes back from a finished event.
    function campus:enter(info)
        if info and info.completed then
            local nextId = Progress.current()
            local message = Progress.info[info.completed].title .. " complete!"
            if nextId and Progress.status(nextId) == "ready" then
                message = message .. "  " .. Progress.info[nextId].title .. " is now available."
            end
            showToast(message)
        end
    end

    ---------------------------------------------------------------------
    -- Movement
    ---------------------------------------------------------------------

    -- The player collides with a small box around their feet.
    local function blocked(x, y)
        local left, top, right, bottom = x - 10, y + 12, x + 10, y + 26
        for _, s in ipairs(solids) do
            if left < s.x + s.w and right > s.x and top < s.y + s.h and bottom > s.y then
                return true
            end
        end
        return false
    end

    local function movePlayer(dt)
        local dx, dy = 0, 0
        if love.keyboard.isDown("right") then dx = dx + 1; player.anim = player.animations.right end
        if love.keyboard.isDown("left") then dx = dx - 1; player.anim = player.animations.left end
        if love.keyboard.isDown("down") then dy = dy + 1; player.anim = player.animations.down end
        if love.keyboard.isDown("up") then dy = dy - 1; player.anim = player.animations.up end

        if dx == 0 and dy == 0 then
            player.anim:gotoFrame(2)
            return
        end

        -- Move one axis at a time so the player slides along walls.
        local step = player.speed * dt
        local nextX = player.x + dx * step
        if not blocked(nextX, player.y) then player.x = nextX end
        local nextY = player.y + dy * step
        if not blocked(player.x, nextY) then player.y = nextY end
    end

    local function clampAxis(value, half, size)
        if size <= half * 2 then return size / 2 end
        return math.max(half, math.min(value, size - half))
    end

    local function findNearbyNPC()
        local closest, closestDist = nil, INTERACT_RANGE
        for _, npc in ipairs(npcs) do
            local dist = math.sqrt((npc.x - player.x) ^ 2 + (npc.y - player.y) ^ 2)
            if dist <= closestDist then
                closest, closestDist = npc, dist
            end
        end
        return closest
    end

    local function findNearbyDoor()
        local footY = player.y + 20
        for _, building in pairs(buildings) do
            local d = building.door
            if player.x >= d.x and player.x <= d.x + d.w and footY >= d.y and footY <= d.y + d.h then
                return building
            end
        end
    end

    function campus:update(dt)
        time = time + dt
        local dialogueOpen = narrator:isOpen()

        if dialogueOpen then
            player.anim:gotoFrame(2)
        else
            movePlayer(dt)
        end
        player.anim:update(dt)

        cam:lookAt(player.x, player.y)
        local w, h = love.graphics.getDimensions()
        cam.x = clampAxis(cam.x, w / 2, map.width * map.tilewidth)
        cam.y = clampAxis(cam.y, h / 2, map.height * map.tileheight)

        for _, npc in ipairs(npcs) do npc:update(dt) end

        if dialogueOpen then
            nearbyNPC, nearbyDoor = nil, nil
        else
            nearbyNPC = findNearbyNPC()
            nearbyDoor = not nearbyNPC and findNearbyDoor() or nil
        end

        if toast.text then
            toast.timer = toast.timer - dt
            if toast.timer <= 0 then toast.text = nil end
        end

        narrator:update(dt)
    end

    ---------------------------------------------------------------------
    -- Interaction
    ---------------------------------------------------------------------

    local function talkTo(npc)
        local id = npc.building
        local status = Progress.status(id)
        local wasReady = status == "ready"

        if status == "locked" then
            npc.script = npc.scripts.locked
        elseif status == "done" then
            npc.script = npc.scripts.done
        else
            npc.script = npc.scripts.brief
        end

        narrator:startScript(npc, function()
            if wasReady and Progress.brief(id) then
                showToast(Progress.info[id].title .. " unlocked!")
            end
        end)
    end

    local function doorMessage(building)
        local id = building.id
        local status = Progress.status(id)
        if status == "open" then return "Press E to enter" end
        if status == "done" then return "Press E to go again" end
        if status == "ready" then return "Locked - talk to " .. Progress.info[id].npc end
        return "Locked - finish the " .. Progress.info[Progress.previous(id)].title .. " first"
    end

    function campus:keypressed(key)
        if narrator:isOpen() then
            if key == "space" or key == "return" then
                narrator:onAction()
            elseif key == "up" then
                narrator:prevOption()
            elseif key == "down" then
                narrator:nextOption()
            end
        elseif key == "e" then
            if nearbyNPC then
                talkTo(nearbyNPC)
            elseif nearbyDoor and Progress.canEnter(nearbyDoor.id) then
                ctx.changeState(nearbyDoor.id)
            end
        end
    end

    ---------------------------------------------------------------------
    -- Drawing
    ---------------------------------------------------------------------

    local function drawIcon(kind, cx, y)
        local bob = math.sin(time * 4) * 3
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(icons, iconQuads[ICON[kind]], math.floor(cx - 18), math.floor(y + bob), 0, 3, 3)
    end

    -- Text on a dark pill, centred on cx (world coordinates).
    local function drawLabel(text, cx, y)
        local font = promptFont
        local textW = font:getWidth(text)
        local x = math.floor(cx - textW / 2)
        love.graphics.setFont(font)
        love.graphics.setColor(0, 0, 0, 0.75)
        love.graphics.rectangle("fill", x - 8, y - 4, textW + 16, font:getHeight() + 8, 6, 6)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.print(text, x, y)
    end

    local function drawHud()
        local width = love.graphics.getWidth()

        -- Objective banner
        local text = Progress.objective()
        love.graphics.setFont(hudFont)
        local bannerW = math.max(hudFont:getWidth(text) + 40, 320)
        local bannerX = (width - bannerW) / 2
        love.graphics.setColor(0, 0, 0, 0.7)
        love.graphics.rectangle("fill", bannerX, 10, bannerW, 52, 10, 10)
        love.graphics.setColor(GOLD)
        love.graphics.setFont(hudSmallFont)
        love.graphics.printf("OBJECTIVE", bannerX, 16, bannerW, "center")
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.setFont(hudFont)
        love.graphics.printf(text, bannerX, 34, bannerW, "center")

        -- Scorecard
        local cardW, cardX = 170, width - 180
        love.graphics.setColor(0, 0, 0, 0.7)
        love.graphics.rectangle("fill", cardX, 10, cardW, 22 + #Progress.order * 20, 10, 10)
        love.graphics.setFont(hudSmallFont)
        for i, id in ipairs(Progress.order) do
            local y = 20 + (i - 1) * 20
            local status = Progress.status(id)
            local value
            if status == "done" then
                local score = Progress.data[id].score
                value = Progress.grade(score) .. "  " .. score
                love.graphics.setColor(GOLD)
            elseif status == "locked" then
                value = "Locked"
                love.graphics.setColor(1, 1, 1, 0.45)
            else
                value = "--"
                love.graphics.setColor(1, 1, 1, 1)
            end
            love.graphics.print(Progress.info[id].short, cardX + 14, y)
            love.graphics.printf(value, cardX, y, cardW - 14, "right")
        end

        if toast.text then
            local alpha = math.min(1, toast.timer)
            love.graphics.setFont(hudFont)
            local toastW = hudFont:getWidth(toast.text) + 40
            love.graphics.setColor(0.98, 0.78, 0.2, 0.95 * alpha)
            love.graphics.rectangle("fill", (width - toastW) / 2, 74, toastW, 34, 8, 8)
            love.graphics.setColor(0.1, 0.1, 0.15, alpha)
            love.graphics.printf(toast.text, 0, 81, width, "center")
        end

        love.graphics.setFont(defaultFont)
        love.graphics.setColor(1, 1, 1, 1)
    end

    function campus:draw()
        cam:attach()
        love.graphics.setColor(1, 1, 1, 1)
        map:drawLayer(map.layers["Ground"])
        map:drawLayer(map.layers["Paths"])
        map:drawLayer(map.layers["Trees"])

        for _, id in ipairs(Progress.order) do
            local b = buildings[id]
            local quad = Progress.canEnter(id) and b.open or b.closed
            love.graphics.draw(b.image, quad, b.x, b.y, 0, b.scale, b.scale)
        end

        -- Characters, back to front.
        local drawables = {
            {
                y = player.y,
                draw = function()
                    love.graphics.setShader(Character.shader)
                    player.anim:draw(player.spriteSheet, player.x, player.y, nil, 3, nil, 6, 9)
                    love.graphics.setShader()
                end,
            },
        }
        for _, npc in ipairs(npcs) do
            table.insert(drawables, { y = npc.y, draw = function() npc:draw() end })
        end
        table.sort(drawables, function(a, b) return a.y < b.y end)
        for _, d in ipairs(drawables) do d.draw() end

        -- Tree canopies the player can walk behind.
        map:drawLayer(map.layers["Treetops"])

        -- Status icons over doors, and "!" over the NPC to talk to next.
        for _, id in ipairs(Progress.order) do
            local b = buildings[id]
            local status = Progress.status(id)
            local doorX = b.door.x + b.door.w / 2
            if status == "locked" or status == "ready" then
                drawIcon("lock", doorX, b.door.y - 110)
            elseif status == "done" then
                drawIcon("check", doorX, b.door.y - 110)
            end
        end
        for _, npc in ipairs(npcs) do
            if Progress.status(npc.building) == "ready" and not npc.isTalking and npc ~= nearbyNPC then
                drawIcon("alert", npc.x, npc.y - 72)
            end
        end

        if nearbyNPC then
            drawLabel("Press E to talk", nearbyNPC.x, nearbyNPC.y - 98)
        elseif nearbyDoor then
            drawLabel(doorMessage(nearbyDoor), nearbyDoor.door.x + nearbyDoor.door.w / 2, nearbyDoor.door.y + 70)
        end
        cam:detach()

        love.graphics.setFont(defaultFont)
        love.graphics.print("x = " .. math.floor(player.x) .. " y = " .. math.floor(player.y), 10, 10)
        drawHud()

        -- Dialogue UI is drawn last so it sits on top of everything.
        narrator:draw()
    end

    return campus
end
