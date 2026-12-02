-- A quest's objectives, heard (2026-12-02, the user's): a sound as one
-- counts up, a fuller one as one is done while others are left, the
-- fullest as all are done. MedalUI's own (art/sounds/gen_sounds.py: a
-- harp's, stepping up in notes and length; bells and chimes to choose
-- instead, sounds.lua), on the channel questSoundChannel names. Options:
-- Settings > Shared > Sound Effects.
--
-- Each quest in the log, as last read: how much of each objective is done
-- and whether it is done. A read after the log changes compares; the most
-- of the three any quest reached sounds, once. The first read after
-- entering the world only learns (the log's counts come in late), a quest
-- new to the log has none to compare with, and one whose objectives
-- changed in number (its data arriving) is learnt again: none of those
-- sound. A count going down (an item thrown away) is silent too.
local _, ns = ...

local SETTLE = 4                        -- seconds after entering the world: learning only
local QUIET = 0.4                       -- seconds: changes closer than this sound once (a fuller one aside)
local WAIT = 0.15                       -- the log's updates come in bursts: read after them

local PROGRESS, OBJECTIVE, COMPLETE = 1, 2, 3
local WHICH = { "questProgress", "questObjective", "questComplete" }

local seen = {}                         -- quest id -> { have = { n... }, done = n, complete }
local since = math.huge                 -- when the world was entered (GetTime)
local played, last = -math.huge, 0     -- the last sound's time and step
local pending = false

local function Now() return GetTime and GetTime() or 0 end
local function Plain(v) return v ~= nil and not ns.IsSecret(v) end

-- an objective's count: the game's own, else "3/10" in its words
local function Have(o)
    if Plain(o.numFulfilled) and type(o.numFulfilled) == "number" then return o.numFulfilled end
    local text = Plain(o.text) and type(o.text) == "string" and o.text or ""
    local have = text:match("(%d+)%s*/%s*%d+")
    if have then return tonumber(have) end
    return o.finished and 1 or 0
end

-- every quest in the log now
local function Read()
    local out = {}
    if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries) then return out end
    for index = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(index)
        local id = info and not info.isHeader and info.questID
        if Plain(id) and id and id > 0 then
            local q = { have = {}, done = 0 }
            for _, o in ipairs(C_QuestLog.GetQuestObjectives(id) or {}) do
                q.have[#q.have + 1] = Have(o)
                if o.finished and not ns.IsSecret(o.finished) then q.done = q.done + 1 end
            end
            local complete = C_QuestLog.IsComplete and C_QuestLog.IsComplete(id)
            q.complete = Plain(complete) and complete and true or false
            out[id] = q
        end
    end
    return out
end

-- how far a quest went since the read before: 0 not at all, else
-- PROGRESS, OBJECTIVE or COMPLETE
local function Step(was, now)
    if not was or #was.have ~= #now.have or #now.have == 0 then return 0 end
    if now.complete and not was.complete then return COMPLETE end
    if now.done > was.done then return now.complete and COMPLETE or OBJECTIVE end
    for i, n in ipairs(now.have) do
        if n > (was.have[i] or 0) then return PROGRESS end
    end
    return 0
end

-- the most any quest went: what sounds
local function Compare()
    local now = Read()
    local most = 0
    for id, q in pairs(now) do
        local step = Step(seen[id], q)
        if step > most then most = step end
    end
    seen = now
    return most
end

local function Play(step)
    if step < OBJECTIVE and not ns.db.questSoundProgress then return end
    -- (a fuller one right after a smaller still sounds)
    local t = Now()
    if t - played < QUIET and step <= last then return end
    played, last = t, step
    ns.PlaySound(WHICH[step])
end

local function Check()
    pending = false
    local step = Compare()
    if step == 0 or Now() - since < SETTLE or not ns.db.questSound then return end
    Play(step)
end

local function Soon()
    if pending then return end
    pending = true
    if C_Timer and C_Timer.After then C_Timer.After(WAIT, Check) else Check() end
end

ns.questSounds = { Read = Read, Step = Step, Check = Check, Seen = function() return seen end,
    PROGRESS = PROGRESS, OBJECTIVE = OBJECTIVE, COMPLETE = COMPLETE }

ns.On("PLAYER_ENTERING_WORLD", function()
    since = Now()
    seen = Read()
end)
for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_WATCH_UPDATE", "UNIT_QUEST_LOG_CHANGED" }) do
    ns.On(e, function(_, unit)
        if e == "UNIT_QUEST_LOG_CHANGED" and unit ~= "player" then return end
        Soon()
    end)
end
