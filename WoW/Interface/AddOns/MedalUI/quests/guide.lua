-- The Zone tab's Guide (strips/zone.lua, zoneSort "guide"): what to do next
-- for experience. The quests worth taking here at your level, and the ones
-- in your log, put in the order to do them in, nearest first within each
-- kind of work. Forever Quest Routes was the model for the idea (a plan
-- looked at again from where you stand); none of its code or data is here.
--
-- Where things are comes from QuestieDB, read at run time only (## OptionalDeps,
-- as quests/chains.lua and quests/drops.lua read it): who gives and takes
-- each quest, where they stand, where its creatures and objects are. Without
-- it the Guide has nothing to show and says so.
--
-- (2026-11-29, the user's: "prioritize local (zone) wide-work before going
-- out of zone to do otherwise higher priority tasks") first of all, the
-- work in the zone you stand in, every tier of it, then the rest; a quest
-- done in both is aimed at its nearest place in this zone. A near hand-in
-- over the border waits for this zone's work too.
--
-- (2026-11-29, the user's) no dungeon's quest (nor a raid's) on the list,
-- to take or in the log: the game's tag, else QuestieDB's zone a dungeon's
-- map (the map markers' "D", quests/available.lua). (2026-12-03, the
-- user's) nor one in the log, tagged or not, with an objective found only
-- inside an instance; its turn-in comes back once it is done, if out in the
-- world. Quests to take are shown, a dungeon's too ("pickups are preferred
-- to be shown on the guide", while zoneGuidePicks is on). Inside an instance
-- the tab is the log's (strips/zone.lua), its quests all there.
--
-- (2026-11-29, the user's) no PvP quest either, to take or in the log: the
-- game's PvP tag, else QuestieDB's sort Battlegrounds or a battleground's
-- zone (PVP_SORT, PVP_AREAS).
--
-- The order (the user's, 2026-11-23), tier by tier:
--   0 near    quests done whose hand-in is within NEAR yards, or NEAR_CHAIN
--             when their chain goes on after them: before anything else
--             ("prioritise quest turn ins when they're close to the player")
--   1 pick    quests to take: in reach, at your level (a green one only when
--             its chain comes back to your level)
--     small   and quests whose work left is one of each, or all in one spot
--             (every place it is done within SMALL yards of their middle):
--             one tier, the nearest first ("short objectives or pickup
--             depending on which is closest"; picks first had a tier of
--             their own, ahead, and that was too keen on them)
--   2 turnin  quests done, to hand in
--   3 large   the rest: counts of kills or loot over a wide area; those with
--             no more than zoneWidePriority counts left first (the user's,
--             2026-12-04), then those with more
-- Within a tier the nearest first, in steps of STEP yards; in one step,
-- quests to take by experience for the trip ((xp + half the chain's xp to
-- come) / (seconds + 30)), then the order they had. The one at the head
-- keeps its place while another in its tier is not clearly better (KEEP:
-- twice as near and a minute sooner). In combat the order is the last one;
-- quests new to it go last.
--
--   G.Ready()          whether QuestieDB is there to plan with
--   G.Plan(frozen)     the list: the log's quests (Q.Log's, each with .guide)
--                      and quests to take (pick = true), each .guide =
--                      { kind, yards, where = { map, x, y }, npc, xp, steps,
--                      chainXP, score }; and whether its order moved
--   G.Steer(entry)     the waypoint at the entry (zoneGuideWaypoint), unless
--                      the player set another themselves, or a /way pin stands
--   G.Suggest()        the nearest zone at your level on this continent: its name
--   G.Head(list)       the entry the waypoint is for: the one stepped to, or the
--                      first not skipped
--   G.Ignore(e), G.Ignored(e)  a quest to take ignored (Ctrl+right-click), or not
--   G.Skipped(e)       ignored, or a quest in the log not tracked: last in the
--                      list, and the waypoint passes it by (by itself and in
--                      steps; a click on its row still points at it)
--   G.Next(cur), G.Back(cur)  the waypoint to the next row down or up the list
--                      not skipped (the Zone tab's controls; cur: the row it
--                      is at); G.CanNext(cur), G.CanBack(cur) whether there is one
--
-- Steps (2026-11-23, the user's: "the list should be static, but the
-- focused quest should move"): Next and Back move the waypoint a row down
-- the list or up, the list as it is. The Guide points at the one stepped
-- to (G.Head) until it leaves the list or changes kind (its work done, it
-- is a hand-in), or the player sets a waypoint of their own; then at the
-- head again. A step takes the waypoint back for the Guide, from a waypoint
-- the player set too. Quests to take are left out
-- while zoneGuidePicks is off.
local _, ns = ...

local G = {}
ns.questGuide = G

local CONTRACT = 4                      -- the QuestieDB contract this was written against
local SPEED = 7                         -- yards a second, on foot
local REACH = 1500                      -- yards to a quest's giver, at most
local SMALL = 100                       -- yards around the middle of a quest's places: one spot
local STEP = 10                         -- yards a distance counts in
local KEEP_RATIO, KEEP_SECONDS = 2, 60  -- clearly better: twice as near and a minute sooner
local BELOW, ABOVE = 2, 3               -- the levels of quests to take, from yours
local ZONE_BELOW, ZONE_ABOVE = 5, 5     -- a zone's middle level, from yours
local MOST = 60                         -- places kept of each creature or object
local NEAR, NEAR_CHAIN = 300, 700      -- yards to a hand-in that goes first; its chain going on
local TIER = { pick = 1, small = 1, turnin = 2, large = 3 }
G.TIER = TIER
-- a hand-in near enough goes ahead of every tier. (2026-12-04, the user's:
-- "a slider option for wide work priority") wide work with more counts
-- left than zoneWidePriority (0: off) goes after the rest of its tier
local function Tier(g)
    if g.near then return 0 end
    local most = ns.db.zoneWidePriority or 0
    if g.kind == "large" and most > 0 and g.left and g.left > most then return TIER.large + 0.5 end
    return TIER[g.kind]
end
local floor, sqrt, huge = math.floor, math.sqrt, math.huge

local function Try(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
end

-- ------------------------------------------------------------ QuestieDB
local db
local function DB()
    if db ~= nil then return db or nil end
    local lib = _G.LibQuestieDB
    local quests, npcs, objects, items = _G.QuestDB, _G.NpcDB, _G.ObjectDB, _G.ItemDB
    if not (lib and lib.RequireContract and quests and quests.Get and quests.GetAllIds and npcs and npcs.Get) then
        return nil      -- (not loaded yet, or not there: asked again next time)
    end
    if not Try(lib.RequireContract, CONTRACT) then db = false return nil end
    db = { lib = lib, quests = quests, npcs = npcs, objects = objects, items = items }
    return db
end
function G.Ready() return DB() ~= nil end
G.DB = DB   -- (quests/available.lua's map markers read it too)

local function Get(t, id, key)
    if not (t and t.Get) then return nil end
    return (Try(t.Get, id, key))
end

local function Num(v) return type(v) == "number" and v or 0 end
local function List(v) return type(v) == "table" and v or {} end

-- QuestieDB's area ids (its spawns' zones) to the game's maps: its own
-- table, kept as Lua source; the overrides over it
local areas
local function AreaMap(area)
    if not areas then
        areas = {}
        local zones = DB() and Try(db.lib.Support and db.lib.Support.Get, "ZoneDB")
        local private = type(zones) == "table" and zones.private or {}
        local function Load(src)
            if type(src) == "table" then return src end
            if type(src) ~= "string" or not loadstring then return {} end
            local fn = loadstring(src)
            return fn and Try(fn) or {}
        end
        for k, v in pairs(Load(private.areaIdToUiMapId)) do areas[k] = v end
        for k, v in pairs(Load(private.areaIdToUiMapIdOverride)) do areas[k] = v end
    end
    local map = areas[area]
    return map and map > 0 and map or nil
end
G.AreaMap = AreaMap

-- ---------------------------------------------------------------- zones
-- A map's zone: it, or the first map over it that is a zone or bigger
-- (a city's district, a cave, a dungeon's floor: the zone it is in).
local ZONE = 3                  -- (Enum.UIMapType's Zone)
local zoneOf = {}
local function ZoneOf(map)
    if not map then return nil end
    if zoneOf[map] ~= nil then return zoneOf[map] or nil end
    local at, seen = map, 0
    while at and seen < 8 do
        local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(at)
        if type(info) ~= "table" or not info.mapType or info.mapType <= ZONE
            or not info.parentMapID or info.parentMapID == 0 then break end
        at, seen = info.parentMapID, seen + 1
    end
    zoneOf[map] = at or false
    return at
end
G.ZoneOf = ZoneOf

-- the zone you stand in (nil: not known, and every place counts as here)
local function HereZone()
    return ZoneOf(C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player"))
end

-- ---------------------------------------------------------------- places
-- A place on a map (x, y out of 100) in the world: continent, and yards.
local function World(map, x, y)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local cont, pos = Try(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x / 100, y / 100))
    if not (cont and pos and pos.GetXY) then return end
    local wx, wy = pos:GetXY()
    if not (wx and wy) or ns.IsSecret(wx) then return end
    return cont, wx, wy
end

-- where you stand, as World's (measured as the places are, so the two agree)
local function Me()
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local pos = map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
    if not pos then return end
    local x, y = pos:GetXY()
    if not (x and y) or ns.IsSecret(x) or (x == 0 and y == 0) then return end
    return World(map, x * 100, y * 100)
end
G.Me = Me

-- whether a map is a dungeon's (or a raid's)
local DUNGEON = Enum and Enum.UIMapType and Enum.UIMapType.Dungeon or 4
local dungeonMap = {}
local function DungeonMap(map)
    if dungeonMap[map] == nil then
        local info = C_Map and C_Map.GetMapInfo and Try(C_Map.GetMapInfo, map)
        dungeonMap[map] = type(info) == "table" and info.mapType == DUNGEON
    end
    return dungeonMap[map]
end

-- An entity's places (QuestieDB's spawns: area -> { { x, y }, ... }), each
-- { map, x, y, cont, wx, wy }; at most MOST, taken evenly. .inside: some of
-- its spawns are in a dungeon (those have no place in the world)
local spotsOf = {}
local function Spots(t, id)
    local key = tostring(t) .. id
    if spotsOf[key] then return spotsOf[key] end
    local out = {}
    for area, list in pairs(List(Get(t, id, "spawns"))) do
        local map = type(area) == "number" and AreaMap(area)
        if map and DungeonMap(map) then out.inside = true end
        if map and type(list) == "table" then
            local step = math.max(1, floor(#list / MOST))
            for i = 1, #list, step do
                local p = list[i]
                local x, y = type(p) == "table" and p[1], type(p) == "table" and p[2]
                if type(x) == "number" and type(y) == "number" and x >= 0 and y >= 0 then
                    local cont, wx, wy = World(map, x, y)
                    if cont then
                        out[#out + 1] = { map = map, x = x, y = y, cont = cont, wx = wx, wy = wy, area = area }
                    end
                end
            end
        end
    end
    spotsOf[key] = out
    return out
end

local function Add(out, list)
    for _, p in ipairs(list) do out[#out + 1] = p end
    if list.inside then out.inside = true end
end

-- (2026-12-02, the user's: the Lunar Festival Harbinger offered in
-- Orgrimmar to the Alliance) the other side's capitals, by QuestieDB's
-- area ids: a giver friendly to both sides standing in each (a festival's)
-- is offered in yours alone
local CITIES = {
    Alliance = { [1519] = true, [1537] = true, [1657] = true },    -- Stormwind, Ironforge, Darnassus
    Horde = { [1637] = true, [1638] = true, [1497] = true },       -- Orgrimmar, Thunder Bluff, Undercity
}
local ENEMY = { Alliance = "Horde", Horde = "Alliance" }
local function EnemyCity(area)
    local mine = UnitFactionGroup and UnitFactionGroup("player")
    local theirs = CITIES[ENEMY[mine or ""] or ""]
    return theirs ~= nil and theirs[area] == true
end
G.EnemyCity = EnemyCity

-- where a quest is given ("startedBy") or taken back ("finishedBy"): its
-- creatures' and objects' places, those in the other side's capitals left
-- out (a hand-in found nowhere else keeps them); and the first creature's
-- name
local function People(id, key)
    local by, all = Get(db.quests, id, key), {}
    by = List(by)
    local name
    for _, npc in ipairs(List(by[1])) do
        Add(all, Spots(db.npcs, npc))
        name = name or Get(db.npcs, npc, "name")
    end
    for _, obj in ipairs(List(by[2])) do
        Add(all, Spots(db.objects, obj))
        name = name or Get(db.objects, obj, "name")
    end
    local out = { inside = all.inside }
    for _, p in ipairs(all) do
        if not EnemyCity(p.area) then out[#out + 1] = p end
    end
    if #out == 0 and key == "finishedBy" then return all, name end
    return out, name
end

-- where a quest's work is done: its creatures, its objects, the creatures
-- and objects that drop its items, its places to reach. (2026-12-02, the
-- user's: "step 4 was taking me to the wrong place": Shizzle's Flyer's
-- scales done of one beast, its place still counted) Those of its
-- objectives done in the log left out: a creature, object or item whose
-- name is in a done objective's words. q: the log's quest, or nil.
local workOf = {}
local function DoneWords(q)
    local out, key = {}, {}
    for i, o in ipairs(q and q.objectives or {}) do
        if o.done and type(o.text) == "string" and not ns.IsSecret(o.text) then
            out[#out + 1] = o.text:lower()
            key[#key + 1] = i
        end
    end
    return out, table.concat(key, ",")
end
local function Finished(done, t, id)
    if #done == 0 then return false end
    local name = Get(t, id, "name")
    if type(name) ~= "string" or name == "" then return false end
    name = name:lower()
    for _, w in ipairs(done) do
        if w:find(name, 1, true) then return true end
    end
    return false
end
local function Work(id, q)
    local done, sig = DoneWords(q)
    local cacheKey = id .. ":" .. sig
    if workOf[cacheKey] then return workOf[cacheKey] end
    local out = {}
    -- (2026-12-03, the user's: "remove quests that are done in dungeons/
    -- instances from the guide, except for their turn-ins") each objective
    -- gathered on its own: one found only inside an instance (some place
    -- there, and every place it has on an instance's map: an instance has
    -- a continent of its own) marks the quest's work .dungeon
    local function Objective(one)
        if one.inside then
            local only = true
            for _, p in ipairs(one) do
                if not DungeonMap(p.map) then only = false break end
            end
            if only then out.dungeon = true end
        end
        Add(out, one)
    end
    local o = List(Get(db.quests, id, "objectives"))
    for _, c in ipairs(List(o[1])) do
        if type(c) == "table" and not Finished(done, db.npcs, c[1]) then Objective(Spots(db.npcs, c[1])) end
    end
    for _, c in ipairs(List(o[2])) do
        if type(c) == "table" and not Finished(done, db.objects, c[1]) then Objective(Spots(db.objects, c[1])) end
    end
    for _, c in ipairs(List(o[3])) do
        local item = type(c) == "table" and c[1]
        if item and Finished(done, db.items, item) then item = nil end
        if item then
            local one = {}
            for _, npc in ipairs(List(Get(db.items, item, "npcDrops"))) do Add(one, Spots(db.npcs, npc)) end
            for _, obj in ipairs(List(Get(db.items, item, "objectDrops"))) do Add(one, Spots(db.objects, obj)) end
            Objective(one)
        end
    end
    for _, c in ipairs(List(o[5])) do
        if type(c) == "table" then
            local one = {}
            for _, npc in ipairs(List(c[1])) do Add(one, Spots(db.npcs, npc)) end
            Objective(one)
        end
    end
    local trigger = List(Get(db.quests, id, "triggerEnd"))
    local reach = {}
    for area, list in pairs(List(trigger[2])) do
        local map = type(area) == "number" and AreaMap(area)
        if map and DungeonMap(map) then reach.inside = true end
        for _, p in ipairs(map and List(list) or {}) do
            local cont, wx, wy = World(map, p[1], p[2])
            if cont then reach[#reach + 1] = { map = map, x = p[1], y = p[2], cont = cont, wx = wx, wy = wy } end
        end
    end
    Objective(reach)
    -- every one left out (the names did not tell): all of them, as before
    if #out == 0 and #done > 0 then
        workOf[cacheKey] = Work(id)
        return workOf[cacheKey]
    end
    workOf[cacheKey] = out
    return out
end

-- (2026-12-02, the user's: "it should try to route to blizzard's before
-- fallback to questie locations") The game's own marker for each quest on
-- your zone's map (its objectives' area, as the world map draws it):
-- quest id -> a place as Spots' are. Asked once a plan.
local function Marks(here)
    local out = {}
    local on = here and C_QuestLog and C_QuestLog.GetQuestsOnMap
    if not on then return out end
    for _, e in ipairs(Try(on, here) or {}) do
        local x, y = type(e) == "table" and e.x, type(e) == "table" and e.y
        if type(e.questID) == "number" and type(x) == "number" and type(y) == "number"
            and not ns.IsSecret(x) and not ns.IsSecret(y) and (x > 0 or y > 0) then
            local map = type(e.mapID) == "number" and e.mapID > 0 and e.mapID or here
            local cont, wx, wy = World(map, x * 100, y * 100)
            if cont then
                out[e.questID] = { map = map, x = x * 100, y = y * 100, cont = cont, wx = wx, wy = wy, game = true }
            end
        end
    end
    return out
end

-- the nearest of the places on your continent: it and its yards
local function Nearest(points, cont, wx, wy)
    local best, d2
    for _, p in ipairs(points) do
        if p.cont == cont then
            local dx, dy = p.wx - wx, p.wy - wy
            local d = dx * dx + dy * dy
            if not d2 or d < d2 then best, d2 = p, d end
        end
    end
    return best, d2 and sqrt(d2)
end
G.Nearest = Nearest

-- The nearest place in the zone you stand in, else the nearest anywhere;
-- and whether it is out of the zone (away: known to be, not just unknown)
local function Aim(points, cont, wx, wy, here)
    if here then
        local inside = {}
        for _, p in ipairs(points) do
            if ZoneOf(p.map) == here then inside[#inside + 1] = p end
        end
        local at, yards = Nearest(inside, cont, wx, wy)
        if at then return at, yards, false end
    end
    local at, yards = Nearest(points, cont, wx, wy)
    return at, yards, here ~= nil and at ~= nil
end

-- how far the places on your continent reach from their middle, in yards
local function Spread(points, cont)
    local n, sx, sy = 0, 0, 0
    for _, p in ipairs(points) do
        if p.cont == cont then n, sx, sy = n + 1, sx + p.wx, sy + p.wy end
    end
    if n == 0 then return nil end
    local cx, cy, far = sx / n, sy / n, 0
    for _, p in ipairs(points) do
        if p.cont == cont then
            local dx, dy = p.wx - cx, p.wy - cy
            far = math.max(far, sqrt(dx * dx + dy * dy))
        end
    end
    return far
end
G.Spread = Spread

-- ----------------------------------------------------------- quests to take
-- Every quest given somewhere on a continent, once: { id, level, need,
-- points, npc, map }; and the middle level of each map's quests.
local index, middles = {}, {}
local function Index(cont)
    if index[cont] then return index[cont] end
    local out, levels = {}, {}
    for _, id in ipairs(List(Try(db.quests.GetAllIds))) do
        local special = Num(Get(db.quests, id, "specialFlags"))
        -- (not a repeatable one, nor one needing a trade or a standing)
        if special % 2 == 0 and not Get(db.quests, id, "requiredSkill")
            and not Get(db.quests, id, "requiredMinRep") then
            local points, npc = People(id, "startedBy")
            local here = {}
            for _, p in ipairs(points) do if p.cont == cont then here[#here + 1] = p end end
            local level = Num(Get(db.quests, id, "questLevel"))
            if #here > 0 and level > 0 then
                out[#out + 1] = { id = id, level = level, need = Num(Get(db.quests, id, "requiredLevel")),
                    points = here, npc = npc, map = here[1].map }
                local l = levels[here[1].map] or {}
                levels[here[1].map] = l
                l[#l + 1] = level
            end
        end
    end
    for map, l in pairs(levels) do
        table.sort(l)
        middles[map] = l[floor((#l + 1) / 2)]
    end
    index[cont] = out
    return out
end

-- (2026-11-23) handed in this session: done at once, though the game's
-- flag may come a moment after the log's update (else the quest just
-- handed in is one to take again until it does)
local handed = {}
local function Done(id)
    if handed[id] then return true end
    return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(id) and true
        or false
end

-- (2026-12-02, the user's: Encroaching Corruption, Timbermaw
-- Reinforcements) a quest whose givers will not speak to you yet: it pays
-- standing with a faction you are below Neutral with, and none of its
-- givers is friendly to your side (QuestieDB's friendlyToFaction: the
-- tunnel's Grazle and Nafien "AH", who give Timbermaw's first quests to
-- the Hostile; Gorn One Eye's, nil). QuestieDB marks no standing on such
-- quests (requiredMinRep), and its newer givers carry no faction of their
-- own. An object has no side to be friendly to (the Legashi Cauldron's,
-- 2026-12-02, the user's: Timbermaw's too); one begun from an item (a
-- drop: the Deadwood Ritual Totem's, to the Hostile) is left be.
local NEUTRAL = 4
local function Reaction(faction)
    local R = C_Reputation
    if R and R.GetFactionDataByID then
        local d = Try(R.GetFactionDataByID, faction)
        return type(d) == "table" and d.reaction or nil
    end
    if GetFactionInfoByID then
        local ok, _, _, standing = pcall(GetFactionInfoByID, faction)
        return ok and standing or nil
    end
end
local SIDE = { Alliance = "A", Horde = "H" }
local function Shunned(id)
    local below = false
    for _, r in ipairs(List(Get(db.quests, id, "reputationReward"))) do
        if type(r) == "table" and Num(r[2]) > 0 then
            local re = Reaction(r[1])
            if type(re) == "number" and re >= 1 and re < NEUTRAL then below = true break end
        end
    end
    if not below then return false end
    local by = List(Get(db.quests, id, "startedBy"))
    if #List(by[3]) > 0 then return false end
    local npcs = List(by[1])
    if #npcs == 0 and #List(by[2]) == 0 then return false end
    local side = UnitFactionGroup and SIDE[UnitFactionGroup("player") or ""]
    for _, npc in ipairs(npcs) do
        local f = Get(db.npcs, npc, "friendlyToFaction")
        if f == "AH" or (side and f == side) then return false end
    end
    return true
end
G.Shunned = Shunned

-- a reputation's standing, in points (nil: not known)
local function Standing(faction)
    local R = C_Reputation
    if R and R.GetFactionDataByID then
        local d = Try(R.GetFactionDataByID, faction)
        return type(d) == "table" and type(d.currentStanding) == "number" and d.currentStanding or nil
    end
    if GetFactionInfoByID then
        local ok, _, _, _, _, _, value = pcall(GetFactionInfoByID, faction)
        return ok and type(value) == "number" and value or nil
    end
end
local function Knows(spell)
    if IsPlayerSpell and Try(IsPlayerSpell, spell) then return true end
    if IsSpellKnown and Try(IsSpellKnown, spell) then return true end
    return false
end

-- Why the player may not take it now (nil: they may): done, held, its
-- quests before it not done, one that shuts it out done or held, race and
-- class, its givers unwilling (Shunned). (2026-12-07, the user's: Mount
-- Hyjal's Cluck! Cluck!, Ewe Wandered Off, Back to the Grind, Itching for
-- a Fixing, Eyes of the Watchers shown, none of them given) and the rest of
-- what Questie asks before it shows a quest to take (its QuestieDB.IsDoable):
-- the quest after it done or held; a breadcrumb's quest done or held, or a
-- breadcrumb to it held; the quest that turns it off held; the quest that
-- ends it done; the quest that starts it neither held nor done (Forever's
-- new zones open so); its parent not held; a spell known (or, below 0, not);
-- a level above its most; a standing above its most.
local function Why(id, held)
    if Done(id) then return "done" end
    if held[id] then return "in your log" end
    local single = List(Get(db.quests, id, "preQuestSingle"))
    if #single > 0 then
        local any = false
        for _, q in ipairs(single) do if Done(q) then any = true break end end
        if not any then return "needs one of " .. table.concat(single, ", ") .. " done (preQuestSingle)" end
    end
    for _, q in ipairs(List(Get(db.quests, id, "preQuestGroup"))) do
        if not Done(q) then return "needs " .. q .. " done (preQuestGroup)" end
    end
    for _, q in ipairs(List(Get(db.quests, id, "exclusiveTo"))) do
        if Done(q) or held[q] then return "shut out by " .. q .. " (exclusiveTo)" end
    end
    local function Taken(q) return type(q) == "number" and q ~= 0 and (Done(q) or held[q]) end
    local next = Get(db.quests, id, "nextQuestInChain")
    if Taken(next) then return "the quest after it, " .. next .. ", taken (nextQuestInChain)" end
    local leads = Get(db.quests, id, "breadcrumbForQuestId")
    if Taken(leads) then return "the quest it leads to, " .. leads .. ", taken (breadcrumbForQuestId)" end
    for _, q in ipairs(List(Get(db.quests, id, "breadcrumbs"))) do
        if held[q] then return "a breadcrumb to it, " .. q .. ", in your log (breadcrumbs)" end
    end
    local off = Get(db.quests, id, "disabledByQuest")
    if type(off) == "number" and off ~= 0 and held[off] then return "turned off while " .. off
        .. " is in your log (disabledByQuest)" end
    local untilDone = Get(db.quests, id, "availableUntilCompleted")
    if type(untilDone) == "number" and untilDone ~= 0 and Done(untilDone) then
        return "ended by " .. untilDone .. " done (availableUntilCompleted)"
    end
    local from = Get(db.quests, id, "availableStartingWith")
    if type(from) == "number" and from ~= 0 and not Taken(from) then
        return "needs " .. from .. " taken or done (availableStartingWith)"
    end
    local parent = Get(db.quests, id, "parentQuest")
    if type(parent) == "number" and parent ~= 0 and not held[parent] then
        return "needs its parent " .. parent .. " in your log (parentQuest)"
    end
    local spell = Get(db.quests, id, "requiredSpell")
    if type(spell) == "number" and spell ~= 0 then
        local knows = Knows(math.abs(spell))
        if spell > 0 and not knows then return "needs spell " .. spell .. " (requiredSpell)" end
        if spell < 0 and knows then return "not with spell " .. -spell .. " (requiredSpell)" end
    end
    local most = Num(Get(db.quests, id, "requiredMaxLevel"))
    local level = UnitLevel and UnitLevel("player")
    if most > 0 and type(level) == "number" and not ns.IsSecret(level) and level > most then
        return "for level " .. most .. " and below (requiredMaxLevel)"
    end
    local maxRep = Get(db.quests, id, "requiredMaxRep")
    if type(maxRep) == "table" and type(maxRep[1]) == "number" and type(maxRep[2]) == "number" then
        local have = Standing(maxRep[1])
        if have and have >= maxRep[2] then return "your standing with " .. maxRep[1] .. " too high (requiredMaxRep)" end
    end
    if Shunned(id) then return "its givers will not speak to you (your standing)" end
    if not ns.questChains.Fits(id) then return "not for your race or class" end
    return nil
end
G.Why = Why

-- (2026-12-07, the user's: "If a player comes across a quest with no
-- questieDB data, don't route to the pickup and show on the pickup tooltip
-- 'no questiedb data'") a quest QuestieDB knows only by name, giver and
-- level (Forever's new ones: Mount Hyjal's): nothing to do in it, nowhere to
-- hand it in. Nothing then says whether you may take it either, so the
-- Guide leaves it be and its marker says so.
local function Bare(id)
    if not DB() then return false end
    local function Any(t)
        if type(t) ~= "table" then return false end
        for _, v in pairs(t) do
            if type(v) ~= "table" then return true end
            if Any(v) then return true end
        end
        return false
    end
    if Any(Get(db.quests, id, "objectives")) then return false end
    local text = Get(db.quests, id, "objectivesText")
    if type(text) == "table" then
        for _, line in ipairs(text) do if type(line) == "string" and line ~= "" then return false end end
    end
    if Any(Get(db.quests, id, "finishedBy")) then return false end
    if Get(db.quests, id, "triggerEnd") then return false end
    return true
end
G.Bare = Bare
local function Offered(id, held)
    return Why(id, held) == nil
end
G.Offered = Offered

-- (2026-12-07) /mdlui questwhy <id or name>: why each such quest is or is
-- not one to take now, and what QuestieDB holds on it
function G.Report(what)
    local function Say(t) print("|cffe0b84aMedalUI quest|r " .. t) end
    if not DB() then return Say("QuestieDB is not loaded.") end
    what = tostring(what or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local ids = {}
    if tonumber(what) then
        ids[1] = tonumber(what)
    elseif what ~= "" then
        -- (2026-12-07, in game: a name found nothing by IdsByName) its exact
        -- name first, any case; else every quest whose name holds it
        local Q = db.quests
        if Q.IdsByName then ids = List(Try(Q.IdsByName, what)) end
        if #ids == 0 then
            local want, part = what:lower(), {}
            for _, id in ipairs(List(Try(Q.GetAllIds))) do
                local name = Get(Q, id, "name")
                if type(name) == "string" then
                    local low = name:lower()
                    if low == want then
                        ids[#ids + 1] = id
                    elseif #part < 12 and low:find(want, 1, true) then
                        part[#part + 1] = id
                    end
                end
            end
            if #ids == 0 then ids = part end
        end
    end
    if #ids == 0 then return Say("/mdlui questwhy <quest id, or its name or part of it>") end
    local held = {}
    for _, q in ipairs(ns.questSource.Log and ns.questSource.Log() or {}) do held[q.id] = true end
    for _, id in ipairs(ids) do
        local why = Why(id, held)
        Say(("%d %s: %s%s"):format(id, tostring(Get(db.quests, id, "name") or "?"), why or "yours to take now",
            Bare(id) and "; no QuestieDB data (no objectives, no hand-in): not routed" or ""))
        local parts = {}
        for _, k in ipairs({ "requiredLevel", "questLevel", "preQuestSingle", "preQuestGroup", "exclusiveTo",
            "nextQuestInChain", "breadcrumbForQuestId", "breadcrumbs", "parentQuest", "availableStartingWith",
            "availableUntilCompleted", "disabledByQuest", "requiredSpell", "requiredMaxLevel", "requiredMinRep",
            "requiredMaxRep", "requiredSkill", "requiredRaces", "requiredClasses", "specialFlags", "questFlags",
            "startedBy", "finishedBy", "objectives", "objectivesText", "triggerEnd", "extraObjectives",
            "sourceItemId", "zoneOrSort" }) do
            local v = Get(db.quests, id, k)
            -- (2026-12-07) nested as deep as it goes, cut at 160 letters
            local function Flat(x, depth)
                if type(x) ~= "table" then return tostring(x) end
                if depth > 4 then return "{...}" end
                local out = {}
                for i = 1, math.max(#x, 0) do out[#out + 1] = Flat(x[i], depth + 1) end
                for key, y in pairs(x) do
                    if type(key) ~= "number" or key < 1 or key > #x then out[#out + 1] = tostring(key) .. "="
                        .. Flat(y, depth + 1) end
                end
                return "{" .. table.concat(out, ",") .. "}"
            end
            if type(v) == "table" then
                v = Flat(v, 0)
                if v == "{}" then v = nil elseif #v > 160 then v = v:sub(1, 157) .. "..." end
            end
            if v ~= nil and v ~= 0 then parts[#parts + 1] = k .. "=" .. tostring(v) end
        end
        -- who wrote each part (QuestieDB's owners: its own, Questie's, a
        -- Forever pack's)
        local lib = db.lib
        if lib and lib.GetProvenance then
            local who = {}
            for _, k in ipairs({ "name", "objectives", "finishedBy", "startedBy" }) do
                local o = Try(lib.GetProvenance, "quest", id, k)
                if o then who[#who + 1] = k .. "<" .. tostring(o) end
            end
            if #who > 0 then parts[#parts + 1] = "from " .. table.concat(who, " ") end
        end
        Say("    " .. (#parts > 0 and table.concat(parts, "  ") or "(no requirements)"))
    end
end

-- its chain's steps after it, and their xp
local function Ahead(id)
    local c = ns.questChains.Of(id)
    if not c then return 0, 0, nil end
    local xp, top = 0, nil
    for i = c.at + 1, #c.ids do
        xp = xp + (ns.questChains.XP(c.ids[i]) or 0)
        local l = ns.questChains.Level(c.ids[i])
        if l then top = math.max(top or 0, l) end
    end
    return #c.ids - c.at, xp, top
end

-- (2026-12-01) a quest in the log whose work is done, or that has none (a
-- quest to go and speak to someone: the game may not call it complete),
-- is a hand-in
local function Handing(q)
    return q.state == 1 or (q.state == 0 and #(q.objectives or {}) == 0 and #Work(q.id) == 0)
end

-- (2026-11-29) a dungeon's quest or a raid's: kept off the list. One in
-- the log stays while what is left of it is all out in the world
-- (2026-12-01, the user's: Ragnar Thunderbrew, tagged a dungeon's as its
-- chain is, only a walk to Kharanos): its hand-in, else its work, known
-- and in no dungeon
local function Indoors(q)
    local points = Handing(q) and People(q.id, "finishedBy") or Work(q.id)
    return points.inside == true or #points == 0
end
-- (2026-12-03, the user's: "remove quests that are done in dungeons/
-- instances from the guide, except for their turn-ins") and any quest, the
-- game's tag or not, with work left that is found only inside an instance;
-- done, it comes back as a hand-in where that is out in the world
local function Instanced(id, q)
    if q and Handing(q) and q.kind ~= "dungeon" then
        local points = People(q.id, "finishedBy")
        return points.inside == true and #points == 0
    end
    if q and not Handing(q) and Work(q.id, q).dungeon then return true end
    if q and q.kind == "dungeon" then return Indoors(q) end
    local A = ns.mapQuests
    local f = A and A.Facts and A.Facts(id)
    return f ~= nil and type(f.tag) == "string" and f.tag:find("[DR]") ~= nil
end

-- (2026-11-29, the user's) a PvP quest: kept off the list too. The game's
-- tag first; it may not know an untaken quest's, so QuestieDB's zoneOrSort
-- then: the Battlegrounds sort, or Alterac Valley, Warsong Gulch, Arathi Basin
local PVP_SORT = -25
local PVP_AREAS = { [2597] = true, [3277] = true, [3358] = true }
local function PvP(id)
    if ns.questSource.PvP and ns.questSource.PvP(id) then return true end
    local d = DB()
    local area = d and Get(d.quests, id, "zoneOrSort")
    return area == PVP_SORT or PVP_AREAS[area] == true
end

local function Left(id, q) return Instanced(id, q) or PvP(id) end
G.Instanced, G.PvP = Instanced, PvP

-- (2026-11-29, the user's) A set of quests to take from one giver, named
-- "<name> <numeral>: ..." (Feralas Mission I to XVIII, all Field Captain
-- Arunnel's), is one pick row: "<name> (n)", aimed at the first of the set
-- still to take (the lowest numeral: the giver's list order), ranked by the
-- best XP among them. guide.set = { name, ids, titles } in numeral order.
local ROMAN = { I = 1, V = 5, X = 10, L = 50, C = 100 }
local function Numeral(s)
    if s:find("^%d+$") then return tonumber(s) end
    local n, last = 0, 0
    for i = #s, 1, -1 do
        local v = ROMAN[s:sub(i, i)]
        if not v then return nil end
        if v < last then n = n - v else n, last = n + v, v end
    end
    return n > 0 and n or nil
end
local function SetOf(title)
    local name, numeral = title:match("^(.-)%s+([IVXLC%d]+)%s*:")
    local n = name and name ~= "" and Numeral(numeral)
    if n then return name, n end
end
G.SetOf = SetOf     -- (the harness's way in)

local function Fold(out)
    local sets, order = {}, {}
    for _, q in ipairs(out) do
        local name, n = SetOf(q.title)
        if name then
            local key = name .. "\0" .. tostring(q.guide.npc)
            if not sets[key] then sets[key] = { name = name }; order[#order + 1] = key end
            table.insert(sets[key], { q = q, n = n })
        end
    end
    local gone = {}
    for _, key in ipairs(order) do
        local set = sets[key]
        if #set > 1 then
            table.sort(set, function(a, b) return a.n < b.n end)
            local first, best = set[1].q, 0
            local ids, titles = {}, {}
            for i, m in ipairs(set) do
                ids[i], titles[i] = m.q.id, m.q.title
                best = math.max(best, m.q.guide.xp or 0)
                if i > 1 then gone[m.q] = true end
            end
            local g = first.guide
            g.set = { name = set.name, ids = ids, titles = titles }
            g.xp = best
            g.score = (best + g.chainXP / 2 + 1) / (g.yards / SPEED + 30)
            first.title = ("%s (%d)"):format(set.name, #set)
        end
    end
    if not next(gone) then return out end
    local kept = {}
    for _, q in ipairs(out) do if not gone[q] then kept[#kept + 1] = q end end
    return kept
end

local function Picks(cont, wx, wy, level, held, here)
    local out = {}
    for _, e in ipairs(Index(cont)) do
        local middle = middles[e.map]
        if e.need <= level and e.level <= level + ABOVE
            and (not middle or (middle >= level - ZONE_BELOW and middle <= level + ZONE_ABOVE)) then
            local at, yards, away = Aim(e.points, cont, wx, wy, here)
            -- (2026-12-03, the user's: "pickups are preferred to be shown on
            -- the guide") a dungeon's quest to take stays; only its work
            -- inside is left off once taken. A PvP one does not.
            if yards and yards <= REACH and Offered(e.id, held) and not PvP(e.id) and not Bare(e.id) then
                local steps, chainXP, top = Ahead(e.id)
                -- below the window: only when its chain comes back to your level
                if e.level >= level - BELOW or (top and top >= level - BELOW) then
                    local xp = ns.questChains.XP(e.id) or 0
                    local seconds = yards / SPEED
                    out[#out + 1] = { id = e.id, pick = true, title = ns.questChains.Title(e.id) or ("#" .. e.id),
                        level = e.level, state = 0, tracked = true, objectives = {},
                        guide = { kind = "pick", yards = yards, where = at, away = away, npc = e.npc, xp = xp,
                            steps = steps,
                            chainXP = chainXP, score = (xp + chainXP / 2 + 1) / (seconds + 30) } }
                end
            end
        end
    end
    return Fold(out)
end

-- ------------------------------------------------------- the log's quests
-- (2026-12-04) the counts left to do over its objectives not done: "3/10"
-- leaves 7; one with no count, 1
local function CountsLeft(q)
    local sum = 0
    for _, o in ipairs(q.objectives or {}) do
        if not o.done and type(o.text) == "string" and not ns.IsSecret(o.text) then
            local have, need = ns.questSource.Count(o)
            sum = sum + math.max(0, need - have)
        end
    end
    return sum
end
G.WorkLeft = CountsLeft

-- Whether every objective left needs one more: "x/1", or no count at all.
local function OneEach(q)
    for _, o in ipairs(q.objectives or {}) do
        if not o.done then
            local _, need = ns.questSource.Count(o)
            if need > 1 then return false end
        end
    end
    return true
end
G.OneEach = OneEach

local function Held(q, cont, wx, wy, here, marks)
    local g = { kind = "large" }
    if Handing(q) then
        g.kind = "turnin"
        local points, npc = People(q.id, "finishedBy")
        g.where, g.yards, g.away = Aim(points, cont, wx, wy, here)
        g.npc = npc
    else
        local points = Work(q.id, q)
        local mark = marks and marks[q.id]
        if mark and mark.cont == cont and cont then
            -- the game's marker first; QuestieDB's places, else
            local dx, dy = mark.wx - wx, mark.wy - wy
            g.where, g.yards, g.away = mark, sqrt(dx * dx + dy * dy), false
        else
            g.where, g.yards, g.away = Aim(points, cont, wx, wy, here)
        end
        local spread = Spread(points, cont)
        if OneEach(q) or (spread and spread <= SMALL) then g.kind = "small" end
        g.left = CountsLeft(q)
    end
    if not g.where and here then
        -- no place known: the quest's own map (the game's, or its zone's in the log)
        local map = ns.questSource.MapOf and ns.questSource.MapOf(q)
        local zone = map and ZoneOf(map)
        g.away = zone ~= nil and zone ~= here
    end
    if not g.yards then g.yards = ns.questSource.Distance(q.id) end     -- the game's marker, at least
    if g.kind == "turnin" and g.yards then
        g.steps = Ahead(q.id)
        g.near = g.yards <= (g.steps > 0 and NEAR_CHAIN or NEAR)
    end
    q.guide = g
    return q
end

-- ------------------------------------------------------------- skipped
-- (2026-11-23, the user's) Quests to take the player has ignored
-- (Ctrl+right-click on the row). This character's, in
-- MedalUICharDB.guideIgnored (quest id -> true).
local function Ignores()
    MedalUICharDB = MedalUICharDB or {}
    MedalUICharDB.guideIgnored = MedalUICharDB.guideIgnored or {}
    return MedalUICharDB.guideIgnored
end
function G.Ignored(e)
    return e ~= nil and e.pick and Ignores()[e.id] == true or false
end
function G.Ignore(e)
    if not (e and e.pick) then return end
    local t = Ignores()
    t[e.id] = not t[e.id] or nil
end
-- (2026-11-24, the user's) passed by as an ignored one is: a quest in the
-- log not tracked too. Both go to the list's foot, and the waypoint goes to
-- neither by itself nor by a step; a click on the row still points at it.
local function Skipped(e)
    if e == nil then return false end
    if e.pick then return G.Ignored(e) end
    return e.tracked == false
end
G.Skipped = Skipped

-- ------------------------------------------------------------- the order
local rank, lead = {}, nil      -- the last order (key -> place); its head's key
local seen = {}                 -- the last order's kinds (id -> EntryKey, ! when near)

local function Before(a, b)
    local sa, sb = Skipped(a), Skipped(b)
    if sa ~= sb then return sb end
    local ga, gb = a.guide, b.guide
    -- (2026-11-29) this zone's work, all of it, before any out of it
    if (ga.away == true) ~= (gb.away == true) then return gb.away == true end
    local ta, tb = Tier(ga), Tier(gb)
    if ta ~= tb then return ta < tb end
    local ka, kb = ga.yards and floor(ga.yards / STEP), gb.yards and floor(gb.yards / STEP)
    if (ka == nil) ~= (kb == nil) then return kb == nil end
    if ka and ka ~= kb then return ka < kb end
    if ga.score and gb.score and ga.score ~= gb.score then return ga.score > gb.score end
    local ra, rb = rank[a.id] or huge, rank[b.id] or huge
    if ra ~= rb then return ra < rb end
    return a.id < b.id
end

-- whether n is clearly better than o at the head (both of one tier)
local function Better(n, o)
    local gn, go = n.guide, o.guide
    if not go.yards then return gn.yards ~= nil end
    if not gn.yards then return false end
    local sn, so = gn.yards / SPEED, go.yards / SPEED
    return sn * KEEP_RATIO <= so and so - sn > KEEP_SECONDS
end
G.Better = Better

-- ----------------------------------------------------------------- steps
local focus                     -- the entry key stepped to: the waypoint's, the list left as it is
local claim = false             -- a step was taken: the waypoint is the Guide's again
local order = {}                -- the last list handed out

local function EntryKey(e) return e.guide.kind .. ":" .. e.id end

local function Place(key)
    if not key then return nil end
    for i, e in ipairs(order) do
        if EntryKey(e) == key then return i end
    end
end

local function Ranked(out)
    order = out
    if not Place(focus) then focus = nil end     -- gone from the list, or of another kind now
    local now, moved, kinds = {}, false, {}
    for i, e in ipairs(out) do
        now[e.id] = i
        -- (2026-11-23) its place, or what it is: its work done (a hand-in
        -- now), near enough to hand in first, or skipped now or no longer
        kinds[e.id] = EntryKey(e) .. (e.guide.near and "!" or "") .. (Skipped(e) and "~" or "")
            .. (e.guide.away and ">" or "")
        if rank[e.id] ~= i or seen[e.id] ~= kinds[e.id] then moved = true end
    end
    for id in pairs(rank) do if not now[id] then moved = true end end
    rank, seen = now, kinds
    lead = out[1] and out[1].id
    return out, moved
end

local last = {}                 -- id -> the last plan's guide (frozen: kept)

function G.Plan(frozen)
    if not DB() then return {}, false end
    local level = UnitLevel and UnitLevel("player")
    if type(level) ~= "number" or ns.IsSecret(level) then return {}, false end
    local log = ns.questSource.Log()
    local held = {}
    for _, q in ipairs(log) do held[q.id] = true end
    if frozen then
        -- the last order: the log's quests as they are now, the quests to
        -- take as they were; those new to it last
        local out = {}
        for _, q in ipairs(log) do
            if q.state ~= -1 and not Left(q.id, q) then
                q.guide = last[q.id] or { kind = Handing(q) and "turnin" or "large" }
                out[#out + 1] = q
            end
        end
        for id, g in pairs(last) do
            if g.kind == "pick" and not held[id] and g.entry and ns.db.zoneGuidePicks ~= false then
                out[#out + 1] = g.entry
            end
        end
        table.sort(out, function(a, b)
            local ra, rb = rank[a.id] or huge, rank[b.id] or huge
            if ra ~= rb then return ra < rb end
            return a.id < b.id
        end)
        return Ranked(out)
    end
    local cont, wx, wy = Me()
    local here = HereZone()
    local marks = Marks(here)
    local out = {}
    for _, q in ipairs(log) do
        if q.state ~= -1 and not Left(q.id, q) then out[#out + 1] = Held(q, cont, wx, wy, here, marks) end
    end
    if cont and ns.db.zoneGuidePicks ~= false then
        for _, e in ipairs(Picks(cont, wx, wy, level, held, here)) do out[#out + 1] = e end
    end
    table.sort(out, Before)
    -- the head keeps its place while none of its tier is clearly better
    if lead and out[1] and out[1].id ~= lead and not Skipped(out[1]) then
        for i = 2, #out do
            local e = out[i]
            if e.id == lead then
                if not Skipped(e) and Tier(e.guide) == Tier(out[1].guide)
                    and (e.guide.away == true) == (out[1].guide.away == true) and not Better(out[1], e) then
                    table.remove(out, i)
                    table.insert(out, 1, e)
                end
                break
            end
        end
    end
    last = {}
    for _, e in ipairs(out) do
        last[e.id] = e.guide
        if e.pick then e.guide.entry = e end
    end
    return Ranked(out)
end

-- the head: the one stepped to (unless skipped since: ignored or untracked
-- while the waypoint was on it); else the first the waypoint may go to by itself
function G.Head(list)
    list = list or order
    for _, e in ipairs(list) do
        if focus and EntryKey(e) == focus and not Skipped(e) then return e end
    end
    for _, e in ipairs(list) do
        if not Skipped(e) then return e end
    end
end

-- where a step goes from: the one stepped to; else cur (the tab's row the
-- waypoint is at: the player's own, say); else the head
local function From(cur)
    local i = Place(focus)
    if i then return i end
    for n, e in ipairs(order) do if e == cur then return n end end
    return 1
end

-- the next row down the list (by 1) or up (-1) that is not skipped
local function Toward(cur, by)
    local i = From(cur) + by
    while order[i] and Skipped(order[i]) do i = i + by end
    return order[i]
end

function G.CanNext(cur) return Toward(cur, 1) ~= nil end
function G.CanBack(cur) return #order > 0 and Toward(cur, -1) ~= nil end

-- the waypoint to it (the list drawn again by the caller)
local function Step(cur, by)
    local e = Toward(cur, by)
    if not e then return false end
    focus, claim = EntryKey(e), true
    return true
end
function G.Next(cur) return Step(cur, 1) end
function G.Back(cur) return Step(cur, -1) end

-- (2026-11-27, the user's) the route worked out afresh: the head's hold let
-- go, so the next plan ranks from where you stand as a first look would;
-- the step back at the top, and the waypoint the Guide's again (a
-- player's own given up, as a step does; the claim lets go of what was
-- tried). The caches stay: QuestieDB's spots do not move in a session.
-- The last order stays too: in combat the frozen list is drawn from it.
function G.Restart()
    lead, focus, claim = nil, nil, true
end

-- ----------------------------------------------------------- the waypoint
-- What the Guide set last: { quest } or { map, x, y }. The waypoint is the
-- Guide's to move while it is that, or none; one the player set is theirs.
--
-- (2026-11-23, a C stack overflow in game) Never written from inside a
-- waypoint event: the game fires USER_WAYPOINT_UPDATED and
-- SUPER_TRACKING_CHANGED while a waypoint is being set, part way through
-- (the old one cleared, the new one not yet pointed to). Read then, the
-- waypoint looks like none, so the Guide set its own, whose events came
-- back to it before that call had returned, without end; and a waypoint
-- the player was moving to another quest was taken back. So Steer only
-- says what the Guide would point to; Settle decides a frame later, when
-- the game is done. A waypoint that is not the Guide's is the player's (or
-- the game's): the Guide yields until it is cleared. A target the game
-- would not keep is not set again until the head moves.
local mine, want, tried, wroteAt
local yielded, foreign, pending = false, false, false
local REFUSED = 1               -- seconds: a clear this soon after a write is the game refusing it

local function Now() return GetTime and GetTime() or 0 end

local function Key(e)
    if not e then return nil end
    if e.pick then
        local p = e.guide.where
        return p and ("p" .. p.map .. ":" .. p.x .. ":" .. p.y)
    end
    return "q" .. e.id
end

local function Settle()
    pending = false
    local W = ns.waypoint
    if not (W and W.Has()) then return end
    -- (2026-12-07, the user's) a /way pin comes before the Guide: it waits,
    -- its steps too, until the pin goes (quests/way.lua)
    if ns.way and ns.way.Target() then return end
    local wq, pm = W.Quest(), W.PointAt()
    local any = wq ~= nil or pm ~= nil
    local ours = mine and (mine.quest and wq == mine.quest
        or mine.map and W.IsPoint(mine.map, mine.x, mine.y)) or false
    if foreign then
        foreign = false
        if not any then
            yielded = false
            -- cleared by the player: the Guide may point again; cleared at
            -- once after the Guide's write: the game would not keep it
            if Now() - (wroteAt or -REFUSED) > REFUSED then tried = nil end
        end
    end
    -- a step taken: the waypoint is the Guide's again, whoever set it
    if claim then
        claim, yielded, tried, ours = false, false, nil, true
    end
    local e = want
    if yielded or not (ns.db.zoneGuideWaypoint and e) then return end
    if any and not ours then
        yielded, mine, focus = true, nil, nil   -- someone else's (no step taken holds)
        return
    end
    local key = Key(e)
    if not key or key == tried then return end
    if e.pick then
        local p = e.guide.where
        if W.IsPoint(p.map, p.x, p.y) then return end
        -- (named first: the game's events from the write, looked at a
        -- frame later, find it the Guide's)
        tried, wroteAt, mine = key, Now(), { map = p.map, x = p.x, y = p.y }
        pcall(W.Point, p.map, p.x, p.y)
    else
        if wq == e.id then return end
        tried, wroteAt, mine = key, Now(), { quest = e.id }
        pcall(W.Set, e.id)
    end
end
G.Settle = Settle

local function Soon()
    if pending then return end
    pending = true
    if C_Timer and C_Timer.After then C_Timer.After(0, Settle) else Settle() end
end

-- the entry the waypoint should be at (the list's head), set a frame later
function G.Steer(e)
    want = e
    if Key(e) ~= tried or foreign or claim then Soon() end
end

-- any change, the Guide's own too: looked at a frame later
if ns.waypoint then
    ns.waypoint.OnChange(function()
        foreign = true
        Soon()
    end)
end

-- forgotten with the plan: a new character's, a reload's
function G.Mine() return mine end
function G.Yielded() return yielded end

-- --------------------------------------------------------------- suggest
-- The nearest map on this continent whose quests' middle level is yours:
-- its name (from the maps the index has seen)
function G.Suggest()
    if not DB() then return nil end
    local level = UnitLevel and UnitLevel("player")
    local cont, wx, wy = Me()
    if not cont or type(level) ~= "number" then return nil end
    Index(cont)
    local best, bd
    for map, middle in pairs(middles) do
        if math.abs(middle - level) <= 2 then
            local c, mx, my = World(map, 50, 50)
            if c == cont then
                local d = (mx - wx) ^ 2 + (my - wy) ^ 2
                if not bd or d < bd then best, bd = map, d end
            end
        end
    end
    local info = best and C_Map.GetMapInfo and C_Map.GetMapInfo(best)
    return info and info.name
end

-- (the harness's way back to a first look)
function G.Reset()
    db, areas, spotsOf, workOf, index, middles, zoneOf = nil, nil, {}, {}, {}, {}, {}
    rank, lead, last, mine, seen, handed = {}, nil, {}, nil, {}, {}
    want, tried, wroteAt, yielded, foreign, pending = nil, nil, nil, false, false, false
    focus, claim, order = nil, false, {}
end

-- what can be taken changes with what was handed in, and with your level
ns.On("PLAYER_LEVEL_UP", function() lead = nil end)
ns.On("QUEST_TURNED_IN", function(_, id) if type(id) == "number" then handed[id] = true end end)
