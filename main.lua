-- test comment from Frank
local Character = require 'character'
local Progress = require 'progress'
local states = {}
local currentState
local menuPulseTime = 0
local menuGameFont
local nflTeams = {
    "Arizona Cardinals",
    "Atlanta Falcons",
    "Baltimore Ravens",
    "Buffalo Bills",
    "Carolina Panthers",
    "Chicago Bears",
    "Cincinnati Bengals",
    "Cleveland Browns",
    "Dallas Cowboys",
    "Denver Broncos",
    "Detroit Lions",
    "Green Bay Packers",
    "Houston Texans",
    "Indianapolis Colts",
    "Jacksonville Jaguars",
    "Kansas City Chiefs",
    "Las Vegas Raiders",
    "Los Angeles Chargers",
    "Los Angeles Rams",
    "Miami Dolphins",
    "Minnesota Vikings",
    "New England Patriots",
    "New Orleans Saints",
    "New York Giants",
    "New York Jets",
    "Philadelphia Eagles",
    "Pittsburgh Steelers",
    "San Francisco 49ers",
    "Seattle Seahawks",
    "Tampa Bay Buccaneers",
    "Tennessee Titans",
    "Washington Commanders",
}
local draftTeam
local draftRound = 1
local draftPick = 1
local draftGrade = "A+"

local function changeState(name, ...)
    local nextState = assert(states[name], "Unknown game state: ".. name)

    if currentState and currentState.leave then
        currentState:leave()
    end

    currentState = nextState
    if currentState.enter then
        currentState:enter(...)
    end
end

local function drawStadiumBackground()
    local width, height = love.graphics.getDimensions()
    local imageWidth, imageHeight = menuBackground:getDimensions()
    local scale = math.max(width / imageWidth, height / imageHeight)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(
        menuBackground,
        (width - imageWidth * scale) / 2,
        (height - imageHeight * scale) / 2,
        0,
        scale,
        scale
    )
    love.graphics.setColor(0, 0, 0, 0.25)
    love.graphics.rectangle("fill", 0, 0, width, height)
    return width, height
end

-- Draw an image centred on (cx, cy), scaled to fit inside maxW x maxH.
-- Returns the drawn width and height.
local function drawImageFit(image, cx, cy, maxW, maxH)
    local imageWidth, imageHeight = image:getDimensions()
    local scale = math.min(maxW / imageWidth, maxH / imageHeight)
    local drawW, drawH = imageWidth * scale, imageHeight * scale
    love.graphics.draw(image, cx - drawW / 2, cy - drawH / 2, 0, scale, scale)
    return drawW, drawH
end

states.create = require('character_creator')({
    changeState = changeState,
    drawBackground = drawStadiumBackground,
})

-- Main menu buttons. Only "Create Character" works until a character exists.
local menuButtons = {
    {
        label = function() return Character.data.created and "Edit Character" or "Create Character" end,
        alwaysEnabled = true,
        action = function() changeState("create") end,
    },
    {
        label = function() return "Start Game" end,
        action = function() changeState("game") end,
    },
    {
        label = function() return "Quit" end,
        action = function() love.event.quit() end,
    },
}

local function menuButtonEnabled(button)
    return button.alwaysEnabled or Character.data.created
end

-- Screen rectangle for menu button i.
local function menuButtonRect(i)
    local width, height = love.graphics.getDimensions()
    local buttonW, buttonH, gap = 320, 48, 14
    local x = (width - buttonW) / 2
    local y = height * 0.52 + (i - 1) * (buttonH + gap)
    return x, y, buttonW, buttonH
end

local function menuButtonAt(mx, my)
    for i in ipairs(menuButtons) do
        local x, y, w, h = menuButtonRect(i)
        if mx >= x and mx <= x + w and my >= y and my <= y + h then
            return i
        end
    end
end

