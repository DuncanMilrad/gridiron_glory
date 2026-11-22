-- Character creation screen. Edits a draft copy of Character.data; "Done"
-- commits it and unlocks the main menu, "Back" (or Escape) discards it.
local utf8 = require 'utf8'
local Character = require 'character'

local BUTTONS = { "Randomize", "Done", "Back" }
local GOLD = { 0.98, 0.78, 0.2 }
local DIRECTIONS = { "down", "left", "up", "right" }

-- ctx.changeState(name, ...) and ctx.drawBackground() come from main.lua.
return function(ctx)
    local creator = {}
    local fields = Character.fields
    local buttonRow = #fields + 1

    function creator:enter()
        self.draft = Character.copy(Character.data)
        self.selected = 1
        self.buttonIndex = 2
        self.time = 0
        self.message = nil
        self.hits = {}

        -- Walking preview of the in-game sprite, one animation per facing.
        self.anims = {}
        for row, dir in ipairs(DIRECTIONS) do
            self.anims[dir] = anim8.newAnimation(player.grid('1-4', row), 0.2)
        end

        Character.applyShader(self.draft)
        love.keyboard.setKeyRepeat(true)
    end

    function creator:leave()
        love.keyboard.setKeyRepeat(false)
        Character.applyShader(Character.data)
    end

    function creator:update(dt)
        self.time = self.time + dt
        for _, anim in pairs(self.anims) do anim:update(dt) end
    end

    local function cycleSelected(self, dir)
        local field = fields[self.selected]
        if field then
            Character.cycle(self.draft, field, dir)
            Character.applyShader(self.draft)
        end
    end

    function creator:activate(index)
        local label = BUTTONS[index]
        if label == "Randomize" then
            Character.randomize(self.draft)
            Character.applyShader(self.draft)
            self.message = nil
        elseif label == "Done" then
            local name = self.draft.name:match("^%s*(.-)%s*$")
            if name == "" then
                self.message = "Enter a name first"
                self.selected = 1
                return
            end
            self.draft.name = name
            self.draft.created = true
            Character.data = Character.copy(self.draft)
            Character.save()
            ctx.changeState("menu", "created")
        else
            ctx.changeState("menu")
        end
    end

    function creator:escape()
        ctx.changeState("menu")
    end

    function creator:keypressed(key)
        if key == "up" then
            self.selected = (self.selected - 2) % buttonRow + 1
        elseif key == "down" or key == "tab" then
            self.selected = self.selected % buttonRow + 1
        elseif key == "left" or key == "right" then
            local dir = key == "left" and -1 or 1
            if self.selected == buttonRow then
                self.buttonIndex = (self.buttonIndex - 1 + dir) % #BUTTONS + 1
            else
                cycleSelected(self, dir)
            end
        elseif key == "backspace" and fields[self.selected] and fields[self.selected].kind == "text" then
            local name = self.draft.name
            local offset = utf8.offset(name, -1)
            if offset then self.draft.name = name:sub(1, offset - 1) end
        elseif key == "return" or key == "kpenter" then
            if self.selected == buttonRow then
                self:activate(self.buttonIndex)
            else
                self.selected = self.selected + 1
            end
        end
    end

    function creator:textinput(text)
        local field = fields[self.selected]
        if field and field.kind == "text" and utf8.len(self.draft.name) < Character.NAME_MAX then
            self.draft.name = self.draft.name .. text
            self.message = nil
        end
    end

    -- Mouse: hit regions are rebuilt every draw; later entries win.
    local function addHit(self, x, y, w, h, onHover, onClick)
        table.insert(self.hits, { x = x, y = y, w = w, h = h, hover = onHover, click = onClick })
    end

    local function hitAt(self, mx, my)
        for i = #self.hits, 1, -1 do
            local h = self.hits[i]
            if mx >= h.x and mx <= h.x + h.w and my >= h.y and my <= h.y + h.h then
                return h
            end
        end
    end

    function creator:mousemoved(mx, my)
        local hit = hitAt(self, mx, my)
        if hit and hit.hover then hit.hover() end
    end

    function creator:mousepressed(mx, my, button)
        if button ~= 1 then return end
        local hit = hitAt(self, mx, my)
        if hit and hit.click then hit.click() end
    end

    local function drawBox(x, y, w, h, selected)
        love.graphics.setColor(0, 0, 0, selected and 0.75 or 0.55)
        love.graphics.rectangle("fill", x, y, w, h, 8, 8)
        if selected then
            love.graphics.setColor(GOLD)
            love.graphics.setLineWidth(2)
            love.graphics.rectangle("line", x, y, w, h, 8, 8)
            love.graphics.setLineWidth(1)
        end
    end

    function creator:draw()
        local width, height = ctx.drawBackground()
        local previousFont = love.graphics.getFont()
        self.hits = {}

        love.graphics.setColor(GOLD)
        love.graphics.setFont(creatorTitleFont)
        love.graphics.printf("CREATE YOUR PLAYER", 0, 24, width, "center")

        -- Left column: option rows
        local listX, listY = 40, 96
        local listW = math.min(width * 0.52, 500)
        local rowH, rowGap = 40, 6
        local valueX = listX + listW * 0.42
        local valueW = listX + listW - valueX
        love.graphics.setFont(creatorFont)

        for i, field in ipairs(fields) do
            local y = listY + (i - 1) * (rowH + rowGap)
            local selected = self.selected == i
            drawBox(listX, y, listW, rowH, selected)
            local textY = y + (rowH - creatorFont:getHeight()) / 2

            love.graphics.setColor(1, 1, 1, selected and 1 or 0.8)
            love.graphics.print(field.label, listX + 16, textY)

            if field.kind == "text" then
                local name = self.draft.name
                local caret = selected and (self.time % 1 < 0.5) and "_" or ""
                if name == "" and not selected then
                    love.graphics.setColor(1, 1, 1, 0.4)
                    love.graphics.print("Type a name...", valueX, textY)
                else
                    love.graphics.setColor(1, 1, 1, 1)
                    love.graphics.print(name .. caret, valueX, textY)
                end
            else
                love.graphics.setColor(selected and GOLD or { 1, 1, 1, 0.6 })
                love.graphics.print("<", valueX, textY)
                love.graphics.print(">", valueX + valueW - 26, textY)
                love.graphics.setColor(1, 1, 1, 1)
                love.graphics.printf(Character.valueText(self.draft, field), valueX + 16, textY, valueW - 52, "center")
            end

            addHit(self, listX, y, listW, rowH, function() self.selected = i end)
            if field.kind ~= "text" then
                local arrowW = 36
                addHit(self, valueX - 10, y, arrowW, rowH,
                    function() self.selected = i end,
                    function() self.selected = i; cycleSelected(self, -1) end)
                addHit(self, valueX + valueW - arrowW, y, arrowW, rowH,
                    function() self.selected = i end,
                    function() self.selected = i; cycleSelected(self, 1) end)
            end
        end

        -- Button row
        local buttonsY = listY + #fields * (rowH + rowGap) + 12
        local gap = 12
        local buttonW = (listW - gap * (#BUTTONS - 1)) / #BUTTONS
        for j, label in ipairs(BUTTONS) do
            local bx = listX + (j - 1) * (buttonW + gap)
            local focused = self.selected == buttonRow and self.buttonIndex == j
            if focused then
                love.graphics.setColor(GOLD)
                love.graphics.rectangle("fill", bx, buttonsY, buttonW, rowH + 4, 8, 8)
                love.graphics.setColor(0.1, 0.1, 0.15, 1)
            else
                drawBox(bx, buttonsY, buttonW, rowH + 4, false)
                love.graphics.setColor(1, 1, 1, 0.9)
            end
            love.graphics.printf(label, bx, buttonsY + (rowH + 4 - creatorFont:getHeight()) / 2, buttonW, "center")
            addHit(self, bx, buttonsY, buttonW, rowH + 4,
                function() self.selected = buttonRow; self.buttonIndex = j end,
                function() self:activate(j) end)
        end

        if self.message then
            love.graphics.setColor(1, 0.45, 0.4, 1)
            love.graphics.printf(self.message, listX, buttonsY + rowH + 14, listW, "center")
        end

        -- Right column: portrait + in-game sprite preview
        local panelX = listX + listW + 32
        local panelW = math.min(width - panelX - 40, 340)
        local panelH = math.min(height - listY - 60, 470)
        love.graphics.setColor(0, 0, 0, 0.6)
        love.graphics.rectangle("fill", panelX, listY, panelW, panelH, 12, 12)

        local cell = math.max(4, math.floor(math.min(panelW - 60, panelH * 0.5) / 20))
        local portraitX = panelX + (panelW - cell * 20) / 2
        local portraitY = listY + 20
        love.graphics.setColor(0.16, 0.18, 0.28, 1)
        love.graphics.rectangle("fill", portraitX, portraitY, cell * 20, cell * 20)
        Character.drawPortrait(self.draft, portraitX, portraitY, cell)

        local nameY = portraitY + cell * 20 + 10
        local shownName = self.draft.name ~= "" and self.draft.name or "Unnamed"
        love.graphics.setColor(GOLD)
        love.graphics.printf("#" .. self.draft.number .. "  " .. shownName, panelX, nameY, panelW, "center")

        -- In-game look, turning to show each side
        local facing = DIRECTIONS[math.floor(self.time / 2) % 4 + 1]
        local spriteTop = nameY + creatorFont:getHeight() + 6
        local spaceLeft = listY + panelH - spriteTop - 12
        if spaceLeft >= 18 * 3 then
            local spriteScale = math.min(8, math.floor(spaceLeft / 18))
            local spriteY = spriteTop + (spaceLeft - 18 * spriteScale) / 2
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.setShader(Character.shader)
            self.anims[facing]:draw(player.spriteSheet,
                panelX + panelW / 2 - 6 * spriteScale, spriteY, 0, spriteScale, spriteScale)
            love.graphics.setShader()
        end

        love.graphics.setFont(creatorHintFont)
        love.graphics.setColor(1, 1, 1, 0.7)
        love.graphics.printf("Up/Down: select    Left/Right: change    Enter: confirm    Esc: back",
            0, height - 32, width, "center")

        love.graphics.setFont(previousFont)
        love.graphics.setColor(1, 1, 1, 1)
    end

    return creator
end
