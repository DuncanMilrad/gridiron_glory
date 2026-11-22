-- Player appearance: the option lists, the player's current choices, a
-- palette-swap shader that recolours the QB sprite, and a pixel-art portrait
-- drawn on the character creation screen.
local Character = {}

local function rgb(r, g, b) return { r / 255, g / 255, b / 255 } end
local function shade(c, f) return { c[1] * f, c[2] * f, c[3] * f } end
local function mix(a, b, t)
    return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end

Character.options = {
    skin = {
        { name = "White",     color = rgb(255, 222, 190) },
        { name = "Light",     color = rgb(236, 188, 150) },
        { name = "Tan",       color = rgb(205, 150, 110) },
        { name = "Brown",     color = rgb(160, 108, 72) },
        { name = "Deep",      color = rgb(118, 76, 48) },
        { name = "Ebony",     color = rgb(78, 50, 34) },
    },
    hairStyle = {
        { name = "Bald" }, { name = "Buzz Cut" }, { name = "Short" },
        { name = "Afro" }, { name = "Mohawk" }, { name = "Long" },
    },
    hairColor = {
        { name = "Black",      color = rgb(32, 26, 26) },
        { name = "Dark Brown", color = rgb(72, 46, 30) },
        { name = "Brown",      color = rgb(122, 80, 46) },
        { name = "Red",        color = rgb(150, 62, 36) },
        { name = "Blonde",     color = rgb(228, 192, 112) },
        { name = "Grey",       color = rgb(170, 170, 176) },
    },
    eyeColor = {
        { name = "Brown", color = rgb(110, 66, 34) },
        { name = "Hazel", color = rgb(140, 110, 50) },
        { name = "Green", color = rgb(60, 130, 70) },
        { name = "Blue",  color = rgb(60, 110, 200) },
        { name = "Grey",  color = rgb(120, 130, 140) },
    },
    jersey = {
        { name = "Navy",   color = rgb(30, 58, 95) },
        { name = "Red",    color = rgb(165, 32, 38) },
        { name = "Green",  color = rgb(30, 104, 54) },
        { name = "Purple", color = rgb(84, 42, 124) },
        { name = "Orange", color = rgb(222, 112, 30) },
        { name = "Royal",  color = rgb(40, 82, 184) },
        { name = "Teal",   color = rgb(20, 122, 132) },
        { name = "Black",  color = rgb(36, 36, 42) },
    },
    helmet = {
        { name = "Silver", color = rgb(210, 210, 215) },
        { name = "White",  color = rgb(242, 242, 242) },
        { name = "Gold",   color = rgb(212, 172, 64) },
        { name = "Black",  color = rgb(52, 52, 58) },
        { name = "Navy",   color = rgb(30, 58, 95) },
        { name = "Red",    color = rgb(165, 32, 38) },
    },
}

-- Rows shown on the creation screen, in order.
Character.fields = {
    { key = "name",      label = "Name",          kind = "text" },
    { key = "skin",      label = "Skin Tone" },
    { key = "hairStyle", label = "Hair Style" },
    { key = "hairColor", label = "Hair Color" },
    { key = "eyeColor",  label = "Eye Color" },
    { key = "jersey",    label = "Jersey Color" },
    { key = "helmet",    label = "Helmet Color" },
    { key = "number",    label = "Jersey Number", kind = "number" },
}

Character.NAME_MAX = 16

-- The player's committed appearance. `created` unlocks the rest of the menu.
Character.data = {
    created = false,
    name = "",
    skin = 3, hairStyle = 3, hairColor = 1, eyeColor = 1,
    jersey = 1, helmet = 1, number = 12,
}

function Character.copy(data)
    local out = {}
    for k, v in pairs(data) do out[k] = v end
    return out
end

function Character.option(data, key)
    return Character.options[key][data[key]]
end

-- Text shown for a field's current value.
function Character.valueText(data, field)
    if field.kind == "text" then return data.name end
    if field.kind == "number" then return "#" .. data.number end
    return Character.option(data, field.key).name
end

-- Step a list/number field forwards or backwards, wrapping around.
function Character.cycle(data, field, dir)
    if field.kind == "number" then
        data.number = (data.number + dir) % 100
    elseif field.kind ~= "text" then
        local count = #Character.options[field.key]
        data[field.key] = (data[field.key] - 1 + dir) % count + 1
    end
end

local RANDOM_NAMES = {
    "Jaylen Brooks", "Marcus Hale", "Dante Reed", "Tyler Voss", "Andre Mills",
    "Caleb Stone", "Isaiah Cole", "Mason Pike", "Darius King", "Owen Grady",
}