states.menu = {
    enter = function(self)
        -- Land on Start Game once a character exists, otherwise on Create.
        self.selected = Character.data.created and 2 or 1
    end,

    update = function(self, dt)
        menuPulseTime = menuPulseTime + dt
    end,

    moveSelection = function(self, dir)
        local i = self.selected
        repeat
            i = (i - 1 + dir) % #menuButtons + 1
        until menuButtonEnabled(menuButtons[i])
        self.selected = i
    end,

    keypressed = function(self, key)
        if key == "up" then
            self:moveSelection(-1)
        elseif key == "down" or key == "tab" then
            self:moveSelection(1)
        elseif key == "return" or key == "kpenter" or key == "space" then
            menuButtons[self.selected].action()
        end
    end,

    mousemoved = function(self, mx, my)
        local i = menuButtonAt(mx, my)
        if i and menuButtonEnabled(menuButtons[i]) then
            self.selected = i
        end
    end,

    mousepressed = function(self, mx, my, button)
        local i = menuButtonAt(mx, my)
        if button == 1 and i and menuButtonEnabled(menuButtons[i]) then
            menuButtons[i].action()
        end
    end,

    draw = function(self)
        local width, height = drawStadiumBackground()

        -- Logo gently bobs up and down above the buttons.
        local bob = math.sin(menuPulseTime * 1.5) * 4
        love.graphics.setColor(1, 1, 1, 1)
        drawImageFit(logoLarge, width / 2, height * 0.26 + bob, width * 0.8, height * 0.32)

        love.graphics.setFont(menuButtonFont)
        local textOffset = (48 - menuButtonFont:getHeight()) / 2
        for i, button in ipairs(menuButtons) do
            local x, y, w, h = menuButtonRect(i)
            local enabled = menuButtonEnabled(button)

            if not enabled then
                love.graphics.setColor(0.18, 0.18, 0.2, 0.75)
                love.graphics.rectangle("fill", x, y, w, h, 10, 10)
                love.graphics.setColor(1, 1, 1, 0.3)
            elseif i == self.selected then
                local pulse = 0.85 + 0.15 * math.sin(menuPulseTime * 4)
                love.graphics.setColor(0.98 * pulse, 0.78 * pulse, 0.2, 1)
                love.graphics.rectangle("fill", x, y, w, h, 10, 10)
                love.graphics.setColor(0.1, 0.1, 0.15, 1)
            else
                love.graphics.setColor(0, 0, 0, 0.6)
                love.graphics.rectangle("fill", x, y, w, h, 10, 10)
                love.graphics.setColor(1, 1, 1, 0.8)
                love.graphics.rectangle("line", x, y, w, h, 10, 10)
                love.graphics.setColor(1, 1, 1, 1)
            end
            love.graphics.printf(button.label(), x, y + textOffset, w, "center")
        end

        local _, lastY, _, lastH = menuButtonRect(#menuButtons)
        love.graphics.setFont(menuHintFont)
        if Character.data.created then
            love.graphics.setColor(1, 1, 1, 0.85)
            love.graphics.printf("Playing as " .. Character.data.name .. "  #" .. Character.data.number,
                0, lastY + lastH + 16, width, "center")
        else
            love.graphics.setColor(1, 1, 1, 0.6)
            love.graphics.printf("Create a character to unlock the game",
                0, lastY + lastH + 16, width, "center")
        end

        love.graphics.setFont(menuGameFont)
        love.graphics.setColor(1, 1, 1, 1)
    end
}

-- Called by a minigame when the player finishes it. The Training Field is
-- the last event, so finishing it sends the player to the draft.
local function finishEvent(id, score)
    Progress.complete(id, score)
    if id == "training" then
        local draft = Progress.draft()
        draftTeam = nflTeams[love.math.random(#nflTeams)]
        draftRound, draftPick, draftGrade = draft.round, draft.pick, draft.grade
        changeState("gameover")
    else
        changeState("game", { completed = id })
    end
end

local stateContext = {
    changeState = changeState,
    drawBackground = drawStadiumBackground,
    finish = finishEvent,
}

-- The campus hub, plus one state per building.
local campus = require('campus')(stateContext)
states.game = campus
states.combine = require('minigames/combine')(stateContext)
states.press = require('minigames/press')(stateContext)
states.training = require('minigames/throwing')(stateContext)

local function resetGame()
    menuPulseTime = 0
    Progress.reset()
    campus:reset()
end

states.gameover = {
    keypressed = function(self, key)
        if key == "space" then
            resetGame()
            changeState("menu")
        end
    end,

    draw = function(self)
        local width, height = drawStadiumBackground()
        local panelWidth = math.min(width * 0.8, 760)
        local panelHeight = math.min(height * 0.58, 360)
        local panelX = (width - panelWidth) / 2
        local panelY = (height - panelHeight) / 2

        -- Logo sits in the space above the results panel.
        local logoSpace = panelY - 20
        if logoSpace > 40 then
            love.graphics.setColor(1, 1, 1, 1)
            drawImageFit(logoLarge, width / 2, panelY / 2, panelWidth, logoSpace)
        end

        love.graphics.setColor(0, 0, 0, 0.7)
        love.graphics.rectangle("fill", panelX, panelY, panelWidth, panelHeight, 14, 14)

        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.setFont(gameOverTitleFont)
        love.graphics.printf("GAME OVER", panelX, panelY + panelHeight * 0.16, panelWidth, "center")
        love.graphics.setFont(gameOverResultFont)
        love.graphics.printf(
            "The " .. draftTeam .. " selected " .. Character.data.name .. "!",
            panelX + 20,
            panelY + panelHeight * 0.52,
            panelWidth - 40,
            "center"
        )
        love.graphics.setFont(gameOverDetailFont)
        love.graphics.printf(
            "Round " .. draftRound .. " - Pick " .. draftPick .. "     Draft grade: " .. draftGrade,
            panelX,
            panelY + panelHeight * 0.72,
            panelWidth,
            "center"
        )
        love.graphics.setFont(gameOverPromptFont)
        love.graphics.printf(
            "Press Escape to leave the game\nPress Space to restart",
            panelX,
            panelY + panelHeight * 0.8,
            panelWidth,
            "center"
        )
        love.graphics.setFont(menuGameFont)
        love.graphics.setColor(1, 1, 1, 1)
    end
}

function love.load()
    love.window.setTitle("Gridiron Glory")

    camera = require 'libraries/camera'
    NPC = require 'libraries/npc'
    anim8 = require 'libraries/anim8'
    sti = require 'libraries/sti'
    narrator = require 'libraries/narrator'

    cam = camera()

    love.graphics.setDefaultFilter("nearest", "nearest")
    menuGameFont = love.graphics.getFont()
    menuBackground = love.graphics.newImage('sprites/menu-background.png')
    logoLarge = love.graphics.newImage('sprites/logo-transparent.png')
    menuButtonFont = love.graphics.newFont(24)
    menuHintFont = love.graphics.newFont(16)
    creatorTitleFont = love.graphics.newFont(34)
    creatorFont = love.graphics.newFont(20)
    creatorHintFont = love.graphics.newFont(15)
    gameOverTitleFont = love.graphics.newFont(52)
    gameOverResultFont = love.graphics.newFont(30)
    gameOverDetailFont = love.graphics.newFont(24)
    gameOverPromptFont = love.graphics.newFont(18)
    hudFont = love.graphics.newFont(17)
    hudSmallFont = love.graphics.newFont(13)

    player = {}
    player.x = 60
    player.y = 320
    player.speed = 200
    player.spriteSheet = love.graphics.newImage('sprites/qb-sheet.png')
    player.grid = anim8.newGrid( 12, 18, player.spriteSheet:getWidth(), player.spriteSheet:getHeight() )

    player.animations = {}
    player.animations.down = anim8.newAnimation( player.grid('1-4', 1), 0.2 )
    player.animations.left = anim8.newAnimation( player.grid('1-4', 2), 0.2 )
    player.animations.right = anim8.newAnimation( player.grid('1-4', 3), 0.2 )
    player.animations.up = anim8.newAnimation( player.grid('1-4', 4), 0.2 )

    player.anim = player.animations.left

    -- Palette-swap shader that dresses the QB sprite in the player's choices.
    Character.load()

    -- Narrator: ink + talkies wrapper. See narrator.lua.
    narrator:init()

    -- Font for the floating prompts above NPCs and doors.
    promptFont = love.graphics.newFont(14)

    -- Campus map, buildings and the NPCs standing outside them.
    campus:load()

    changeState("menu")
end

function love.update(dt)
    if currentState and currentState.update then
        currentState:update(dt)
    end
end

function love.draw()
    if currentState and currentState.draw then
        currentState:draw()
    end
end

function love.keypressed(key)
    if key == "escape" then
        -- Screens like character creation use Escape for "back".
        if currentState and currentState.escape then
            currentState:escape()
        else
            love.event.quit()
        end
        return
    end

    if currentState and currentState.keypressed then
        currentState:keypressed(key)
    end
end

function love.textinput(text)
    if currentState and currentState.textinput then
        currentState:textinput(text)
    end
end

function love.mousemoved(x, y)
    if currentState and currentState.mousemoved then
        currentState:mousemoved(x, y)
    end
end

function love.mousepressed(x, y, button)
    if currentState and currentState.mousepressed then
        currentState:mousepressed(x, y, button)
    end
end
