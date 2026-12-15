-- tools/harness/available.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local ns = H.ns
function AvailablePass()
    local A, W = ns.mapQuests, ns.waypoint
    local quests = {
        [401] = { name = "Open Road", questLevel = 30, requiredLevel = 26, startedBy = { { 3001 } } },
        [402] = { name = "Second Errand", questLevel = 31, requiredLevel = 27, startedBy = { { 3001 } } },
        [403] = { name = "Done Already", questLevel = 30, startedBy = { { 3001 } } },
        [404] = { name = "In The Log", questLevel = 30, startedBy = { { 3002 } }, finishedBy = { { 3011 } } },
        [405] = { name = "Locked", questLevel = 30, startedBy = { { 3002 } }, preQuestSingle = { 999 } },
        [406] = { name = "Too High", questLevel = 35, requiredLevel = 32, startedBy = { { 3002 } } },
        [407] = { name = "Grey One", questLevel = 12, requiredLevel = 8, startedBy = { { 3003 } } },
        [408] = { name = "Daily Hunt", questLevel = 30, specialFlags = 1, startedBy = { { 3003 } } },
        [409] = { name = "Orcs Only", questLevel = 30, startedBy = { { 3002 } }, requiredRaces = 8589934770 },
        [410] = { name = "Board Notice", questLevel = 29, startedBy = { nil, { 5001 } } },
        [411] = { name = "Trade Work", questLevel = 30, startedBy = { { 3002 } }, requiredSkill = { 164, 50 } },
        [412] = { name = "Other Zone", questLevel = 30, startedBy = { { 3004 } } },
        -- (2026-11-28) the game's colours: 25 green, 34 orange
        [413] = { name = "Far Above", questLevel = 34, requiredLevel = 28, startedBy = { { 3001 } } },
        [414] = { name = "Five Below", questLevel = 25, requiredLevel = 20, startedBy = { { 3001 } } },
        -- (2026-11-28) to take early, red: 35, and 37 (its required level the limit)
        [415] = { name = "Early Bird", questLevel = 35, requiredLevel = 29, startedBy = { { 3005 } } },
        [416] = { name = "Far Too Early", questLevel = 37, requiredLevel = 30, startedBy = { { 3005 } } },
        -- (2026-11-28) the factions: a Horde giver's, an Alliance one's, one both take
        [417] = { name = "For the Horde", questLevel = 30, requiredLevel = 25, startedBy = { { 3016 } } },
        [418] = { name = "For the Alliance", questLevel = 30, requiredLevel = 25, startedBy = { { 3017 } } },
        [419] = { name = "Neutral Ground", questLevel = 30, requiredLevel = 25, startedBy = { { 3018 } } },
        -- (2026-12-02, the user's) a festival's giver, friendly to both, in
        -- each side's capital: yours alone shown (Stormwind's 85,95 to the
        -- Alliance, Orgrimmar's 80,90 to the Horde)
        [437] = { name = "Lunar Fireworks", questLevel = 30, requiredLevel = 25, startedBy = { { 3019 } } },
        -- (2026-11-29) what a quest is: a dungeon's and an elite one at one
        -- giver (the badge: D); a chain's middle step (421 done, 422 next);
        -- a dungeon's by its zone alone (area 12, map 49, a dungeon); a raid's
        [420] = { name = "Middle Link", questLevel = 30, requiredLevel = 25, startedBy = { { 3007 } },
            preQuestSingle = { 421 }, nextQuestInChain = 422 },
        [421] = { name = "First Link", questLevel = 29, startedBy = { { 3099 } } },
        [422] = { name = "Last Link", questLevel = 31, startedBy = { { 3099 } } },
        [423] = { name = "Deep Halls", questLevel = 31, requiredLevel = 26, startedBy = { { 3006 } } },
        [424] = { name = "Ogre Mound", questLevel = 30, requiredLevel = 26, startedBy = { { 3006 } } },
        [425] = { name = "Crypt Errand", questLevel = 30, requiredLevel = 26, startedBy = { { 3008 } }, zoneOrSort = 12 },
        [426] = { name = "Dragon Lair", questLevel = 31, requiredLevel = 26, startedBy = { { 3009 } } },
        [427] = { name = "Lone Brute", questLevel = 30, requiredLevel = 26, startedBy = { { 3010 } } },
        -- a chain's step beside an elite one (the badge: +, whichever is
        -- listed first); a zone that is no dungeon's (no D)
        [428] = { name = "Brute Trail", questLevel = 29, requiredLevel = 25, startedBy = { { 3010 } },
            preQuestSingle = { 421 } },
        -- (2026-11-29) an elite one where 404, in the log, is handed in: no badge
        [430] = { name = "Hand In Here", questLevel = 30, requiredLevel = 26, startedBy = { { 3011 } } },
        [432] = { name = "Across The Sea", questLevel = 30, requiredLevel = 26, startedBy = { { 3013 } } },
        -- (2026-11-29) a giver whose place is on no map: its tooltip lists it
        -- (2026-11-29, the user's: "D" and "+" joined) an elite dungeon's,
        -- an elite raid's, and a group's in a dungeon's zone: D+, R+, D+
        [434] = { name = "Elite Halls", questLevel = 31, requiredLevel = 26, startedBy = { { 3032 } } },
        [435] = { name = "Raid Brutes", questLevel = 32, requiredLevel = 26, startedBy = { { 3032 } } },
        [436] = { name = "Crypt Brutes", questLevel = 30, requiredLevel = 26, startedBy = { { 3032 } }, zoneOrSort = 12 },
        [433] = { name = "Nowhere Errand", questLevel = 29, requiredLevel = 25, startedBy = { { 3031 } } },
        [431] = { name = "Over The Border", questLevel = 30, requiredLevel = 26, startedBy = { { 3012 } } },
        [429] = { name = "Field Work", questLevel = 30, requiredLevel = 26, startedBy = { { 3010 } }, zoneOrSort = 10 },
    }
    -- the game's tags: 81 a dungeon's, 1 a group's, 62 a raid's; isElite alone
    local tags = { [421] = { tagID = 81 }, [422] = { tagID = 1 }, [430] = { tagID = 1 }, [423] = { tagID = 81 }, [424] = { tagID = 1 }, [426] = { tagID = 62 },
        [427] = { tagID = 0, isElite = true }, [434] = { tagID = 81, isElite = true },
        [435] = { tagID = 62, isElite = true }, [436] = { tagID = 1 } }
    -- (2026-11-29) the chain's other steps: 1000 (1k) and 850 (under a
    -- thousand); 421 a dungeon's, 422 a group's: their tags on the Shift list
    local xps = { [420] = { 30, 1450 }, [424] = { 30, 2400 }, [421] = { 29, 1000 }, [422] = { 31, 850 } }
    local npcs = {
        [3001] = { name = "Ranger Hale", spawns = { [10] = { { 40, 50 } } } },
        [3002] = { name = "Quartermaster", spawns = { [10] = { { 60, 20 } } } },
        [3003] = { name = "Old Widow", spawns = { [10] = { { 20, 80 }, { 22, 82 } } } },
        [3004] = { name = "Far Scout", spawns = { [11] = { { 50, 50 } } } },
        [3005] = { name = "Veteran", spawns = { [10] = { { 70, 70 } } } },
        [3016] = { name = "Grunt", friendlyToFaction = "H", spawns = { [10] = { { 58, 28 } } } },
        [3017] = { name = "Guard", friendlyToFaction = "A", spawns = { [10] = { { 62, 22 } } } },
        [3018] = { name = "Goblin", friendlyToFaction = "AH", spawns = { [10] = { { 64, 24 } } } },
        [3019] = { name = "Harbinger", friendlyToFaction = "AH",
            spawns = { [1637] = { { 80, 90 } }, [1519] = { { 85, 95 } } } },
        [3006] = { name = "Delver", spawns = { [10] = { { 30, 5 } } } },
        [3007] = { name = "Chainer", spawns = { [10] = { { 34, 6 } } } },
        [3008] = { name = "Gravedigger", spawns = { [10] = { { 38, 7 } } } },
        [3009] = { name = "Dragonkin", spawns = { [10] = { { 42, 8 } } } },
        [3010] = { name = "Brute Hunter", spawns = { [10] = { { 46, 9 } } } },
        [3011] = { name = "Turn-in Clerk", spawns = { [10] = { { 50, 10 } } } },
        -- (2026-11-29) zone 51, between 47 and 48: its givers on both their
        -- maps too (47's 1 to 1.5, 48's -0.5 to 0: OpenMap keeps the zones
        -- round the one under the view drawn); 47's on 48's map, further than
        -- half a width (-1.5 to -0.5), not
        [3013] = { name = "Overseas", spawns = { [14] = { { 50, 50 } } } },
        [3032] = { name = "Elite Warden", spawns = { [10] = { { 66, 76 } } } },
        [3031] = { name = "Unmapped", spawns = { [99999] = { { 50, 50 } } } },
        [3012] = { name = "Next Door", spawns = { [13] = { { 50, 50 }, { 99, 50 } } } },
    }
    local objects = { [5001] = { name = "Wanted Board", spawns = { [10] = { { 45, 55 } } } } }
    local ids = {}
    for id in pairs(quests) do ids[#ids + 1] = id end
    table.sort(ids)
    local hadLog = C_QuestLog
    C_QuestLog = C_QuestLog or {}
    -- the game's maps: zones 47 and 48 on continent 1414, side by side
    local mapWas = C_Map
    local playerMap = 47
    C_Map = setmetatable({
        GetMapInfo = function(m) return ({ [47] = { parentMapID = 1414, mapType = 3 },
            [48] = { parentMapID = 1414, mapType = 3 }, [51] = { parentMapID = 1414, mapType = 3 },
            [49] = { parentMapID = 47, mapType = 4 }, [1414] = { parentMapID = 946, mapType = 2 },
            [946] = { mapType = 1 }, [52] = { parentMapID = 1415, mapType = 3 },
            [1415] = { parentMapID = 946, mapType = 2 } })[m] end,
        GetMapRectOnMap = function(m, outer)
            -- (2026-11-29) the world's: 52, on another continent, beside 47 there
            -- (never drawn on 47's map: the continents' rects are not one space)
            if outer == 946 then
                local rc = ({ [47] = { 0.2, 0.4, 0.3, 0.5 }, [52] = { 0.4, 0.5, 0.3, 0.5 } })[m]
                if rc then return unpack(rc) end
                return nil
            end
            if outer ~= 1414 then return nil end
            if m == 47 then return 0.2, 0.4, 0.3, 0.5 end
            if m == 48 then return 0.5, 0.7, 0.3, 0.5 end
            -- (2026-11-29) 51 beside 47, on its right: on 47's map from 1 to 1.5
            if m == 51 then return 0.4, 0.5, 0.3, 0.5 end
        end,
        GetBestMapForUnit = function() return playerMap end,
    }, { __index = mapWas })
    local was = { LibQuestieDB, QuestDB, NpcDB, ObjectDB, ItemDB, WorldMapFrame, MapCanvasDataProviderMixin,
        CreateFromMixins, C_QuestLog.IsQuestFlaggedCompleted, Questie, ns.questSource.Log, UnitLevel, UnitRace,
        GetQuestDifficultyColor, QuestDifficultyColors, UnitFactionGroup, C_QuestLog.GetQuestTagInfo,
        GetMaxPlayerLevel }
    C_QuestLog.GetQuestTagInfo = function(id) return tags[id] end
    local faction = "Alliance"
    UnitFactionGroup = function() return faction end
    -- the game's colours at 30: red from 35, orange 33 and 34, yellow from
    -- 28, green from 25, grey below; one of its own tables, as the game's
    local D = { impossible = { r = 1, g = 0.1, b = 0.1 }, verydifficult = { r = 1, g = 0.5, b = 0.25 },
        difficult = { r = 1, g = 0.82, b = 0 }, standard = { r = 0.25, g = 0.75, b = 0.25 },
        trivial = { r = 0.5, g = 0.5, b = 0.5 } }
    QuestDifficultyColors = D
    GetQuestDifficultyColor = function(l)
        local d = l - 30
        return d >= 5 and D.impossible or d >= 3 and D.verydifficult or d >= -2 and D.difficult
            or d >= -5 and D.standard or D.trivial
    end
    LibQuestieDB = { RequireContract = function(v) return v == 4 end, Support = { Get = function(n)
        if n == "ZoneDB" then
            return { private = { areaIdToUiMapId = "return { [10] = 47, [11] = 48, [12] = 49, [13] = 51, [14] = 52,"
                .. " [1637] = 47, [1519] = 47 }" } }
        end
        if n == "QuestXP" then return { db = xps } end
    end } }
    QuestDB = { GetAllIds = function() return ids end, Exists = function(id) return quests[id] ~= nil end,
        Get = function(id, k)
            local q = quests[id]
            if not q then return nil end
            -- (2026-12-07) handed in where it is given, as most are, unless
            -- a quest says it is bare (QuestieDB's name, giver and level alone)
            if k == "finishedBy" and q.finishedBy == nil and not q.bare then return q.startedBy or {} end
            if k == "startedBy" or k == "finishedBy" or k == "objectives" then return q[k] or {} end
            if k == "requiredLevel" or k == "specialFlags" or k == "requiredRaces"
                or k == "requiredClasses" then return q[k] or 0 end
            return q[k]
        end }
    NpcDB = { Get = function(id, k) return npcs[id] and npcs[id][k] end }
    ObjectDB = { Get = function(id, k) return objects[id] and objects[id][k] end }
    ItemDB = { Get = function() return nil end }
    C_QuestLog.IsQuestFlaggedCompleted = function(id) return id == 403 or id == 421 end
    ns.questSource.Log = function() return { { id = 404 } } end
    UnitLevel = function() return 30 end
    UnitRace = function() return "Human", "Human", 1 end
    -- the world map: its canvas 1000 by 600, at a zoom
    local canvas = CreateFrame("Frame", nil, UIParent)
    canvas:SetSize(1000, 600)
    local providers, zoom, mapID = {}, 1, 47
    local map = CreateFrame("Frame", "WorldMapFrame", UIParent)
    map.shown = true
    function map:AddDataProvider(p) providers[#providers + 1] = p; p.owningMap = self; if p.OnAdded then p:OnAdded(self) end end
    map.GetMapID = function() return mapID end
    map.GetCanvas = function() return canvas end
    map.GetCanvasScale = function() return zoom end
    -- (2026-12-01) its levels manager, as Blizzard_WorldMap deals them: the
    -- markers one under the game's quest pins
    local levels = { definitions = { PIN_FRAME_LEVEL_AREA_POI = { startLevel = 40, range = 1 },
        PIN_FRAME_LEVEL_ACTIVE_QUEST = { startLevel = 120, range = 35 } } }
    map.GetPinFrameLevelsManager = function() return levels end
    WorldMapFrame = map
    MapCanvasDataProviderMixin = { OnAdded = function(self, m) self.owningMap = m end,
        GetMap = function(self) return self.owningMap end, OnMapChanged = function(self) self:RefreshAllData() end }
    CreateFromMixins = CreateFromMixins or function(...)
        local o = {}
        for _, m in ipairs({ ... }) do for k, v in pairs(m) do o[k] = v end end
        return o
    end
    ns.questGuide.Reset()
    print("available ready", "guide=" .. tostring(ns.questGuide.Ready()), "on=" .. tostring(A.On()),
        "attached=" .. tostring(A.Attach()), "providers=" .. #providers)
    -- (2026-12-07, the user's: Mount Hyjal's quests shown, none given) the
    -- rest of what Questie asks before it shows one to take, each field on a
    -- quest of its own, then put back
    ;(function()
        local G, held = ns.questGuide, { [404] = true }
        local done = C_QuestLog.IsQuestFlaggedCompleted
        local level, spell = UnitLevel, IsPlayerSpell
        local cases = {
            { "starts with one not taken", { availableStartingWith = 9001 } },
            { "starts with one held", { availableStartingWith = 404 } },
            { "starts with one done", { availableStartingWith = 403 } },
            { "ended by one done", { availableUntilCompleted = 403 } },
            { "the next one done", { nextQuestInChain = 421 } },
            { "leads to one held", { breadcrumbForQuestId = 404 } },
            { "a breadcrumb to it held", { breadcrumbs = { 404 } } },
            { "off while one held", { disabledByQuest = 404 } },
            { "its parent not held", { parentQuest = 9002 } },
            { "its parent held", { parentQuest = 404 } },
            { "a spell not known", { requiredSpell = 777 } },
            { "a spell known, not wanted", { requiredSpell = -778 } },
            { "level 25 at most", { requiredMaxLevel = 25 } },
            { "none of these", {} },
        }
        IsPlayerSpell = function(id) return id == 778 end
        local out = {}
        for _, c in ipairs(cases) do
            quests[9100] = { name = "Test", questLevel = 30, requiredLevel = 25 }
            for k, v in pairs(c[2]) do quests[9100][k] = v end
            out[#out + 1] = c[1] .. ": " .. tostring(G.Why(9100, held) or "takeable")
        end
        -- /mdlui questwhy: by id, by its name in any case, by part of it
        quests[9100] = { name = "Cluck! Cluck!", questLevel = 54, requiredLevel = 50, availableStartingWith = 9001,
            bare = true }
        ids[#ids + 1] = 9100
        local said, pr = {}, print
        print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
        G.Report("9100")
        G.Report("cluck! cluck!")
        G.Report("Cluck")
        G.Report("")
        print = pr
        table.remove(ids)
        quests[9100] = nil
        IsPlayerSpell = spell
        for _, line in ipairs(out) do print("available why", line) end
        for _, line in ipairs(said) do print("available questwhy", line) end
        -- (2026-12-07, the user's) a quest QuestieDB knows only by name and
        -- giver: "No QuestieDB data" under it on its giver's tooltip
        quests[402].bare = true
        local rows = {}
        for _, r in ipairs(A.Rows(3001)) do rows[#rows + 1] = tostring(r.left) .. (r.indent and "@" .. r.indent or "") end
        print("available bare", "bare=" .. tostring(G.Bare(402)) .. "/" .. tostring(G.Bare(401)),
            "rows=" .. table.concat(rows, " / "))
        quests[402].bare = nil
    end)()
    local function show(tag)
        providers[1]:RefreshAllData()
        local pins, used = A.Pins()
        local o = {}
        for i = 1, used do
            local p = pins[i]
            local qs = {}
            for _, q in ipairs(p.at.quests) do
                qs[#qs + 1] = q.id .. (q.daily and "d" or "") .. (q.high and "h" or "") .. (q.tag or "")
                    .. (q.chain and ("c" .. q.chain.at .. "/" .. q.chain.n) or "")
            end
            local pt = p.points.CENTER
            local v = p.icon.vertex or { 1, 1, 1 }
            -- (2026-11-29) the corner badge, as drawn: its letter or the link
            local badge = ""
            if p.ring.shown then
                badge = " badge=" .. (p.letter.shown and tostring(p.letter.text) or "")
                    .. (p.glyph.shown and "link" or "") .. "@" .. tostring(p.ring.w)
            end
            o[#o + 1] = string.format("%s@%d:%g,%g[%s] %s%s%s %gx%g s=%.2f at=%.1f,%.1f", tostring(p.at.name),
                p.at.map, p.at.x, p.at.y, table.concat(qs, ","), (p.icon.texture or "?"):match("([^\\]+)$"),
                (v[1] == 1 and v[2] == 1 and v[3] == 1) and "" or string.format(" tint=%.2f,%.2f,%.2f", v[1], v[2], v[3]),
                badge, p.w, p.h,
                p.scale or 1, pt and pt[3] or 0, pt and pt[4] or 0)
        end
        print("available " .. tag, used .. " pins", table.concat(o, " | "))
    end
    show("level 30")
    print("available pin level", tostring(A.Pins()[1]:GetFrameLevel()) .. " (the area POIs' 40, under the quest pins' 120)")
    faction = "Horde"
    show("horde")
    faction = "Alliance"
    -- a client without the game's colour table: the same rule by levels
    QuestDifficultyColors = nil
    show("level 30, no colour table")
    QuestDifficultyColors = D
    -- the options
    ns.SetOption("mapQuestsLevels", "all")
    show("levels any")
    ns.SetOption("mapQuestsLevels", "near")
    -- higher quests: none, and their tooltip
    ns.SetOption("mapQuestsHigh", false)
    show("no higher")
    ns.SetOption("mapQuestsHigh", true)
    do
        providers[1]:RefreshAllData()
        local shown, n = A.Pins()
        local tip = {}
        local add, text = GameTooltip.AddLine, GameTooltip.SetText
        GameTooltip.AddLine = function(_, t) tip[#tip + 1] = tostring(t) end
        GameTooltip.SetText = function(_, t) tip[#tip + 1] = tostring(t) end
        for i = 1, n do if shown[i].at.name == "Veteran" then shown[i].scripts.OnEnter(shown[i]) end end
        GameTooltip.AddLine, GameTooltip.SetText = add, text
        print("available higher tip", table.concat(tip, " / "))
    end
    -- (2026-11-29) look A: the tag after the level, the XP to the right,
    -- the chain's step under; none at the top level
    do
        local function tipOf(name, tag)
            providers[1]:RefreshAllData()
            local shown, n = A.Pins()
            local Tip, got = ns.Tip, nil
            ns.Tip = function(_, _, spec) got = spec end
            for i = 1, n do if shown[i].at.name == name then shown[i].scripts.OnEnter(shown[i]) end end
            ns.Tip = Tip
            local o = {}
            for _, part in ipairs(got or {}) do
                if part then
                    local t = {}
                    for k = 1, 3 do if part[k] ~= nil and type(part[k]) ~= "table" then t[#t + 1] = tostring(part[k]) end end
                    o[#o + 1] = table.concat(t, "|")
                end
            end
            print("available tip " .. tag, table.concat(o, " / "), got and got.redraw and "redraw" or "")
        end
        tipOf("Delver", "dungeon + elite")
        tipOf("Chainer", "chain")
        tipOf("Elite Warden", "joined tags (D+, R+)")
        -- (2026-11-29) Shift held: the chain's steps, done dim, this one gold;
        -- written again as it goes down (spec.redraw)
        local shift = IsShiftKeyDown
        IsShiftKeyDown = function() return true end
        tipOf("Chainer", "chain, Shift")
        tipOf("Brute Hunter", "chain of two, Shift")
        IsShiftKeyDown = shift
        tipOf("Delver", "no chain: no hint")
        tipOf("Gravedigger", "by zone")
        tipOf("Dragonkin", "raid")
        tipOf("Brute Hunter", "elite flag")
        GetMaxPlayerLevel = function() return 30 end
        tipOf("Chainer", "top level")
        GetMaxPlayerLevel = was[18]
        -- (2026-11-29) an NPC's quests to take, for its unit tooltip: as its
        -- marker's; none for one that gives none, one of the other side, or
        -- with the markers off
        local function rowsOf(npc, tag)
            local o = {}
            for _, r in ipairs(A.Rows(npc)) do
                local c = r.color or {}
                o[#o + 1] = string.format("%s%s%s@%d(%.2f,%.2f,%.2f)", r.left, r.right ~= "" and "=" or "", r.right,
                    r.indent or 0, c[1] or -1, c[2] or -1, c[3] or -1)
            end
            print("available unit rows " .. tag, #o, table.concat(o, " | "))
        end
        rowsOf(3006, "Delver")
        rowsOf(3007, "Chainer")
        rowsOf(3005, "Veteran, above")
        rowsOf(3016, "the Horde's")
        rowsOf(3002, "Quartermaster, one in the log")
        -- a grey one (Old Widow's 407, level 12): in the tooltip, though the
        -- marker leaves it out at levels Near
        rowsOf(3003, "Old Widow, a grey one")
        -- (2026-11-29, the user's: "always") the markers' options asked
        -- nothing: repeatable ones with Repeatable off; a giver on no map
        ns.SetOption("mapQuestsRepeatable", false)
        rowsOf(3003, "Old Widow, repeatable off")
        ns.SetOption("mapQuestsRepeatable", true)
        rowsOf(3031, "Unmapped")
        rowsOf(3032, "Elite Warden, joined tags")
        rowsOf(9999, "none")
        rowsOf(nil, "no id")
        ns.SetOption("mapQuests", false)
        rowsOf(3006, "markers off")
        ns.SetOption("mapQuests", true)
        -- Forever's global: the tag by id, no table
        local cq = C_QuestLog.GetQuestTagInfo
        C_QuestLog.GetQuestTagInfo = nil
        GetQuestTagInfo = function(id) return ({ [423] = 81, [424] = 1, [426] = 62 })[id] end
        print("available global tags", tostring(ns.questSource.Tag(423)), tostring(ns.questSource.Tag(424)),
            tostring(ns.questSource.Tag(426)), tostring(ns.questSource.Tag(401)))
        GetQuestTagInfo = nil
        C_QuestLog.GetQuestTagInfo = cq
    end
    ns.SetOption("mapQuestsRepeatable", false)
    show("no repeatable")
    ns.SetOption("mapQuestsRepeatable", true)
    -- a zoom: the same size on the screen, at the same place
    zoom = 2
    ns.SetOption("mapQuestsSize", 24)
    providers[1]:OnCanvasScaleChanged()
    show("zoom 2, size 24")
    zoom = 1
    ns.SetOption("mapQuestsSize", 18)
    -- another map: its own giver only
    mapID = 48
    providers[1]:OnMapChanged()
    show("map 48")
    -- (2026-11-28, the user's: "add all zones as the default option") the
    -- continent: both zones' givers, at their places on it
    mapID = 1414
    providers[1]:OnMapChanged()
    show("continent, all zones")
    -- a click there: the waypoint on the giver's own map
    do
        local shown, n = A.Pins()
        local point, said = ns.waypoint.Point, nil
        ns.waypoint.Point = function(m, x, y) said = m .. " " .. x .. "," .. y return true end
        for i = 1, n do
            if shown[i].at.map == 48 then shown[i].scripts.OnClick(shown[i], "LeftButton") end
        end
        ns.waypoint.Point = point
        print("available continent click", "waypoint=" .. tostring(said))
    end
    -- only the zone you are in: on the continent, its givers alone; the
    -- other zone's map, none; moved there, its own
    ns.SetOption("mapQuestsZones", "here")
    show("continent, your zone")
    mapID = 48
    show("map 48, your zone 47")
    playerMap = 48
    show("map 48, your zone 48")
    playerMap = 47
    ns.SetOption("mapQuestsZones", "all")
    mapID = 47
    -- a click: the waypoint at the giver
    providers[1]:RefreshAllData()
    local pins = A.Pins()
    local said
    local point = W.Point
    W.Point = function(m, x, y) said = m .. " " .. x .. "," .. y return true end
    pins[1].scripts.OnClick(pins[1], "LeftButton")
    -- (2026-12-13, the user's) Alt-click: F1's page for its quest, no waypoint
    local tipped, tipOn, qt, alt, qh = nil, ns.QuestTipOn, ns.QuestTip, IsAltKeyDown, ns.QuestHover
    local said1, hover = said, nil
    said = nil
    ns.QuestTipOn = function() return true end
    ns.QuestHover = function(_, id) hover = id end
    ns.QuestTip = function() tipped = hover return true end
    IsAltKeyDown = function() return true end
    pins[1].scripts.OnClick(pins[1], "LeftButton")
    print("available pin alt-click", "f1 quest=" .. tostring(tipped), "waypoint=" .. tostring(said),
        "after=" .. tostring(hover))
    ns.QuestTipOn, ns.QuestTip, ns.QuestHover = tipOn, qt, qh
    -- (2026-12-13, the user's) neither F1 addon: the click says what's
    -- missing in the chat, once however fast it's clicked again, no waypoint
    local said2, pr, told = said, print, {}
    said = nil
    print = function(...) told[#told + 1] = table.concat({ ... }, " ") end
    pins[1].scripts.OnClick(pins[1], "LeftButton")
    pins[1].scripts.OnClick(pins[1], "LeftButton")
    print = pr
    print("available pin alt-click, no F1", "said=" .. #told, (told[1] or "-"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""),
        "waypoint=" .. tostring(said))
    said = said2
    IsAltKeyDown = alt
    said = said1
    W.Point = point
    local tip = {}
    local add, text = GameTooltip.AddLine, GameTooltip.SetText
    GameTooltip.AddLine = function(_, t) tip[#tip + 1] = tostring(t) end
    GameTooltip.SetText = function(_, t) tip[#tip + 1] = tostring(t) end
    pins[1].scripts.OnEnter(pins[1])
    GameTooltip.AddLine, GameTooltip.SetText = add, text
    print("available click", "waypoint=" .. tostring(said), "tip=" .. table.concat(tip, " / "))
    -- (2026-12-07, the user's) Shift-click: its quests linked in chat, no
    -- waypoint; the game's quest pins (objectives, hand-ins) link too, once
    ;(function()
        local links, said2 = {}, nil
        local lic, imc, gql, chat = ns.LinkInChat, IsModifiedClick, GetQuestLink, ChatEdit_GetActiveWindow
        ns.LinkInChat = function(l) links[#links + 1] = l end
        IsModifiedClick = function(k) return k == "CHATLINK" end
        GetQuestLink = function(id) if id == 404 then return "|Hquest:404:30|h[In the log]|h" end end
        W.Point = function(m, x, y) said2 = m .. " " .. x .. "," .. y return true end
        pins[1].scripts.OnClick(pins[1], "LeftButton")
        print("available shift-click", "waypoint=" .. tostring(said2), "links=" .. table.concat(links, " "))
        -- the game's pins: one made before the hook, one after (from the mixin)
        links = {}
        local game = {}
        QuestPinMixin = { OnMouseClickAction = function(self, b) game[#game + 1] = "game:" .. self.questID .. ":" .. b end }
        local early = CreateFromMixins(QuestPinMixin)
        early.questID = 404
        map.EnumeratePinsByTemplate = function(_, t)
            local list = t == "QuestPinTemplate" and { early } or {}
            local i = 0
            return function() i = i + 1 return list[i] end
        end
        A.HookGamePins()
        A.HookGamePins()        -- (twice: hooked once)
        local late = CreateFromMixins(QuestPinMixin)
        late.questID = 404
        early:OnMouseClickAction("LeftButton")
        late:OnMouseClickAction("LeftButton")
        IsModifiedClick = function() return false end
        late:OnMouseClickAction("LeftButton")
        print("available game pins", table.concat(game, " "), "links=" .. table.concat(links, " | "))
        -- the game's own click linked it already (chat open): not twice
        links = {}
        IsModifiedClick = function(k) return k == "CHATLINK" end
        local box = { GetText = function() return "see |Hquest:404:30|h[In the log]|h" end }
        ChatEdit_GetActiveWindow = function() return box end
        late:OnMouseClickAction("LeftButton")
        print("available game pin, already in chat", "links=" .. #links)
        ns.LinkInChat, IsModifiedClick, GetQuestLink, ChatEdit_GetActiveWindow = lic, imc, gql, chat
        W.Point = point
        QuestPinMixin, map.EnumeratePinsByTemplate = nil, nil
    end)()
    -- (2026-11-29) /mdlui maptrace: a redraw, another addon hiding a marker,
    -- a hover; printed and off
    do
        local said = {}
        local pr = print
        print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
        A.Trace()
        providers[1]:RefreshAllData()
        local shown = A.Pins()
        shown[1].scripts.OnEnter(shown[1])
        shown[1].scripts.OnLeave(shown[1])
        shown[2]:Hide()
        shown[2]:SetAlpha(0.5)
        A.Trace()
        print = pr
        for _, line in ipairs(said) do
            print("available trace", (line:gsub("^|c%x+MedalUI map|r ", ""):gsub("^%d+%.%d+ ", "")))
        end
        providers[1]:RefreshAllData()
    end
    -- Questie with its own: these step aside, unless asked
    Questie = { db = { profile = { enableAvailable = true } } }
    show("beside Questie")
    ns.SetOption("mapQuestsWithQuestie", true)
    show("with Questie too")
    ns.SetOption("mapQuestsWithQuestie", false)
    Questie = was[10]
    ns.SetOption("mapQuests", false)
    show("off")
    ns.SetOption("mapQuests", true)
    -- the page: Extensions > QuestieDB
    for _, pg in ipairs(ns.OptionPages()) do
        if pg.id == "questiedb" then
            local o = {}
            for _, g in ipairs(pg.groups) do
                local items = {}
                for _, it in ipairs(g.items or {}) do items[#items + 1] = tostring(it.key) end
                o[#o + 1] = tostring(g.title) .. "[" .. table.concat(items, ",") .. "]"
            end
            print("available page", "name=" .. tostring(pg.name), "master=" .. tostring(pg.master and pg.master.key),
                "enabled=" .. tostring(pg.enabled and pg.enabled()), table.concat(o, " | "))
        end
    end
    -- the page drawn in the window: its sections' controls, the range
    -- greyed while the levels are not Near
    if ns.OpenOptions then
        ns.OpenOptions("questiedb")
        local drawn = ns.optionPages and ns.optionPages["questiedb"]
        local o = {}
        for _, sec in ipairs(drawn and drawn.sections or {}) do
            for _, row in ipairs(sec.rows or {}) do
                local ctl = row.control
                o[#o + 1] = tostring(ctl and ctl.spec and ctl.spec.key)
                    .. (ctl and ctl.can and not ctl.can() and "(grey)" or "")
            end
        end
        print("available window", "sections=" .. (drawn and #drawn.sections or 0), table.concat(o, ","))
        if ns.CloseOptions then ns.CloseOptions() end
    end
    for _, cat in ipairs(ns.OptionCategories()) do
        if cat.name == "Extensions" then
            print("available category", tostring(cat.note), table.concat(cat.items, ","))
        end
    end
    LibQuestieDB, QuestDB, NpcDB, ObjectDB, ItemDB, WorldMapFrame, MapCanvasDataProviderMixin, CreateFromMixins,
        C_QuestLog.IsQuestFlaggedCompleted, Questie, ns.questSource.Log, UnitLevel, UnitRace, GetQuestDifficultyColor, QuestDifficultyColors, UnitFactionGroup = unpack(was, 1, 16)
    C_QuestLog.GetQuestTagInfo, GetMaxPlayerLevel = was[17], was[18]
    C_QuestLog = hadLog
    C_Map = mapWas
end
return true
