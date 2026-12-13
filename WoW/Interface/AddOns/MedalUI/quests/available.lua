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
-- (2026-11-29, look A of the mockups, the user's: "part of chain? xp reward;
-- indicate D (Dungeon), + (Elite)") a quest's line is as Questie writes it,
-- the tag after the level ("[50+]", "[52D]", "[60R]"), its XP to the right
-- (QuestieDB's, scaled to your level: none at the top level), and, for a
-- step of a chain, "Chain · step 2 of 3" under it. The marker wears a badge
-- in its corner when one of its quests is a dungeon's (or a raid's), else
-- elite, else a chain's step. The tag is the game's (questSource.Tag); when
-- it gives none, a quest whose zone is a dungeon's map is a dungeon's.
-- No badge where a quest in the log is handed in (the user's: it sat over
-- the turn-in icon there); three quarters of the marker (half was "much too
-- small").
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
-- (2026-12-01) the markers sit just under the game's own quest pins (its
-- objectives and hand-ins: the user's, "pickupable quest icons appearing
-- on top of blizzard's objective markers/turn in markers"), over the map
-- and its ground (fog, blobs, dungeon entrances); were at 3000, over
-- everything. Under the area POIs' level too: map addons' pins
-- (HereBeDragons', Questie's among them) take it unless told otherwise
local UNDER = { "PIN_FRAME_LEVEL_ACTIVE_QUEST", "PIN_FRAME_LEVEL_AREA_POI" }

local G = ns.questGuide
local qc = ns.questChains
local CHAIN = ns.media .. "quests\\chain"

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
local byWho = {}        -- (2026-11-29) "n<npc>" / "o<object>" -> { quest ids }: the unit tooltip's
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
    byMap, builtFor, byWho = {}, faction, {}
    local other = OTHER[faction]
    -- (the unit tooltip's: by giver, wherever it stands or whether its
    -- places are on a map at all)
    local function Gives(id, t, who)
        local whom = (t == db.npcs and "n" or "o") .. who
        local gives = byWho[whom] or {}
        byWho[whom] = gives
        if gives[#gives] ~= id then gives[#gives + 1] = id end
    end
    local function Place(id, t, who)
        if other and t == db.npcs and Get(t, who, "friendlyToFaction") == other then return end
        Gives(id, t, who)
        local name = Get(t, who, "name")
        for area, list in pairs(List(Get(t, who, "spawns"))) do
            -- (2026-12-02, the user's) none in the other side's capitals
            local map = type(area) == "number" and not G.EnemyCity(area) and G.AreaMap(area)
            if map then
                local places = byMap[map] or {}
                byMap[map] = places
                for _, p in ipairs(List(list)) do
                    local x, y = type(p) == "table" and p[1], type(p) == "table" and p[2]
                    if type(x) == "number" and type(y) == "number" and x >= 0 and y >= 0 then
                        local key = ("%.1f:%.1f"):format(x, y)
                        local at = places[key]
                        if not at then
                            at = { x = x, y = y, name = name, ids = {}, who = {} }
                            places[key] = at
                        end
                        at.ids[#at.ids + 1] = id
                        at.who[(t == db.npcs and "n" or "o") .. who] = true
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

-- (2026-11-29) What a quest is, kept: { tag ("R", "D", "+" or false), chain
-- ({ at, n }, false when alone) }. The game's tag first; none, and the
-- quest's zone a dungeon's map (QuestieDB's zoneOrSort, an area): "D".
local facts = {}
local function DungeonZone(id)
    local db = G.DB()
    local area = db and Num(Get(db.quests, id, "zoneOrSort")) or 0
    if area <= 0 then return false end
    local map = G.AreaMap(area)
    local info = map and C_Map and Try(C_Map.GetMapInfo, map)
    local dungeon = Enum and Enum.UIMapType and Enum.UIMapType.Dungeon or 4
    return type(info) == "table" and info.mapType == dungeon
end
local function Facts(id)
    local f = facts[id]
    if f then return f end
    -- (the game's "+" kept after a "D" from the zone: "D+")
    local game = ns.questSource.Tag(id)
    local tag = game or false
    if not (game and game:find("[DR]")) and DungeonZone(id) then tag = "D" .. (game or "") end
    local c = qc.Of(id)
    f = { tag = tag, chain = c and { at = c.at, n = #c.ids, ids = c.ids } or false }
    -- the game may not know an untaken quest's tag yet: asked again next time
    if game ~= nil or tag then facts[id] = f end
    return f
end
A.Facts = Facts     -- (the harness's way in)

-- The quests at one place you can take now: { { id, title, level, daily, high,
-- tag, chain } },
-- lowest first; empty when none. every (the NPC tooltip's, 2026-11-29,
-- the user's: "quest giver npcs should always show their quests"): no
-- options and no levels asked, those you are too low for with their level
-- (early).
local function Takeable(ids, level, held, grey, every)
    local db, out = G.DB(), {}
    for _, id in ipairs(ids) do
        local q = Num(Get(db.quests, id, "questLevel"))
        local need = Num(Get(db.quests, id, "requiredLevel"))
        local daily = Num(Get(db.quests, id, "specialFlags")) % 2 == 1
        if (every or need <= level and (ns.db.mapQuestsRepeatable or not daily))
            and G.Offered(id, held) then
            local suits = q <= 0 or Suits(q, level, grey)
            if every then suits = q > 0 and Difficulty(q, level, grey) == "high" and "high" or true end
            if suits then
                local f = Facts(id)
                out[#out + 1] = { id = id, level = q, daily = daily, high = suits == "high", bare = G.Bare(id),
                    early = need > level and need or nil,
                    title = qc.Title(id) or ("#" .. id), tag = f.tag or nil, chain = f.chain or nil }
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

-- (2026-11-29) map m's span on a map it is not inside: through the
-- nearest map holding both, a continent or under (never the world's: the
-- continents' rects there are not one space). With OpenMap the map under
-- the view becomes a zone as you zoom in while its neighbours stay drawn
-- round it (the user's: markers "disappear", the trace: 31 on Eastern
-- Kingdoms, 0 on Elwynn Forest); on Blizzard's they fall outside, clipped.
local CONTINENT = 2     -- (Enum.UIMapType's: Cosmic 0, World 1, Continent 2, Zone 3 ...)
local function Beside(m, map)
    local at, seen = map, 0
    while at and at > 0 and seen < 10 do
        local info = C_Map and C_Map.GetMapInfo and Try(C_Map.GetMapInfo, at)
        if not info or (info.mapType or CONTINENT) < CONTINENT then return end
        if at ~= map and Inside(m, at) then
            local ml, mr, mt, mb = Rect(m, at)
            local hl, hr, ht, hb = Rect(map, at)
            if not (ml and hl) or hr == hl or hb == ht then return end
            local w, h = hr - hl, hb - ht
            return (ml - hl) / w, (mr - hl) / w, (mt - ht) / h, (mb - ht) / h
        end
        at, seen = info.parentMapID, seen + 1
    end
end
local NEAR = 0.5        -- how far round the map (its widths) a neighbour's givers are drawn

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
    local held, ends = {}, {}
    local db = G.DB()
    for _, q in ipairs(ns.questSource.Log()) do
        held[q.id] = true
        -- (2026-11-29) where a quest in the log is handed in: a turn-in icon
        -- stands there (the game's or another addon's), so no badge over it
        local by = List(Get(db.quests, q.id, "finishedBy"))
        for _, npc in ipairs(List(by[1])) do ends["n" .. npc] = true end
        for _, obj in ipairs(List(by[2])) do ends["o" .. obj] = true end
    end
    local grey, out = GreyBelow(), {}
    for m, places in pairs(index) do
        local l, r, t, b
        local within = Inside(m, map)
        if not here or Inside(m, here) then
            if within then l, r, t, b = Rect(m, map) else l, r, t, b = Beside(m, map) end
        end
        -- a neighbour only where it comes near
        if l and not within and (r < -NEAR or l > 1 + NEAR or b < -NEAR or t > 1 + NEAR) then l = nil end
        if l then
            for _, at in pairs(places) do
                local px, py = l + (r - l) * at.x / 100, t + (b - t) * at.y / 100
                local quests = (within or (px >= -NEAR and px <= 1 + NEAR and py >= -NEAR and py <= 1 + NEAR))
                    and Takeable(at.ids, level, held, grey) or {}
                if #quests > 0 then
                    local turnin = false
                    for who in pairs(at.who) do turnin = turnin or ends[who] or false end
                    out[#out + 1] = { x = at.x, y = at.y, map = m, name = at.name, quests = quests, turnin = turnin,
                        px = px, py = py }
                end
            end
        end
    end
    table.sort(out, function(a, b) if a.py ~= b.py then return a.py < b.py end return a.px < b.px end)
    return out
end

-- (2026-11-29, the user's: "mouse over a quest giver should have the
-- quests they have in the tooltip") An NPC's quests, whatever the
-- markers' options (the user's, 2026-11-29: "quest giver npcs should
-- always show their quests"): every level, repeatable ones, with the
-- markers off; not those done, in the log or shut out (G.Offered), nor
-- the other side's givers. Nothing without QuestieDB.
function A.Offered(npc)
    if type(npc) ~= "number" or not (ns.db and G.Ready and G.Ready()) then return {} end
    if not Index() then return {} end
    local ids = byWho["n" .. npc]
    local level = UnitLevel and UnitLevel("player")
    if not ids or type(level) ~= "number" or ns.IsSecret(level) then return {} end
    local held = {}
    for _, q in ipairs(ns.questSource.Log()) do held[q.id] = true end
    return Takeable(ids, level, held, GreyBelow(), true)
end

-- --------------------------------------------------------------- markers
local provider
local pins, used = {}, 0

local function Color(level)
    local c = level > 0 and Try(_G.GetQuestDifficultyColor, level)
    if type(c) == "table" and c.r then return { c.r, c.g, c.b } end
    return ns.colors.text
end

local XP_COLOR, DIM = { 0.85, 0.76, 0.49 }, { 0.64, 0.61, 0.53 }
local function Hex(c)
    local f = math.floor
    return ("|cff%02x%02x%02x"):format(f(c[1] * 255 + 0.5), f(c[2] * 255 + 0.5), f(c[3] * 255 + 0.5))
end

-- (2026-11-29) An NPC's quests to take as tooltip rows (tooltips/Tooltips/
-- Unit.lua's): a heading, then each quest as the marker's tooltip writes it
-- (look A: the tag after the level, the XP at the right, the chain's step
-- under); none when it has none.
function A.Rows(npc)
    local quests = A.Offered(npc)
    if #quests == 0 then return {} end
    local rows = { { left = Tr["Quests to take"], right = "", color = DIM } }
    for _, q in ipairs(quests) do
        local head = q.level > 0 and (tostring(q.level) .. (q.tag or "")) or q.tag
        local text = head and ("[%s] %s"):format(head, q.title) or q.title
        if q.daily then text = text .. "  " .. Tr["(repeatable)"] end
        if q.early then
            text = text .. "  " .. Tr["(from level %d)"]:format(q.early)
        elseif q.high then
            text = text .. "  " .. Tr["(above your level)"]
        end
        local xp = qc.XP(q.id)
        local n = xp and (BreakUpLargeNumbers and BreakUpLargeNumbers(xp) or tostring(xp))
        rows[#rows + 1] = { left = text, right = n and Tr["%s XP"]:format(n) or "", color = Color(q.level),
            rightColor = XP_COLOR }
        -- (2026-12-07, the user's) a quest QuestieDB knows only by name and giver
        if q.bare then
            rows[#rows + 1] = { left = Tr["No QuestieDB data"], right = "", color = DIM, indent = 8 }
        end
        if q.chain then
            rows[#rows + 1] = { left = Tr["Chain · step %d of %d"]:format(q.chain.at, q.chain.n), right = "",
                color = DIM, indent = 8 }
        end
    end
    return rows
end

-- (2026-11-29, the user's) XP in short: "850 xp", "1k xp", "1.1k xp"
local function ShortXP(xp)
    if xp < 1000 then return Tr["%s xp"]:format(tostring(xp)) end
    -- (to the nearest hundred, half up: 1450 is 1.5k)
    local k = ("%.1f"):format(math.floor(xp / 100 + 0.5) / 10):gsub("%.0$", "")
    return Tr["%s xp"]:format(k .. "k")
end
A.ShortXP = ShortXP     -- (the harness's way in)

local function Tip(pin)
    local at = pin.at
    if not at then return end
    local spec = { title = at.name or Tr["Quests to take"], color = ns.gold.light }
    local high, chained = false, false
    local details = ns.questParty and ns.questParty.Details and ns.questParty.Details()
        or (not ns.questParty and IsShiftKeyDown and IsShiftKeyDown())
    for _, q in ipairs(at.quests) do
        -- the level and tag as Questie writes them: [50+], [52D]; [D] alone
        local head = q.level > 0 and (tostring(q.level) .. (q.tag or "")) or q.tag
        local text = head and ("[%s] %s"):format(head, q.title) or q.title
        if q.daily then text = text .. "  " .. Tr["(repeatable)"] end
        if q.high then text = text .. "  " .. Tr["(above your level)"] end
        -- (the colour in the text too: the tooltips' restyle keeps a line's
        -- codes, not its colour)
        local c = Color(q.level)
        text = Hex(c) .. text .. "|r"
        local xp = qc.XP(q.id)
        if xp then
            local n = BreakUpLargeNumbers and BreakUpLargeNumbers(xp) or tostring(xp)
            spec[#spec + 1] = { "row", text, Hex(XP_COLOR) .. Tr["%s XP"]:format(n) .. "|r" }
        else
            spec[#spec + 1] = { "body", text, c }
        end
        -- (2026-12-07, the user's) a quest QuestieDB knows only by name and
        -- giver: whether it is yours to take is not known, and the Guide
        -- does not lead to it
        if q.bare then spec[#spec + 1] = { "body", "    " .. Hex(DIM) .. Tr["No QuestieDB data"] .. "|r" } end
        if q.chain then
            spec[#spec + 1] = { "body", "    " .. Hex(DIM) .. Tr["Chain · step %d of %d"]:format(q.chain.at, q.chain.n)
                .. "|r" }
            -- (2026-11-29, the user's: "hold shift to see the chain quests")
            -- its steps under the details key: done dim, this one gold
            chained = true
            if details then
                local db = G.DB()
                for i, step in ipairs(q.chain.ids or {}) do
                    -- (2026-11-29, the user's) each step's tag after its
                    -- level as the quest's own ([22D+]), its XP short at the right
                    local lvl = db and Num(Get(db.quests, step, "questLevel")) or 0
                    local tag = Facts(step).tag or ""
                    local stepHead = lvl > 0 and (tostring(lvl) .. tag) or (tag ~= "" and tag) or nil
                    local name = (stepHead and ("[%s] "):format(stepHead) or "") .. (qc.Title(step) or ("#" .. step))
                    local done = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
                        and C_QuestLog.IsQuestFlaggedCompleted(step)
                    local tint = i == q.chain.at and ns.gold.light or done and DIM or ns.colors.text
                    local line = "        " .. Hex(tint) .. ("%d. %s"):format(i, name) .. "|r"
                    local sxp = qc.XP(step)
                    if sxp then
                        spec[#spec + 1] = { "row", line, Hex(done and DIM or XP_COLOR) .. ShortXP(sxp) .. "|r" }
                    else
                        spec[#spec + 1] = { "body", line }
                    end
                end
            end
        end
        -- (2026-11-28) who in the party has it already (quests/party.lua)
        local party = ns.questParty and ns.questParty.Brief(q.id)
        if party then spec[#spec + 1] = { "body", "    " .. party } end
        high = high or q.high
    end
    if chained then
        spec.redraw = true      -- (written again as the key goes down or up: core.lua)
        if not details then spec[#spec + 1] = { "hint", Tr["Hold Shift: the chain's quests."] } end
    end
    if high then spec[#spec + 1] = { "hint", Tr["Above your level: yours to take now, for a group or a few "
        .. "levels on."] } end
    spec[#spec + 1] = { "key", "left", nil, Tr["Waypoint"] }
    spec[#spec + 1] = { "key", "left", "Shift", Tr["Link"] }
    if ns.QuestTipOn and ns.QuestTipOn() then spec[#spec + 1] = { "key", "left", "Alt", Tr["Tip"] } end
    ns.Tip(pin, "ANCHOR_RIGHT", spec)
end

-- (2026-11-29) /mdlui maptrace: what happens to the markers, for a map
-- addon that hides some as the pointer goes over them (the user's, with
-- OpenMap: Blizzard's map keeps them). On: every redraw, every hide, alpha,
-- level, parent or point not ours, and each marker's state as the pointer
-- enters, leaves and a moment after, with what stands over it on the
-- canvas. Again: printed, and off.
local trace = { on = false, lines = {}, ours = 0 }
local function Note(text)
    if not trace.on then return end
    local lines = trace.lines
    lines[#lines + 1] = ("%.2f %s"):format(GetTime and GetTime() or 0, text)
    if #lines > 200 then table.remove(lines, 1) end
end
-- who called, outside this file and the game's own frames code
local function Caller()
    local stack = debugstack and debugstack(3, 6, 0) or ""
    for line in stack:gmatch("[^\n]+") do
        if not line:find("available.lua", 1, true) and not line:find("[C]", 1, true) then
            return (line:gsub("^.-AddOns[\\/]", ""):gsub(":%s*in.*$", ""))
        end
    end
    return "?"
end
local function Over(pin)
    local canvas = pin:GetParent()
    local x, y = pin:GetCenter()
    if not (canvas and x) then return "" end
    local es = pin:GetEffectiveScale()
    x, y = x * es, y * es
    local found = {}
    for _, f in ipairs({ canvas:GetChildren() }) do
        if f ~= pin and f:IsVisible() and f:GetFrameLevel() >= pin:GetFrameLevel() then
            local l, b, w, h = f:GetRect()
            local fs = f:GetEffectiveScale()
            if l and w and x >= l * fs and x <= (l + w) * fs and y >= b * fs and y <= (b + h) * fs then
                found[#found + 1] = (f:GetName() or tostring(f):sub(-6)) .. "@" .. f:GetFrameLevel()
                if #found >= 4 then break end
            end
        end
    end
    return #found > 0 and (" over:" .. table.concat(found, ",")) or ""
end
local function State(pin, when)
    -- (a diagnostic: never an error of its own)
    local ok, err = pcall(function()
    local function N(v) return type(v) == "number" and v or -1 end
    local okA, ea = pcall(pin.GetEffectiveAlpha, pin)
    local canvas = pin:GetParent()
    local x, y = pin:GetCenter()
    Note(("%s %s: shown=%s visible=%s alpha=%.2f eff=%s level=%d canvas=%s scale=%.3f at=%s,%s icon=%s/%.2f map=%s%s")
        :format(when, tostring(pin.at and pin.at.name), tostring(pin:IsShown()), tostring(pin:IsVisible()),
            N(pin:GetAlpha()), okA and type(ea) == "number" and ("%.2f"):format(ea) or "?", N(pin:GetFrameLevel()),
            canvas and canvas.GetFrameLevel and tostring(canvas:GetFrameLevel()) or "?", N(pin:GetEffectiveScale()),
            x and ("%.0f"):format(x) or "-", y and ("%.0f"):format(y) or "-",
            tostring(pin.icon:IsShown()), N(pin.icon:GetAlpha()),
            tostring(provider and provider:GetMap() and provider:GetMap():GetMapID()), Over(pin)))
    end)
    if not ok then Note(when .. " (unread: " .. tostring(err) .. ")") end
end
local function Watch(pin)
    pin:HookScript("OnHide", function(self)
        if trace.ours == 0 then Note("hidden " .. tostring(self.at and self.at.name) .. " by " .. Caller()) end
    end)
    for _, method in ipairs({ "SetAlpha", "SetFrameLevel", "SetParent", "ClearAllPoints", "SetFrameStrata" }) do
        hooksecurefunc(pin, method, function(self, v)
            if trace.on and trace.ours == 0 then
                Note(method .. "(" .. tostring(v) .. ") " .. tostring(self.at and self.at.name) .. " by " .. Caller())
            end
        end)
    end
    pin:HookScript("OnEnter", function(self)
        if not trace.on then return end
        State(self, "enter")
        if C_Timer then C_Timer.After(0.3, function() State(self, "+0.3s") end) end
    end)
    pin:HookScript("OnLeave", function(self) if trace.on then State(self, "leave") end end)
end
function A.Trace()
    local function Say(t) print("|cffe0b84aMedalUI map|r " .. t) end
    if not trace.on then
        trace.on, trace.lines = true, {}
        Say("tracing the quest markers: open the map, hover the ones that vanish, then /mdlui maptrace again")
        return
    end
    trace.on = false
    Say(#trace.lines .. " lines:")
    for _, line in ipairs(trace.lines) do Say(line) end
end

local function Pin(canvas)
    used = used + 1
    local pin = pins[used]
    if not pin then
        pin = CreateFrame("Button", nil, canvas)
        pin.icon = pin:CreateTexture(nil, "ARTWORK")
        pin.icon:SetAllPoints()
        -- (2026-11-29) the corner badge: a light ring, a disc, a letter or a link
        pin.ring = pin:CreateTexture(nil, "OVERLAY", nil, 1)
        pin.ring:SetTexture(ns.media .. "strips\\round")
        pin.disc = pin:CreateTexture(nil, "OVERLAY", nil, 2)
        pin.disc:SetTexture(ns.media .. "strips\\round")
        pin.disc:SetPoint("CENTER", pin.ring, "CENTER")
        pin.glyph = pin:CreateTexture(nil, "OVERLAY", nil, 3)
        pin.glyph:SetTexture(CHAIN)
        pin.glyph:SetPoint("CENTER", pin.ring, "CENTER")
        pin.letter = ns.PlainText(pin, 8)
        pin.letter:SetPoint("CENTER", pin.ring, "CENTER", 0.5, 0)
        pin:SetScript("OnEnter", Tip)
        pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
        pin:SetScript("OnClick", function(self, button)
            local at = self.at
            if not at then return end
            -- (2026-12-07, the user's) Shift-click: its quests linked in chat
            if ns.Linking(button) then
                local Q = ns.questSource
                for _, q in ipairs(at.quests) do
                    local link = Q and Q.QuestLink(q.id, q.title, q.level)
                    if link then Q.LinkInChat(link) end
                end
                return
            end
            -- (2026-12-13, the user's) Alt-click: F1 Forever's page for its
            -- quest (the first, of a marker holding several), as a row's
            if IsAltKeyDown() and ns.QuestTipOn and ns.QuestTipOn() and at.quests[1] then
                ns.QuestHover(self, at.quests[1].id)
                ns.QuestTip()
                ns.QuestHover(self, nil)
                return
            end
            if ns.waypoint.Point then ns.waypoint.Point(at.map, at.x, at.y) end
        end)
        pins[used] = pin
        Watch(pin)
    end
    trace.ours = trace.ours + 1
    pin:SetParent(canvas)
    trace.ours = trace.ours - 1
    return pin
end

-- (2026-11-29) a marker's badge: a dungeon's (or a raid's) first, then
-- elite, then a chain's step; none when its quests are none of those
local BADGES = {
    D = { ring = { 0.61, 0.78, 0.93 }, disc = { 0.12, 0.24, 0.36 }, text = { 0.81, 0.90, 1 } },
    R = { ring = { 0.61, 0.78, 0.93 }, disc = { 0.12, 0.24, 0.36 }, text = { 0.81, 0.90, 1 } },
    ["+"] = { ring = { 0.94, 0.65, 0.38 }, disc = { 0.42, 0.24, 0.08 }, text = { 1, 0.89, 0.77 } },
    chain = { ring = { 0.72, 0.64, 0.42 }, disc = { 0.17, 0.16, 0.13 }, text = { 0.91, 0.84, 0.62 } },
}
local function BadgeOf(quests)
    local best
    for _, q in ipairs(quests) do
        -- (a joined tag, "D+": its place first)
        local first = q.tag and q.tag:sub(1, 1)
        if first == "R" or first == "D" then return first end
        if first == "+" then best = "+" elseif q.chain and not best then best = "chain" end
    end
    return best
end
local function Badge(pin, which)
    local b = which and BADGES[which]
    pin.badge = which
    for _, part in ipairs({ pin.ring, pin.disc, pin.glyph, pin.letter }) do part:Hide() end
    if not b then return end
    pin.ring:SetVertexColor(b.ring[1], b.ring[2], b.ring[3])
    pin.disc:SetVertexColor(b.disc[1], b.disc[2], b.disc[3])
    pin.ring:Show()
    pin.disc:Show()
    if which == "chain" then
        pin.glyph:SetVertexColor(b.text[1], b.text[2], b.text[3])
        pin.glyph:Show()
    else
        pin.letter:SetText(which)
        pin.letter:SetTextColor(b.text[1], b.text[2], b.text[3])
        pin.letter:Show()
    end
end

-- each marker at its place, a size on the screen at any zoom
local function Lay()
    local map = provider and provider:GetMap()
    if not map then return end
    Note(("lay map=%s zoom=%s pins=%d"):format(tostring(map:GetMapID()),
        tostring(map.GetCanvasScale and map:GetCanvasScale()), used))
    trace.ours = trace.ours + 1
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
        -- the badge three quarters of the marker (the user's: half was "much
        -- too small"), its middle on the marker's corner, in
        local d = math.max(12, math.floor(size * 0.75 + 0.5))
        pin.ring:SetSize(d, d)
        pin.ring:ClearAllPoints()
        pin.ring:SetPoint("CENTER", pin, "BOTTOMRIGHT", -d * 0.2, d * 0.2)
        pin.disc:SetSize(d - 2, d - 2)
        pin.glyph:SetSize(d - 2, d - 2)
        pin.letter:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", math.max(8, d - 4), "OUTLINE")
        pin:ClearAllPoints()
        pin:SetPoint("CENTER", canvas, "TOPLEFT", w * pin.at.px / scale, -h * pin.at.py / scale)
    end
    trace.ours = trace.ours - 1
end

local function Clear()
    Note("clear " .. used .. " by " .. Caller())
    trace.ours = trace.ours + 1
    for i = 1, #pins do
        pins[i]:Hide()
        pins[i].at = nil
    end
    used = 0
    trace.ours = trace.ours - 1
end

-- the markers' level: one under the lowest of those, as the map's levels
-- manager deals them; without one, just over the canvas
local function Level(map, canvas)
    local m = map.GetPinFrameLevelsManager and map:GetPinFrameLevelsManager()
    local low
    for _, kind in ipairs(UNDER) do
        local d = m and type(m.definitions) == "table" and m.definitions[kind]
        if d and type(d.startLevel) == "number" and (not low or d.startLevel < low) then low = d.startLevel end
    end
    if low then return math.max(1, low - 1) end
    return canvas:GetFrameLevel() + 1
end

local function Refresh()
    if not provider then return end
    Clear()
    local map = provider:GetMap()
    local id = map and map:GetMapID()
    if not id then return end
    local canvas = map:GetCanvas()
    local level = Level(map, canvas)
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
        Badge(pin, not at.turnin and BadgeOf(at.quests) or nil)
        trace.ours = trace.ours + 1
        pin:SetFrameLevel(level)
        pin:Show()
        trace.ours = trace.ours - 1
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
    A.HookGamePins()
    return true
end
A.Attach = Attach

-- (2026-12-07, the user's: "allow shift-lftclick map objective, complete,
-- pickup markers to link to chat") the game's own quest pins, its
-- objectives and hand-ins: a Shift-click links the quest in chat too.
-- After the game's own click (hooksecurefunc: nothing of the game's
-- replaced), and not twice where it linked it itself. Each pin is made
-- from QuestPinMixin: hooked there for the pins to come, and on each pin
-- already made.
local hookedPins = setmetatable({}, { __mode = "k" })
local function GamePinClick(pin, button)
    if not ns.Linking(button) then return end
    local Q = ns.questSource
    local id = pin.questID or (pin.GetQuestID and pin:GetQuestID())
    if not (Q and type(id) == "number") or Q.InChat(id) then return end
    local link = Q.QuestLink(id)
    if link then Q.LinkInChat(link) end
end
function A.HookGamePins()
    local mixin = _G.QuestPinMixin
    if mixin and not hookedPins[mixin] and mixin.OnMouseClickAction then
        hookedPins[mixin] = true
        hooksecurefunc(mixin, "OnMouseClickAction", GamePinClick)
    end
    local frame = _G.WorldMapFrame
    if not (frame and frame.EnumeratePinsByTemplate) then return end
    for pin in frame:EnumeratePinsByTemplate("QuestPinTemplate") do
        -- (a pin made from the hooked mixin has the hook already)
        if not hookedPins[pin] and pin.OnMouseClickAction ~= (mixin and mixin.OnMouseClickAction) then
            hookedPins[pin] = true
            hooksecurefunc(pin, "OnMouseClickAction", GamePinClick)
        end
        hookedPins[pin] = true
    end
end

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
for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "PLAYER_LEVEL_UP", "ZONE_CHANGED_NEW_AREA",
    "UPDATE_FACTION" }) do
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
