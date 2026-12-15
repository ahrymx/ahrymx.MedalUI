-- `luajit tools/harness.lua solo tweaks`: Overview > General > Blizzard
-- tweaks (tweaks.lua, its tab on the General page). The game's merchant,
-- quest and cvar calls faked here (the harness has none of them).
local env = ...
local ns = env.medalui
local T = ns.tweaks
local function fire(e, ...)
    for _, f in ipairs(env.events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
end
local calls = {}
local function log(s) calls[#calls + 1] = s end
local function took()
    local s = table.concat(calls, ",")
    calls = {}
    return s == "" and "-" or s
end

-- ------------------------------------------------------------ the page
ns.OpenOptions("general")
local page = ns.optionPages and ns.optionPages["general"]
local function shown()
    local out = {}
    for _, s in ipairs(page.sections) do
        if s.shown ~= false and s:IsShown() then out[#out + 1] = tostring(s.chipName or (s.group and s.group.title) or s.sheet) end
    end
    return table.concat(out, ", ")
end
print("tweaks page", "sheets=" .. table.concat(page.sheets or {}, ","), "sheet=" .. tostring(page.sheet),
    "tabs=" .. #(page.tabs or {}), "shown: " .. shown())
for _, b in ipairs(page.tabs or {}) do
    if b.sheet == "tweaks" then b.scripts.OnClick(b, "LeftButton") end
end
local keys = {}
for _, s in ipairs(page.sections) do
    if s.sheet == "tweaks" and s:IsShown() then
        for _, it in ipairs(s.group and s.group.items or {}) do keys[#keys + 1] = tostring(it.key) end
    end
end
print("tweaks page tab", "sheet=" .. tostring(page.sheet), "options=" .. table.concat(keys, ","))

-- ------------------------------------------------------------ merchants
local cost, money, guildLeft = 500, 1000, -1
CanMerchantRepair = function() return true end
GetRepairAllCost = function() return cost, cost > 0 end
GetMoney = function() return money end
RepairAllItems = function(guild) log(guild and "repair guild" or "repair own") end
IsInGuild = function() return true end
CanGuildBankRepair = function() return true end
GetGuildBankWithdrawMoney = function() return guildLeft end
local sellWas = ns.SellJunk
ns.SellJunk = function() log("sell") end
local function vendor(tag)
    fire("MERCHANT_SHOW")
    print("tweaks vendor " .. tag, took())
end
vendor("all off")
ns.SetOption("merchantAutoRepair", true)
vendor("repair")
ns.SetOption("tweakRepairGuild", true)
vendor("guild, unlimited")
guildLeft = 200
vendor("guild short")
money = 100
vendor("guild short, poor")
money, guildLeft = 1000, -1
ns.SetOption("tweakSellJunk", true)
ns.SetOption("merchantAutoRepair", false)
vendor("sell only")
ns.SellJunk = sellWas

-- ---------------------------------------------------- quests on Space
local choices, completable = 0, true
AcceptQuest = function() log("accept") end
CompleteQuest = function() log("complete") end
IsQuestCompletable = function() return completable end
GetNumQuestChoices = function() return choices end
GetQuestReward = function(n) log("reward " .. tostring(n)) end
local function space(tag)
    local o = env.overrides()
    if o.SPACE then T.space.scripts.OnClick(T.space, "LeftButton") end
    print("tweaks space " .. tag, "SPACE=" .. tostring(o.SPACE), took())
end
fire("QUEST_DETAIL")
space("off, detail")
ns.SetOption("tweakQuestSpace", true)
space("on, detail")
fire("QUEST_PROGRESS")
completable = false
space("progress, not done")
completable = true
space("progress, done")
fire("QUEST_COMPLETE")
space("complete, no choice")
choices = 1
space("complete, one")
choices = 3
space("complete, three")
fire("QUEST_FINISHED")
space("closed")
-- opened in combat: bound once it ends
env.combat(true)
fire("QUEST_DETAIL")
space("detail in combat")
env.combat(false)
fire("PLAYER_REGEN_ENABLED")
space("combat over")
fire("QUEST_FINISHED")
ns.SetOption("tweakQuestSpace", false)

-- ------------------------------------------------------------ camera
local cvars = { cameraDistanceMaxZoomFactor = "1.9" }
GetCVar = function(k) return cvars[k] end
SetCVar = function(k, v) cvars[k] = tostring(v) end
GetCVarDefault = function() return "1.9" end
ns.SetOption("tweakCameraFar", true)
local far = cvars.cameraDistanceMaxZoomFactor
ns.SetOption("tweakCameraFar", false)
print("tweaks camera", "on=" .. far, "off=" .. cvars.cameraDistanceMaxZoomFactor)

-- ------------------------------------------------------------ windows
local plain = CreateFrame("Frame", "CharacterFrame", UIParent)
local own = CreateFrame("Frame", "MailFrame", UIParent)
-- Forever's friends window, by its own name
local social = CreateFrame("Frame", "SocialUIFrame", UIParent)
own:SetScript("OnDragStart", function() end)
ns.SetOption("tweakDragWindows", true)
local moved = false
plain.StartMoving = function() moved = true end
plain.scripts.OnDragStart(plain)
print("tweaks windows", "character held=" .. tostring(T.held[plain] == true) .. " movable=" .. tostring(plain.movable)
    .. " moved=" .. tostring(moved), "mail (moves already) held=" .. tostring(T.held[own] == true),
    "friends (SocialUIFrame) held=" .. tostring(T.held[social] == true))
ns.SetOption("tweakDragWindows", false)
moved = false
plain.scripts.OnDragStart(plain)
print("tweaks windows off", "moved=" .. tostring(moved))
