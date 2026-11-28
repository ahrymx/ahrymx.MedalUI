-- Quests to take, on the world map (2026-11-28): a "!" at each place a
-- quest you can take now is given, read from QuestieDB at run time (as the
-- Zone tab's Guide reads it: quests/guide.lua). Its options are on
-- Extensions > QuestieDB.
--
-- A quest is shown when you can take it now: not done, not in your log, the
-- quests before it done, none that shuts it out done or held, your race and
-- class (the Guide's G.Offered), and your level at least its required one.
-- Left out unless their options say otherwise: the low-level ones (grey to
-- you), and the repeatable ones (drawn in blue). Never shown: the ones that
-- need a trade or a standing, as in the Guide.
--
-- Each giver's place has one marker; its quests are listed in its tooltip.
-- A click puts the waypoint there (ns.waypoint.Point). A marker is drawn on
-- the map its giver stands on (QuestieDB's area, as the game's map), not on
-- the maps above it.
--
-- Questie draws quests to take on the map itself. While it is loaded with
-- its own turned on, these step aside, unless mapQuestsWithQuestie.
--
-- The map's canvas holds the markers through a data provider of our own
-- (the game's MapCanvasDataProviderMixin); its markers are our own frames,
-- placed as the game's own pins are (MapCanvasPinMixin's sums), a size on
-- the screen whatever the zoom.
local _, ns = ...
local Tr = ns.L

local A = {}
ns.mapQuests = A

local ICON = "Interface\\GossipFrame\\AvailableQuestIcon"
local DAILY = "Interface\\GossipFrame\\DailyQuestIcon"
local LEVEL = 3000          -- over the map's own pins' levels

local G = ns.questGuide

local function Try(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
end
local function Num(v) return type(v) == "number" and v or 0 end
local function List(v) return type(v) == "table" and v or {} end

-- --------------------------------------------------------------- the index
-- Every quest QuestieDB knows a giver for, by the map the giver stands on:
-- map -> { [place key] = { x, y, name, ids = { id, ... } } }. Built once,
-- the first time a map is shown; QuestieDB's places do not move.
local byMap
local function Get(t, id, key)
    if not (t and t.Get) then return nil end
    return (Try(t.Get, id, key))
end

local function Index()
    if byMap then return byMap end
    local db = G.DB and G.DB()
    if not db then return nil end
    byMap = {}
    local function Place(id, t, who)
        local name = Get(t, who, "name")
        for area, list in pairs(List(Get(t, who, "spawns"))) do
            local map = type(area) == "number" and G.AreaMap(area)
            if map then
                local places = byMap[map] or {}
                byMap[map] = places
                for _, p in ipairs(List(list)) do
                    local x, y = type(p) == "table" and p[1], type(p) == "table" and p[2]
                    if type(x) == "number" and type(y) == "number" and x >= 0 and y >= 0 then
                        local key = ("%.1f:%.1f"):format(x, y)
                        local at = places[key]
                        if not at then
                            at = { x = x, y = y, name = name, ids = {} }
                            places[key] = at
                        end
                        at.ids[#at.ids + 1] = id
                    end
                end
            end
        end
    end
    for _, id in ipairs(List(Try(db.quests.GetAllIds))) do
        -- (not one needing a trade or a standing: as the Guide)
        if not Get(db.quests, id, "requiredSkill") and not Get(db.quests, id, "requiredMinRep") then
            local by = List(Get(db.quests, id, "startedBy"))
            for _, npc in ipairs(List(by[1])) do Place(id, db.npcs, npc) end
            for _, obj in ipairs(List(by[2])) do Place(id, db.objects, obj) end
        end
    end
    return byMap
end

-- ---------------------------------------------------------- what is shown
-- Questie's own quests to take on the map: on while it is loaded with them
local function QuestieShows()
    local Q = _G.Questie
    local db = type(Q) == "table" and type(Q.db) == "table" and Q.db
    local profile = db and type(db.profile) == "table" and db.profile
    return profile and profile.enableAvailable and true or false
end
A.QuestieShows = QuestieShows

-- Whether the markers are drawn at all, now.
function A.On()
    if not (ns.db and ns.db.mapQuests) then return false end
    if not (G.Ready and G.Ready()) then return false end
    return ns.db.mapQuestsWithQuestie or not QuestieShows()
end

-- the levels below yours a quest is grey (trivial) at: the game's own
local function GreyBelow()
    local range = Try(_G.UnitQuestTrivialLevelRange, "player") or Try(_G.GetQuestGreenRange, "player")
    return type(range) == "number" and range or 5
end

-- The quests at one place you can take now: { { id, title, level, daily } },
-- lowest first; empty when none.
local function Takeable(ids, level, held, grey)
    local db, out = G.DB(), {}
    for _, id in ipairs(ids) do
        local q = Num(Get(db.quests, id, "questLevel"))
        local need = Num(Get(db.quests, id, "requiredLevel"))
        local daily = Num(Get(db.quests, id, "specialFlags")) % 2 == 1
        if need <= level and (ns.db.mapQuestsRepeatable or not daily)
            and (ns.db.mapQuestsTrivial or q <= 0 or q >= level - grey)
            and G.Offered(id, held) then
            out[#out + 1] = { id = id, level = q, daily = daily,
                title = ns.questChains.Title(id) or ("#" .. id) }
        end
    end
    table.sort(out, function(a, b)
        if a.level ~= b.level then return a.level < b.level end
        return a.id < b.id
    end)
    return out
end

-- The places on a map with quests to take: { { x, y, name, quests } }.
function A.Places(map)
    local index = A.On() and Index()
    local places = index and index[map]
    if not places then return {} end
    local level = UnitLevel and UnitLevel("player")
    if type(level) ~= "number" or ns.IsSecret(level) then return {} end
    local held = {}
    for _, q in ipairs(ns.questSource.Log()) do held[q.id] = true end
    local grey, out = GreyBelow(), {}
    for _, at in pairs(places) do
        local quests = Takeable(at.ids, level, held, grey)
        if #quests > 0 then out[#out + 1] = { x = at.x, y = at.y, name = at.name, quests = quests } end
    end
    table.sort(out, function(a, b) if a.y ~= b.y then return a.y < b.y end return a.x < b.x end)
    return out
end

-- --------------------------------------------------------------- markers
local provider
local pins, used = {}, 0

local function Color(level)
    local c = level > 0 and Try(_G.GetQuestDifficultyColor, level)
    if type(c) == "table" and c.r then return { c.r, c.g, c.b } end
    return ns.colors.text
end

local function Tip(pin)
    local at = pin.at
    if not at then return end
    local spec = { title = at.name or Tr["Quests to take"], color = ns.gold.light }
    for _, q in ipairs(at.quests) do
        local text = q.level > 0 and ("[%d] %s"):format(q.level, q.title) or q.title
        if q.daily then text = text .. "  " .. Tr["(repeatable)"] end
        spec[#spec + 1] = { "body", text, Color(q.level) }
    end
    spec[#spec + 1] = { "key", "left", nil, Tr["Waypoint"] }
    ns.Tip(pin, "ANCHOR_RIGHT", spec)
end

local function Pin(canvas)
    used = used + 1
    local pin = pins[used]
    if not pin then
        pin = CreateFrame("Button", nil, canvas)
        pin.icon = pin:CreateTexture(nil, "ARTWORK")
        pin.icon:SetAllPoints()
        pin:SetScript("OnEnter", Tip)
        pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
        pin:SetScript("OnClick", function(self)
            local at = self.at
            if at and self.map and ns.waypoint.Point then ns.waypoint.Point(self.map, at.x, at.y) end
        end)
        pins[used] = pin
    end
    pin:SetParent(canvas)
    return pin
end

-- each marker at its place, a size on the screen at any zoom
local function Lay()
    local map = provider and provider:GetMap()
    if not map then return end
    local canvas = map:GetCanvas()
    local zoom = map.GetCanvasScale and map:GetCanvasScale() or 1
    if not zoom or zoom <= 0 then zoom = 1 end
    local scale = 1 / zoom
    local size = ns.db.mapQuestsSize or 18
    local w, h = canvas:GetWidth(), canvas:GetHeight()
    for i = 1, used do
        local pin = pins[i]
        pin:SetScale(scale)
        pin:SetSize(size, size)
        pin:ClearAllPoints()
        pin:SetPoint("CENTER", canvas, "TOPLEFT", w * pin.at.x / 100 / scale, -h * pin.at.y / 100 / scale)
    end
end

local function Clear()
    for i = 1, #pins do
        pins[i]:Hide()
        pins[i].at = nil
    end
    used = 0
end

local function Refresh()
    if not provider then return end
    Clear()
    local map = provider:GetMap()
    local id = map and map:GetMapID()
    if not id then return end
    local canvas = map:GetCanvas()
    for _, at in ipairs(A.Places(id)) do
        local pin = Pin(canvas)
        pin.at, pin.map = at, id
        local daily = true
        for _, q in ipairs(at.quests) do if not q.daily then daily = false break end end
        pin.icon:SetTexture(daily and DAILY or ICON)
        pin:SetFrameLevel(canvas:GetFrameLevel() + LEVEL)
        pin:Show()
    end
    Lay()
end
A.Refresh = Refresh
function A.Pins() return pins, used end     -- (the harness's way in)

-- The provider on the world map, once both are there.
local function Attach()
    if provider then return true end
    local frame = _G.WorldMapFrame
    if not (frame and frame.AddDataProvider and _G.MapCanvasDataProviderMixin and CreateFromMixins) then
        return false
    end
    provider = CreateFromMixins(_G.MapCanvasDataProviderMixin)
    provider.RefreshAllData = function() Refresh() end
    provider.RemoveAllData = function() Clear() end
    provider.OnCanvasScaleChanged = function() Lay() end
    frame:AddDataProvider(provider)
    return true
end
A.Attach = Attach

-- again while the map is open: the log, a level, a quest handed in; once
-- for a burst (the log's update comes many at a time)
local soon = false
local function Again()
    local frame = _G.WorldMapFrame
    if not (provider and frame and frame:IsShown()) or soon then return end
    if not (C_Timer and C_Timer.After) then return Refresh() end
    soon = true
    C_Timer.After(0.2, function()
        soon = false
        if frame:IsShown() then Refresh() end
    end)
end
for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "PLAYER_LEVEL_UP" }) do ns.On(e, Again) end
for _, k in ipairs({ "mapQuests", "mapQuestsTrivial", "mapQuestsRepeatable", "mapQuestsWithQuestie" }) do
    ns.OnSetting(k, Again)
end
ns.OnSetting("mapQuestsSize", function() Lay() end)

-- (the world map is Blizzard_WorldMap's, loaded on demand on some clients)
ns.On("PLAYER_LOGIN", Attach)
ns.On("ADDON_LOADED", function(_, name)
    if name == "Blizzard_WorldMap" then Attach() end
end)
