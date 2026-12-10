-- MedalUI's sounds, each a choice of the player's (2026-11-30, the user's:
-- Settings > Shared > Sound Effects): MedalUI's own (art/sounds/
-- gen_sounds.py, media/sounds), the first of each its default, then the
-- sounds other addons share by LibSharedMedia, asked each time (they load
-- after us). A choice is kept as its file's name ("skill-up") or
-- "lsm:<name>"; one no longer there (its addon gone) plays the default.
--
-- Each sound: the setting holding its choice, the one holding its channel,
-- and its own files { name, label }.
local _, ns = ...
local Tr = ns.L

local SOUNDS = {
    skillUp = { key = "skillUpSoundFile", channel = "skillUpSoundChannel", own = {
        { "skill-up", Tr["Two bells"] },
        { "skill-up-harp", Tr["Harp"] },
        { "skill-up-anvil", Tr["Anvil"] } } },
    rollsOpen = { key = "rollsSoundOpenFile", channel = "rollsSoundChannel", own = {
        { "rolls-drop", Tr["Item dropped"] },
        { "rolls-coins", Tr["Coins"] },
        { "rolls-horn", Tr["Small horn"] } } },
    rollsTick = { key = "rollsSoundLateFile", channel = "rollsSoundChannel", own = {
        { "rolls-tick", Tr["Clock"] },
        { "rolls-woodblock", Tr["Wood block"] },
        { "rolls-pulse", Tr["Soft pulse"] } } },
    -- (2026-12-02, the user's) a quest's objectives: one counts up, one is
    -- done while others are left, all are done; the harp's first
    questProgress = { key = "questSoundProgressFile", channel = "questSoundChannel", own = {
        { "quest-progress", Tr["Harp"] },
        { "quest-progress-bells", Tr["Bells"] },
        { "quest-progress-chimes", Tr["Chimes"] } } },
    questObjective = { key = "questSoundObjectiveFile", channel = "questSoundChannel", own = {
        { "quest-objective", Tr["Harp"] },
        { "quest-objective-bells", Tr["Bells"] },
        { "quest-objective-chimes", Tr["Chimes"] } } },
    questComplete = { key = "questSoundCompleteFile", channel = "questSoundChannel", own = {
        { "quest-complete", Tr["Harp"] },
        { "quest-complete-bells", Tr["Bells"] },
        { "quest-complete-chimes", Tr["Chimes"] } } },
    -- (2026-12-07, the user's) the class resource: a point gained (short
    -- and quiet: heard often in a fight), and full (bars/power.lua)
    resourceGain = { key = "resourceSoundGainFile", channel = "resourceSoundChannel", own = {
        { "resource-gain", Tr["Glass"] },
        { "resource-gain-click", Tr["Click"] },
        { "resource-gain-bell", Tr["Small bell"] } } },
    resourceMax = { key = "resourceSoundMaxFile", channel = "resourceSoundChannel", own = {
        { "resource-max", Tr["Glass"] },
        { "resource-max-surge", Tr["Surge"] },
        { "resource-max-bell", Tr["Bells"] } } },
    -- (2026-12-07, the user's) and empty: full's notes falling; (2026-12-10,
    -- the user's pick B of /workspace/resource-empty-mockup.gif, "with a new
    -- sound effect that matches a sweep animation") the sweep's whoosh the
    -- default, timed to the light's first pass along the row
    resourceEmpty = { key = "resourceSoundEmptyFile", channel = "resourceSoundChannel", own = {
        { "resource-empty-sweep", Tr["Whoosh"] },
        { "resource-empty", Tr["Glass"] },
        { "resource-empty-fall", Tr["Fall"] },
        { "resource-empty-bell", Tr["Low bell"] } } },
}
ns.SOUNDS = SOUNDS

local function Shared()
    return LibStub and LibStub("LibSharedMedia-3.0", true)
end
local function Own(name) return ns.media .. "sounds\\" .. name .. ".ogg" end

-- a sound's choices: { key, label, path }, its own first, the shared after
function ns.Sounds(which)
    local s, out = SOUNDS[which], {}
    for _, o in ipairs(s.own) do table.insert(out, { o[1], o[2], Own(o[1]) }) end
    local lsm = Shared()
    if lsm then
        for _, name in ipairs(lsm:List("sound") or {}) do
            local path = lsm:Fetch("sound", name, true)
            if path and name ~= "None" then table.insert(out, { "lsm:" .. name, name, path }) end
        end
    end
    return out
end

-- the file a sound plays: its choice's, else (unknown, or its addon gone)
-- its default
function ns.SoundPath(which)
    local s = SOUNDS[which]
    local key = ns.db and ns.db[s.key]
    for _, o in ipairs(s.own) do
        if o[1] == key then return Own(o[1]) end
    end
    local name, lsm = type(key) == "string" and key:match("^lsm:(.+)$"), Shared()
    local path = name and lsm and lsm:Fetch("sound", name, true)
    return path or Own(s.own[1][1])
end

-- play a sound as chosen, on its channel
function ns.PlaySound(which)
    if not PlaySoundFile then return end
    PlaySoundFile(ns.SoundPath(which), ns.db[SOUNDS[which].channel] or "Master")
end
