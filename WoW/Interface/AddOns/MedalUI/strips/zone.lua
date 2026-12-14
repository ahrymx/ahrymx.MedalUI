-- The side panel's Zone tab: the minimap on the left, and the quests of the
-- zone you are in on the right.
--
-- The minimap is the game's own, moved, not a copy: its pings, zoom and pins
-- come along. While the tab is up it lives in a well here (lent by
-- console/minimap.lua's ns.LendMinimap), and its place on the console, or
-- in the corner, stands empty (black) meanwhile. It goes back when another
-- tab is picked or the panel hides.
--
-- Over the list, the zone's name, and the subzone with where in it you
-- stand. Then a row a quest: those the log files under this zone, and on
-- retail those the game marks on this map too; the waypoint's quest heads
-- the list always, from whatever zone. The rest in the log's order, or by
-- the tab's sort button nearest first (zoneSort, quests/source.lua's
-- Q.ByDistance: the game's objective markers on the map). A row is the quest's title,
-- its progress over all its objectives ("13/30", the counts read from
-- them) and a tick once it is complete; one not tracked is striped, as the
-- quest log stripes it (quests/log.lua), and a gold hairline above each
-- quest but the first parts it from the objectives over it. An objective's line is shortened to fit: a kill's "slain"
-- becomes a sword before it, and a name too long gives its first word as
-- an initial ("D. Reclaimer"). A quest clicks as in the quest log and the
-- tracker (Q.Click, quests/source.lua; its tooltip's key lines say how):
-- its page, Shift a link, Ctrl the waypoint (its lines washed blue, its
-- distance after its title), Alt its F1 Comments tip, Ctrl+right click tracked or
-- not, middle click the map; an objective's row the same, but Shift puts
-- its line in the chat box. Its + or - on the left, a button of its own,
-- opens its objectives under it or closes them. The waypoint's quest has
-- them open without a click (2026-11-23): closed by hand, they stay closed
-- while it is the waypoint's.
--
-- A quest with a usable item (quests/source.lua's q.item, as the tracker's)
-- ends its open objectives with it: its icon, its name and how many you
-- carry. A click uses it: a secure button over the line, on a layer of its
-- own on the strip, placed by numbers out of combat (ns.window.Over). It
-- works in combat: while one is out, the rows stand still until combat ends
-- (Refresh), the side panel's tabs and the controls' button do nothing, and
-- an item row new in combat has the bags' padlock (ns.Padlock).
--
-- (2026-11-23) The sort button's third choice, Guide (quests/guide.lua):
-- the list becomes what to do next for experience, the log's quests from
-- anywhere and quests to take near you ("!" before them; their experience
-- in their tooltip only, 2026-11-23, the user's), in the Guide's order, looked at again every RESORT
-- seconds out of combat. A quest to take clicks to the waypoint at its
-- giver. With zoneGuideWaypoint the waypoint follows the list's head (or
-- the row the controls stepped it to), unless you set one yourself (until
-- you clear it). The waypoint's row is not lifted to the top here.
--
-- The column: the tab's controls (strips/zonecontrols.lua: a drawer over
-- the panel with the list's quest items, the list's text size, where you
-- stand shown or not, and the Guide's quests to take and steps), the
-- minimap's tracking, the world map, the sort; at the foot, every quest
-- here tracked (or, while they all are, none). (2026-11-23: the controls
-- took zoom in and zoom out's place: the mouse wheel on the map zooms.)
--
-- The list's text is zoneFontSize points, its rows as tall as that needs;
-- the coordinates after the subzone go with zoneCoords.
local _, ns = ...
local Tr = ns.L

local PARTS = ns.media .. "strips\\"
local ROW, LINE, HEAD, GAP = 18, 13, 22, 1    -- a quest's row and an objective's line: at 11 points (Sized)
-- (2026-12-02, the user's: the step row's plate on the drawn map's foot) the
-- head line given up while it shows: the rows start under the plate's
-- overhang past the map into the list (zoneroute.lua's plate, 22 tall, its
-- top a pixel over the well's foot, the list GAP below it)
local STEP_TOP = 14
local stepping = false
local SIZE, SIZE_MIN, SIZE_MAX = 11, 9, 14   -- the list's text, in points (zoneFontSize)
local TICK = "Interface\\RaidFrame\\ReadyCheck-Ready"
local SWORD = "Interface\\CURSOR\\Attack"    -- the game's attack cursor
local GOLD = ns.gold.light
local GOLD_D = ns.gold.dark
local LABEL_RULE = ns.Themed({ 0.353, 0.29, 0.157 })    -- a label's rule
local DIM = { 0.70, 0.66, 0.55 }
local DONE_A = 0.45             -- a finished objective's words and count: dimmed so
local PROGRESS_H = 2            -- a quest's progress hairline, at its row's foot
local STRIPES, RULE = 0.3, 0.6      -- an untracked quest's stripes (the quest log's); the hairline's alpha

local body, well, hold, list, place, counts, empty, label
local wellSide                  -- the well's width beside the list
local Shape                     -- the well and the list laid out (below)
local rows, quests, lines = {}, {}, {}
local open = {}                 -- quest ids whose objectives are shown
local first, shown = 0, 0
local layer                     -- the items' secure buttons (layer.buttons), over their lines
-- what the rows were drawn with, kept while they stand frozen in combat
local drawn = { first = 0, row = ROW, line = LINE, size = SIZE }

-- ------------------------------------------------------------- the zone
local function ZoneName()
    return (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or ""
end

local function MapID()
    return C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
end

-- (2026-11-24, the user's) where in the zone's map you stand, at the
-- heading's right (none in an instance, or with the coordinates off); the
-- zone's name and the subzone are the map's, under the pointer
local function Place()
    local map, at = MapID(), ""
    local pos = map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
    if pos then
        local x, y = pos:GetXY()
        if x and y and (x > 0 or y > 0) and ns.db.zoneCoords ~= false then
            at = string.format("%.0f, %.0f", x * 100, y * 100)
        end
    end
    return at
end

-- the zone's name over the map, the subzone under it
local function Label()
    local sub = GetSubZoneText and GetSubZoneText() or ""
    local name = ZoneName()
    if sub ~= "" and sub ~= name then
        return name .. "\n|cff8c8473" .. sub .. "|r"
    end
    return name
end

-- the band over the map: the name, and its height for one line or two
local function Name()
    label.text:SetText(Label())
    label:SetHeight(label.text:GetStringHeight() + 8)
end

-- The log's quests here: its heading is this zone (or the map's name for
-- it), or the game marks it on this map.
local rank = {}                 -- the distance sort's last order
local RESORT = 2                -- seconds between looks at the distances (sorted by them)
local function Distance() return ns.db.zoneSort == "distance" end
-- (2026-11-23, the user's: "guide mode in dungeons should function just as
-- 'quest log' mode") inside an instance the Guide stands aside: the list is
-- the log's quests here, in its order, and the waypoint is left alone; out
-- again, it takes up where it was (the zone's change redraws the tab)
local function Guide()
    if ns.db.zoneSort ~= "guide" or ns.questGuide == nil then return false end
    return not (IsInInstance and IsInInstance())
end
local fresh                     -- the Guide's plan, looked at by Moved and not drawn yet

-- The Guide's list: its plan as it is, the waypoint's row where it falls
-- (2026-11-23, the user's: a step moves the waypoint, never the rows); and
-- the entry the waypoint is to follow (the one stepped to, or the head)
local function Guided()
    local plan = fresh or ns.questGuide.Plan(InCombatLockdown())
    fresh = nil
    return plan, ns.questGuide.Head(plan)
end

-- the row the waypoint is at: a quest to take by its giver's place
local function OnWay(q)
    local W = ns.waypoint
    if q.pick then
        local p = q.guide.where
        return p ~= nil and W.IsPoint(p.map, p.x, p.y)
    end
    return W.Is(q.id)
end

-- (2026-11-23, the user's) The waypoint's quest shows its objectives
-- without a click; its - closes them while it stays the waypoint's (shut),
-- and a quest opened by hand stays open as before.
local shut                      -- the waypoint's quest, closed by hand
local function Shown(q)
    if open[q.id] then return true end
    return not q.pick and shut ~= q.id and OnWay(q)
end

-- (2026-12-04, the user's: "the quests should sort by easy, wide,
-- completed") the Guide's order in an instance, standing aside: the quick
-- ones first (one of each left: a boss, an item), then wide work (counts
-- left), then those done; in the log's order within each
local function Easy(q)
    for _, o in ipairs(q.objectives or {}) do
        local have, need = ns.questSource.Count(o)
        if need - math.min(have, need) > 1 then return false end
    end
    return true
end
local function Dungeon(list)
    local tiers = { {}, {}, {} }
    for _, q in ipairs(list) do
        local t = q.state == 1 and 3 or Easy(q) and 1 or 2
        table.insert(tiers[t], q)
    end
    local out = {}
    for _, t in ipairs(tiers) do
        for _, q in ipairs(t) do out[#out + 1] = q end
    end
    return out
end

local function Here()
    if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries) then return {} end
    if Guide() then return Guided() end
    local names, marked = { [ZoneName()] = true }, {}
    local map = MapID()
    local info = map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
    -- (2026-11-22) in an instance with no map of its own (Forever's own
    -- dungeons), the best map is the zone outside: its name and its marked
    -- quests are not this place's, so only the log's heading counts. An
    -- instance's own dungeon map (mapType 4) still does.
    local inside = IsInInstance and IsInInstance()
    if inside and not (info and info.mapType == 4) then map, info = nil, nil end
    if info and info.name then names[info.name] = true end
    if map and C_QuestLog.GetQuestsOnMap then
        for _, e in ipairs(C_QuestLog.GetQuestsOnMap(map) or {}) do
            if e.questID then marked[e.questID] = true end
        end
    end
    -- the waypoint's quest first, always, wherever it is; the rest in the
    -- log's order, or nearest first (zoneSort; in combat the last order)
    local way = ns.waypoint and ns.waypoint.Quest()
    local out, lead = {}, nil
    for _, q in ipairs(ns.questSource.Log()) do
        if q.id == way then
            lead = q
        elseif names[q.zone] or marked[q.id] then
            table.insert(out, q)
        end
    end
    if Distance() then out, rank = ns.questSource.ByDistance(out, rank, InCombatLockdown())
    elseif inside and ns.db.zoneSort == "guide" then out = Dungeon(out) end
    if lead then table.insert(out, 1, lead) end
    return out
end

-- ------------------------------------------------------------- progress
-- (an objective's count and words: quests/source.lua's Q.Count, Q.Words)
local function Count(o) return ns.questSource.Count(o) end
local function Words(o) return ns.questSource.Words(o) end

-- An objective's words, shortened for its line: "... slain" (or killed)
-- loses the word for a sword before the line; and when it is still too long
-- for room, a name of two words or more gives its first as an initial
-- ("Dragonmaw Reclaimer" -> "D. Reclaimer"). The words, and whether a sword
-- (in another language, the words kept: a monster's objective has its sword).
local ENGLISH = (GetLocale and GetLocale() or "enUS"):match("^en") ~= nil
local function Short(text, room, fs, kind)
    local killed = text:match("^(.-)%s+[Ss]lain$") or text:match("^(.-)%s+[Kk]illed$")
    if killed then text = killed end
    local sword = killed ~= nil or kind == "monster" and not ENGLISH
    fs:SetText(text)
    if room > 0 and (fs:GetStringWidth() or 0) > room then
        local initial, rest = text:match("^(%a)[%a'%-]*%s+(.+)$")
        if initial then text = initial .. ". " .. rest end
    end
    return text, sword
end

local function Progress(q)
    local have, need = 0, 0
    for _, o in ipairs(q.objectives) do
        local a, b = Count(o)
        have, need = have + math.min(a, b), need + b
    end
    return have, need
end

-- ---------------------------------------------------------------- items
local function ItemName(id)
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    if not name and GetItemInfo then name = GetItemInfo(id) end
    return name or Tr["Quest item"]
end

local function ItemIcon(id)
    local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
    if not icon and GetItemIcon then icon = GetItemIcon(id) end
    return icon
end

local function ItemCount(id)
    return C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id) or 0
end

local function ItemTip(owner, id, hint)
    ns.side.Beside(owner)
    GameTooltip:SetItemByID(id)
    if hint then GameTooltip:AddLine(hint, unpack(GOLD_D)) end
    GameTooltip:Show()
end

local function Secure(i)
    local b = layer.buttons[i]
    if b then return b end
    b = CreateFrame("Button", "MedalUIZoneItem" .. i, layer, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetAttribute("type", "item")
    local glow = b:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints()
    glow:SetColorTexture(1, 1, 1, 0.12)
    b:SetScript("OnEnter", function(self)
        if self.item then ItemTip(self, self.item, Tr["Click: use it."]) end
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    layer.buttons[i] = b
    return b
end

-- (2026-12-04, the user's: "can't switch zone tabs while in combat") the
-- items' buttons, here and on the controls' bar, stand in a secure gate:
-- the side panel's tabs, in a fight with them out, are covered by secure
-- buttons of its (strips/side.lua's Gated) that hide the gate as another
-- tab is picked and show it again with this one, which insecure code may
-- not do in combat. Shown again once the fight is over, after the buttons
-- were placed again (away, with the tab not up).
local gate
local function Gate()
    if not gate and not InCombatLockdown() then
        gate = CreateFrame("Frame", "MedalUIZoneItemGate", ns.strips[1], "SecureHandlerBaseTemplate")
        gate:SetAllPoints(ns.strips[1])
        gate:SetAttribute("up", true)
    end
    return gate
end
ns.ZoneItemGate = Gate

-- Out of combat only: a button over each item line shown, the rest away.
local function PlaceItems()
    if InCombatLockdown() then return end
    if not layer then
        layer = CreateFrame("Frame", "MedalUIZoneItems", Gate())
        layer:SetFrameStrata("LOW")
        layer:SetAllPoints(ns.strips[1])
        layer.buttons = {}
    end
    local n = 0
    if body and body:IsVisible() then
        for _, r in ipairs(rows) do
            if r:IsShown() and r.line and r.line.item then
                local b = Secure(n + 1)
                if ns.window.Over(b, r) then
                    n = n + 1
                    b.item, b.atY, b.atH = r.line.item, r.atY, r.atH
                    b:SetAttribute("item", "item:" .. b.item)
                    b:Show()
                end
            end
        end
    end
    for i = n + 1, #layer.buttons do
        local b = layer.buttons[i]
        b.item = nil
        b:SetAttribute("item", nil)
        b:Hide()
    end
    -- (2026-11-23, the user's) usable in combat: the buttons stay out, and
    -- the rows under them stand still until it ends (Refresh)
    layer:SetShown(n > 0)
end

-- whether the items' buttons are out (in combat they cannot be moved)
local function Armed()
    for _, b in ipairs(layer and layer.buttons or {}) do
        if b:IsShown() and b.item then return true end
    end
    return false
end

-- ----------------------------------------------------------------- rows
-- experience as the quest tooltips' chip: 850, 2.4k, 12k
local function XPText(xp)
    if xp < 1000 then return tostring(xp) end
    if xp < 10000 then return (string.format("%.1fk", xp / 1000):gsub("%.0k$", "k")) end
    return string.format("%dk", math.floor(xp / 1000))
end

local function LevelColor(level)
    local c = GetQuestDifficultyColor and GetQuestDifficultyColor(level)
    return c and { c.r, c.g, c.b } or ns.colors.text
end

-- A quest to take: who gives it, its experience, its chain, how far
local function PickTip(r, q)
    local g = q.guide
    local spec = { title = q.title, color = LevelColor(q.level),
        { "body", format(Tr["Level %d"], q.level) .. (g.xp > 0 and ("  \194\183  " .. format(Tr["%s experience"],
            XPText(g.xp))) or "") } }
    if g.npc then table.insert(spec, { "body", format(Tr["Given by %s."], g.npc) }) end
    if g.steps > 0 then
        table.insert(spec, { "body", g.chainXP > 0 and format(Tr["A chain: %d more after it, %s experience."],
            g.steps, XPText(g.chainXP)) or format(Tr["A chain: %d more after it."], g.steps) })
    end
    if g.yards then table.insert(spec, { "body", format(Tr["%d yd away."], g.yards) }) end
    -- (2026-11-29, the user's) a set from one giver as one row: the first
    -- to take is the waypoint's; Shift lists them all
    if g.set then
        table.insert(spec, { "body", format(Tr["%d quests of a set; the waypoint is at the first: %s."],
            #g.set.ids, g.set.titles[1]) })
        spec.redraw = true
        if IsShiftKeyDown and IsShiftKeyDown() then
            for i, t in ipairs(g.set.titles) do
                table.insert(spec, { "body", "    " .. t, i == 1 and ns.gold.light or nil })
            end
        else
            table.insert(spec, { "hint", Tr["Hold Shift: the set's quests."] })
        end
    end
    if ns.questGuide.Ignored(q) then
        table.insert(spec, { "body", Tr["Ignored: the Guide's waypoint passes it by."] })
    end
    table.insert(spec, { "key", "left", nil, Tr["Waypoint"] })
    table.insert(spec, { "key", "left", "Shift", Tr["Link"] })
    table.insert(spec, { "key", "right", "Ctrl", ns.questGuide.Ignored(q) and Tr["Unignore"] or Tr["Ignore"] })
    table.insert(spec, { "key", "left", "Alt", Tr["Tip"] })
    ns.Tip(r, ns.side.Beside, spec)
end

local function Tip(r)
    local q = r.line and r.line.quest
    if not q then return end
    if q.pick then PickTip(r, q) return end
    if r.line.item then
        -- (a locked line in combat: no secure button over it)
        ItemTip(r, r.line.item, Tr["Usable here after combat."])
        return
    end
    -- (2026-11-21) the quest's own tooltip, as the tracker's (quests/tracker.lua):
    -- the game's link, which the tooltips companion draws as the quest's
    -- full panel, an item objective's drops, and the clicks under it
    local link = GetQuestLink and GetQuestLink(q.id)
    if link then
        ns.side.Beside(r)
        GameTooltip:SetHyperlink(link)
        if r.line.objective and ns.questDrops then ns.questDrops.AddTooltip(GameTooltip, q.id, r.line.objective) end
        ns.TipKeys(ns.questSource.Keys(q, r.line.objective))
        GameTooltip:Show()
        return
    end
    -- no link (a client without them): what the row knows
    local state = q.state == 1 and Tr["Complete."] or q.state == -1 and Tr["Failed."] or nil
    local spec = { title = q.title,
        { "body", format(Tr["Level %d"], q.level) .. (state and ("  \194\183  " .. state) or "") },
        { "body", q.tracked and Tr["Tracked."] or Tr["Not tracked."] } }
    for _, k in ipairs(ns.questSource.Keys(q, r.line.objective)) do table.insert(spec, k) end
    ns.Tip(r, ns.side.Beside, spec)
end

local Refresh, Moved, SORT, Lend

-- Under the pointer, a quest's rows all lit together (its title, its
-- objectives, its item), and the row itself glowing over that, as the
-- quest tracker's (character/list.lua); nil: none lit
local litQuest
local function Light(id)
    litQuest = id
    for _, r in ipairs(rows) do
        r.lit:SetShown(id ~= nil and r.line ~= nil and r.line.quest ~= nil and r.line.quest.id == id)
    end
    -- (2026-12-01) and its stop on the route's map
    if ns.zoneRoute then ns.zoneRoute.Light(id) end
end

-- A line's click (a row's; the route's stops and strip too: owner, their
-- tooltip's): a quest to take, the waypoint at its giver or away (Ctrl+
-- right-click: ignored, or not; Alt-click: its F1 Comments tip, as a quest
-- in the log's, 2026-12-06); else as the quest log's (Q.Click)
local function ClickLine(owner, line, mouse)
    local q = line and line.quest
    if not q or line.item then return end
    if q.pick then
        -- (stays put; the Guide's waypoint passes it by)
        if mouse == "RightButton" and IsControlKeyDown() then
            ns.questGuide.Ignore(q)
            Refresh()
            if GameTooltip:IsOwned(owner) then Tip(owner) end
            return
        end
        if mouse == "LeftButton" and IsAltKeyDown() and ns.QuestTip and ns.QuestTip() then return end
        -- (2026-12-13, the user's) Shift-click: the quest linked in chat, as
        -- a quest in the log's and the map's pick-up markers'
        if ns.Linking(mouse) then
            local Q = ns.questSource
            local link = Q and Q.QuestLink(q.id, q.title, q.level)
            if link then Q.LinkInChat(link) end
            return
        end
        local p = q.guide.where
        if mouse ~= "LeftButton" or not p then return end
        if ns.waypoint.IsPoint(p.map, p.x, p.y) then
            ns.waypoint.ClearPoint()
        else
            ns.waypoint.Point(p.map, p.x, p.y)
        end
        return
    end
    -- (a waypoint is drawn again by its change); an objective's
    -- Shift-click puts its line in the chat box
    if ns.questSource.ClickObjective(q, line.objective, mouse) ~= "track" then return end
    Refresh()
    if GameTooltip:IsOwned(owner) then Tip(owner) end
end

local function Row()
    local r = CreateFrame("Button", nil, list)
    r.stripe = r:CreateTexture(nil, "BACKGROUND")
    r.stripe:SetAllPoints()
    r.lit = r:CreateTexture(nil, "BACKGROUND", nil, 4)
    r.lit:SetAllPoints()
    r.lit:SetColorTexture(1, 1, 1, 0.06)
    r.lit:Hide()
    r.glow = r:CreateTexture(nil, "HIGHLIGHT")
    r.glow:SetAllPoints()
    r.glow:SetColorTexture(1, 1, 1, 0.06)
    r.fold = ns.Text(r, 11)
    r.fold:SetPoint("LEFT", 3, 0)
    r.fold:SetTextColor(unpack(GOLD_D))
    -- the + or -: its own button, opening the quest's objectives or closing them
    r.folder = CreateFrame("Button", nil, r)
    r.folder:SetPoint("TOPLEFT")
    r.folder:SetPoint("BOTTOMLEFT")
    r.folder:SetWidth(13)
    r.folder:SetScript("OnClick", function()
        local q = r.line and r.line.quest
        if not q then return end
        if Shown(q) then
            open[q.id] = nil
            if Shown(q) then shut = q.id end
        else
            open[q.id], shut = true, nil
        end
        Refresh()
        if GameTooltip:GetOwner() == r.folder then r.folder:GetScript("OnEnter")(r.folder) end
    end)
    r.folder:SetScript("OnEnter", function(self)
        local q = r.line and r.line.quest
        if not q then return end
        Light(q.id)
        r.fold:SetTextColor(unpack(GOLD))
        ns.Tip(self, ns.side.Beside, { title = Shown(q) and Tr["Hide its objectives."] or Tr["Show its objectives."],
            color = ns.colors.white, wrap = true })
    end)
    r.folder:SetScript("OnLeave", function()
        Light(nil)
        r.fold:SetTextColor(unpack(GOLD_D))
        GameTooltip:Hide()
    end)
    ns.side.PassWheel(r.folder)
    r.count = ns.Text(r, 11)
    r.count:SetPoint("RIGHT", -3, 0)
    r.tick = r:CreateTexture(nil, "ARTWORK")
    r.tick:SetSize(12, 12)
    r.tick:SetPoint("RIGHT", -3, 0)
    r.tick:SetTexture(TICK)
    -- an untracked quest: striped, as the quest log stripes it
    r.stripes = r:CreateTexture(nil, "BACKGROUND", nil, 3)
    r.stripes:SetAllPoints()
    r.stripes:SetTexture(PARTS .. "stripes", "REPEAT", "REPEAT")
    r.stripes:SetHorizTile(true)
    r.stripes:SetVertTile(true)
    r.stripes:SetVertexColor(ns.colors.text[1], ns.colors.text[2], ns.colors.text[3])
    r.stripes:SetAlpha(STRIPES)
    -- above a quest but the first: a hairline, in the gap over it
    r.rule = r:CreateTexture(nil, "BORDER")
    r.rule:SetPoint("BOTTOMLEFT", r, "TOPLEFT", 0, 0)
    r.rule:SetPoint("BOTTOMRIGHT", r, "TOPRIGHT", 0, 0)
    r.rule:SetHeight(1)
    r.rule:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], RULE)
    -- (2026-12-02, the user's pick 5 "A") a quest's progress: a hairline
    -- across its row's foot, from its title, filled to have / need
    r.track = r:CreateTexture(nil, "BORDER", nil, 1)
    r.track:SetHeight(PROGRESS_H)
    r.track:SetColorTexture(0, 0, 0, 0.45)
    r.fill = r:CreateTexture(nil, "BORDER", nil, 2)
    r.fill:SetHeight(PROGRESS_H)
    r.fill:SetColorTexture(GOLD_D[1] * 1.4, GOLD_D[2] * 1.4, GOLD_D[3] * 1.4, 0.9)
    r.fill:SetPoint("BOTTOMLEFT", r.track, "BOTTOMLEFT")
    -- (pick 4 "A") a finished objective: dimmed, its words struck through
    r.strike = r:CreateTexture(nil, "OVERLAY")
    r.strike:SetHeight(1)
    r.strike:SetColorTexture(DIM[1], DIM[2], DIM[3], DONE_A)
    -- (pick 6 "A") the step on the wide map's plate: a gold edge round its
    -- row, heavier down its left
    r.step = {}
    for i, side in ipairs({ "LEFT", "TOP", "RIGHT", "BOTTOM" }) do
        local t = r:CreateTexture(nil, "OVERLAY", nil, 1)
        t:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], i == 1 and 1 or 0.7)
        local w = i == 1 and 2 or 1
        if side == "LEFT" or side == "RIGHT" then
            t:SetPoint("TOP" .. side)
            t:SetPoint("BOTTOM" .. side)
            t:SetWidth(w)
        else
            t:SetPoint(side .. "LEFT")
            t:SetPoint(side .. "RIGHT")
            t:SetHeight(w)
        end
        t:Hide()
        r.step[i] = t
    end
    -- a kill objective's sword, before the line's indent
    r.sword = r:CreateTexture(nil, "ARTWORK")
    r.sword:SetSize(12, 12)
    r.sword:SetPoint("LEFT", 5, 0)
    r.sword:SetTexture(SWORD)
    r.sword:SetDesaturated(true)
    r.sword:SetVertexColor(unpack(GOLD_D))
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(14, 14)
    -- an item with no button over it (new in combat): the bags' padlock
    r.lock = ns.Padlock(r, 14)
    r.lock:ClearAllPoints()
    r.lock:SetPoint("CENTER", r.icon, "CENTER", 0, 0)
    r.icon:SetPoint("LEFT", 20, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.text = ns.Text(r, 11)
    r.text:SetJustifyH("LEFT")
    r.text:SetWordWrap(false)
    -- (2026-11-27, the user's) an item objective's drop rate, before its
    -- words (quests/drops.lua), as the tracker and the quest page have it
    r.rate = ns.Text(r, 10)
    r.rate:SetPoint("LEFT", 20, 0)
    r.rate:SetTextColor(unpack(GOLD_D))
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
    r:SetScript("OnClick", function(self, mouse) ClickLine(self, self.line, mouse) end)
    -- (2026-12-01) its stop's badge on the route's map, after the + or -
    r.badge = ns.zoneRoute.Badge(r, 13)
    ns.zoneRoute.Keel(r.badge)       -- (2026-12-01) the heavy mark alone
    r.badge:SetPoint("LEFT", 13, 0)
    r.badge:Hide()
    r:SetScript("OnEnter", function(self)
        Light(self.line and self.line.quest and self.line.quest.id)
        Tip(self)
    end)
    r:SetScript("OnLeave", function()
        Light(nil)
        GameTooltip:Hide()
    end)
    ns.side.PassWheel(r)
    return r
end

-- The waypoint's quest: all its lines in its wash.
local function Wash(r, q)
    local p = q.pick and q.guide.where
    if q.pick and not (p and ns.waypoint.IsPoint(p.map, p.x, p.y)) or not q.pick and not ns.waypoint.Is(q.id) then
        return false
    end
    r.stripe:SetColorTexture(unpack(ns.waypoint.WASH))
    r.stripe:Show()
    return true
end

-- A quest's row, or one of its objectives under it.
-- the list's text size: the rows' heights follow it, its rows' fonts too
local function Size()
    local n = tonumber(ns.db.zoneFontSize) or SIZE
    return math.max(SIZE_MIN, math.min(SIZE_MAX, math.floor(n)))
end
local function Sized(r)
    local n = drawn.size
    if r.size == n then return end
    r.size = n
    for _, fs in ipairs({ r.text, r.count, r.fold }) do fs:SetFont(ns.font, n, "") end
end

local function Fill(r, line, odd, top)
    r.line = line
    ns.QuestHover(r, line.quest and line.quest.id)
    Sized(r)
    local badge = not (line.objective or line.item) and ns.zoneRoute.Label(line.quest)
    r.badge:SetShown(badge and true or false)
    if badge then ns.zoneRoute.Paint(r.badge, badge, false) end
    local lead = badge and 30 or 14       -- the title's left: after the badge, when there is one
    r.stripes:Hide()
    r.rule:Hide()
    r.folder:Hide()
    local q, o, item = line.quest, line.objective, line.item
    r.lit:SetShown(litQuest ~= nil and q ~= nil and q.id == litQuest)
    r.text:ClearAllPoints()
    r.far = nil
    r.icon:SetShown(item and true or false)
    r.sword:Hide()
    r.sword:SetAlpha(1)
    r.rate:Hide()
    r.track:Hide()
    r.fill:Hide()
    r.strike:Hide()
    -- the step on the wide map's plate (zoneroute.lua's): its row edged
    local R = ns.zoneRoute
    local step = stepping and not (line.objective or line.item) and q ~= nil and R.HeadEntry() == q
    for _, t in ipairs(r.step) do t:SetShown(step) end
    if item then
        local n = ItemCount(item)
        r:SetHeight(ROW)
        r.stripe:Hide()
        r.fold:SetText("")
        r.tick:Hide()
        r.icon:SetTexture(ItemIcon(item))
        r.icon:SetDesaturated(n == 0)
        r.text:SetPoint("LEFT", r.icon, "RIGHT", 5, 0)
        r.text:SetPoint("RIGHT", r.count, "LEFT", -6, 0)
        r.text:SetText(ItemName(item))
        r.text:SetTextColor(unpack(n > 0 and GOLD or DIM))
        r.count:SetText(n > 1 and n or "")
        r.count:SetTextColor(unpack(DIM))
        r:EnableMouse(true)
        Wash(r, q)
    elseif q.pick then
        -- a quest to take: "!", its title in its level's colour (its
        -- experience in its tooltip, not on the row: the user's, 2026-11-23)
        r:SetHeight(ROW)
        r.stripe:SetColorTexture(odd and 0 or 0.102, odd and 0 or 0.078, odd and 0 or 0.039, 0.45)
        r.stripe:Show()
        r.fold:SetText("!")
        r.tick:Hide()
        r.count:SetText("")
        r.rule:SetShown(not top)
        r.text:SetPoint("LEFT", lead, 0)
        r.text:SetPoint("RIGHT", r.count, "LEFT", -4, 0)
        r.text:SetText(q.title)
        r.text:SetTextColor(unpack(LevelColor(q.level)))
        -- ignored: striped, as a quest not tracked
        r.stripes:SetShown(ns.questGuide.Ignored(q))
        r:EnableMouse(true)
        if Wash(r, q) then
            r.far = q.title
            r.text:SetText(q.title .. ns.waypoint.PointTag())
        end
    elseif o then
        local a, b = Count(o)
        r:SetHeight(LINE)
        r.stripe:Hide()
        r.fold:SetText("")
        r.tick:Hide()
        -- an item still wanted: its drop rate first, the words after it
        local drop = not o.done and ns.questDrops and ns.questDrops.For(q.id, o.text, o.kind)
        r.rate:SetText(drop and ns.questDrops.Range(drop) or "")
        r.rate:SetShown(drop and true or false)
        local lead = drop and (r.rate:GetStringWidth() or 0) + 5 or 0
        r.text:SetPoint("LEFT", 20 + lead, 0)
        r.text:SetPoint("RIGHT", r.count, "LEFT", -6, 0)
        r.count:SetText(o.text:match("%d+%s*/%s*%d+") and (a .. "/" .. b) or "")
        r.count:SetTextColor(unpack(DIM))
        local room = (list:GetWidth() or 0) - 20 - lead - 6 - 3 - (r.count:GetStringWidth() or 0)
        local words, kill = Short(Words(o), room, r.text, o.kind)
        r.text:SetText(words)
        local done = o.done or (b > 0 and a >= b)
        local alpha = done and DONE_A or 1
        r.text:SetTextColor(DIM[1], DIM[2], DIM[3], alpha)
        r.count:SetTextColor(DIM[1], DIM[2], DIM[3], alpha)
        r.sword:SetShown(kill)
        r.sword:SetAlpha(alpha)
        if done then
            r.strike:ClearAllPoints()
            r.strike:SetPoint("LEFT", r.text, "LEFT", 0, 0)
            r.strike:SetWidth(math.max(1, math.min(r.text:GetStringWidth() or 0, room)))
            r.strike:Show()
        end
        -- its own clicks (Shift: its line in the chat box) and its quest's tooltip
        r:EnableMouse(true)
        Wash(r, q)
    else
        local have, need = Progress(q)
        local done = q.state == 1
        r:SetHeight(ROW)
        r.stripe:SetColorTexture(odd and 0 or 0.102, odd and 0 or 0.078, odd and 0 or 0.039, 0.45)
        r.stripe:Show()
        local folds = (#q.objectives > 0 or q.item) and true or false
        r.fold:SetText(folds and (Shown(q) and "-" or "+") or "")
        r.folder:SetShown(folds)
        r.tick:SetShown(done)
        r.count:SetText(done and "" or need > 0 and (have .. "/" .. need) or "")
        r.count:SetTextColor(unpack(q.state == -1 and { 0.8, 0.3, 0.25 } or GOLD))
        r.stripes:SetShown(not q.tracked)
        r.rule:SetShown(not top)
        r.text:SetPoint("LEFT", lead, 0)
        r.text:SetPoint("RIGHT", done and r.tick or r.count, "LEFT", -4, 0)
        r.text:SetText(q.title)
        r.text:SetTextColor(unpack(done and DIM or ns.colors.text))
        if not done and need > 0 then
            r.track:ClearAllPoints()
            r.track:SetPoint("BOTTOMLEFT", lead, 1)
            r.track:SetPoint("BOTTOMRIGHT", -3, 1)
            r.track:Show()
            local w = math.max(0, (list:GetWidth() or 0) - lead - 3)
            r.fill:SetWidth(math.max(0.01, w * math.min(1, have / need)))
            r.fill:SetShown(have > 0)
        end
        r:EnableMouse(true)
        if Wash(r, q) then
            r.far = q.title
            r.text:SetText(q.title .. ns.waypoint.Tag(q.id))
        end
    end
    r:Show()
end

local function Lines()
    local out = {}
    -- closed by hand while the waypoint's: forgotten once it is not
    if shut then
        local still = false
        for _, q in ipairs(quests) do
            if q.id == shut and OnWay(q) then still = true end
        end
        if not still then shut = nil end
    end
    for _, q in ipairs(quests) do
        table.insert(out, { quest = q })
        if Shown(q) then
            for n, o in ipairs(q.objectives) do table.insert(out, { quest = q, objective = o, n = n }) end
            if q.item then table.insert(out, { quest = q, item = q.item }) end
        end
    end
    return out
end

local function Header()
    place:SetText(Place())
    Name()
    -- (2026-11-24) the log's count and the tracked count, at the right
    counts:SetText((C_QuestLog and C_QuestLog.GetNumQuestLogEntries) and ns.questSource.CountText(false) or "")
    counts.hold:SetWidth(counts:GetStringWidth())
end

-- the rows from first, as many as fit: { line, y, h }
local function Plan(from)
    local out, y, height = {}, stepping and STEP_TOP or HEAD, list:GetHeight()
    for i = from + 1, #lines do
        local l = lines[i]
        local h = l.objective and LINE or ROW + GAP
        if y + h - GAP > height then break end
        out[#out + 1] = { line = l, y = y, h = h }
        y = y + h
    end
    return out
end

-- whether each item button out would still stand over its item
local function Keeps(plan)
    for _, b in ipairs(layer and layer.buttons or {}) do
        if b:IsShown() and b.item then
            local ok = false
            for _, p in ipairs(plan) do
                if p.line.item == b.item and p.y == b.atY and p.h == b.atH then ok = true end
            end
            if not ok then return false end
        end
    end
    return true
end

local function Key(l)
    return (l.quest.pick and "p" or "q") .. l.quest.id
        .. (l.item and (":i" .. l.item) or l.objective and (":o" .. l.n) or "")
end

-- frozen: the rows as they stand, each with its line now (counts, ticks)
-- when it is still there, else as it was
local function InPlace()
    local now, out = {}, {}
    for _, l in ipairs(lines) do now[Key(l)] = l end
    for _, r in ipairs(rows) do
        if r:IsShown() and r.line then out[#out + 1] = { line = now[Key(r.line)] or r.line, y = r.atY, h = r.atH } end
    end
    return out
end

-- an item row with no button over it: locked (in combat, until it ends)
local function Locks()
    for _, r in ipairs(rows) do
        local item = r:IsShown() and r.line and r.line.item
        local free = false
        if item then
            for _, b in ipairs(layer and layer.buttons or {}) do
                if b:IsShown() and b.item == item and b.atY == r.atY then free = true end
            end
        end
        r.lock:SetShown(item and not free and InCombatLockdown() or false)
    end
end

function Refresh()
    if not body then return end
    Header()
    local head
    quests, head = Here()
    -- (2026-12-01) the route on the zone's map, before the rows (their
    -- badges are its); wide, over the list: no rows drawn
    local R = ns.zoneRoute
    -- (2026-12-02, the user's: "it always targets the first entry") the
    -- route's head is where the waypoint is, when it is on one of the list:
    -- yours (a stop clicked, a quest focused on the world map: the Guide
    -- stands aside) as the Guide's; else the Guide's head (and while the
    -- Guide does not set the waypoint, its own, stepped through)
    local lead = head
    if Guide() and ns.db.zoneGuideWaypoint then
        for _, q in ipairs(quests) do
            if OnWay(q) then lead = q break end
        end
    end
    R.Draw(Guide() and quests or nil, lead)
    Shape()
    R.Layout()
    Lend()
    lines = list:IsShown() and Lines() or {}
    -- (2026-11-23, the user's) In combat the items' buttons cannot move: a
    -- change that would move a row under one (a quest done, a fold, the
    -- waypoint's quest opening, a scroll, the text size) waits for the end
    -- of combat (PLAYER_REGEN_ENABLED draws again); the rows as they stand
    -- take their new counts
    local frozen = InCombatLockdown() and Armed()
    if not frozen then drawn.size = Size() end
    ROW, LINE = drawn.size + 7, drawn.size + 2
    if first > 0 and first >= #lines then first = math.max(0, #lines - 1) end
    local plan = Plan(first)
    if frozen and not Keeps(plan) then
        first = drawn.first
        plan = InPlace()
    end
    drawn.first = first
    local n, odd = 0, false
    shown = 0
    for _, p in ipairs(plan) do
        local l = p.line
        n = n + 1
        local r = rows[n] or Row()
        rows[n] = r
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -p.y)
        r:SetPoint("TOPRIGHT", 0, -p.y)
        r.atY, r.atH = p.y, p.h
        if not (l.objective or l.item) then odd = not odd end
        Fill(r, l, odd, n == 1)
        shown = shown + 1
    end
    for i = n + 1, #rows do
        rows[i]:Hide()
        rows[i].line = nil
        ns.QuestHover(rows[i], nil)
    end
    empty:SetShown(#lines == 0)
    if #lines == 0 then
        local G = Guide() and ns.questGuide
        local try = G and G.Ready() and G.Suggest()
        empty:SetText(not G and Tr["No quests in this zone."] or not G.Ready() and Tr["The Guide needs QuestieDB."]
            or try and format(Tr["Nothing here at your level: try %s."], try) or Tr["Nothing here at your level."])
    end
    PlaceItems()
    Locks()
    if ns.zoneControls then ns.zoneControls.Refresh() end
    ns.side.Changed()
    -- the waypoint after the plan's head (a change draws this again: the
    -- second finds it there already)
    if head then ns.questGuide.Steer(head) end
end

-- ---------------------------------------------------------- the minimap
-- Lent while the body is on the screen, given back when it is not: the tab
-- picked or another one, the panel shown or hidden.
function Lend()
    -- (2026-12-01) the route up in its place: the minimap back in its own;
    -- but under the route, wheeled close in (zoneroute.lua's Close)
    if not ns.LendMinimap then return end
    local R = ns.zoneRoute
    if body:IsVisible() and R.Shown() then
        local here = R.MinimapHere()
        if here then
            ns.LendMinimap(here, { cover = true, wheel = R.Zoom })
        elseif ns.MinimapInCorner and ns.MinimapInCorner() then
            -- (2026-12-01, the user's) never the corner's map while the
            -- Zone tab is open: kept here, hidden
            ns.LendMinimap(hold, { away = true })
        else
            ns.LendMinimap(nil)
        end
        return
    end
    -- (2026-12-04) in an instance, widened: the minimap over all the well
    ns.LendMinimap(body:IsVisible() and hold or nil, ns.zoneRoute.Wide() and { cover = true } or nil)
end

-- The game's tracking types, as a menu of ticks just outside the panel,
-- level with the button: retail's menus, or the older clients' own
-- tracking drop-down.
local function TrackingInfo(i)
    local a, _, c = C_Minimap.GetTrackingInfo(i)
    if type(a) == "table" then return a.name, a.active end
    return a, c
end

local function Tracking(owner)
    if MenuUtil and MenuUtil.CreateContextMenu and C_Minimap and C_Minimap.GetNumTrackingTypes then
        local menu = MenuUtil.CreateContextMenu(ns.side.panel, function(_, root)
            root:CreateTitle(Tr["Tracking"])
            for i = 1, C_Minimap.GetNumTrackingTypes() do
                local name = TrackingInfo(i)
                if name then
                    root:CreateCheckbox(name, function() return select(2, TrackingInfo(i)) and true or false end,
                        function() C_Minimap.SetTracking(i, not select(2, TrackingInfo(i))) end)
                end
            end
        end)
        -- just outside the panel, level with the button, as its tooltips
        if menu and owner then ns.window.PlaceOutside(menu, owner, true) end
        return true
    end
    if ToggleDropDownMenu and MiniMapTrackingDropDown then
        ToggleDropDownMenu(1, nil, MiniMapTrackingDropDown, "cursor", 0, 0)
        if owner and DropDownList1 and DropDownList1:IsShown() then
            ns.window.PlaceOutside(DropDownList1, owner, true)
        end
        return true
    end
    return false
end

-- Every quest here tracked
local function AllTracked()
    if #quests == 0 then return false end
    for _, q in ipairs(quests) do
        if not q.pick and not q.tracked then return false end
    end
    return true
end

-- ------------------------------------------------------------- the view
local view = {
    key = "zone", label = Tr["Zone"], option = "sideZone",
    Available = function() return Minimap ~= nil and ns.questSource ~= nil end,
}
ns.side.zone = view

function view.Build(f)
    body = f
    local side = f:GetHeight()
    -- the map's well, as tall as the body, in the windows' gold edge; the
    -- map goes in the frame inside it, which clips its pins
    well = CreateFrame("Frame", nil, f)
    well:SetPoint("TOPLEFT")
    well:SetSize(side, side)
    wellSide = side
    ns.window.Face(well)
    hold = CreateFrame("Frame", "MedalUIZoneMap", well)
    hold:SetPoint("TOPLEFT", 1, -1)
    hold:SetPoint("BOTTOMRIGHT", -1, 1)
    hold:SetSize(side - 2, side - 2)
    hold:SetClipsChildren(true)
    -- the list, beside it
    list = CreateFrame("Frame", nil, f)
    list:SetPoint("TOPLEFT", well, "TOPRIGHT", 8, 0)
    list:SetPoint("BOTTOMRIGHT")
    list:SetSize(f:GetWidth() - side - 8, side)
    view.map, view.list = hold, list    -- (the Tutorials' tour points at them)
    place = ns.Text(list, 10)
    place:SetPoint("TOPRIGHT", -2, -5)
    place:SetJustifyH("RIGHT")
    place:SetWordWrap(false)
    place:SetTextColor(unpack(DIM))
    empty = ns.Text(list, 10)
    empty:SetPoint("TOPLEFT", 4, -HEAD - 4)
    empty:SetTextColor(unpack(DIM))
    empty:SetText(Tr["No quests in this zone."])
    -- (2026-11-24, the user's) the log's count and the tracked count at the
    -- heading's left, the coordinates at its right
    counts = ns.Text(list, 10)
    counts:SetPoint("TOPLEFT", 2, -5)
    counts:SetJustifyH("LEFT")
    counts:SetWordWrap(false)
    counts:SetTextColor(unpack(DIM))
    counts.hold = CreateFrame("Frame", nil, list)
    counts.hold:SetPoint("TOPLEFT", 2, -2)
    counts.hold:SetHeight(14)
    counts.hold:SetWidth(1)
    counts.hold:EnableMouse(true)
    counts.hold:SetScript("OnEnter", function(self)
        if (counts:GetText() or "") == "" then return end        -- not drawn yet
        local spec = { title = Tr["Quests"], color = GOLD }
        for _, l in ipairs(ns.questSource.CountLines()) do spec[#spec + 1] = l end
        ns.Tip(self, ns.side.Beside, spec)
    end)
    counts.hold:SetScript("OnLeave", function() GameTooltip:Hide() end)
    place:SetPoint("LEFT", counts, "RIGHT", 8, 0)
    view.counts, view.place, view.empty = counts, place, empty
    -- the zone's name (and the subzone) over the map's top, under the
    -- pointer only (2026-11-24, the user's)
    label = CreateFrame("Frame", nil, well)
    label:SetPoint("TOPLEFT", 1, -1)
    label:SetPoint("TOPRIGHT", -1, -1)
    label:SetHeight(20)
    label:SetFrameLevel(well:GetFrameLevel() + 10)
    label.bg = label:CreateTexture(nil, "BACKGROUND")
    label.bg:SetAllPoints()
    label.bg:SetColorTexture(0.078, 0.067, 0.047, 0.82)
    label.rule = label:CreateTexture(nil, "ARTWORK")
    label.rule:SetPoint("BOTTOMLEFT")
    label.rule:SetPoint("BOTTOMRIGHT")
    label.rule:SetHeight(1)
    label.rule:SetColorTexture(LABEL_RULE[1], LABEL_RULE[2], LABEL_RULE[3], 1)
    label.text = ns.Text(label, 12)
    label.text:SetPoint("TOPLEFT", 6, -4)
    label.text:SetPoint("TOPRIGHT", -6, -4)
    label.text:SetJustifyH("LEFT")
    label.text:SetTextColor(unpack(GOLD))
    label:Hide()
    view.nameBand = label
    -- (2026-12-01) the Guide's route on the zone's map, over the minimap's place
    ns.zoneRoute.Build(well, list, {
        Guide = Guide, Click = ClickLine, Tip = Tip, Light = Light, Refresh = function() Refresh() end,
        -- (2026-12-02, the user's) the wide map's step row takes the head
        -- line: the counts and the coordinates away while it shows
        HeadLine = function(on)
            stepping = on and true or false
            counts:SetShown(not on)
            counts.hold:SetShown(not on)
            place:SetShown(not on)
        end,
        Holds = function() return view.Holds() end,
        Lend = function() Lend() end,
    })
    local look = 0
    well:SetScript("OnUpdate", function(_, elapsed)
        look = look - elapsed
        if look > 0 then return end
        look = 0.1
        -- (2026-12-01, the user's) not over the route's map
        label:SetShown(well:IsMouseOver() and not ns.zoneRoute.Shown())
    end)
    f:HookScript("OnShow", Lend)
    f:HookScript("OnHide", function()
        Lend()
        PlaceItems()                -- the items' buttons away (in combat they hold the panel: view.Holds)
    end)
    -- where you stand, twice a second while the tab is up
    -- and, sorted by distance, a look every RESORT seconds out of combat,
    -- drawn again only when the order moved
    local wait, resortIn = 0, RESORT
    f:HookScript("OnUpdate", function(_, elapsed)
        resortIn = resortIn - elapsed
        if resortIn <= 0 then
            resortIn = RESORT
            if (Distance() or Guide()) and not InCombatLockdown() and Moved() then Refresh() end
        end
        wait = wait - elapsed
        if wait > 0 then return end
        wait = 0.5
        place:SetText(Place())
        if label:IsShown() then Name() end
    end)
    local function Update()
        if ns.side.IsCurrent(view) then Refresh() end
    end
    ns.questSource.Listen(Update)
    for _, key in ipairs({ "zoneSort", "zoneGuidePicks", "zoneFontSize", "zoneWidePriority" }) do ns.OnSetting(key, Update) end
    -- the route up or away, wide or not: the minimap lent or given back too
    for _, key in ipairs({ "zoneRoute", "zoneSort", "zoneRouteMarks" }) do
        ns.OnSetting(key, function()
            if ns.side.IsCurrent(view) and ns.side.FitHeight then ns.side.FitHeight() end
            Update()
            Lend()
        end)
    end
    ns.OnSetting("zoneCoords", function() place:SetText(Place()) end)
    -- the waypoint: its wash moves; its distance, in place
    ns.waypoint.OnChange(Update)
    -- a /way pin set or gone: the route's head (strips/zoneroute.lua)
    if ns.way then ns.way.OnChange(Update) end
    ns.waypoint.OnTick(function()
        if not body:IsVisible() then return end
        for _, r in ipairs(rows) do
            if r:IsShown() and r.far then
                local q = r.line.quest
                r.text:SetText(r.far .. (q.pick and ns.waypoint.PointTag() or ns.waypoint.Tag(q.id)))
            end
        end
    end)
    -- the items' counts and names; their buttons placed again after a fight
    ns.On("PLAYER_REGEN_ENABLED", function()
        if ns.side.IsCurrent(view) then Refresh() else PlaceItems() end
        -- (the controls' bar placed already: its handler is older)
        if gate then
            gate:SetAttribute("up", true)
            gate:Show()
        end
    end)
    for _, e in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
        "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "PLAYER_LEVEL_UP", "QUEST_TURNED_IN" }) do
        ns.On(e, Update)
    end
end

-- (2026-11-23, the user's: "smarter about updating itself") While the
-- tab is not on the screen (the panel shut, another tab up) its look every
-- RESORT seconds does not run, and the waypoint stood still: so the Guide
-- plans out of sight too, every RESORT seconds out of combat and soon
-- (SOON) after a quest event, and moves the waypoint to the head. The list
-- is drawn when the tab shows. On the screen the tab's own look does it.
local SOON = 0.3
local away = CreateFrame("Frame")
local awayIn = RESORT
view.away = away                -- (the harness's way in)
local function Unseen() return not (body and body:IsVisible()) end
function view.Soon()
    awayIn = math.min(awayIn, SOON)
end
away:SetScript("OnUpdate", function(_, elapsed)
    awayIn = awayIn - elapsed
    if awayIn > 0 then return end
    awayIn = RESORT
    if not (Guide() and Unseen()) or InCombatLockdown() then return end
    if not ns.questGuide.Ready() then return end
    local plan = ns.questGuide.Plan(false)
    local head = ns.questGuide.Head(plan)
    if head then ns.questGuide.Steer(head) end
end)
-- shown only while it has something to do: the Guide, its waypoint on
local function Away()
    away:SetShown(Guide() and ns.db.zoneGuideWaypoint and true or false)
end
for _, key in ipairs({ "zoneSort", "zoneGuideWaypoint" }) do ns.OnSetting(key, Away) end
-- (the quests' source loads after this file)
ns.On("PLAYER_LOGIN", function()
    ns.questSource.Listen(view.Soon)
    Away()
end)
-- (UPDATE_FACTION: a giver who would not speak to you may now, guide.lua's Shunned)
for _, e in ipairs({ "QUEST_TURNED_IN", "QUEST_ACCEPTED", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED",
    "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "UPDATE_FACTION" }) do
    ns.On(e, view.Soon)
end

view.Refresh = function() Refresh() end
-- (the tab's controls: strips/zonecontrols.lua)
view.Quests = function() return quests end
view.Guide = function() return Guide() end
view.Focused = function()
    for _, q in ipairs(quests) do if OnWay(q) then return q end end
end
view.Size, view.SIZE_MIN, view.SIZE_MAX = Size, SIZE_MIN, SIZE_MAX

function view.Shown()
    Lend()
end

-- in combat with any quest item out (here or on the controls' bar): the
-- body holds (the side panel's tabs wait, strips/side.lua)
function view.Holds()
    return InCombatLockdown() and view.Armed() or false
end
-- the items' buttons out, here or on the controls' bar; and their gate
function view.Armed()
    return Armed() or ns.zoneControls ~= nil and ns.zoneControls.Armed() or false
end
function view.Gate() return gate end

-- The well and the list, for the body's size (the panel's height dragged,
-- 2026-12-01) and the route's width:
--   beside  the well square, as tall as the body but no wider than half of
--           it; the list beside it, the body's height
--   wide    the map over the list, as tall as the body up to a square
--           (the user's: then it stays); past that the list under it, the
--           rest of the height, once there is room for it
-- Laid again only when one of those changed: in combat the quest items'
-- buttons hang off the list's rows.
local GAP = 8                   -- between the well and the list
-- (2026-12-02, the user's: "always have at least one entry in the list
-- below") under the wide map, the list's head line and a row at least: the
-- map gives way to them, down to MAP_LEAST; the panel no shorter
local ONE = HEAD + ROW + 2
local MAP_LEAST = 120
local shaped
function Shape()
    local w, h = body:GetWidth(), body:GetHeight()
    local wide = ns.zoneRoute.Wide()
    local key = string.format("%s %.1f %.1f", tostring(wide), w, h)
    if key == shaped then return end
    shaped = key
    well:ClearAllPoints()
    well:SetPoint("TOPLEFT")
    list:ClearAllPoints()
    if wide then
        local side = math.max(0, math.min(w, h - GAP - ONE))
        well:SetSize(w, side)
        hold:SetSize(w - 2, side - 2)        -- (all of it: the minimap over it, in an instance)
        list:SetPoint("TOPLEFT", well, "BOTTOMLEFT", 0, -GAP)
        list:SetPoint("BOTTOMRIGHT")
        list:SetSize(w, h - side - GAP)
        list:Show()
    else
        local side = math.max(0, math.min(h, math.floor((w - GAP) / 2)))
        wellSide = side
        well:SetSize(side, side)
        hold:SetSize(side - 2, side - 2)
        list:SetPoint("TOPLEFT", well, "TOPRIGHT", GAP, 0)
        list:SetPoint("BOTTOMRIGHT")
        list:SetSize(w - side - GAP, h)
        list:Show()
    end
end

-- (2026-12-01, the user's) the tab but for its wide map holds the panel at
-- the chat's height (strips/side.lua's FitHeight)
function view.Natural() return not ns.zoneRoute.Wide() end
-- the panel's least height with the wide map: a band of map over one row
function view.Least()
    if not ns.zoneRoute.Wide() then return nil end
    return MAP_LEAST + GAP + ONE + 8         -- (the body: the panel's height less 8)
end

-- (2026-12-01) the panel's height dragged: laid out again, the minimap
-- fitted to the well again
function view.Resized()
    if not body then return end
    Shape()
    if ns.RefitMinimap then ns.RefitMinimap() end
end

function view.Scroll(by)
    first = math.max(0, math.min(first + by, #lines - shown))
    Refresh()
end

function view.Thumb()
    return first, shown, #lines
end

-- whether the distance order moved since the list was drawn (the waypoint's
-- quest aside: it heads the list whatever)
-- The sort button, its dialog at its left (ns.window.Choices, the quest
-- log's look): lit while open, or sorted by distance
local ORDERS = {
    { "log", Tr["Quest log"], Tr["As your quest log orders them."] },
    { "distance", Tr["Distance"], Tr["The nearest quests first, by the game's objective markers on the map."] },
    { "guide", Tr["Guide"], Tr["What to do next for experience: quests to take near you, then quick work, hand-ins "
        .. "and wide work, nearest first. Needs QuestieDB."] },
}
local function Order()
    for _, o in ipairs(ORDERS) do
        if o[1] == ns.db.zoneSort then return o end
    end
    return ORDERS[1]
end
local orders                    -- built at its first use: the window kit loads after this file
local function Orders()
    orders = orders or ns.window.Choices({
        name = "MedalUIZoneOrders", title = Tr["Show the quests"], width = 220, choices = ORDERS, side = "left",
        Get = function() return Order()[1] end,
        Set = function(v) ns.SetOption("zoneSort", v) end,
        Anchor = function()
            for _, b in ipairs(view.paint or {}) do
                if b.spec == SORT then return b end
            end
        end,
        Opened = function() ns.side.Changed() end,
    })
    return orders
end
view.Orders = Orders
SORT = {
    glyph = function() return "side-sort" end,
    lit = function() return Order() ~= ORDERS[1] or (orders ~= nil and orders.IsOpen()) end,
    click = function() Orders().Toggle() end,
    tip = function()
        local o = Order()
        return format(Tr["Sorted: %s."], o[2]), o[3] .. " " .. Tr["Click: choose another."]
    end,
}

function Moved()
    if Guide() then
        local plan, moved = ns.questGuide.Plan(false)
        fresh = moved and plan or nil
        return moved
    end
    local rest = {}
    for _, q in ipairs(quests) do
        if not (ns.waypoint and ns.waypoint.Is(q.id)) then table.insert(rest, q) end
    end
    return select(3, ns.questSource.ByDistance(rest, rank))
end

view.buttons = {
    {
        glyph = function() return "side-controls" end,
        lit = function() return ns.zoneControls ~= nil and ns.zoneControls.IsOpen() end,
        click = function() if ns.zoneControls then ns.zoneControls.Toggle() end end,
        tip = function()
            if ns.zoneControls and ns.zoneControls.Holds() then
                return Tr["Controls"], Tr["Its quest items are out: after combat."]
            end
            return Tr["Controls"], ns.zoneControls and ns.zoneControls.IsOpen() and Tr["Hide the tab's controls."]
                or Tr["Show the tab's controls over the panel: the quest items, the text size, where you stand "
                .. "and the Guide's."]
        end,
    },
    {
        glyph = function() return "side-tracking" end,
        lit = function() return false end,
        click = function(_, owner)
            if not Tracking(owner) and UIErrorsFrame then
                UIErrorsFrame:AddMessage("MedalUI: " .. Tr["this client has no tracking menu."], 1, 0.82, 0)
            end
        end,
        tip = function() return "Tracking", Tr["What the minimap shows: herbs, ores, vendors and the like."] end,
    },
    -- (2026-12-06, the user's) dual gathering: Find Herbs and Find Minerals
    -- in turn as you go (strips/gather.lua); dim without both spells
    {
        glyph = function() return "side-gather" end,
        lit = function() return ns.gather.On() and ns.gather.Can() end,
        tint = function()
            if ns.gather.Can() then return 1, 1, 1 end
            return 0.45, 0.45, 0.45
        end,
        click = function() ns.gather.Toggle() end,
        tip = function() return ns.gather.Tip() end,
    },
    {
        glyph = function() return "side-worldmap" end,
        lit = function() return false end,
        click = function() if ToggleWorldMap then ToggleWorldMap() end end,
        tip = function() return Tr["World map"], Tr["Open or close the world map."] end,
    },
    SORT,
    -- (2026-12-01, the user's) the Guide's route's marks on the zone's map
    {
        glyph = function() return "side-route" end,
        lit = function() return ns.zoneRoute.Chosen() end,
        click = function() ns.zoneRoute.Toggle() end,
        tip = function() return ns.zoneRoute.ButtonTip() end,
    },
}
view.foot = {
    glyph = function() return "side-trackall" end,
    lit = AllTracked,
    click = function()
        if AllTracked() then
            for _, q in ipairs(quests) do if not q.pick then ns.questSource.Untrack(q) end end
        else
            for _, q in ipairs(quests) do
                if not q.pick and not q.tracked and not ns.questSource.Track(q) then break end
            end
        end
        Refresh()
    end,
    tip = function()
        if AllTracked() then return Tr["Untrack this zone"], Tr["Stop tracking every quest in this zone."] end
        return Tr["Track this zone"], Tr["Track every quest in this zone, as many as the game allows."]
    end,
}

ns.SideView(view)
