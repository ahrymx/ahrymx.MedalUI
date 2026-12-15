-- /mdlui questtrace: what talks to a quest giver, and who. While on, each
-- gossip and quest event (with the quests it lists), each error the game
-- shows, and every call that picks, hands in or closes (from this addon or
-- any other), with the file and line it came from. For a hand-in that fails
-- with "You don't meet the requirements for that quest": the calls just
-- before the error say who asked.
--
--   ns.npc.Trace()     on, or off
local _, ns = ...
ns.npc = ns.npc or {}

local P = "|cffe0b84aMedalUI|r quest"
local on, hooked, start = false, false, 0
local events

local function Stamp()
    return string.format("%.2f", (GetTime and GetTime() or 0) - start)
end

local function Say(...)
    if on then print(P, Stamp(), ...) end
end

-- the call's maker: the first line of the stack outside this file
local function Caller()
    if not debugstack then return "?" end
    for line in (debugstack(2, 8, 0) or ""):gmatch("[^\n]+") do
        if not line:find("npc/trace.lua", 1, true) and not line:find("[C]", 1, true) then
            return (line:gsub("^.-Interface/AddOns/", ""):gsub("^%[string \"@?", ""):gsub("\"%]", ""))
        end
    end
    return "?"
end

local function Args(...)
    local out = {}
    for i = 1, select("#", ...) do out[#out + 1] = tostring((select(i, ...))) end
    return table.concat(out, ", ")
end

-- the quests a gossip lists: id, complete or not
local function Listed()
    local G = C_GossipInfo
    if not G then return "" end
    local out = {}
    for _, q in ipairs(G.GetActiveQuests and G.GetActiveQuests() or {}) do
        out[#out + 1] = "active " .. tostring(q.questID) .. (q.isComplete and " done" or " not done")
    end
    for _, q in ipairs(G.GetAvailableQuests and G.GetAvailableQuests() or {}) do
        out[#out + 1] = "offered " .. tostring(q.questID)
    end
    return table.concat(out, "; ")
end

-- what a hand-in rests on, as the client sees it: the quest's id, whether
-- the log calls it complete, the reward choices, each item it takes (held
-- against needed) and the money it takes
local function Ready()
    local out = {}
    local id = GetQuestID and GetQuestID()
    out[#out + 1] = "id=" .. tostring(id)
    if id and C_QuestLog and C_QuestLog.IsComplete then
        out[#out + 1] = "log complete=" .. tostring(C_QuestLog.IsComplete(id))
    end
    if IsQuestCompletable then out[#out + 1] = "completable=" .. tostring(IsQuestCompletable()) end
    if GetNumQuestChoices then out[#out + 1] = "choices=" .. tostring(GetNumQuestChoices()) end
    for i = 1, GetNumQuestItems and GetNumQuestItems() or 0 do
        local name, _, need = GetQuestItemInfo("required", i)
        local have = name and GetItemCount and GetItemCount(name) or "?"
        out[#out + 1] = tostring(name) .. " " .. tostring(have) .. "/" .. tostring(need)
    end
    local money = GetQuestMoneyToGet and GetQuestMoneyToGet() or 0
    if money > 0 then out[#out + 1] = "money " .. tostring(GetMoney and GetMoney()) .. "/" .. money end
    return table.concat(out, " ")
end

local WATCH = {
    GOSSIP_SHOW = Listed, GOSSIP_CLOSED = false, QUEST_GREETING = false, QUEST_DETAIL = false,
    QUEST_PROGRESS = Ready, QUEST_COMPLETE = Ready, QUEST_FINISHED = false, QUEST_TURNED_IN = false,
    QUEST_ACCEPTED = false,
    UI_ERROR_MESSAGE = false,
}

local CALLS = {
    { "C_GossipInfo", { "SelectActiveQuest", "SelectAvailableQuest", "SelectOption", "CloseGossip" } },
    { nil, { "SelectActiveQuest", "SelectAvailableQuest", "AcceptQuest", "DeclineQuest", "CompleteQuest",
        "GetQuestReward", "CloseQuest", "AcknowledgeAutoAcceptQuest" } },
}

local function Hook()
    if hooked or not hooksecurefunc then return end
    hooked = true
    for _, set in ipairs(CALLS) do
        local t = set[1] and _G[set[1]] or _G
        if t then
            for _, name in ipairs(set[2]) do
                if type(t[name]) == "function" then
                    local label = (set[1] and set[1] .. "." or "") .. name
                    local hand = name == "CompleteQuest" or name == "GetQuestReward"
                    hooksecurefunc(t, name, function(...)
                        if not on then return end
                        local call = label .. "(" .. Args(...) .. ")"
                        Say(call, "from", Caller(), hand and Ready() or "")
                    end)
                end
            end
        end
    end
    -- the game's own frames shown or hidden, and by what
    for _, frame in ipairs({ "GossipFrame", "QuestFrame" }) do
        local f = _G[frame]
        if f then
            for _, m in ipairs({ "Show", "Hide" }) do
                hooksecurefunc(f, m, function()
                    if on then Say(frame .. ":" .. m, "from", Caller()) end
                end)
            end
        end
    end
    events = CreateFrame("Frame")
    for e in pairs(WATCH) do events:RegisterEvent(e) end
    events:SetScript("OnEvent", function(_, e, ...)
        if not on then return end
        local more = WATCH[e] and WATCH[e]() or ""
        Say(e, Args(...), more)
    end)
end

function ns.npc.Trace()
    on = not on
    print(P .. " trace " .. (on and "on: hand in the quests that fail, then /mdlui questtrace again" or "off"))
    if not on then return end
    start = GetTime and GetTime() or 0
    Hook()
end
