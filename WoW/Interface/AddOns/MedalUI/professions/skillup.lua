-- A sound as a profession's skill rises (2026-11-30, the user's), MedalUI's
-- own (art/sounds/gen_sounds.py: two small bells, a step up), on the
-- channel skillUpSoundChannel names. Options: Settings > Shared > Sound
-- Effects.
--
-- Each profession's rank, by its name, as last read (GetProfessions: the
-- two primaries and the secondaries); a rank above the one before plays it.
-- The first read only learns them, and a profession newly learned has no
-- rank before, so neither sounds; nor does training (it raises the most,
-- not the rank). Several rising at once (a batch made) sound once.
local _, ns = ...

local SOUND = "skill-up.ogg"
local QUIET = 0.5                       -- seconds: risings closer than this sound once

local ranks                             -- name -> rank; nil until the first read
local played = -math.huge

-- the ranks now; true when one is above the one read before
local function Read()
    if not (GetProfessions and GetProfessionInfo) then return false end
    local now, up = {}, false
    local list = { GetProfessions() }
    for i = 1, 6 do
        local index = list[i]
        if index then
            local name, _, rank = GetProfessionInfo(index)
            if name and type(rank) == "number" and not ns.IsSecret(name) and not ns.IsSecret(rank) then
                now[name] = rank
                if ranks and ranks[name] and rank > ranks[name] then up = true end
            end
        end
    end
    ranks = now
    return up
end

local function Play()
    local t = GetTime and GetTime() or 0
    if t - played < QUIET or not PlaySoundFile then return end
    played = t
    PlaySoundFile(ns.media .. "sounds\\" .. SOUND, ns.db.skillUpSoundChannel or "Master")
end

ns.skillUp = { Read = Read, Play = Play, Ranks = function() return ranks end }

ns.On("PLAYER_LOGIN", Read)
ns.On("SKILL_LINES_CHANGED", function()
    if Read() and ns.db.skillUpSound then Play() end
end)
