-- Campus progression: the three events must be done in order. Each one is
-- locked until the previous event is finished, then its NPC has to brief
-- the player before the door opens.
local Progress = {}

Progress.order = { "combine", "press", "training" }

Progress.info = {
    combine  = { title = "Combine Building", short = "Combine",  npc = "Scout Daniels" },
    press    = { title = "Press Room",       short = "Press",    npc = "Morgan Tate" },
    training = { title = "Training Field",   short = "Throwing", npc = "Coach Reyes" },
}

function Progress.reset()
    Progress.data = {}
    for _, id in ipairs(Progress.order) do
        Progress.data[id] = { briefed = false, completed = false, score = nil }
    end
end

function Progress.previous(id)
    for i, other in ipairs(Progress.order) do
        if other == id then return Progress.order[i - 1] end
    end
end

-- "locked": an earlier event is unfinished.
-- "ready":  unlocked, but the NPC hasn't briefed the player yet.
-- "open":   briefed, door is open.
-- "done":   finished (can be replayed for a better score).
function Progress.status(id)
    local previous = Progress.previous(id)
    if previous and not Progress.data[previous].completed then return "locked" end
    if Progress.data[id].completed then return "done" end
    if Progress.data[id].briefed then return "open" end
    return "ready"
end

function Progress.canEnter(id)
    local status = Progress.status(id)
    return status == "open" or status == "done"
end

function Progress.brief(id)
    if Progress.status(id) == "ready" then
        Progress.data[id].briefed = true
        return true
    end
    return false
end

-- Record a finished event. Replays keep the best score.
function Progress.complete(id, score)
    local entry = Progress.data[id]
    entry.completed = true
    entry.briefed = true
    entry.score = math.max(entry.score or 0, math.floor(score + 0.5))
end

-- The first unfinished event, or nil when everything is done.
function Progress.current()
    for _, id in ipairs(Progress.order) do
        if not Progress.data[id].completed then return id end
    end
end

function Progress.objective()
    local id = Progress.current()
    if not id then return "All events complete" end
    local info = Progress.info[id]
    if Progress.status(id) == "ready" then
        return "Talk to " .. info.npc .. " outside the " .. info.title
    end
    return "Head into the " .. info.title
end

-- Average of the three event scores (unfinished events count as 0).
function Progress.overall()
    local total = 0
    for _, id in ipairs(Progress.order) do
        total = total + (Progress.data[id].score or 0)
    end
    return total / #Progress.order
end

function Progress.grade(score)
    if score >= 95 then return "A+" end
    if score >= 88 then return "A" end
    if score >= 80 then return "B+" end
    if score >= 72 then return "B" end
    if score >= 62 then return "C+" end
    if score >= 52 then return "C" end
    if score >= 40 then return "D" end
    return "F"
end

-- Turn the overall score into a draft slot: 100 is the first overall pick,
-- and every 12 points lost drops the player a round.
function Progress.draft()
    local lost = 100 - Progress.overall()
    local round = math.max(1, math.min(7, math.floor(lost / 12) + 1))
    local within
    if round == 7 then
        within = math.min(0.999, (lost - 72) / 28)
    else
        within = (lost % 12) / 12
    end
    return { round = round, pick = 1 + math.floor(within * 32), grade = Progress.grade(Progress.overall()) }
end

Progress.reset()

return Progress
