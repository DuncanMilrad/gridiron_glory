function love.conf(t)
    t.identity = "gridiron_glory"   -- save folder name (character.sav lives here)
    t.window.title = "Gridiron Glory"
    t.window.width = 1024
    t.window.height = 640   -- map is 640px tall; keep this <= 640
    t.window.resizable = true
    -- t.window.fullscreen = true
end