function Character.randomize(data)
    for key, list in pairs(Character.options) do
        data[key] = love.math.random(#list)
    end
    data.number = love.math.random(0, 99)
    if data.name == "" then
        data.name = RANDOM_NAMES[love.math.random(#RANDOM_NAMES)]
    end
end

---------------------------------------------------------------------------
-- Saving: one "key=value" line per field in the LÖVE save directory
---------------------------------------------------------------------------

Character.SAVE_FILE = "character.sav"

function Character.save()
    local lines = {}
    for _, field in ipairs(Character.fields) do
        table.insert(lines, field.key .. "=" .. tostring(Character.data[field.key]))
    end
    local ok, err = love.filesystem.write(Character.SAVE_FILE, table.concat(lines, "\n") .. "\n")
    if not ok then
        print("Could not save character: " .. tostring(err))
    end
    return ok
end

-- Load the saved character, if any. Values that are missing or no longer
-- valid (e.g. an option that was removed) fall back to the defaults.
function Character.loadSave()
    if not love.filesystem.getInfo(Character.SAVE_FILE) then return false end
    local contents = love.filesystem.read(Character.SAVE_FILE)
    if not contents then return false end

    local saved = {}
    for key, value in contents:gmatch("([%w_]+)=([^\n]*)") do
        saved[key] = value
    end

    local name = (saved.name or ""):match("^%s*(.-)%s*$")
    if name == "" then return false end

    local data = Character.copy(Character.data)
    data.name = name:sub(1, Character.NAME_MAX)
    for key, list in pairs(Character.options) do
        local index = tonumber(saved[key])
        if index and index == math.floor(index) and index >= 1 and index <= #list then
            data[key] = index
        end
    end
    local number = tonumber(saved.number)
    if number and number == math.floor(number) and number >= 0 and number <= 99 then
        data.number = number
    end

    data.created = true
    Character.data = data
    return true
end

---------------------------------------------------------------------------
-- Palette-swap shader for sprites/qb-sheet.png
---------------------------------------------------------------------------

-- Exact colours in the QB sheet that get replaced.
local SOURCE_COLORS = {
    rgb(205, 150, 110), -- skin
    rgb(30, 58, 95),    -- jersey
    rgb(20, 40, 70),    -- jersey shadow
    rgb(210, 210, 215), -- helmet
    rgb(160, 160, 168), -- helmet shadow
}

local SHADER_CODE = [[
extern vec3 srcColors[5];
extern vec3 dstColors[5];

vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec4 px = Texel(tex, tc);
    vec3 orig = px.rgb;
    for (int i = 0; i < 5; i++) {
        if (distance(orig, srcColors[i]) < 0.01) {
            px.rgb = dstColors[i];
        }
    }
    return px * color;
}
]]

function Character.load()
    Character.shader = love.graphics.newShader(SHADER_CODE)
    Character.shader:send("srcColors", unpack(SOURCE_COLORS))
    Character.loadSave()
    Character.applyShader(Character.data)
end

-- Point the shader at a set of appearance choices.
function Character.applyShader(data)
    local jersey = Character.option(data, "jersey").color
    local helmet = Character.option(data, "helmet").color
    Character.shader:send("dstColors",
        Character.option(data, "skin").color,
        jersey,
        shade(jersey, 0.68),
        helmet,
        shade(helmet, 0.77)
    )
end

---------------------------------------------------------------------------
-- Portrait: a 20x20 grid of chunky pixels
---------------------------------------------------------------------------

local OUTLINE = rgb(24, 20, 37)
local WHITE = { 1, 1, 1 }

local DIGITS = {
    ["0"] = { "111", "101", "101", "101", "111" },
    ["1"] = { "010", "110", "010", "010", "111" },
    ["2"] = { "111", "001", "111", "100", "111" },
    ["3"] = { "111", "001", "111", "001", "111" },
    ["4"] = { "101", "101", "111", "001", "001" },
    ["5"] = { "111", "100", "111", "001", "111" },
    ["6"] = { "111", "100", "111", "101", "111" },
    ["7"] = { "111", "001", "010", "010", "010" },
    ["8"] = { "111", "101", "111", "101", "111" },
    ["9"] = { "111", "101", "111", "001", "111" },
}

local function addHair(fill, style, hair, skin)
    local fuzz = mix(hair, skin, 0.45)
    if style == 2 then -- Buzz Cut
        fill(6, 3, 13, 3, fuzz)
        fill(5, 4, 14, 4, fuzz)
    elseif style == 3 then -- Short
        fill(6, 2, 13, 2, hair)
        fill(5, 3, 14, 4, hair)
        fill(6, 5, 8, 5, hair)
        fill(5, 5, 5, 6, hair)
        fill(14, 5, 14, 6, hair)
    elseif style == 4 then -- Afro
        fill(6, 0, 13, 0, hair)
        fill(4, 1, 15, 1, hair)
        fill(3, 2, 16, 4, hair)
        fill(3, 5, 5, 6, hair)
        fill(14, 5, 16, 6, hair)
        fill(3, 7, 3, 8, hair)
        fill(16, 7, 16, 8, hair)
    elseif style == 5 then -- Mohawk
        fill(6, 3, 7, 3, fuzz)
        fill(12, 3, 13, 3, fuzz)
        fill(5, 4, 7, 4, fuzz)
        fill(12, 4, 14, 4, fuzz)
        fill(9, 0, 10, 1, hair)
        fill(8, 2, 11, 4, hair)
    elseif style == 6 then -- Long
        fill(6, 2, 13, 2, hair)
        fill(4, 3, 15, 4, hair)
        fill(6, 5, 7, 5, hair)
        fill(12, 5, 13, 5, hair)
        fill(4, 5, 5, 14, hair)
        fill(14, 5, 15, 14, hair)
    end
end

-- Draw the portrait with its top-left at (x, y); each grid pixel is `cell`
-- screen pixels. The portrait is 20 * cell square.
function Character.drawPortrait(data, x, y, cell)
    local skin = Character.option(data, "skin").color
    local hair = Character.option(data, "hairColor").color
    local eyes = Character.option(data, "eyeColor").color
    local jersey = Character.option(data, "jersey").color
    local style = data.hairStyle

    local cells = {}
    local tag = "body"
    local function fill(x1, y1, x2, y2, color)
        for cy = y1, y2 do
            for cx = x1, x2 do
                cells[cy * 32 + cx] = { cx, cy, color, tag }
            end
        end
    end

    -- Shoulders and jersey
    fill(2, 15, 17, 15, jersey)
    fill(1, 16, 18, 19, jersey)
    fill(7, 15, 12, 15, shade(jersey, 0.65))
    -- Neck (V collar)
    fill(8, 13, 11, 14, shade(skin, 0.85))
    fill(9, 15, 10, 15, shade(skin, 0.85))
    -- Head and ears
    fill(6, 3, 13, 3, skin)
    fill(5, 4, 14, 12, skin)
    fill(6, 13, 13, 13, skin)
    fill(4, 7, 4, 9, skin)
    fill(15, 7, 15, 9, skin)

    tag = "hair"
    addHair(fill, style, hair, skin)

    -- Darken hair cells that sit on top of skin so the hairline reads
    -- even when hair and skin colours are close.
    for _, c in pairs(cells) do
        local below = cells[(c[2] + 1) * 32 + c[1]]
        if c[4] == "hair" and below and below[4] ~= "hair" then
            c[3] = shade(c[3], 0.7)
        end
    end

    love.graphics.setScissor(x, y, cell * 20, cell * 20)

    -- Outline pass: every filled cell casts a 1-cell dark border.
    love.graphics.setColor(OUTLINE)
    for _, c in pairs(cells) do
        love.graphics.rectangle("fill", x + (c[1] - 1) * cell, y + (c[2] - 1) * cell, cell * 3, cell * 3)
    end

    -- Fill pass
    for _, c in pairs(cells) do
        love.graphics.setColor(c[3])
        love.graphics.rectangle("fill", x + c[1] * cell, y + c[2] * cell, cell, cell)
    end

    local function px(cx, cy, color)
        love.graphics.setColor(color)
        love.graphics.rectangle("fill", x + cx * cell, y + cy * cell, cell, cell)
    end

    -- Face
    local brow = style == 1 and shade(skin, 0.6) or hair
    px(7, 7, brow); px(8, 7, brow); px(11, 7, brow); px(12, 7, brow)
    px(7, 8, WHITE); px(8, 8, eyes); px(11, 8, eyes); px(12, 8, WHITE)
    px(9, 10, shade(skin, 0.78)); px(10, 10, shade(skin, 0.78))
    local mouth = { skin[1] * 0.7, skin[2] * 0.42, skin[3] * 0.42 }
    for cx = 8, 11 do px(cx, 11, mouth) end

    -- Jersey number in half-size pixels, centred on the chest
    local text = tostring(data.number)
    local half = cell / 2
    local textW = (#text * 4 - 1) * half
    local nx = x + 10 * cell - textW / 2
    local ny = y + 16.25 * cell
    love.graphics.setColor(WHITE)
    for i = 1, #text do
        local glyph = DIGITS[text:sub(i, i)]
        for gy, row in ipairs(glyph) do
            for gx = 1, 3 do
                if row:sub(gx, gx) == "1" then
                    love.graphics.rectangle("fill",
                        nx + ((i - 1) * 4 + gx - 1) * half, ny + (gy - 1) * half, half, half)
                end
            end
        end
    end

    love.graphics.setScissor()
    love.graphics.setColor(1, 1, 1, 1)
end

return Character
