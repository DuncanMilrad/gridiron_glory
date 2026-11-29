-- Drawing helpers shared by the minigames.
local Progress = require 'progress'

local UI = {}

UI.GOLD = { 0.98, 0.78, 0.2 }
UI.GREEN = { 0.3, 0.8, 0.45 }
UI.RED = { 0.9, 0.35, 0.3 }
UI.DARK = { 0.1, 0.1, 0.15 }

-- Fonts are created the first time they're needed (after LÖVE has booted).
local fonts = {}
function UI.font(size)
    if not fonts[size] then fonts[size] = love.graphics.newFont(size) end
    return fonts[size]
end

function UI.panel(x, y, w, h, alpha)
    love.graphics.setColor(0, 0, 0, alpha or 0.7)
    love.graphics.rectangle("fill", x, y, w, h, 12, 12)
end

-- Title (and optional subtitle) across the top of the screen.
function UI.header(title, subtitle)
    local width = love.graphics.getWidth()
    love.graphics.setColor(UI.GOLD)
    love.graphics.setFont(UI.font(32))
    love.graphics.printf(title, 0, 18, width, "center")
    if subtitle then
        love.graphics.setColor(1, 1, 1, 0.85)
        love.graphics.setFont(UI.font(16))
        love.graphics.printf(subtitle, 0, 58, width, "center")
    end
end

-- Controls hint along the bottom of the screen.
function UI.hint(text)
    local width, height = love.graphics.getDimensions()
    love.graphics.setColor(1, 1, 1, 0.75)
    love.graphics.setFont(UI.font(15))
    love.graphics.printf(text, 0, height - 30, width, "center")
end

-- Horizontal meter filled to `fraction` (0..1).
function UI.bar(x, y, w, h, fraction, color)
    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle("fill", x, y, w, h, 4, 4)
    love.graphics.setColor(color or UI.GOLD)
    love.graphics.rectangle("fill", x + 2, y + 2, math.max(0, (w - 4) * math.min(1, fraction)), h - 4, 3, 3)
end

-- A keyboard key cap with a label; lit keys are gold.
function UI.key(label, cx, cy, lit, w)
    w = w or 64
    local h = 52
    love.graphics.setColor(lit and UI.GOLD or { 0.2, 0.22, 0.3 })
    love.graphics.rectangle("fill", cx - w / 2, cy - h / 2, w, h, 8, 8)
    love.graphics.setColor(1, 1, 1, lit and 1 or 0.4)
    love.graphics.rectangle("line", cx - w / 2, cy - h / 2, w, h, 8, 8)
    love.graphics.setColor(lit and UI.DARK or { 1, 1, 1, 0.6 })
    love.graphics.setFont(UI.font(16))
    love.graphics.printf(label, cx - w / 2, cy - 10, w, "center")
end

-- A solid arrow pointing up / down / left / right, centred on (cx, cy).
function UI.arrow(direction, cx, cy, size)
    local s = size / 2
    local points
    if direction == "up" then
        points = { cx, cy - s, cx + s, cy + s * 0.6, cx - s, cy + s * 0.6 }
    elseif direction == "down" then
        points = { cx, cy + s, cx + s, cy - s * 0.6, cx - s, cy - s * 0.6 }
    elseif direction == "left" then
        points = { cx - s, cy, cx + s * 0.6, cy - s, cx + s * 0.6, cy + s }
    else
        points = { cx + s, cy, cx - s * 0.6, cy - s, cx - s * 0.6, cy + s }
    end
    love.graphics.polygon("fill", points)
end

-- Instruction card shown before a drill or event starts.
function UI.card(title, lines, prompt)
    local width, height = love.graphics.getDimensions()
    local cardW = math.min(width - 80, 640)
    local cardH = 150 + #lines * 30
    local x, y = (width - cardW) / 2, (height - cardH) / 2
    UI.panel(x, y, cardW, cardH, 0.82)
    love.graphics.setColor(UI.GOLD)
    love.graphics.setFont(UI.font(30))
    love.graphics.printf(title, x, y + 24, cardW, "center")
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setFont(UI.font(18))
    for i, line in ipairs(lines) do
        love.graphics.printf(line, x + 24, y + 54 + i * 30, cardW - 48, "center")
    end
    love.graphics.setColor(UI.GOLD)
    love.graphics.setFont(UI.font(18))
    love.graphics.printf(prompt, x, y + cardH - 44, cardW, "center")
end

-- End-of-event results. rows = { { label, value }, ... }
function UI.results(title, rows, score, extra, prompt)
    local width, height = love.graphics.getDimensions()
    love.graphics.setColor(0, 0, 0, 0.55)
    love.graphics.rectangle("fill", 0, 0, width, height)

    local cardW = math.min(width - 80, 620)
    local cardH = 250 + #rows * 34 + (extra and 44 or 0)
    local x, y = (width - cardW) / 2, (height - cardH) / 2
    UI.panel(x, y, cardW, cardH, 0.88)

    love.graphics.setColor(UI.GOLD)
    love.graphics.setFont(UI.font(32))
    love.graphics.printf(title, x, y + 22, cardW, "center")

    love.graphics.setFont(UI.font(20))
    for i, row in ipairs(rows) do
        local rowY = y + 48 + i * 34
        love.graphics.setColor(1, 1, 1, 0.85)
        love.graphics.print(row[1], x + 50, rowY)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(row[2], x, rowY, cardW - 50, "right")
    end

    local gradeY = y + 96 + #rows * 34
    love.graphics.setColor(UI.GOLD)
    love.graphics.setFont(UI.font(56))
    love.graphics.printf(Progress.grade(score), x, gradeY, cardW, "center")
    love.graphics.setColor(1, 1, 1, 0.85)
    love.graphics.setFont(UI.font(16))
    love.graphics.printf("Score " .. math.floor(score + 0.5) .. " / 100", x, gradeY + 64, cardW, "center")

    if extra then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.setFont(UI.font(17))
        love.graphics.printf(extra, x + 30, gradeY + 94, cardW - 60, "center")
    end

    love.graphics.setColor(UI.GOLD)
    love.graphics.setFont(UI.font(17))
    love.graphics.printf(prompt, x, y + cardH - 38, cardW, "center")
end

-- Call at the end of a draw so later screens get default drawing state.
function UI.done(defaultFont)
    if defaultFont then love.graphics.setFont(defaultFont) end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setLineWidth(1)
end

return UI
