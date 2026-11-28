-- Quests to take, on the world map (2026-11-28): a "!" at each place a
-- quest you can take now is given, read from QuestieDB at run time (as the
-- Zone tab's Guide reads it: quests/guide.lua). Its options are on
-- Extensions > QuestieDB.
--
-- A quest is shown when you can take it now: not done, not in your log, the
-- quests before it done, none that shuts it out done or held, your race and
-- class (the Guide's G.Offered), and your level at least its required one.
-- Its level by the game's own colours for it (2026-11-28, the user's: "show
-- only level suitable quests ... by default"; then "the game already sets
-- the ranges and minimum level requirement"):
--   green, yellow   shown: near your level
--   grey            shown while mapQuestsLevels is "all" (not by default)
--   orange, red     higher: shown while mapQuestsHigh ("a quest marker for
--                   high level quests that the player might consider
--                   picking up early"), its required level the limit as for
--                   any; its marker tinted by its colour, its line in the
--                   tooltip marked. A place's marker is tinted only when all
--                   its quests are higher.
-- (a quest of no level, one that scales to yours, is near.) The
-- repeatable ones (drawn in blue) as mapQuestsRepeatable. Never shown: the
-- ones that need a trade or a standing, as in the Guide.
--
-- Each giver's place has one marker; its quests are listed in its tooltip.
-- A click puts the waypoint there (ns.waypoint.Point). A marker is drawn on
-- the map its giver stands on (QuestieDB's area, as the game's map) and on
-- every map that holds that one (its zone, its continent), at its place
-- there. (2026-11-28, the user's) mapQuestsZones: "all", every zone's
-- (the default); "here", only those of the zone you are in (and the maps
-- inside it).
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
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return a, b, c, d end
end
local function Num(v) return type(v) == "number" and v or 0 end
local function List(v) return type(v) == "table" and v or {} end

-- --------------------------------------------------------------- the index
-- Every quest QuestieDB knows a giver for, by the map the giver stands on:
-- map -> { [place key] = { x, y, name, ids = { id, ... } } }. Built once,
-- the first time a map is shown; QuestieDB's places do not move. Built
-- again only when your faction changes (a Pandaren choosing one).
-- (2026-11-28, the user's: "show only the player's faction's quests") A
-- giver friendly only to the other faction (QuestieDB's friendlyToFaction
-- "A" or "H", as Questie's own filter) is left out; one friendly to both,
-- or neutral, or an object, stays. Its race and class are G.Offered's.
local byMap, builtFor
local OTHER = { Alliance = "H", Horde = "A" }
local function Faction()
    return (Try(_G.UnitFactionGroup, "player"))
end
local function Get(t, id, key)
    if not (t and t.Get) then return nil end
    return (Try(t.Get, id, key))
end

local function Index()
    local faction = Faction()
    if byMap and builtFor == faction then return byMap end
    local db = G.DB and G.DB()
    if not db then return nil end
    byMap, builtFor = {}, faction
    local other = OTHER[faction]
    local function Place(id, t, who)
        if other and t == db.npcs and Get(t, who, "friendlyToFaction") == other then return end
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

-- A quest's level against yours, as the game colours it: "grey", "near"
-- (green or yellow) or "high" (orange or red). The game's colour picked is
-- one of its QuestDifficultyColors; else its rule (orange from 3 over).
local function Difficulty(q, level, grey)
    local c, D = Try(_G.GetQuestDifficultyColor, q), _G.QuestDifficultyColors
    if type(c) == "table" and type(D) == "table" and D.trivial then
        if c == D.trivial then return "grey" end
        if c == D.verydifficult or c == D.impossible then return "high" end
        return "near"
    end
    if q < level - grey then return "grey" end
    return q - level >= 3 and "high" or "near"
end
A.Difficulty = Difficulty

-- whether a quest's level is shown (true; or "high": to take early)
local function Suits(q, level, grey)
    local kind = Difficulty(q, level, grey)
    if kind == "grey" then return ns.db.mapQuestsLevels == "all" end
    if kind == "high" then return ns.db.mapQuestsHigh and "high" or false end
    return true
end

-- The quests at one place you can take now: { { id, title, level, daily, high } },
-- lowest first; empty when none.
local function Takeable(ids, level, held, grey)
    local db, out = G.DB(), {}
    for _, id in ipairs(ids) do
        local q = Num(Get(db.quests, id, "questLevel"))
        local need = Num(Get(db.quests, id, "requiredLevel"))
        local daily = Num(Get(db.quests, id, "specialFlags")) % 2 == 1
        if need <= level and (ns.db.mapQuestsRepeatable or not daily)
            and G.Offered(id, held) then
            local suits = q <= 0 or Suits(q, level, grey)
            if suits then
                out[#out + 1] = { id = id, level = q, daily = daily, high = suits == "high",
                    title = ns.questChains.Title(id) or ("#" .. id) }
            end
        end
    end
    table.sort(out, function(a, b)
        if a.level ~= b.level then return a.level < b.level end
        return a.id < b.id
    end)
    return out
end

-- The places on a map with quests to take: { { x, y, name, quests } }.
-- whether map m is outer, or inside it (its parents, up the game's maps)
local inside = {}
local function Inside(m, outer)
    if m == outer then return true end
    local key = m .. ">" .. outer
    if inside[key] == nil then
        local at, seen = m, 0
        inside[key] = false
        while at and at > 0 and seen < 10 do
            local info = C_Map and C_Map.GetMapInfo and Try(C_Map.GetMapInfo, at)
            at = info and info.parentMapID
            if at == outer then inside[key] = true break end
            seen = seen + 1
        end
    end
    return inside[key]
end
A.Inside = Inside

-- map m's span on outer, as fractions: left, right, top, bottom
local rects = {}
local function Rect(m, outer)
    if m == outer then return 0, 1, 0, 1 end
    local key = m .. ">" .. outer
    if rects[key] == nil then
        local l, r, t, b
        if C_Map and C_Map.GetMapRectOnMap then l, r, t, b = Try(C_Map.GetMapRectOnMap, m, outer) end
        rects[key] = type(l) == "number" and type(b) == "number" and { l, r, t, b } or false
    end
    local rc = rects[key]
    if rc then return rc[1], rc[2], rc[3], rc[4] end
end

-- the map you are in
local function Here()
    local m = C_Map and C_Map.GetBestMapForUnit and Try(C_Map.GetBestMapForUnit, "player")
    return type(m) == "number" and not ns.IsSecret(m) and m or nil
end

-- The places on a map, and on the maps inside it, with quests to take:
-- { { x, y (on the giver's map), map (the giver's), px, py (on this one),
-- name, quests } }.
function A.Places(map)
    local index = A.On() and Index()
    if not index then return {} end
    local level = UnitLevel and UnitLevel("player")
    if type(level) ~= "number" or ns.IsSecret(level) then return {} end
    local here = ns.db.mapQuestsZones == "here" and Here()
    if ns.db.mapQuestsZones == "here" and not here then return {} end
    local held = {}
    for _, q in ipairs(ns.questSource.Log()) do held[q.id] = true end
    local grey, out = GreyBelow(), {}
    for m, places in pairs(index) do
        local l, r, t, b
        if Inside(m, map) and (not here or Inside(m, here)) then l, r, t, b = Rect(m, map) end
        if l then
            for _, at in pairs(places) do
                local quests = Takeable(at.ids, level, held, grey)
                if #quests > 0 then
                    out[#out + 1] = { x = at.x, y = at.y, map = m, name = at.name, quests = quests,
                        px = l + (r - l) * at.x / 100, py = t + (b - t) * at.y / 100 }
                end
            end
        end
    end
    table.sort(out, function(a, b) if a.py ~= b.py then return a.py < b.py end return a.px < b.px end)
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
    local high = false
    for _, q in ipairs(at.quests) do
        local text = q.level > 0 and ("[%d] %s"):format(q.level, q.title) or q.title
        if q.daily then text = text .. "  " .. Tr["(repeatable)"] end
        if q.high then text = text .. "  " .. Tr["(above your level)"] end
        spec[#spec + 1] = { "body", text, Color(q.level) }
        -- (2026-11-28) who in the party has it already (quests/party.lua)
        local party = ns.questParty and ns.questParty.Brief(q.id)
        if party then spec[#spec + 1] = { "body", "    " .. party } end
        high = high or q.high
    end
    if high then spec[#spec + 1] = { "hint", Tr["Above your level: yours to take now, for a group or a few "
        .. "levels on."] } end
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
            if at and ns.waypoint.Point then ns.waypoint.Point(at.map, at.x, at.y) end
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
        pin:SetPoint("CENTER", canvas, "TOPLEFT", w * pin.at.px / scale, -h * pin.at.py / scale)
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
        pin.at = at
        -- the marker: the plain one while a quest at your level is there,
        -- blue when they are all repeatable; tinted when they are all high
        local plain, high, low = false, true, nil
        for _, q in ipairs(at.quests) do
            if not q.daily and not q.high then plain = true end
            if not q.high then high = false elseif not low or q.level < low then low = q.level end
        end
        pin.icon:SetTexture((plain or high) and ICON or DAILY)
        if high then
            local c = Color(low)
            pin.icon:SetVertexColor(c[1], c[2], c[3])
        else
            pin.icon:SetVertexColor(1, 1, 1)
        end
        pin.high = high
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
for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "PLAYER_LEVEL_UP", "ZONE_CHANGED_NEW_AREA" }) do
    ns.On(e, Again)
end
for _, k in ipairs({ "mapQuests", "mapQuestsLevels", "mapQuestsHigh", "mapQuestsRepeatable",
    "mapQuestsWithQuestie", "mapQuestsZones" }) do
    ns.OnSetting(k, Again)
end
ns.OnSetting("mapQuestsSize", function() Lay() end)

-- (the world map is Blizzard_WorldMap's, loaded on demand on some clients)
ns.On("PLAYER_LOGIN", Attach)
ns.On("ADDON_LOADED", function(_, name)
    if name == "Blizzard_WorldMap" then Attach() end
end)
