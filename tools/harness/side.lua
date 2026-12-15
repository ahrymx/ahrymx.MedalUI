-- tools/harness/side.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local Region, cancelled, events, itemLink, loot, meterData, modsDown, ns, pass, secret = H.Region, H.cancelled, H.events, H.itemLink, H.loot, H.meterData, H.modsDown, H.ns, H.pass, H.secret
if pass.side then
    -- the screen in console units: the console's top-left is (612, 916)
    UIParent.fixed = { -612, -916, 1308, 164 }
    local function rect(f)
        local r = resolve(f)
        return r[1] + 612, r[2] + 916, r[3] + 612, r[4] + 916
    end
    local function screen(tag, f, extra)
        local l, t, r, b = rect(f)
        print(string.format("%s\t%.1f\t%.1f\t%.1f\t%.1f\t%s", tag, l, t, r, b, extra or ""))
    end
    -- the group's own class colours, for this pass only
    for k, c in pairs({ PRIEST = { 1, 1, 1 }, WARRIOR = { 0.78, 0.61, 0.43 }, MAGE = { 0.25, 0.78, 0.92 },
        HUNTER = { 0.67, 0.83, 0.45 } }) do
        rawset(RAID_CLASS_COLORS, k, { r = c[1], g = c[2], b = c[3] })
    end
    local side = ns.side
    if not side.panel then
        print("side none", "panel=" .. tostring(_G.MedalUISide ~= nil))
        return
    end
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    if pass.zone then
        -- a log of two zones, the second the one you are in; one quest in
        -- the first that the game marks on this map anyway
        local function o(text, done) return { text = text, finished = done or false } end
        local log = {
            { title = "Elwynn Forest", isHeader = true },
            { title = "A Threat Within", level = 5, questID = 101, objectives = { o("Speak to Marshal") } },
            { title = "Marked Here", level = 9, questID = 102, objectives = { o("Kobold: 2/8") } },
            { title = "Duskwood", isHeader = true },
            { title = "The Night Watch", level = 24, questID = 201,
                objectives = { o("Skeletal Fiend slain: 4/15"), o("Skeletal Horror slain: 9/15") } },
            { title = "Worgen in the Woods", level = 25, questID = 202, complete = true,
                objectives = { o("Nightbane Shadow Weaver: 6/6", true) } },
            { title = "Look To The Stars", level = 22, questID = 203, objectives = { o("Find the telescope") } },
            { title = "A Hidden One", level = 22, questID = 204, isHidden = true, objectives = {} },
        }
        local watched = { [201] = true }
        -- The Night Watch (the log's fifth) has a usable item
        function GetQuestLogSpecialItemInfo(i)
            if i == 5 then return "|Hitem:5555|h[Night Lantern]|h", 1, 1, false end
        end
        C_Item = C_Item or {}
        C_Item.GetItemNameByID = function(id) return id == 5555 and "Night Lantern" or nil end
        C_Item.GetItemCount = function(id) return id == 5555 and 3 or 0 end
        C_Item.GetItemIconByID = function(id) return "icon" .. id end
        local zoneDist = {}
        local super = 0
        C_SuperTrack = {
            GetSuperTrackedQuestID = function() return super end,
            SetSuperTrackedQuestID = function(id) super = id end,
            IsSuperTrackingQuest = function() return super ~= 0 end,
        }
        C_Navigation = { GetDistance = function() return super ~= 0 and 312 or 0 end }
        local function byId(id)
            for _, e in ipairs(log) do if e.questID == id then return e end end
        end
        C_QuestLog = {
            GetNumQuestLogEntries = function() return #log end,
            GetInfo = function(i) return log[i] end,
            IsComplete = function(id) return byId(id).complete or false end,
            IsFailed = function() return false end,
            GetQuestObjectives = function(id) return byId(id).objectives end,
            GetQuestWatchType = function(id) return watched[id] and 0 or nil end,
            AddQuestWatch = function(id) watched[id] = true end,
            RemoveQuestWatch = function(id) watched[id] = nil end,
            GetMaxNumQuestsCanWatch = function() return 25 end,
            GetNumQuestWatches = function()
                local n = 0
                for _ in pairs(watched) do n = n + 1 end
                return n
            end,
            GetQuestsOnMap = function() return { { questID = 102 } } end,
            -- yards to each quest's nearest marker: none listed, none known
            GetDistanceSqToQuest = function(id)
                local d = zoneDist[id]
                if d == nil then return nil end
                if d == "far" then return 9000 * 9000, false end
                return d * d, true
            end,
        }
        function GetRealZoneText() return "Duskwood" end
        function GetSubZoneText() return "Darkshire" end
        C_Map = C_Map or {}
        C_Map.GetBestMapForUnit = function() return 47 end
        C_Map.GetMapInfo = function() return { name = "Duskwood" } end
        C_Map.GetPlayerMapPosition = function()
            return { GetXY = function() return 0.734, 0.441 end }
        end
        local zoom = 0
        function Minimap:GetZoom() return zoom end
        function Minimap:SetZoom(z) zoom = z end
        local views = {}
        for _, v in ipairs(side.views) do views[v.key] = v end
        local z = views.zone
        local clip, hole = _G.MedalUIMinimapClip, _G.MedalUIMinimapEmpty
        local function where(tag)
            local pt = Minimap.points.CENTER
            local to = pt and pt[1]
            local name = to and (to.name or (to == ns.console and "console") or tostring(to)) or "none"
            print("zone map " .. tag, string.format("clip in=%s map at=%s size=%.0fx%.0f mask=%s strata=%s "
                .. "above the well=%s shape=%s", tostring(clip.parent and (clip.parent.name or
                (clip.parent == ns.console and "console")) or "?"), name, Minimap.w, Minimap.h,
                tostring(Minimap.mask):match("[^\\]+$"), tostring(Minimap.strata),
                tostring(Minimap.level > (_G.MedalUIZoneMap.level or 0)),
                tostring(GetMinimapShape and GetMinimapShape())))
            local dark
            for _, r in ipairs(hole.all_ or {}) do if r.kind == "Texture" then dark = r end end
            print("zone empty " .. tag, "shown=" .. tostring(hole.shown), string.format("size=%.0fx%.0f dark=%.0f",
                hole.w or 0, hole.h or 0, dark and dark.w or 0), "colour=" .. (dark and dark.color and
                table.concat(dark.color, ",") or "none"))
        end
        local function rows(tag)
            local list = select(2, z.body:GetChildren())
            print("zone head " .. tag, "name=" .. tostring(z.nameBand.text.text):gsub("\n", " / "),
                tostring(z.place.text), "counts=" .. tostring(z.counts and z.counts.text))
            for _, r in ipairs(list.all_) do
                if r.kind == "Button" and r.shown then
                    print("", string.format("%s%s%s%s|%s|%s%s%s h=%d", r.rule.shown and "~ " or "",
                        r.fold.text or "", r.line.objective and "  " or "",
                        r.sword and r.sword.shown and "(sword)" or "",
                        tostring(r.text.text), tostring(r.count.text), r.stripes.shown and " striped" or "",
                        r.tick.shown and " tick" or "", r.h) .. (r.lock and r.lock.shown and " lock" or "")
                        -- (2026-12-02, the user's pick 4 "A") a finished objective struck through
                        .. (r.strike and r.strike.shown and " struck" or ""))
                end
            end
        end
        local function row(i)
            local list = select(2, z.body:GetChildren())
            local n = 0
            for _, r in ipairs(list.all_) do
                if r.kind == "Button" and r.shown then
                    n = n + 1
                    if n == i then return r end
                end
            end
        end
        local function pick(v) v.tab.scripts.OnClick(v.tab) end
        where("at login")
        pick(z)
        where("tab picked")
        rows("tab picked")
        -- (2026-11-24, the user's) the counts at the heading's left, the
        -- coordinates right of them, flush right; the counts' tip; the
        -- zone's name over the map, under the pointer only
        do
            local list = select(2, z.body:GetChildren())
            local place, c = z.place, z.counts
            local function at(r)
                local out = {}
                for _, k in ipairs({ "TOPLEFT", "TOPRIGHT", "LEFT" }) do
                    local p = r.points[k]
                    if p then
                        out[#out + 1] = k .. ">" .. (p[1] == c and "counts" or p[1] == list and "list" or tostring(p[1]))
                            .. " " .. p[2] .. " " .. p[3]
                    end
                end
                return table.concat(out, ",") .. " " .. tostring(r.justifyH)
            end
            local tip = {}
            local st, al = GameTooltip.SetText, GameTooltip.AddLine
            function GameTooltip:SetText(t) tip = { tostring(t) } end
            function GameTooltip:AddLine(t) tip[#tip + 1] = tostring(t) end
            c.hold.scripts.OnEnter(c.hold)
            GameTooltip.SetText, GameTooltip.AddLine = st, al
            c.hold.scripts.OnLeave(c.hold)
            print("zone counts", "place@" .. at(place), "counts@" .. at(c), "hold=" .. tostring(c.hold.w),
                table.concat(tip, " | "))
            local well, label = z.nameBand:GetParent(), z.nameBand
            local function look(tag)
                well.scripts.OnUpdate(well, 1)
                print("zone name " .. tag, "shown=" .. tostring(label.shown), tostring(label.text.text):gsub("\n", " / "),
                    "h=" .. tostring(label.h), "over the map=" .. tostring(label:GetFrameLevel() > well:GetFrameLevel() + 3))
            end
            look("at rest")
            local was = mouseOver
            mouseOver = well
            look("under the pointer")
            local sub = GetSubZoneText
            function GetSubZoneText() return "" end
            z.Refresh()
            look("no subzone")
            GetSubZoneText = sub
            z.Refresh()
            -- into another subzone, no quest event: the half-second look
            -- names it while the name is up
            function GetSubZoneText() return "" end
            z.Refresh()
            function GetSubZoneText() return "Raven Hill" end
            z.body.scripts.OnUpdate(z.body, 1)
            look("walked on")
            GetSubZoneText = sub
            z.body.scripts.OnUpdate(z.body, 1)
            mouseOver = was
            look("pointer gone")
        end
        -- (2026-11-22) in a dungeon of Elwynn's name whose best map is
        -- Duskwood outside (no map of its own): Elwynn's quests only, none
        -- of Duskwood's nor those marked on its map; a dungeon's own map
        -- (mapType 4) still counts
        do
            local realZone, mapInfo = GetRealZoneText, C_Map.GetMapInfo
            harnessInstance = "party"
            function GetRealZoneText() return "Elwynn Forest" end
            C_Map.GetMapInfo = function() return { name = "Duskwood", mapType = 3 } end
            -- the outside map marks The Night Watch: not shown here either
            local onMap = C_QuestLog.GetQuestsOnMap
            C_QuestLog.GetQuestsOnMap = function() return { { questID = 201 } } end
            fire("ZONE_CHANGED_NEW_AREA")
            rows("in a dungeon")
            C_QuestLog.GetQuestsOnMap = onMap
            C_Map.GetMapInfo = function() return { name = "Duskwood", mapType = 4 } end
            fire("ZONE_CHANGED_NEW_AREA")
            rows("in a dungeon, its own map")
            harnessInstance, GetRealZoneText, C_Map.GetMapInfo = "none", realZone, mapInfo
            fire("ZONE_CHANGED_NEW_AREA")
        end
        print("zone column", z.column.shown and "shown" or "hidden")
        -- (2026-12-01) combat and a target leave the lent map be
        fire("PLAYER_REGEN_DISABLED")
        fire("PLAYER_TARGET_CHANGED")
        where("in combat")
        fire("PLAYER_REGEN_ENABLED")
        if ns.MinimapMoves() then
            -- the corner, the map's alone: gone while the panel has it
            print("zone corner", "bezel=" .. tostring(ns.minimapBezel.shown),
                "grip visible=" .. tostring(ns.minimapGrip:IsVisible()), "empty shown=" .. tostring(hole.shown))
        end
        -- the + or -, a button of its own, opens a quest's objectives; again,
        -- closes them (and says which in its tooltip)
        local function fold(i)
            local f = row(i).folder
            f.scripts.OnClick(f, "LeftButton")
        end
        local f1 = row(1).folder
        f1.scripts.OnEnter(f1)
        print("zone fold", "shown=" .. tostring(f1.shown), "width=" .. tostring(f1.w), "tip=" .. tostring(GameTooltip.text))
        fold(1)
        rows("opened")
        print("zone fold open", "tip=" .. tostring(GameTooltip.text))
        f1.scripts.OnLeave(f1)
        fold(1)
        -- the quest's tooltip: its clicks, a mouse glyph each, as the log's and the tracker's
        -- (2026-11-21) where the game gives the quest's link, the tooltip
        -- is the link's (the companion draws it as the quest's panel), the
        -- clicks written under it, beside the side panel
        local function keys(r)
            local set, double, linked, cells = GameTooltip.SetHyperlink, GameTooltip.AddDoubleLine, nil, {}
            GameTooltip.SetHyperlink = function(_, l) linked = l end
            GameTooltip.AddDoubleLine = function(_, a, b)
                for _, c in ipairs({ a, b }) do
                    if c ~= "" then
                        table.insert(cells, (tostring(c):gsub("|T.-mouse%-(%a+).-|t ", "%1="):gsub(" %+ ", "+")))
                    end
                end
            end
            r.scripts.OnEnter(r)
            local spec, out = MedalUI_TooltipSpec and MedalUI_TooltipSpec(GameTooltip), {}
            for _, k in ipairs(spec or {}) do
                if k and k[1] == "key" then
                    table.insert(out, k[2] and k[2] .. (k[3] and "+" .. k[3] or "") .. "=" .. k[4] or "_")
                end
            end
            local owner, beside = GameTooltip:GetOwner(), GameTooltip.points and next(GameTooltip.points)
            GameTooltip.SetHyperlink, GameTooltip.AddDoubleLine = set, double
            r.scripts.OnLeave(r)
            if linked then
                return "link=" .. tostring(linked) .. " owner=" .. tostring(owner == r) .. " placed="
                    .. tostring(beside ~= nil) .. " spec=" .. tostring(spec ~= nil) .. " keys: "
                    .. table.concat(cells, ", ")
            end
            return table.concat(out, ", ")
        end
        print("zone keys", keys(row(2)))
        -- (2026-11-29, the user's) a right click never untracks: Ctrl+right
        -- does; a click opens its page, again closes it; shift-click links it
        row(2).scripts.OnClick(row(2), "RightButton")
        rows("right click, tracked, kept")
        modsDown.CTRL = true
        row(2).scripts.OnClick(row(2), "RightButton")
        modsDown.CTRL = nil
        rows("right click")
        print("zone keys tracked", keys(row(2)))
        row(2).scripts.OnClick(row(2), "LeftButton")
        print("zone click", "page=" .. tostring(ns.questPage and ns.questPage.Current()),
            "id=" .. tostring(row(2).line and row(2).line.quest and row(2).line.quest.id))
        row(2).scripts.OnClick(row(2), "LeftButton")
        print("zone click again", "page=" .. tostring(ns.questPage and ns.questPage.Current()))
        ;(function()
            local linked, insert, link = {}, ChatEdit_InsertLink, GetQuestLink
            ChatEdit_InsertLink = function(l) table.insert(linked, tostring(l)) return true end
            GetQuestLink = function(id) return "quest:" .. id end
            modsDown.SHIFT = true
            row(2).scripts.OnClick(row(2), "LeftButton")
            modsDown.SHIFT = false
            print("zone keys, linked", keys(row(2)))
            print("zone shift-click", "linked=" .. table.concat(linked, ","),
                "page=" .. tostring(ns.questPage and ns.questPage.Current()))
            -- no box typed in (the game's insert says so): the chat opened
            -- with it, no Enter first (2026-11-16)
            local opened, open, util = {}, ChatFrame_OpenChat, ChatFrameUtil
            ChatEdit_InsertLink = function() return false end
            ChatFrameUtil = nil
            ChatFrame_OpenChat = function(l) table.insert(opened, tostring(l)) end
            modsDown.SHIFT = true
            row(2).scripts.OnClick(row(2), "LeftButton")
            modsDown.SHIFT = false
            print("zone shift-click, no box open", "opened=" .. table.concat(opened, ","))
            -- an objective's row: Shift puts its line in the chat box, as the
            -- quest page's button; its tooltip says so; a click its quest's page
            ChatEdit_InsertLink = function(l) table.insert(linked, tostring(l)) return true end
            linked = {}
            fold(1)
            local orow
            for i = 2, 6 do
                local r = row(i)
                if r and r.line and r.line.objective then orow = r break end
            end
            -- (it must take the mouse: a click and the tooltip are the row's own)
            print("zone objective keys", orow and keys(orow) or "no objective row",
                "mouse=" .. tostring(orow and orow:IsMouseEnabled()))
            if orow then
                -- the pointer over it lights its quest's rows, the row's own
                -- glow over that (as the tracker's); away, none
                local function lit()
                    local out, list = {}, select(2, z.body:GetChildren())
                    for _, r in ipairs(list.all_) do
                        if r.kind == "Button" and r.shown and r.lit and r.lit.shown then
                            table.insert(out, (tostring(r.text.text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
                        end
                    end
                    return #out > 0 and table.concat(out, " / ") or "none"
                end
                orow.scripts.OnEnter(orow)
                print("zone objective lit", lit(), "glow=" .. tostring(orow.glow.shown) .. "/" .. orow.glow.layer)
                orow.scripts.OnLeave(orow)
                print("zone objective unlit", lit())
                modsDown.SHIFT = true
                orow.scripts.OnClick(orow, "LeftButton")
                modsDown.SHIFT = false
                print("zone objective shift-click", "linked=" .. table.concat(linked, ","),
                    "text=" .. tostring(orow.line.objective.text), "page=" .. tostring(ns.questPage.Current()))
                ChatEdit_InsertLink = function() return false end
                opened = {}
                modsDown.SHIFT = true
                orow.scripts.OnClick(orow, "LeftButton")
                orow.scripts.OnClick(orow, "RightButton")
                modsDown.SHIFT = false
                print("zone objective shift-click, no box open", "opened=" .. table.concat(opened, ","))
                -- (2026-12-02, the user's) tracking is Ctrl+right-click's
                -- alone, either way: a right click by itself (or with Shift,
                -- above) leaves it as it is
                local oq = orow.line.quest.id
                local function on() return tostring(ns.questSource.Tracked(oq)) end
                local was = on()
                orow.scripts.OnClick(orow, "RightButton")
                local plain = on()
                modsDown.CTRL = true
                orow.scripts.OnClick(orow, "RightButton")
                local ctrl = on()
                orow.scripts.OnClick(orow, "RightButton")
                modsDown.CTRL = nil
                print("zone objective tracking", "was=" .. was, "right=" .. plain, "ctrl+right=" .. ctrl,
                    "again=" .. on())
                orow.scripts.OnClick(orow, "LeftButton")
                print("zone objective click", "page=" .. tostring(ns.questPage.Current()))
                orow.scripts.OnClick(orow, "LeftButton")
                -- (2026-11-27, the user's) an item objective's drop rate before
                -- its words, as the tracker's (quests/drops.lua); none once done,
                -- none on a row of another kind after it
                local qd = ns.questDrops
                local wasFor = qd.For
                qd.For = function(_, text) return text == orow.line.objective.text and { lo = 12, hi = 18, rates = {} } or nil end
                local function rate(tag)
                    local r
                    for i = 2, 8 do
                        local x = row(i)
                        if x and x.line and x.line.objective and x.line.objective.text == orow.line.objective.text then r = x break end
                    end
                    if not r then print("zone objective rate " .. tag, "no row") return end
                    local p = r.text.points and r.text.points.LEFT
                    print("zone objective rate " .. tag, "rate=" .. tostring(r.rate.shown and r.rate.text or "hidden"),
                        "words at=" .. tostring(p and p[3]), "words=" .. tostring(r.text.text))
                end
                fold(1) fold(1)
                rate("wanted")
                log[3].objectives[1].finished = true   -- (the game's log: the row's objective is read again)
                fold(1) fold(1)
                rate("done")
                log[3].objectives[1].finished = false
                qd.For = wasFor
                fold(1) fold(1)
                rate("no questiedb")
                local others = {}
                for i = 1, 8 do
                    local x = row(i)
                    if x and not (x.line and x.line.objective) and x.rate.shown then others[#others + 1] = i end
                end
                print("zone objective rate other rows", #others == 0 and "none" or table.concat(others, ","))
            end
            fold(1)
            ChatFrame_OpenChat, ChatFrameUtil = open, util
            ChatEdit_InsertLink, GetQuestLink = insert, link
        end)()
        -- Ctrl-click: the waypoint, the quest's lines washed, its distance after
        -- its title; again, cleared
        local function washed(tag)
            local out = {}
            for _, r in ipairs(select(2, z.body:GetChildren()).all_) do
                if r.kind == "Button" and r.shown and r.stripe.shown and r.stripe.color[3] == 1 then
                    table.insert(out, (r.text.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
                end
            end
            print(tag, #out > 0 and table.concat(out, " | ") or "none")
        end
        modsDown.CTRL = true
        row(2).scripts.OnClick(row(2), "LeftButton")
        fire("SUPER_TRACKING_CHANGED")
        washed("zone waypoint")
        -- (its quest now heads the list)
        print("zone waypoint row 1", tostring(row(1).text.text))
        row(1).scripts.OnClick(row(1), "LeftButton")
        fire("SUPER_TRACKING_CHANGED")
        modsDown.CTRL = nil
        washed("zone waypoint cleared")
        -- the waypoint's quest heads the list: one from another zone joins it,
        -- one here moves up; cleared, the list is as it was
        C_SuperTrack.SetSuperTrackedQuestID(101)
        fire("SUPER_TRACKING_CHANGED")
        rows("waypoint elsewhere")
        C_SuperTrack.SetSuperTrackedQuestID(203)
        fire("SUPER_TRACKING_CHANGED")
        rows("waypoint here, last")
        -- (2026-11-23) the waypoint's quest opens by itself; its - closes it
        -- while it stays the waypoint's; moved away and back, open again
        fold(1)
        rows("waypoint's closed by hand")
        z.Refresh()
        rows("waypoint's closed, drawn again")
        C_SuperTrack.SetSuperTrackedQuestID(101)
        fire("SUPER_TRACKING_CHANGED")
        C_SuperTrack.SetSuperTrackedQuestID(203)
        fire("SUPER_TRACKING_CHANGED")
        rows("waypoint's again, open")
        -- one opened by hand stays open when the waypoint leaves it
        fold(1)
        fold(1)
        C_SuperTrack.SetSuperTrackedQuestID(0)
        fire("SUPER_TRACKING_CHANGED")
        rows("opened by hand, waypoint gone")
        fold(4)
        C_SuperTrack.SetSuperTrackedQuestID(0)
        fire("SUPER_TRACKING_CHANGED")
        rows("waypoint gone")
        -- the sort button: by distance, nearest first, the unmeasured after
        -- by level; the waypoint's quest still first; again, the log's order
        ;(function()
            local sortB
            for _, b in ipairs(z.paint) do
                if b.spec and b.spec.glyph and b.spec.glyph() == "side-sort" then sortB = b end
            end
            print("zone sort button", sortB and "there" or "none", "zoneSort=" .. tostring(ns.db.zoneSort),
                "lit=" .. tostring(sortB and sortB.spec.lit()), "tip=" .. tostring(sortB and sortB.spec.tip()))
            zoneDist[102], zoneDist[201], zoneDist[202], zoneDist[203] = 400, "far", 60, nil
            -- a click opens the dialog at the button's left (the panel is on
            -- the right strip), lit while open; a key picks, the dialog stays
            sortB.scripts.OnClick(sortB, "LeftButton")
            local orders = views.zone.Orders()
            local p = orders.frame.points.RIGHT
            local function keys()
                local o = {}
                for _, k in ipairs(orders.keys) do o[#o + 1] = k.word.text .. (k.held and "*" or "") end
                return table.concat(o, " ")
            end
            print("zone sort dialog", "open=" .. tostring(orders.IsOpen()), "keys=" .. keys(),
                "at=" .. tostring(p and p[1] == sortB and p[2]) .. "," .. tostring(p and p[3]),
                "lit=" .. tostring(sortB.spec.lit()), "marked=" .. tostring(sortB.mark.shown))
            orders.keys[2].scripts.OnClick(orders.keys[2], "LeftButton")
            print("zone sort picked", "zoneSort=" .. tostring(ns.db.zoneSort), "open=" .. tostring(orders.IsOpen()),
                "keys=" .. keys(), "tip=" .. tostring(sortB.spec.tip()))
            sortB.scripts.OnClick(sortB, "LeftButton")
            print("zone sort closed", "open=" .. tostring(orders.IsOpen()), "lit=" .. tostring(sortB.spec.lit()))
            rows("sort by distance")
            -- walking: Marked Here comes nearest; a look every two seconds
            zoneDist[102] = 20
            z.body.scripts.OnUpdate(z.body, 2.1)
            rows("sort by distance, walked")
            C_SuperTrack.SetSuperTrackedQuestID(203)
            fire("SUPER_TRACKING_CHANGED")
            rows("sort by distance, waypoint")
            C_SuperTrack.SetSuperTrackedQuestID(0)
            fire("SUPER_TRACKING_CHANGED")
            sortB.scripts.OnClick(sortB, "LeftButton")
            orders.keys[1].scripts.OnClick(orders.keys[1], "LeftButton")
            sortB.scripts.OnClick(sortB, "LeftButton")
            print("zone sort picked log", "zoneSort=" .. tostring(ns.db.zoneSort), "open=" .. tostring(orders.IsOpen()),
                "lit=" .. tostring(sortB.spec.lit()), "marked=" .. tostring(sortB.mark.shown))
            -- a click anywhere else shuts it, and the button's mark goes
            sortB.scripts.OnClick(sortB, "LeftButton")
            orders.catcher.scripts.OnClick(orders.catcher, "LeftButton")
            print("zone sort shut elsewhere", "open=" .. tostring(orders.IsOpen()), "marked=" .. tostring(sortB.mark.shown))
            -- the tracking menu: just outside the panel at its left, its top
            -- level with the button (as the column's tooltips), not at the pointer
            local mm, mu = C_Minimap, MenuUtil
            local made
            C_Minimap = { GetNumTrackingTypes = function() return 2 end,
                GetTrackingInfo = function(i) return { name = i == 1 and "Find Herbs" or "Banker", active = i == 1 } end,
                SetTracking = function() end }
            MenuUtil = { CreateContextMenu = function(owner, gen)
                local rows = {}
                gen(owner, { CreateTitle = function(_, s) rows[#rows + 1] = "[" .. s .. "]" end,
                    CreateCheckbox = function(_, s, on) rows[#rows + 1] = s .. (on() and "*" or "") end })
                made = CreateFrame("Frame", nil, UIParent)
                made:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 100, -100)      -- at the pointer, as the game's
                made.rows = rows
                return made
            end }
            local trackB
            for _, b in ipairs(z.paint) do
                if b.spec and b.spec.glyph and b.spec.glyph() == "side-tracking" then trackB = b end
            end
            trackB.scripts.OnClick(trackB, "LeftButton")
            local pt, mp = next(made.points)
            local k = side.panel:GetEffectiveScale() / made:GetEffectiveScale()
            print("zone tracking menu", table.concat(made.rows, " "), "at=" .. tostring(pt) .. ">"
                .. tostring(mp[1] == side.panel and "panel" or "?") .. "." .. tostring(mp[2]) .. " " .. tostring(mp[3]),
                "level=" .. tostring(math.abs(mp[4] - (trackB:GetTop() - side.panel:GetTop()) * k) < 0.01))
            -- (2026-12-06) dual gathering (strips/gather.lua): the column's
            -- button; Find Herbs and Find Minerals in turn, one at a time,
            -- every gatherYards yards walked; none in combat
            do
                local GA = ns.gather
                local types = { { name = "Find Herbs", spellID = 2383 }, { name = "Find Treasure", spellID = 2481 },
                    { name = "Banker" } }
                local set = {}
                local form, refuse, slow = 0, false, nil
                local spellShape = SPELL_FAILED_NOT_SHAPESHIFT
                SPELL_FAILED_NOT_SHAPESHIFT = "You are in shapeshift form"
                local shape = GetShapeshiftForm
                GetShapeshiftForm = function() return form end
                C_Minimap = { GetNumTrackingTypes = function() return #types end,
                    GetTrackingInfo = function(i)
                        if slow and now >= slow.at then
                            for _, t in ipairs(types) do if t.spellID then t.active = false end end
                            types[slow.i].active, slow = true, nil
                        end
                        local t = types[i]
                        return t and { name = t.name, spellID = t.spellID, active = t.active or false }
                    end,
                    SetTracking = function(i, on)
                        set[#set + 1] = types[i].name
                        if refuse and form > 0 then
                            GA.Error("UI_ERROR_MESSAGE", 50, SPELL_FAILED_NOT_SHAPESHIFT)
                            return
                        end
                        if form > 0 and on then
                            slow = { i = i, at = now + 1.2 }
                            return
                        end
                        -- the finds: one at a time
                        if on and types[i].spellID then
                            for _, t in ipairs(types) do if t.spellID then t.active = false end end
                        end
                        types[i].active = on
                    end }
                types[1].active = true
                local gb
                for _, b in ipairs(z.paint) do
                    if b.spec and b.spec.glyph and b.spec.glyph() == "side-gather" then gb = b end
                end
                local function state(tag)
                    local now = {}
                    for _, t in ipairs(types) do if t.active then now[#now + 1] = t.name end end
                    local _, line = gb.spec.tip()
                    print("zone gather " .. tag, "on=" .. tostring(GA.On()), "lit=" .. tostring(gb.spec.lit()),
                        "tint=" .. table.concat({ gb.spec.tint() }, ","), "now=" .. table.concat(now, "+"),
                        "set=" .. table.concat(set, ","), line)
                    set = {}
                end
                state("herbs only")
                gb.scripts.OnClick(gb, "LeftButton")
                state("herbs only, clicked")
                -- Mining learnt: Find Minerals among the types
                table.insert(types, 3, { name = "Find Minerals", spellID = 2580 })
                local me, at, timer = ns.questGuide.Me, { 1, 0, 0 }, C_Timer
                local ticking = 0
                C_Timer = { After = function() end, NewTicker = function()
                    ticking = ticking + 1
                    return { Cancel = function() ticking = ticking - 1 end }
                end }
                ns.questGuide.Me = function() return at[1], at[2], at[3] end
                state("both")
                gb.scripts.OnClick(gb, "LeftButton")
                state("on: the first switch at once")
                local function walk(tag, x)
                    at = { 1, x, 0 }
                    GA.Tick()
                    state(tag)
                end
                walk("50 yards", 50)
                walk("110 yards", 110)
                local lock = InCombatLockdown
                InCombatLockdown = function() return true end
                walk("in combat, 120 more", 230)
                InCombatLockdown = lock
                walk("out of combat", 231)
                ns.db.gatherYards = 200
                walk("200 a switch, 150 on", 381)
                walk("210 on", 441)
                -- (2026-12-06, the user's report: held "form" all the way) in a
                -- form that allows it, it switches; in one that refuses it, the
                -- switch tried once, not again until the form changes
                GA.Report("log")
                form = 3
                walk("travel form, 210 on: tried", 651)
                now = now + 0.5
                walk("half a second: not on yet, waited for", 652)
                now = now + 1
                walk("on after the cast", 653)
                -- one that is never on: tried again 3s on, not every tick
                local setTracking = C_Minimap.SetTracking
                C_Minimap.SetTracking = function(i) set[#set + 1] = types[i].name end
                walk("never on: tried", 870)
                now = now + 1
                walk("1s", 871)
                now = now + 2.5
                walk("3.5s: given up, resting", 872)
                now = now + 3.1
                walk("rested: tried again", 873)
                C_Minimap.SetTracking = setTracking
                now = now + 3.5
                walk("given up again", 874)
                now = now + 3.1
                walk("tried, slow", 875)
                now = now + 1.5
                walk("on", 876)
                refuse = true
                walk("a refusing form, 210 on", 1090)
                walk("refused: not tried again", 1100)
                now = now + 10
                walk("still not, 10s on", 1110)
                form = 1
                refuse = false
                walk("another form, tried", 1111)
                now = now + 1.5
                walk("on", 1112)
                form = 0
                walk("out of form, 210 on", 1330)
                GA.Report("log")
                refuse = false
                ns.db.gatherYards = 100
                -- /mui gather: what it sees
                GA.Report()
                gb.scripts.OnClick(gb, "LeftButton")
                walk("off", 1700)
                print("zone gather saved", "char=" .. tostring(MedalUICharDB.gatherDual), "tickers=" .. ticking)
                ns.questGuide.Me, C_Timer, GetShapeshiftForm = me, timer, shape
                SPELL_FAILED_NOT_SHAPESHIFT = spellShape
            end
            C_Minimap, MenuUtil = mm, mu
            rows("sort by log")
            for k in pairs(zoneDist) do zoneDist[k] = nil end
        end)()
        -- (2026-11-23) the Guide: the sort's third choice. QuestieDB stubbed:
        -- a map unit is ten yards; you stand at 73.4, 44.1 of Duskwood (47),
        -- level 23. Quests to take by experience for the trip, then quick
        -- work, hand-ins, wide work, nearest first.
        ;(function()
            local G = ns.questGuide
            local function v2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
            local saved = { CreateVector2D, C_Map.GetWorldPosFromMapPos, UnitLevel, UnitRace, UnitClass,
                C_QuestLog.IsQuestFlaggedCompleted, C_SuperTrack, C_Map.SetUserWaypoint, C_Map.GetUserWaypoint,
                C_Map.ClearUserWaypoint, UiMapPoint, C_Map.GetPlayerMapPosition, C_Map.GetMapInfo, C_Timer }
            -- a frame later: what C_Timer.After(0) put off, run by settle()
            local later = {}
            C_Timer = { After = function(_, fn) later[#later + 1] = fn end }
            local function settle()
                for _ = 1, 20 do
                    if #later == 0 then return end
                    local run = later
                    later = {}
                    for _, fn in ipairs(run) do fn() end
                end
                print("zone guide settle", "still putting off after 20 frames")
            end
            CreateVector2D = v2
            -- map 48 lies 5000 yards east, map 1429 on another continent
            C_Map.GetWorldPosFromMapPos = function(map, v)
                if map == 1429 then return 0, v2(v.x * 1000, v.y * 1000) end
                return 1, v2(v.x * 1000 + (map == 48 and 5000 or 0), v.y * 1000)
            end
            local me = { 0.734, 0.441 }
            C_Map.GetPlayerMapPosition = function() return { GetXY = function() return me[1], me[2] end } end
            C_Map.GetMapInfo = function(m)
                if m == 50 then return { name = "The Deadmines", mapType = 4 } end    -- a dungeon's
                return { name = m == 48 and "Deadwind Pass" or "Duskwood" }
            end
            UnitLevel = function() return 23 end
            UnitRace = function() return "Human", "Human", 1 end
            UnitClass = function() return "Warrior", "WARRIOR", 1 end
            local done = {}
            C_QuestLog.IsQuestFlaggedCompleted = function(id) return done[id] or false end
            -- one thing pointed to: a quest, or the pin. As the game, each
            -- change says so AT ONCE, part way through: a pin set drops the
            -- quest pointed to and says so before the pin is pointed to; a
            -- quest pointed to clears the pin first and says so
            local track, pin = { quest = 0 }, nil
            local depth, deepest = 0, 0
            local function say(e)
                depth = depth + 1
                deepest = math.max(deepest, depth)
                if depth < 50 then fire(e) end
                depth = depth - 1
            end
            C_SuperTrack = {
                GetSuperTrackedQuestID = function() return track.quest or 0 end,
                SetSuperTrackedQuestID = function(id)
                    if pin then
                        pin, track = nil, { quest = 0 }
                        say("USER_WAYPOINT_UPDATED")
                    end
                    track = { quest = id }
                    say("SUPER_TRACKING_CHANGED")
                end,
                IsSuperTrackingQuest = function() return (track.quest or 0) ~= 0 end,
                SetSuperTrackedUserWaypoint = function(on)
                    if on then track = { pin = true } end
                    say("SUPER_TRACKING_CHANGED")
                end,
                IsSuperTrackingUserWaypoint = function() return track.pin == true and pin ~= nil end,
            }
            UiMapPoint = { CreateFromCoordinates = function(m, x, y) return { uiMapID = m, position = v2(x, y) } end }
            local refuse, writes = false, 0
            C_Map.SetUserWaypoint = function(p)
                writes = writes + 1
                pin, track = p, { quest = 0 }
                say("USER_WAYPOINT_UPDATED")
                if refuse then              -- (a game that will not keep it: cleared at once)
                    pin = nil
                    say("USER_WAYPOINT_UPDATED")
                end
            end
            C_Map.GetUserWaypoint = function() return pin end
            C_Map.ClearUserWaypoint = function()
                pin, track = nil, { quest = 0 }
                say("USER_WAYPOINT_UPDATED")
            end
            local function npc(name, ...)
                local pts = {}
                for _, p in ipairs({ ... }) do pts[#pts + 1] = p end
                return { name = name, spawns = { [10] = pts } }
            end
            local npcs = {
                [1001] = npc("Skeletal Fiend", { 10, 10 }, { 90, 90 }),          -- all over: wide
                [1002] = npc("Kobold", { 50, 50 }, { 52, 51 }),                  -- one spot
                [1003] = npc("Commander Althea", { 74, 100 }),                    -- the hand-in, 559 yd
                [2001] = npc("Calor", { 80, 44.1 }),                              -- 66 yd
                [2002] = npc("Madame Eva", { 90, 44.1 }),                         -- 166 yd
                [2003] = npc("Jitters", { 75, 44.1 }),
                [2004] = { name = "Far Away", spawns = { [11] = { { 10, 10 } } } }, -- Deadwind: out of reach
                [2005] = { name = "Old Timer", spawns = { [12] = { { 76, 44.1 } } } }, -- a low zone's (49), near
                [2006] = { name = "Deep Down", spawns = { [13] = { { 50, 50 } } } }, -- in a dungeon (50)
            }
            -- (2026-12-12) a hand-in at the giver: since 85017945 the Guide skips
            -- a quest QuestieDB knows only by name and giver (G.Bare)
            local quests = {
                [201] = { questLevel = 24, objectives = { { { 1001 } } } },
                [102] = { questLevel = 22, objectives = { { { 1002 } } } },
                [202] = { questLevel = 25, finishedBy = { { 1003 } } },
                [101] = { questLevel = 5 }, [203] = { questLevel = 22 },
                [301] = { name = "Near Filler", questLevel = 22, startedBy = { { 2001 } }, finishedBy = { { 2001 } } },
                [302] = { name = "Big Reward", questLevel = 23, startedBy = { { 2002 } }, finishedBy = { { 2002 } } },
                [303] = { name = "Green Alone", questLevel = 15, startedBy = { { 2003 } }, finishedBy = { { 2003 } } },
                [304] = { name = "Green Opener", questLevel = 15, startedBy = { { 2003 } }, finishedBy = { { 2003 } }, nextQuestInChain = 305 },
                [305] = { name = "Chain Payoff", questLevel = 24, preQuestSingle = { 304 } },
                [306] = { name = "Locked", questLevel = 23, startedBy = { { 2003 } }, finishedBy = { { 2003 } }, preQuestSingle = { 999 } },
                [307] = { name = "Orcs Only", questLevel = 23, startedBy = { { 2003 } }, finishedBy = { { 2003 } }, requiredRaces = 8589934770 },
                [308] = { name = "Too High", questLevel = 27, startedBy = { { 2003 } }, finishedBy = { { 2003 } } },
                [309] = { name = "Out of Reach", questLevel = 23, startedBy = { { 2004 } }, finishedBy = { { 2004 } } },
                [310] = { name = "Shut Out", questLevel = 23, startedBy = { { 2003 } }, finishedBy = { { 2003 } }, exclusiveTo = { 201 } },
                [311] = { name = "Low Zone", questLevel = 23, startedBy = { { 2005 } }, finishedBy = { { 2005 } } },
                [312] = { name = "Low One", questLevel = 5, startedBy = { { 2005 } }, finishedBy = { { 2005 } } },
                [313] = { name = "Low Two", questLevel = 6, startedBy = { { 2005 } }, finishedBy = { { 2005 } } },
            }
            local xp = { [301] = { 22, 1000 }, [302] = { 23, 3000 }, [304] = { 15, 400 }, [305] = { 24, 2600 } }
            local ids = {}
            for id in pairs(quests) do ids[#ids + 1] = id end
            table.sort(ids)
            local function lib()
                LibQuestieDB = { RequireContract = function(v) return v == 4 end, Support = { Get = function(n)
                    if n == "ZoneDB" then
                        return { private = { areaIdToUiMapId = "return { [10] = 47, [11] = 48, [12] = 49, [13] = 50,"
                            .. " [1637] = 47 }",
                            areaIdToUiMapIdOverride = "return { [0] = 0 }" } }
                    end
                    if n == "QuestXP" then return { db = xp } end
                end } }
                QuestDB = { GetAllIds = function() return ids end, Exists = function(id) return quests[id] ~= nil end,
                    Get = function(id, k)
                        local q = quests[id]
                        if not q then return nil end
                        if k == "startedBy" or k == "finishedBy" or k == "objectives" then return q[k] or {} end
                        if k == "requiredLevel" or k == "specialFlags" or k == "requiredRaces"
                            or k == "requiredClasses" then return q[k] or 0 end
                        return q[k]
                    end }
                NpcDB = { Get = function(id, k) return npcs[id] and npcs[id][k] end }
                ObjectDB = { Get = function() return nil end }
                ItemDB = { Get = function() return nil end }
            end
            lib()
            G.Reset()
            -- the log's quests all tracked here: one not tracked is skipped
            -- (its own lines, after the ignored), the old set back at the end
            local watchedBefore = {}
            for k, v in pairs(watched) do watchedBefore[k] = v end
            for _, id in ipairs({ 101, 102, 201, 202, 203 }) do watched[id] = true end
            local function plan(tag, frozen)
                local list, moved = G.Plan(frozen)
                local o = {}
                for _, q in ipairs(list) do
                    o[#o + 1] = q.id .. ":" .. q.guide.kind .. (q.guide.yards and ("@" .. math.floor(q.guide.yards)) or "")
                        .. (q.guide.away and ">" or "")
                end
                print("zone guide " .. tag, table.concat(o, " "), "moved=" .. tostring(moved))
            end
            local function way(tag)
                settle()
                local m, x, y = ns.waypoint.PointAt()
                print("zone guide way " .. tag, "quest=" .. tostring(ns.waypoint.Quest()),
                    "pin=" .. (m and string.format("%d %.1f,%.1f", m, x, y) or "none"),
                    "nested=" .. deepest, "yielded=" .. tostring(G.Yielded()))
                deepest = 0
            end
            plan("first")
            -- (2026-12-02, the user's: "step 4 was taking me to the wrong
            -- place") The Night Watch's two beasts: Skeletal Fiends all over,
            -- Skeletal Horrors in one spot. Its Fiends done, the Horrors'
            -- place; the game's own marker for it on this map, that first.
            do
                local function where(tag)
                    local list = G.Plan()
                    for _, q in ipairs(list) do
                        if q.id == 201 then
                            local p = q.guide.where
                            print("zone guide objective place " .. tag, p and string.format("%d %.1f,%.1f%s", p.map,
                                p.x, p.y, p.game and " (the game's)" or "") or "none",
                                "kind=" .. q.guide.kind, "yards=" .. tostring(q.guide.yards and math.floor(q.guide.yards)))
                        end
                    end
                end
                npcs[1007] = npc("Skeletal Horror", { 20, 20 })
                local was, fiend = quests[201].objectives, byId(201).objectives[1]
                quests[201].objectives = { { { 1001 }, { 1007 } } }
                G.Reset()
                where("both to do")
                byId(201).objectives[1] = o("Skeletal Fiend slain: 15/15", true)
                G.Reset()
                where("the fiends done")
                local onMap = C_QuestLog.GetQuestsOnMap
                C_QuestLog.GetQuestsOnMap = function()
                    return { { questID = 102 }, { questID = 201, mapID = 47, x = 0.22, y = 0.24 } }
                end
                G.Reset()
                where("the game's marker")
                C_QuestLog.GetQuestsOnMap = onMap
                byId(201).objectives[1] = fiend
                quests[201].objectives, npcs[1007] = was, nil
                G.Reset()
            end
            -- (2026-12-02, the user's) a quest's objectives heard: a count up,
            -- one done with others left, all done; the most any quest went
            -- sounds once. Learning only just after entering the world; a
            -- quest new to the log, or a count going down, silent
            do
                local heard, real = {}, PlaySoundFile
                PlaySoundFile = function(path, ch)
                    heard[#heard + 1] = tostring(path):match("([^\\/]+)%.ogg$") .. ":" .. tostring(ch)
                end
                local q = byId(201)
                local was = { q.objectives[1], q.objectives[2], q.complete }
                fire("PLAYER_ENTERING_WORLD")
                local function step(tag, change)
                    heard = {}
                    change()
                    fire("QUEST_LOG_UPDATE")
                    fire("QUEST_LOG_UPDATE")
                    settle()
                    print("quest sound " .. tag, #heard > 0 and table.concat(heard, ",") or "silent")
                    now = now + 1
                end
                step("just in", function() q.objectives[1] = o("Skeletal Fiend slain: 5/15") end)
                now = now + 5
                step("counts up", function() q.objectives[1] = o("Skeletal Fiend slain: 6/15") end)
                ns.db.questSoundProgress = false
                step("counts up, its note off", function() q.objectives[1] = o("Skeletal Fiend slain: 7/15") end)
                ns.db.questSoundProgress = true
                step("counts down", function() q.objectives[1] = o("Skeletal Fiend slain: 6/15") end)
                step("one done", function() q.objectives[1] = o("Skeletal Fiend slain: 15/15", true) end)
                step("all done", function()
                    q.objectives[2] = o("Skeletal Horror slain: 15/15", true)
                    q.complete = true
                end)
                ns.db.questSoundCompleteFile = "quest-complete-chimes"
                step("all done again, chimes chosen", function()
                    q.objectives[1], q.objectives[2], q.complete = was[1], was[2], was[3]
                end)
                step("done once more", function()
                    q.objectives[1], q.objectives[2] = o("Skeletal Fiend slain: 15/15", true),
                        o("Skeletal Horror slain: 15/15", true)
                    q.complete = true
                end)
                ns.db.questSoundCompleteFile = "quest-complete"
                ns.db.questSound = false
                step("all off", function() q.objectives[1], q.objectives[2], q.complete = was[1], was[2], was[3] end)
                ns.db.questSound = true
                q.objectives[1], q.objectives[2], q.complete = was[1], was[2], was[3]
                fire("QUEST_LOG_UPDATE")
                settle()
                PlaySoundFile = real
            end
            -- (2026-11-23, the user's: "short objectives or pickup depending on
            -- which is closest") quick work nearer than a quest to take goes
            -- before it; a quest to take's experience only orders those in one
            -- step (Madame Eva moved by Jitters: Big Reward over Green Opener)
            G.Reset()
            zoneDist[203] = 40
            plan("quick work between")
            G.Reset()
            zoneDist[203] = nil
            local eva = npcs[2002].spawns[10][1]
            npcs[2002].spawns[10][1] = { 75.1, 44.1 }
            plan("one step, by experience")
            -- Big Reward's xp cut: Green Opener's chain puts it first
            G.Reset()
            xp[302] = { 23, 500 }
            plan("one step, the chain's")
            G.Reset()
            xp[302] = { 23, 3000 }
            npcs[2002].spawns[10][1] = eva
            plan("pick back")
            -- (2026-11-29, the user's: "prioritize local (zone) wide-work before
            -- going out of zone to do otherwise higher priority tasks") the
            -- hand-in moved over the border into map 49, 4 yd off (near: tier
            -- 0 if it were here), waits behind all of Duskwood's work; the
            -- wide quest, done in both, is aimed at Duskwood's place though
            -- map 49's is nearer; a cave under Duskwood (map 470) counts as it
            ;(function()
                local hand, fiend = npcs[1003].spawns, npcs[1001].spawns
                local info = C_Map.GetMapInfo
                C_Map.GetMapInfo = function(m)
                    if m == 470 then return { name = "Cave", mapType = 6, parentMapID = 47 } end
                    return info(m)
                end
                npcs[1003].spawns = { [12] = { { 73.4, 44.5 } } }
                npcs[1001].spawns = { [10] = { { 10, 10 }, { 90, 90 } }, [12] = { { 73.4, 45 } } }
                G.Reset()
                local mapOf = ns.questSource.MapOf
                ns.questSource.MapOf = function(q) if q.id == 203 then return 49 end return mapOf(q) end
                plan("other zone last")
                ns.questSource.MapOf = mapOf
                local best = C_Map.GetBestMapForUnit
                C_Map.GetBestMapForUnit = function() return 470 end
                G.Reset()
                plan("other zone last, in a cave")
                C_Map.GetBestMapForUnit = function() return nil end
                G.Reset()
                plan("other zone, here not known")
                C_Map.GetBestMapForUnit, C_Map.GetMapInfo = best, info
                npcs[1003].spawns, npcs[1001].spawns = hand, fiend
                G.Reset()
                plan("other zone back")
            end)()
            -- (2026-11-29, the user's) a dungeon's quest is not on the Guide:
            -- Near Filler (to take) and the Kobold quest (in the log) made a
            -- dungeon's ("D") and a raid's ("R"); out again after
            ;(function()
                local A = ns.mapQuests
                local facts = A.Facts
                A.Facts = function(id)
                    if id == 301 then return { tag = "D", chain = false } end
                    if id == 102 then return { tag = "R+", chain = false } end
                    return facts(id)
                end
                -- and the log's own word for one (its kind, the game's tag): 203
                local log = ns.questSource.Log
                ns.questSource.Log = function(...)
                    local list = log(...)
                    for _, q in ipairs(list) do if q.id == 203 then q.kind = "dungeon" end end
                    return list
                end
                G.Reset()
                plan("dungeon quests left out")
                -- (2026-12-01, the user's: Ragnar Thunderbrew) one with nothing
                -- to do but a walk to its hand-in, out in the world: on the
                -- list, a hand-in; its hand-in in a dungeon: off again
                local kept = ns.questSource.Log
                ns.questSource.Log = function(...)
                    local list = kept(...)
                    for _, q in ipairs(list) do if q.id == 203 then q.state, q.objectives = 0, {} end end
                    return list
                end
                quests[203].finishedBy = { { 1003 } }
                G.Reset()
                plan("dungeon quest, a walk to its hand-in in the world")
                quests[203].finishedBy = { { 2006 } }
                G.Reset()
                plan("dungeon quest, a walk to its hand-in in a dungeon")
                quests[203].finishedBy = nil
                ns.questSource.Log = log
                A.Facts = facts
                -- (2026-12-03, the user's) a quest with no dungeon's tag whose
                -- work is found only inside one: off while it is to do (201,
                -- its creature Deep Down's); done, its hand-in in the world, on
                -- as a turn-in; one objective inside and one out: off too
                local was201 = quests[201].objectives
                quests[201].objectives = { { { 2006 } } }
                G.Reset()
                plan("work only in a dungeon")
                quests[201].objectives = { { { 2006 }, { 1001 } } }
                G.Reset()
                plan("one objective in a dungeon, one out (off: it cannot be finished outside)")
                quests[201].objectives = { { { 2006 } } }
                quests[201].finishedBy = { { 1003 } }
                ns.questSource.Log = function(...)
                    local list = log(...)
                    for _, q in ipairs(list) do if q.id == 201 then q.state = 1 end end
                    return list
                end
                G.Reset()
                plan("work only in a dungeon, done")
                ns.questSource.Log = log
                quests[201].objectives, quests[201].finishedBy = was201, nil
                G.Reset()
                plan("dungeon quests back")
                -- (2026-12-04, the user's) wide work first up to a count left:
                -- 102 and 201 both wide work at one distance, 102 with 18 left
                -- (2/20), 201 with 2 (18/20 and one done); off, by id; at 10,
                -- 201 first; at 1, neither is within it: by id again
                local was102 = quests[102].objectives
                quests[102].objectives = { { { 1001 } } }
                ns.questSource.Log = function(...)
                    local list = log(...)
                    for _, q in ipairs(list) do
                        if q.id == 102 then q.state, q.objectives = 0, { { text = "Defias slain: 2/20", done = false } } end
                        if q.id == 201 then
                            q.state, q.objectives = 0, { { text = "Defias slain: 18/20", done = false },
                                { text = "Gath'Ilzogg slain: 1/1", done = true } }
                        end
                    end
                    return list
                end
                local function wide(tag, v)
                    ns.db.zoneWidePriority = v
                    G.Reset()
                    local list = G.Plan()
                    local o = {}
                    for _, q in ipairs(list) do
                        if q.guide.kind == "large" then o[#o + 1] = q.id .. "(" .. tostring(q.guide.left) .. " left)" end
                    end
                    print("zone guide wide work first " .. tag, table.concat(o, " "))
                end
                wide("off", 0)
                wide("up to 10", 10)
                wide("up to 1", 1)
                ns.questSource.Log = log
                quests[102].objectives = was102
                ns.db.zoneWidePriority = 10
                G.Reset()
            end)()
            -- (2026-11-29, the user's) nor a PvP quest: Far Filler (to take)
            -- of QuestieDB's Battlegrounds sort, the Kobold quest (in the log)
            -- by the game's PvP tag; out again after
            ;(function()
                local tagOf = C_QuestLog.GetQuestTagInfo
                C_QuestLog.GetQuestTagInfo = function(id)
                    if id == 102 then return { tagID = 41 } end
                    return tagOf(id)
                end
                quests[302].zoneOrSort = -25
                G.Reset()
                plan("pvp quests left out")
                plan("pvp quests left out, frozen", true)
                quests[302].zoneOrSort = nil
                C_QuestLog.GetQuestTagInfo = tagOf
                G.Reset()
                plan("pvp quests back")
            end)()
            -- the third choice: the list, the head's waypoint at its giver
            local sortB
            for _, b in ipairs(z.paint) do
                if b.spec and b.spec.glyph and b.spec.glyph() == "side-sort" then sortB = b end
            end
            local orders = views.zone.Orders()
            sortB.scripts.OnClick(sortB, "LeftButton")
            orders.keys[3].scripts.OnClick(orders.keys[3], "LeftButton")
            sortB.scripts.OnClick(sortB, "LeftButton")
            print("zone guide picked", "zoneSort=" .. tostring(ns.db.zoneSort), "lit=" .. tostring(sortB.spec.lit()),
                "tip=" .. tostring(sortB.spec.tip()))
            rows("guide")
            way("steered")
            print("zone guide way other map", "is=" .. tostring(ns.waypoint.IsPoint(48, 75, 44.1)),
                "here=" .. tostring(ns.waypoint.IsPoint(47, 75, 44.1)))
            -- a quest to take's tooltip
            local list = select(2, z.body:GetChildren())
            local function rowOf(id)
                for _, r in ipairs(list.all_) do
                    if r.kind == "Button" and r.shown and r.line and r.line.quest and r.line.quest.id == id then return r end
                end
            end
            local pickRow = rowOf(304)
            local tip = {}
            local st, al, adl = GameTooltip.SetText, GameTooltip.AddLine, GameTooltip.AddDoubleLine
            function GameTooltip:SetText(t) tip = { tostring(t) } end
            function GameTooltip:AddLine(t) tip[#tip + 1] = tostring(t) end
            function GameTooltip:AddDoubleLine(a, b) tip[#tip + 1] = tostring(a) .. "~" .. tostring(b) end
            pickRow.scripts.OnEnter(pickRow)
            GameTooltip.SetText, GameTooltip.AddLine, GameTooltip.AddDoubleLine = st, al, adl
            print("zone guide tip", (table.concat(tip, " | "):gsub("|T[^|]*|t", "(mouse)")))
            pickRow.scripts.OnLeave(pickRow)
            -- (2026-11-29, the user's) a set from one giver ("Feralas Mission
            -- I" to "XVIII"): one row "<name> (n)" at the first still to take,
            -- ranked by the best XP; the same name from another giver its own
            -- row; Shift lists the set; the first taken, the next leads
            ;(function()
                local added = {
                    [320] = { name = "Ridge Mission II: Bears", questLevel = 23, startedBy = { { 2002 } } },
                    [321] = { name = "Ridge Mission I: Wolves", questLevel = 23, startedBy = { { 2002 } } },
                    [322] = { name = "Ridge Mission X: Boss", questLevel = 23, startedBy = { { 2002 } } },
                    [323] = { name = "Ridge Mission III: Elsewhere", questLevel = 23, startedBy = { { 2001 } } },
                }
                for id, q in pairs(added) do quests[id] = q; ids[#ids + 1] = id end
                xp[320], xp[321], xp[322] = { 23, 900 }, { 23, 500 }, { 23, 2000 }
                local function setPlan(tag)
                    G.Reset()
                    local list = G.Plan()
                    local o = {}
                    for _, q in ipairs(list) do
                        if q.pick then
                            local g = q.guide
                            o[#o + 1] = q.id .. "=" .. q.title .. " xp=" .. tostring(g.xp)
                                .. (g.set and (" set=" .. table.concat(g.set.ids, ",")) or "")
                        end
                    end
                    print("zone guide set " .. tag, table.concat(o, " / "))
                end
                setPlan("folded")
                local nums = {}
                for _, t in ipairs({ "A IV: x", "A IX: x", "A XVIII: x", "A XIV: x", "A 12: x", "Plain: x",
                    "No colon II", "A IIV x: y" }) do
                    nums[#nums + 1] = t .. "=" .. tostring((select(2, G.SetOf(t))))
                end
                print("zone guide set numerals", table.concat(nums, " "))
                z.Refresh()
                local function setTip(tag)
                    local r = rowOf(321)
                    if not r then print("zone guide set tip " .. tag, "no row") return end
                    local Tip, got = ns.Tip, nil
                    ns.Tip = function(_, _, spec) got = spec end
                    r.scripts.OnEnter(r)
                    ns.Tip = Tip
                    local o = {}
                    for _, part in ipairs(got or {}) do
                        if part and part[1] ~= "key" then o[#o + 1] = part[1] .. ":" .. tostring(part[2]) end
                    end
                    print("zone guide set tip " .. tag, "title=" .. tostring(got and got.title),
                        table.concat(o, " | "), got and got.redraw and "redraw" or "")
                end
                setTip("")
                local shift = IsShiftKeyDown
                IsShiftKeyDown = function() return true end
                setTip("Shift")
                IsShiftKeyDown = shift
                done[321] = true
                setPlan("first taken")
                done[320] = true
                setPlan("one left")
                done[320], done[321] = nil, nil
                for id in pairs(added) do
                    quests[id] = nil
                    for i = #ids, 1, -1 do if ids[i] == id then table.remove(ids, i) end end
                end
                xp[320], xp[321], xp[322] = nil, nil, nil
                G.Reset()
                z.Refresh()
            end)()
            -- you click another quest to take (Big Reward, the head being
            -- Green Opener): your pin; the Guide leaves it be
            pickRow = rowOf(302)
            pickRow.scripts.OnClick(pickRow, "LeftButton")
            fire("USER_WAYPOINT_UPDATED")
            way("yours")
            rows("guide, yours")
            z.Refresh()
            way("yours kept")
            -- cleared (a click on it again), seconds later: the Guide's again
            now = now + 2
            pickRow = rowOf(302)
            pickRow.scripts.OnClick(pickRow, "LeftButton")
            fire("USER_WAYPOINT_UPDATED")
            way("cleared")
            -- (2026-12-06) with F1 Comments: the quest to take marked for its
            -- key, and Alt-click its tip (its slash command), not the pin
            do
                local loaded, tracker, slash = C_AddOns.IsAddOnLoaded, _G.QuestObjectiveTracker, SlashCmdList.F1COMMENTS
                _G.QuestObjectiveTracker = tracker or {}
                C_AddOns.IsAddOnLoaded = function(n) return n == "F1Comments" or (loaded and loaded(n)) end
                local ran = 0
                SlashCmdList.F1COMMENTS = function() ran = ran + 1 end
                z.Refresh()
                pickRow = rowOf(302)
                local b = pickRow.parentBlock
                modsDown.ALT = true
                pickRow.scripts.OnClick(pickRow, "LeftButton")
                modsDown.ALT = nil
                print("zone guide pick f1", "block=" .. tostring(b and b.parentModule == _G.QuestObjectiveTracker and b.id),
                    "ran=" .. ran)
                way("pick f1 alt-click")
                C_AddOns.IsAddOnLoaded, _G.QuestObjectiveTracker, SlashCmdList.F1COMMENTS = loaded, tracker, slash
                z.Refresh()
            end
            -- (2026-12-13, the user's) Shift-click: the quest to take linked
            -- in chat, not the pin
            do
                local Q = ns.questSource
                local lic, imc, linked = Q.LinkInChat, IsModifiedClick, {}
                Q.LinkInChat = function(l) linked[#linked + 1] = l end
                IsModifiedClick = function(k) return k == "CHATLINK" end
                pickRow = rowOf(302)
                pickRow.scripts.OnClick(pickRow, "LeftButton")
                IsModifiedClick = imc
                Q.LinkInChat = lic
                print("zone guide pick shift", "links=" .. #linked, tostring(linked[1]))
                way("pick shift-click")
            end
            -- (the overflow seen in game, 2026-11-23) you point the game at
            -- another quest while the Guide's pin is up: the game clears the
            -- pin first and says so, then points at the quest. The Guide
            -- keeps out of it: your quest stays, nothing nests
            C_SuperTrack.SetSuperTrackedQuestID(201)
            way("you chose a quest")
            z.Refresh()
            way("you chose a quest, drawn again")
            -- you clear it, seconds later: the Guide's pin again
            now = now + 2
            C_SuperTrack.SetSuperTrackedQuestID(0)
            way("you cleared it")
            -- (2026-11-23) the tab's controls, with the Guide shown: quests to
            -- take or not, a step on, a step back (strips/zonecontrols.lua)
            ;(function()
                local C = ns.zoneControls
                C.Toggle()
                local d = C.Drawer()
                d.scripts.OnUpdate(d, 1)
                local function ctl(text)
                    for _, c in ipairs(d.inner.all_) do
                        if c.spec and (c.spec.text == text or c.spec.glyph and "{" .. c.spec.glyph .. "}" == text) then
                            return c
                        end
                    end
                end
                local function heads(tag)
                    local ids = {}
                    for _, r in ipairs(list.all_) do
                        if r.kind == "Button" and r.shown and r.line and r.line.quest and not r.line.objective
                            and not r.line.item then
                            ids[#ids + 1] = r.line.quest.id .. (r.line.quest.pick and "!" or "")
                                .. (r.far and "@" or "")
                        end
                    end
                    local cs = {}
                    for _, c in ipairs(d.inner.all_) do
                        if c.spec and c.shown then
                            cs[#cs + 1] = (c.spec.text or "{" .. c.spec.glyph .. "}") .. (c.mark.shown and "*" or "")
                                .. ((c.glyph or c.label).alpha == 1 and "" or "~")
                        end
                    end
                    print("zone guide steps " .. tag, table.concat(ids, " "), table.concat(cs, " "))
                end
                -- (a frame later: the waypoint moved)
                local function press(text, now)
                    local c = ctl(text)
                    c.scripts.OnClick(c)
                    if not now then settle() end
                end
                -- (2026-11-23, the user's) the rows stay put; the waypoint moves
                heads("open")
                press(">")
                way("step on")
                heads("step on")
                press(">")
                way("step on twice")
                heads("step on twice")
                press("<")
                way("step back")
                heads("step back")
                press("<")
                way("step back again")
                heads("step back again")
                press("<")
                heads("nothing above")
                -- two steps in one frame (the waypoint not yet moved): two rows on
                press(">", true)
                press(">")
                way("two in a frame")
                heads("two in a frame")
                -- to the last row: then no step on; all the way back up
                for _ = 1, 10 do press(">") end
                way("on to the last")
                heads("on to the last")
                for _ = 1, 10 do press("<") end
                way("all the way back")
                heads("all the way back")
                -- the one stepped to leaves the list (taken elsewhere): the head again
                press(">")
                done[301] = true
                z.Refresh()
                way("stepped-to one gone")
                heads("stepped-to one gone")
                done[301] = nil
                z.Refresh()
                way("it is back")
                heads("it is back")
                -- your own waypoint, in the list: a step goes on from it, and
                -- takes the waypoint back for the Guide
                -- (a step taken first: yours, set after, is where the next goes from)
                press(">")
                now = now + 2
                C_SuperTrack.SetSuperTrackedQuestID(203)
                way("yours before a step")
                heads("yours before a step")
                press(">")
                way("a step on from yours")
                heads("a step on from yours")
                press("<")
                way("and back up")
                heads("and back up")
                -- yours again, and a step onto the one the Guide set last: set again
                now = now + 2
                C_SuperTrack.SetSuperTrackedQuestID(202)
                way("yours below it")
                press("<")
                way("a step onto the last set")
                -- (2026-11-27, the user's) plan again: two steps down, the
                -- list scrolled, then the step back at the top and the
                -- waypoint with it; and from your own waypoint, taken back
                press(">")
                press(">")
                z.Scroll(1)
                heads("before plan again")
                press("{side-reset}")
                way("plan again")
                heads("plan again")
                print("zone guide plan again", "top=" .. tostring((z.Thumb())))
                now = now + 2
                C_SuperTrack.SetSuperTrackedQuestID(202)
                way("yours, then plan again")
                press("{side-reset}")
                way("plan again over yours")
                -- (back to the one stepped onto above, as what follows expects)
                for _ = 1, 5 do press(">") end
                way("plan again, stepped back down")
                heads("plan again, stepped back down")
                -- quests to take: off, then on again
                press("!")
                way("no quests to take")
                heads("no quests to take")
                print("zone guide steps picks", "db=" .. tostring(ns.db.zoneGuidePicks))
                press("!")
                way("quests to take again")
                heads("quests to take again")
                -- (the head held by the quick work led while they were off; a
                -- level up lets go of it)
                fire("PLAYER_LEVEL_UP")
                -- (2026-11-23, the user's) Ctrl+right-click on a quest to take:
                -- ignored; it stays where it is, striped, and the Guide's
                -- waypoint passes it by; a step still lands on it; again: not
                local function ignore(id, tag)
                    local r = rowOf(id)
                    modsDown.CTRL = true
                    r.scripts.OnClick(r, "RightButton")
                    modsDown.CTRL = nil
                    settle()
                    r = rowOf(id)
                    local tip = {}
                    local st, al = GameTooltip.SetText, GameTooltip.AddLine
                    local adl = GameTooltip.AddDoubleLine
                    function GameTooltip:SetText(t) tip = { tostring(t) } end
                    function GameTooltip:AddLine(t) tip[#tip + 1] = tostring(t) end
                    function GameTooltip:AddDoubleLine(x, y) tip[#tip + 1] = tostring(x) .. "~" .. tostring(y) end
                    r.scripts.OnEnter(r)
                    GameTooltip.SetText, GameTooltip.AddLine, GameTooltip.AddDoubleLine = st, al, adl
                    r.scripts.OnLeave(r)
                    print("zone guide " .. tag, "striped=" .. tostring(r.stripes.shown),
                        "saved=" .. tostring(MedalUICharDB.guideIgnored[id]),
                        (table.concat(tip, " | ", 2):gsub("|T[^|]*|t", "(mouse)")))
                end
                -- (the waypoint the Guide's own again, at the head: yours set, then cleared)
                now = now + 2
                C_SuperTrack.SetSuperTrackedQuestID(201)
                settle()
                now = now + 2
                C_SuperTrack.SetSuperTrackedQuestID(0)
                z.Refresh()
                way("before ignoring")
                heads("before ignoring")
                ignore(304, "ignored")
                way("ignored")
                heads("ignored")
                -- a right-click without Ctrl does nothing to it
                local r304 = rowOf(304)
                r304.scripts.OnClick(r304, "RightButton")
                print("zone guide plain right-click", "saved=" .. tostring(MedalUICharDB.guideIgnored[304]))
                press("<")
                way("stepped onto the ignored")
                heads("stepped onto the ignored")
                ignore(304, "not ignored")
                -- (2026-11-24, the user's) a quest in the log not tracked: at
                -- the list's foot, and passed by as an ignored one is, by the
                -- waypoint and by steps; tracked again, back in its place
                for _ = 1, 10 do press("<") end
                watched[203] = nil
                z.Refresh()
                way("203 not tracked")
                heads("203 not tracked")
                for _ = 1, 10 do press(">") end
                way("stepped to the end, 203 not tracked")
                heads("stepped to the end, 203 not tracked")
                watched[203] = true
                z.Refresh()
                heads("203 tracked again")
                -- in combat the order holds: the head ignored stays first,
                -- but the waypoint goes on to the next, and Back has nowhere
                for _ = 1, 10 do press("<") end
                inCombat = true
                ignore(301, "ignored in combat")
                way("head ignored in combat")
                heads("head ignored in combat")
                -- (only a frozen order puts one skipped above: Back has
                -- nowhere to go; the head passes a log quest not tracked)
                press(">")
                print("zone guide frozen skips", "back=" .. tostring(G.CanBack(G.Head())),
                    "head=" .. tostring(G.Head({ { id = 1, tracked = false, guide = { kind = "small" } },
                        { id = 2, tracked = true, guide = { kind = "small" } } }).id))
                inCombat = false
                ignore(301, "not ignored after combat")
                -- the last one untracked: in its place still, but a change (its stripes)
                for _ = 1, 10 do press("<") end
                z.Refresh()
                watched[201] = nil
                plan("201 not tracked, already last")
                watched[201] = true
                z.Refresh()
                -- (the waypoint back at the head, for the cases after)
                for _ = 1, 10 do press("<") end
                way("back to the head")
                C.Toggle()
            end)()
            -- a game that will not keep the pin: set once, not again and again
            now = now + 2
            C_Map.ClearUserWaypoint()
            refuse, writes = true, 0
            way("refused")
            for _ = 1, 3 do z.Refresh() end
            way("refused, drawn again")
            print("zone guide refused", "writes=" .. writes)
            refuse = false
            now = now + 2
            -- the switch off: the waypoint is left as it is
            ns.db.zoneGuideWaypoint = false
            C_Map.ClearUserWaypoint()
            fire("USER_WAYPOINT_UPDATED")
            way("switch off")
            ns.db.zoneGuideWaypoint = true
            -- quests to take all taken or done: quick work by its markers,
            -- the head kept until another is clearly nearer
            for _, id in ipairs({ 301, 302, 304 }) do done[id] = true end
            zoneDist[101], zoneDist[203] = 50, 70
            -- (a level up draws the tab again: its plan first)
            fire("PLAYER_LEVEL_UP")
            plan("no picks")
            zoneDist[101], zoneDist[203] = 60, 40
            plan("near not clearly")
            -- twice as near but not a minute sooner; a minute sooner but not
            -- twice as near (Marked Here, 224 yd, out of the log meanwhile)
            local kobolds = table.remove(log, 3)
            zoneDist[101], zoneDist[203] = 200, 90
            plan("twice not a minute")
            zoneDist[101], zoneDist[203] = 1000, 550
            plan("a minute not twice")
            zoneDist[101], zoneDist[203] = 900, 40
            plan("clearly nearer")
            table.insert(log, 3, kobolds)
            plan("kobolds back")
            -- in combat: the last order, whatever the distances say
            zoneDist[101], zoneDist[203] = 10, 900
            plan("in combat", true)
            inCombat = true
            z.Refresh()
            rows("guide in combat")
            inCombat = false
            -- out of combat, the look every two seconds draws the new order
            -- (the waypoint follows the new head a frame later; its change draws it again)
            z.body.scripts.OnUpdate(z.body, 2.1)
            rows("guide relook")
            way("relook")
            rows("guide relook, waypoint moved")
            plan("after combat")
            -- (2026-11-23, the user's: "smarter about updating itself
            -- dynamically") a quest's work done where it stands in the list
            -- (Skeletal Fiends handed in far, after Althea's): drawn again
            do
                local fiends
                for _, q in ipairs(log) do if q.questID == 201 then fiends = q end end
                npcs[1005] = npc("Far Captain", { 74, 140 })            -- 959 yd
                quests[201].finishedBy = { { 1005 } }
                fiends.complete = true
                plan("done in place")
                fiends.complete, quests[201].finishedBy, npcs[1005] = nil, nil, nil
                plan("done in place, back")
            end
            -- the panel shut: the Guide still looks every two seconds out
            -- of combat and the waypoint follows the head; soon after a
            -- quest event; not in combat, not with the switch off, and not
            -- while the tab is up (its own look does it)
            do
                local away = z.away
                -- (as the game: only while it is shown)
                local function tick(t) if away.shown then away.scripts.OnUpdate(away, t) end end
                tick(2.1)
                way("away, as it was")
                z.body:Hide()
                zoneDist[101], zoneDist[203] = 900, 40
                tick(1)
                way("away, 1s")
                tick(1.1)
                way("away, 2.1s")
                zoneDist[101], zoneDist[203] = 10, 900
                fire("QUEST_ACCEPTED", 9, 999)
                tick(0.35)
                way("away, soon after a quest event")
                zoneDist[101], zoneDist[203] = 900, 40
                inCombat = true
                tick(2.1)
                way("away, in combat")
                inCombat = false
                ns.SetOption("zoneGuideWaypoint", false)
                tick(2.1)
                way("away, switch off")
                print("zone guide away ticking", "switch off=" .. tostring(away.shown))
                ns.SetOption("zoneGuideWaypoint", true)
                z.body:Show()
                tick(2.1)
                way("away, the tab up")
                zoneDist[101], zoneDist[203] = 10, 900
                tick(2.1)
                z.body.scripts.OnUpdate(z.body, 2.1)
                way("away, back")
                ns.SetOption("zoneSort", "log")
                print("zone guide away ticking", "log order=" .. tostring(away.shown))
                ns.SetOption("zoneSort", "guide")
                print("zone guide away ticking", "guide=" .. tostring(away.shown))
                way("away, guide again")
                -- (2026-11-23, the user's) in a dungeon the Guide is the log's
                -- order: its quests of the place, the waypoint left where it is
                do
                    local realZone = GetRealZoneText
                    harnessInstance = "party"
                    function GetRealZoneText() return "Elwynn Forest" end
                    fire("ZONE_CHANGED_NEW_AREA")
                    rows("guide in a dungeon")
                    -- (2026-12-04, the user's: "sort by easy, wide, completed")
                    do
                        local Q = ns.questSource
                        local log = Q.Log
                        local function q(id, title, state, ...)
                            local o = {}
                            for _, t in ipairs({ ... }) do o[#o + 1] = { text = t, done = false } end
                            return { id = id, index = id, title = title, level = 30, zone = "Elwynn Forest",
                                state = state, objectives = o }
                        end
                        Q.Log = function()
                            return { q(901, "Done First", 1, "Boss slain: 1/1"), q(902, "Wide Work", 0, "Ooze: 3/20"),
                                q(903, "Easy Boss", 0, "Pyron slain: 0/1"), q(904, "Done Wide", 1, "Ooze: 20/20"),
                                q(905, "Two Items", 0, "Ring: 0/1", "Key: 0/1"), q(906, "Nearly Wide", 0, "Wolf: 7/8") }
                        end
                        z.Refresh()
                        rows("guide in a dungeon, easy, wide, done")
                        ns.SetOption("zoneSort", "log")
                        z.Refresh()
                        rows("log order in a dungeon")
                        ns.SetOption("zoneSort", "guide")
                        Q.Log = log
                        z.Refresh()
                    end
                    z.body:Hide()
                    zoneDist[101], zoneDist[203] = 900, 40
                    tick(2.1)
                    way("away, in a dungeon")
                    -- out again: the Guide's order (the distances as they were)
                    harnessInstance, GetRealZoneText = "none", realZone
                    zoneDist[101], zoneDist[203] = 10, 900
                    fire("ZONE_CHANGED_NEW_AREA")
                    tick(2.1)
                    way("away, out of the dungeon")
                    z.body:Show()
                    rows("guide out of the dungeon")
                end
            end
            -- handed in a moment ago, the game's flag not yet set: not one
            -- to take again (Low Zone, its giver's)
            do
                local before = G.Offered(311, {})
                fire("QUEST_TURNED_IN", 311, 0, 0)
                print("zone guide handed in, flag not yet set", "offered=" .. tostring(before)
                    .. "->" .. tostring(G.Offered(311, {})))
            end
            -- (2026-12-02, the user's: Encroaching Corruption) a quest paying
            -- standing with a faction you are below Neutral with, from givers
            -- friendly to no side, or from an object (the Legashi Cauldron):
            -- not offered; from Grazle's kind ("AH"), begun from an item,
            -- paying a faction you stand well with, or only taking standing
            -- away: offered; and at Neutral, offered
            do
                npcs[2007] = { name = "Furze", spawns = { [10] = { { 75, 44.1 } } } }
                npcs[2008] = { name = "Grazle", friendlyToFaction = "AH", spawns = { [10] = { { 75, 44.1 } } } }
                quests[320] = { questLevel = 23, startedBy = { { 2007 } }, reputationReward = { { 576, 10 } } }
                quests[321] = { questLevel = 23, startedBy = { { 2008 } }, reputationReward = { { 576, 10 } } }
                quests[322] = { questLevel = 23, startedBy = { {}, { 9 } }, reputationReward = { { 576, 10 } } }
                quests[323] = { questLevel = 23, startedBy = { { 2007 } }, reputationReward = { { 69, 10 } } }
                quests[324] = { questLevel = 23, startedBy = { { 2007 } }, reputationReward = { { 576, -25 } } }
                quests[325] = { questLevel = 23, startedBy = { {}, {}, { 5 } }, reputationReward = { { 576, 10 } } }
                local was = C_Reputation
                local stand = { [576] = 2, [69] = 6 }
                C_Reputation = setmetatable({ GetFactionDataByID = function(id)
                    return stand[id] and { factionID = id, reaction = stand[id] } or nil
                end }, { __index = was })
                local function row(tag)
                    local o = {}
                    for _, id in ipairs({ 320, 321, 322, 323, 324, 325 }) do
                        o[#o + 1] = id .. "=" .. tostring(G.Offered(id, {}))
                    end
                    print("zone guide unwilling givers, " .. tag, table.concat(o, " "))
                end
                row("Timbermaw Hostile")
                stand[576] = 4
                row("Timbermaw Neutral")
                C_Reputation = was
                for id = 320, 325 do quests[id] = nil end
                npcs[2007], npcs[2008] = nil, nil
            end
            -- (2026-12-02, the user's: the Lunar Festival Harbinger in
            -- Orgrimmar, to the Alliance) a giver friendly to both, standing
            -- in the other side's capital alone: not one to take; the Horde's
            do
                npcs[2010] = { name = "Harbinger", friendlyToFaction = "AH", spawns = { [1637] = { { 77, 44.1 } } } }
                quests[330] = { name = "Lunar Fireworks", questLevel = 23, startedBy = { { 2010 } } }
                ids[#ids + 1] = 330
                local was = UnitFactionGroup
                local function picked(side)
                    UnitFactionGroup = function() return side end
                    G.Reset()
                    lib()
                    local list = G.Plan(false)
                    local on = false
                    for _, q in ipairs(list) do if q.id == 330 then on = true end end
                    return side .. "=" .. tostring(on)
                end
                print("zone guide in the other side's capital", picked("Alliance"), picked("Horde"))
                UnitFactionGroup = was
                quests[330], npcs[2010] = nil, nil
                table.remove(ids)
                G.Reset()
                lib()
            end
            -- a failed quest is left out
            local failed = C_QuestLog.IsFailed
            C_QuestLog.IsFailed = function(id) return id == 203 end
            plan("failed")
            C_QuestLog.IsFailed = failed
            -- a look that moved nothing keeps no plan for later: a quest
            -- gone from the log is gone from the list at once
            z.body.scripts.OnUpdate(z.body, 2.1)
            z.body.scripts.OnUpdate(z.body, 2.1)
            local wolves = table.remove(log, 5)
            fire("QUEST_LOG_UPDATE")
            rows("guide quest gone")
            table.insert(log, 5, wolves)
            fire("QUEST_LOG_UPDATE")
            -- a quest handed in: Commander Althea's quest leaves the log
            local gone = table.remove(log, 6)
            plan("handed in")
            table.insert(log, 6, gone)
            -- (2026-11-23, the user's) a hand-in near you goes first of all:
            -- within 300 yd, or 700 when its chain goes on after it
            local althea = npcs[1003].spawns[10]
            G.Reset()
            plan("hand-in far")
            althea[1] = { 74, 73 }          -- 289 yd
            G.Reset()
            plan("hand-in near")
            -- another hand-in near too, nearer but not clearly: the head is
            -- held (two near hand-ins are one tier; its kind is not enough)
            npcs[1004] = npc("Brother Malach", { 74, 63 })      -- 189 yd
            quests[203].finishedBy = { { 1004 } }
            log[7].complete = true
            plan("hand-in near, another nearer")
            -- (2026-11-27) plan again lets go of the held head: the nearer leads
            G.Restart()
            plan("hand-in near, another nearer, planned again")
            log[7].complete, quests[203].finishedBy, npcs[1004] = nil, nil, nil
            althea[1] = { 74, 75 }          -- 309 yd
            G.Reset()
            plan("hand-in just out")
            -- a hand-in out of reach at the head, another coming near: the
            -- near one leads at once (the head is held only in its own tier)
            local l203, l102, l101 = table.remove(log, 7), table.remove(log, 3), table.remove(log, 2)
            G.Reset()
            plan("hand-in at the head")
            npcs[1004] = npc("Brother Malach", { 74, 63 })      -- 189 yd
            quests[203].finishedBy = { { 1004 } }
            l203.complete = true
            table.insert(log, l203)
            plan("hand-in at the head, another near")
            l203.complete, quests[203].finishedBy, npcs[1004] = nil, nil, nil
            table.remove(log)
            table.insert(log, 2, l101)
            table.insert(log, 3, l102)
            table.insert(log, 7, l203)
            althea[1] = { 74, 100 }
            quests[202].nextQuestInChain, quests[205] = 205, { questLevel = 26, preQuestSingle = { 202 } }
            fire("QUEST_TURNED_IN")         -- (the chains looked at again)
            G.Reset()
            plan("hand-in, its chain goes on")
            althea[1] = { 74, 115 }         -- 709 yd
            G.Reset()
            plan("hand-in, its chain goes on, too far")
            althea[1] = { 74, 100 }
            quests[202].nextQuestInChain, quests[205] = nil, nil
            fire("QUEST_TURNED_IN")
            G.Reset()
            -- (2026-12-01, the user's) the route: the Guide's rows as stops on
            -- the zone's map, in its order, a line from you; the minimap back
            -- home meanwhile; wide over the list, a strip with the head
            do
                local R = ns.zoneRoute
                local kept = { C_Map.GetMapArtLayers, C_Map.GetMapArtLayerTextures, C_Map.GetMapPosFromWorldPos,
                    GetPlayerFacing }
                C_Map.GetMapArtLayers = function()
                    return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } }
                end
                C_Map.GetMapArtLayerTextures = function(m)
                    local t = {}
                    for i = 1, 12 do t[i] = m * 100 + i end
                    return t
                end
                C_Map.GetMapPosFromWorldPos = function(cont, v, m)
                    if cont ~= 1 then return nil end
                    return m, v2((v.x - (m == 48 and 5000 or 0)) / 1000, v.y / 1000)
                end
                GetPlayerFacing = function() return 1.2 end
                -- two places explored (300x200 at 100,50: 2x1 pieces, the
                -- second 44 wide from a 64 file), one shown under the pointer only
                local keptExplored = C_MapExplorationInfo
                C_MapExplorationInfo = { GetExploredMapTextures = function()
                    return { { textureWidth = 300, textureHeight = 200, offsetX = 100, offsetY = 50,
                        fileDataIDs = { 901, 902 } },
                        { textureWidth = 128, textureHeight = 128, offsetX = 0, offsetY = 0,
                            isShownByMouseOver = true, fileDataIDs = { 903 } } }
                end }
                done[302] = nil             -- (Big Reward to take again: a "!" on the route)
                local well, list = z.body:GetChildren()
                local function route(tag)
                    local stops = R.Stops()
                    local o = {}
                    for _, st in ipairs(stops) do
                        o[#o + 1] = st.label .. "=" .. st.entry.id .. (st.rim and "(rim)" or "")
                            .. (st.entry == R.HeadEntry() and "*" or "")
                    end
                    local g = {}
                    for _, b in ipairs(select(2, R.Stops())) do
                        if b.shown then
                            g[#g + 1] = tostring(b.badge.label.text) .. (b.badge.more.text ~= "" and
                                b.badge.more.text or "") .. ((b.badge.halo.shown or b.badge.head) and "@" or "")
                                -- (2026-12-01) a lozenge's shape; off the map, its turn
                                .. (b.badge.fill and tostring(b.badge.fill.texture):match("route%-point$")
                                    and string.format("^%.2f", b.badge.fill.rotation or 0) or "")
                        end
                    end
                    o[#o + 1] = "badges[" .. table.concat(g, " ") .. "]"
                    local tiles = 0
                    for _, t in ipairs(R.Tiles()) do if t.shown then tiles = tiles + 1 end end
                    local badges = {}
                    for _, r in ipairs(list.all_) do
                        if r.kind == "Button" and r.shown and r.badge and r.badge.shown then
                            badges[#badges + 1] = tostring(r.badge.label.text) .. ":" .. tostring(r.line.quest.id)
                        end
                    end
                    print("zone route " .. tag, "shown=" .. tostring(R.Shown()) .. " mode=" .. R.Mode(),
                        "map=" .. tostring(R.frame.shown) .. " tiles=" .. tiles .. " arrow="
                        .. tostring(R.Arrow().shown and R.Arrow().rotation),
                        "stops=" .. table.concat(o, " "), "badges=" .. table.concat(badges, " "),
                        string.format("well=%.0f list=%s", well.w or 0, tostring(list.shown)),
                        "time=" .. tostring(R.Eta().shown ~= false and R.Eta().text.text))
                end
                local function legs(tag)
                    local fw, fh = (well.w or 0) - 2, (well.h or 0) - 2
                    local out, outside = {}, 0
                    local pinsF
                    for _, c in ipairs(R.frame.all_) do
                        if c.kind == "Frame" and c.level == R.frame.level + 12 then pinsF = c end
                    end
                    for _, l in ipairs(pinsF and pinsF.all_ or {}) do
                        if l.kind == "Line" and l.shown ~= false and l.from then
                            for _, e in ipairs({ l.from, l.to }) do
                                if e[3] < -0.5 or e[3] > fw + 0.5 or -e[4] < -0.5 or -e[4] > fh + 0.5 then
                                    outside = outside + 1
                                end
                            end
                            local c = l.color or {}
                            if (c[1] or 0) > 0 then
                                out[#out + 1] = string.format("%.2f,%.2f,%.2f@%.2f w%.1f", c[1], c[2], c[3],
                                    c[4] or 1, l.thickness or 0)
                            end
                        end
                    end
                    local e = R.Eta()
                    print("zone route lines " .. tag, #out .. " legs: " .. table.concat(out, " | "),
                        "ends outside=" .. outside, "time=" .. tostring(e.shown ~= false and e.text.text))
                end
                -- not in the Guide: the button turns it on
                ns.SetOption("zoneSort", "log")
                print("zone route button tip", R.ButtonTip())
                R.Toggle()
                settle()
                route("on")
                -- (2026-12-14, the user's: "turn off routes on the zone map when
                -- the character is in inns or cities") resting: no line, the
                -- button still lit; out again, the line back
                do
                    local restWas = IsResting
                    IsResting = function() return true end
                    fire("PLAYER_UPDATE_RESTING")
                    settle()
                    legs("resting")
                    print("zone route resting", "marks=" .. tostring(R.Marks()) .. " chosen=" .. tostring(R.Chosen()),
                        "tip=" .. select(2, R.ButtonTip()))
                    IsResting = restWas
                    fire("PLAYER_UPDATE_RESTING")
                    settle()
                    legs("out of the inn")
                end
                -- (2026-12-02, the user's: "it always targets the first entry")
                -- the head on the map: the one stepped to, or yours
                local function headIs(tag)
                    local h = R.HeadEntry()
                    print("zone route head " .. tag, "head=" .. tostring(h and h.id),
                        "waypoint=" .. tostring(C_SuperTrack.GetSuperTrackedQuestID and
                            C_SuperTrack.GetSuperTrackedQuestID()))
                end
                headIs("first look")
                C_SuperTrack.SetSuperTrackedQuestID(201)
                settle()
                z.Refresh()
                headIs("yours set on 201")
                -- a step from there: on from yours, then back up past it
                local order = {}
                for _, st in ipairs(R.Stops()) do order[#order + 1] = st.entry.id end
                print("zone route head order", table.concat(order, " "))
                local G = ns.questGuide
                for _, step in ipairs({ { "on", 1 }, { "on again", 1 }, { "back", -1 }, { "back again", -1 },
                    { "back once more", -1 } }) do
                    if (step[2] > 0 and G.Next(R.HeadEntry()) or step[2] < 0 and G.Back(R.HeadEntry())) then
                        z.Refresh()
                    end
                    settle()
                    z.Refresh()
                    headIs("stepped " .. step[1])
                end
                -- (2026-12-07, the user's) /way: a pin that leads the route,
                -- ahead of the Guide, till you reach it
                ;(function()
                    local Y = ns.way
                    local kids = C_Map.GetMapChildrenInfo
                    C_Map.GetMapChildrenInfo = function()
                        return { { mapID = 47, name = "Duskwood", mapType = 3 },
                            { mapID = 48, name = "Deadwind Pass", mapType = 3 } }
                    end
                    for _, text in ipairs({ "40 50", "40.5, 50.2 Goldshire", "40,50", "deadwind pass 10 20 The Tower",
                        "#1429 1 2", "Nowhere 1 2", "abc", "140 5" }) do
                        local m, x, y, t = Y.Parse(text)
                        print("way parse", text, "->", tostring(m), tostring(x), tostring(y), tostring(t))
                    end
                    C_Map.GetMapChildrenInfo = kids
                    local said = {}
                    local pr = print
                    local function quiet(fn) print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
                        fn() print = pr end
                    local function state(tag)
                        settle()
                        z.Refresh()
                        local h = R.HeadEntry()
                        local stops, labels = {}, {}
                        for _, st in ipairs(R.Stops()) do stops[#stops + 1] = st.label .. ":" .. tostring(st.entry.id) end
                        local m, x, y = ns.waypoint.PointAt()
                        print("way " .. tag, "target=" .. tostring(Y.Target() ~= nil),
                            "head=" .. tostring(h and h.id), "pin=" .. (m and string.format("%d %.1f,%.1f", m, x, y) or "none"),
                            "quest=" .. tostring(ns.waypoint.Quest()), "first=" .. tostring(stops[1]),
                            "clock=" .. tostring(R.Clock()), "said=" .. table.concat(said, " / "))
                        said = {}
                    end
                    quiet(function() Y.Command("80 44.1 Calor's tent") end)
                    state("set")
                    -- the Guide's step does not take it
                    local G = ns.questGuide
                    G.Next(G.Head())
                    G.Steer(G.Head())
                    state("guide stepped")
                    -- far yet: it stays; there: it goes, the Guide's again
                    quiet(Y.Tick)
                    state("far")
                    local was = { me[1], me[2] }
                    me[1] = 0.799
                    quiet(Y.Tick)
                    state("arrived")
                    me[1], me[2] = was[1], was[2]
                    -- a quest focused: the /way gives way
                    quiet(function() Y.Command("#47 80 44.1") end)
                    state("set again")
                    C_SuperTrack.SetSuperTrackedQuestID(201)
                    state("quest focused")
                    quiet(function() Y.Command("clear") end)
                    state("clear none")
                    quiet(function() Y.Command("10 10") end)
                    quiet(function() Y.Command("clear") end)
                    state("cleared")
                    -- only when no other addon answers /way
                    Y.ours, SLASH_MEDALUI_WAY1, SlashCmdList.MEDALUI_WAY = nil, nil, nil
                    SLASH_TOMTOM_WAY1, SlashCmdList.TOMTOM_WAY = "/way", function() end
                    print("way register, TomTom's there", tostring(Y.Register()), tostring(SlashCmdList.MEDALUI_WAY ~= nil))
                    Y.ours, SLASH_TOMTOM_WAY1, SlashCmdList.TOMTOM_WAY = nil, nil, nil
                    print("way register, alone", tostring(Y.Register()), tostring(SLASH_MEDALUI_WAY1))
                end)()
                -- (2026-12-01, the user's) the map's icons scaled: its stops, the arrow
                ;(function()
                    local function sizes(tag)
                        local o = {}
                        for _, b in ipairs(select(2, R.Stops())) do
                            if b.shown then o[#o + 1] = string.format("%.1f", b.w) end
                        end
                        print("zone route icons " .. tag, "stops=" .. table.concat(o, ","),
                            string.format("arrow=%.1f", R.Arrow().w or 0))
                    end
                    sizes("100%")
                    ns.SetOption("zoneRouteScale", 1.5)
                    sizes("150%")
                    ns.SetOption("zoneRouteScale", 1)
                end)()
                where("route on")
                do
                    local o = {}
                    for _, t in ipairs(R.Explored()) do
                        if t.shown then
                            o[#o + 1] = string.format("%s %.0fx%.0f u=%.3f v=%.3f", tostring(t.texture), t.w, t.h,
                                t.coords and t.coords[2] or -1, t.coords and t.coords[4] or -1)
                        end
                    end
                    print("zone route explored", table.concat(o, " | "))
                    -- the zone's name band: not over the route's map
                    local isOver = well.IsMouseOver
                    well.IsMouseOver = function() return true end
                    well.scripts.OnUpdate(well, 1)
                    print("zone route name band", "shown=" .. tostring(z.nameBand.shown))
                    well.IsMouseOver = isOver
                end
                -- its stops: one leg a dash, a pick's click the waypoint at its giver,
                -- its hover lights its row
                local pins = select(2, R.Stops())
                local b
                for _, p in ipairs(pins) do if p.shown and p.badge.label.text == "!" then b = p break end end
                if b then
                    local picked = b.entry
                    b.scripts.OnClick(b, "LeftButton")
                    settle()
                    -- (2026-12-02) the route led by its head: the pins dealt
                    -- again in that order, so the pick's own found again
                    for _, p in ipairs(select(2, R.Stops())) do
                        if p.shown and p.entry and p.entry.id == picked.id then b = p end
                    end
                    local m, x, y = ns.waypoint.PointAt()
                    print("zone route pick clicked", b.entry.id,
                        "pin=" .. (m and string.format("%d %.1f,%.1f", m, x, y) or "none"))
                    b.scripts.OnEnter(b)
                    local lit = {}
                    for _, r in ipairs(list.all_) do
                        if r.kind == "Button" and r.shown and r.lit.shown then lit[#lit + 1] = r.line.quest.id end
                    end
                    print("zone route pick hovered", "rows lit=" .. table.concat(lit, ","),
                        "glow=" .. tostring(b.glow.shown), "tip=" .. tostring(GameTooltip:GetOwner() == b))
                    b.scripts.OnLeave(b)
                    b.scripts.OnClick(b, "LeftButton")
                    settle()
                end
                -- the wheel: in about the pointer, back out to the fit
                local tile = R.Tiles()[1]
                local w0 = tile.w
                R.Zoom(1)
                local w1 = tile.w
                -- (2026-12-01, the user's) zoomed in, kept: walked off, and a
                -- plan again, leave it be; you in the view's middle, always
                local me0, me1 = me[1], me[2]
                local function mid(tag)
                    local ar = R.Arrow()
                    local p = ar.points and ar.points.CENTER
                    print("zone route centred " .. tag, p and string.format("arrow at %.1f,%.1f of %.0fx%.0f",
                        p[3], -p[4], well.w - 2, well.h - 2) or "no arrow")
                end
                mid("first")
                me[1], me[2] = 0.05, 0.95
                R.frame.scripts.OnUpdate(R.frame, 1)
                z.Refresh()
                mid("walked to the corner")
                local held = tile.w
                me[1], me[2] = me0, me1
                R.frame.scripts.OnUpdate(R.frame, 1)
                R.Zoom(-1)
                local back = tile.w
                for _ = 1, 6 do R.Zoom(-1) end
                print("zone route zoom", string.format("tile %.1f -> in %.1f -> walked off %.1f -> back %.1f "
                    .. "-> out %.1f (the whole zone %.1f)", w0, w1, held, back, tile.w, 256 * 190 / 1002))
                -- (2026-12-12, the user's pick B2) the zoom bar: shown only as
                -- the wheel turns, fading 2 s after (held while dragged);
                -- dragged, the zone's part smooth, the minimap's in its
                -- steps, and back to the fit
                ;(function()
                    local sl = R.Slider()
                    local gt = GetTime
                    local function bar(tag)
                        R.frame.scripts.OnUpdate(R.frame, 0)
                        sl.scripts.OnUpdate(sl, 0.3)
                        print("zone route slider " .. tag, "goal=" .. sl.goal, "shown=" .. tostring(sl.shown ~= false),
                            string.format("pos=%.2f", R.SliderPos()), string.format("tile=%.1f", tile.w),
                            "closed=" .. tostring(R.Closed()), "mm=" .. tostring(R.MinimapZoom()))
                    end
                    local function later(s) local t = gt() + s GetTime = function() return t end end
                    later(5)
                    bar("5 s after the checks' last wheel")
                    GetTime = gt
                    R.Zoom(1)
                    bar("the wheel turned")
                    later(1.5)
                    bar("1.5 s on")
                    later(2.5)
                    bar("2.5 s on")
                    sl.dragging = true
                    R.SliderTo(0.2)
                    bar("dragged to 0.20, 2.5 s on")
                    R.SliderTo(0.9)
                    bar("dragged to 0.90")
                    R.SliderTo(1)
                    bar("dragged to the end")
                    R.SliderTo(0.3)
                    bar("dragged back to 0.30")
                    R.SliderTo(0)
                    sl.dragging = false
                    bar("let go at the start")
                    GetTime = gt
                    R.frame.scripts.OnUpdate(R.frame, 0.3)     -- the zone's map whole again, the minimap home
                    for _ = 1, 6 do R.Zoom(-1) end
                end)()
                -- (2026-12-01, the user's) close in: past the minimap's widest
                -- scale, the minimap under the route, the zone's map fading
                -- out over it at that very scale; its own steps in there;
                -- out past its widest, the zone's map back at its scale and
                -- the minimap home, its zoom as it was
                local function close(tag)
                    local pt = Minimap.points.CENTER
                    local s1 = R.Stops()
                    local st = R.Stops and select(2, R.Stops())[1]
                    local sp = st and st.points and st.points.CENTER
                    print("zone route close " .. tag, "closed=" .. tostring(R.Closed()),
                        "minimap in=" .. tostring(pt and pt[1] and (pt[1].name or "?") or "none"),
                        string.format("size=%.0fx%.0f mask=%s zoom=%s zone map alpha=%.2f tile=%.1f stop1 at=%s",
                            Minimap.w, Minimap.h, tostring(Minimap.mask):match("[^\\]+$"), tostring(Minimap:GetZoom()), R.frame.all_ and
                            (function() for _, c in ipairs(R.frame.all_) do if c.kind == "Frame" and c.level ==
                                R.frame.level + 10 then return c:GetAlpha() end end return -1 end)() or -1, tile.w,
                            sp and string.format("%.1f,%.1f", sp[3], -sp[4]) or "-"),
                        (function()
                            local tp = tile.points and tile.points.TOPLEFT
                            local ap = R.Arrow().points and R.Arrow().points.CENTER
                            return string.format("tile1 at=%.1f,%.1f arrow at=%.1f,%.1f", tp and tp[3] or -1,
                                tp and -tp[4] or -1, ap and ap[3] or -1, ap and -ap[4] or -1)
                        end)())
                end
                -- (the zone's yards in proportion to its art, as a real zone's)
                local worldSize = C_Map.GetMapWorldSize
                C_Map.GetMapWorldSize = function() return 2004, 1336 end
                R.ForgetYards()
                -- (the harness sizes no anchored frame: the route's, as the well's inside)
                R.frame.w, R.frame.h = well.w - 2, well.h - 2
                Minimap:SetZoom(2)
                -- (2026-12-06, the user's) the minimap's own arrow to the
                -- waypoint: its two textures, cleared under the route's marks
                local arrowTex = {}
                function Minimap:SetStaticPOIArrowTexture(t) arrowTex.static = t end
                function Minimap:SetPOIArrowTexture(t) arrowTex.poi = t end
                local function arrowSay(tag)
                    local function short(t) return t and (t:match("[^\\]+$")) or "unset" end
                    print("zone route minimap arrow " .. tag, "marks=" .. tostring(R.Marks()), "closed=" .. tostring(R.Closed()),
                        "static=" .. short(arrowTex.static), "poi=" .. short(arrowTex.poi))
                end
                arrowSay("not closed")
                print("zone route close, the minimap's widest at", string.format("zoom %.2f", R.Match() or -1))
                local n = 0
                while not R.Closed() and n < 12 do
                    close("in, a step")
                    R.Zoom(1)
                    n = n + 1
                end
                close("wheeled in")
                local tileAt = tile.w
                R.frame.scripts.OnUpdate(R.frame, 0.1)
                close("0.1s on")
                R.frame.scripts.OnUpdate(R.frame, 0.2)
                close("faded")
                arrowSay("closed in")
                R.Toggle()
                arrowSay("marks off")
                R.Toggle()
                arrowSay("marks on again")
                legs("close in, on the minimap")
                -- (2026-12-01, the user's: "much larger than the zone tab")
                -- wider than tall, and taller than wide: a band cut to it
                local fw0, fh0 = R.frame.w, R.frame.h
                for _, wh in ipairs({ { 540, 300 }, { 300, 540 }, { 400, 399 } }) do
                    R.frame.w, R.frame.h = wh[1], wh[2]
                    ns.RefitMinimap()
                    close(string.format("a %dx%d frame", wh[1], wh[2]))
                end
                R.frame.w, R.frame.h = fw0, fh0
                ns.RefitMinimap()
                R.Zoom(1)
                close("in a step")
                for _ = 1, 9 do R.Zoom(1) end
                close("in all the way")
                Minimap.scripts.OnMouseWheel(Minimap, -1)
                close("the minimap's own wheel, out")
                for _ = 1, 4 do R.Zoom(-1) end
                close("out to its widest")
                R.Zoom(-1)
                close("out past it")
                R.frame.scripts.OnUpdate(R.frame, 0.3)
                close("faded back")
                arrowSay("out again")
                -- (2026-12-01, the user's) the wide button only under the pointer
                local wellOf = R.widen:GetParent()
                local overMap = wellOf.IsMouseOver
                for _, step in ipairs({ { false, 0.5, "pointer away" }, { true, 0.05, "pointer on, 0.05s" },
                    { true, 0.2, "pointer on" }, { false, 0.5, "pointer off" } }) do
                    wellOf.IsMouseOver = function() return step[1] end
                    R.widen.scripts.OnUpdate(R.widen, step[2])
                    print("zone route widen " .. step[3], string.format("alpha=%.2f", R.widen:GetAlpha()))
                end
                wellOf.IsMouseOver = overMap
                -- (2026-12-01, the user's) the map's home the corner: never
                -- shown there while the Zone tab is open (kept, hidden)
                local inCorner = ns.MinimapInCorner
                ns.MinimapInCorner = function() return true end
                local function corner(tag)
                    local pt = Minimap.points.CENTER
                    print("zone route corner " .. tag, "minimap shown=" .. tostring(Minimap.shown ~= false),
                        "in=" .. tostring(pt and pt[1] and (pt[1].name or "?") or "none"),
                        "the corner's bezel shown=" .. tostring(_G.MedalUIMinimapBezel and
                            _G.MedalUIMinimapBezel.shown))
                end
                ns.SetOption("zoneRoute", "off")
                corner("route off")
                ns.SetOption("zoneRoute", "well")
                corner("route up")
                for _ = 1, 8 do if not R.Closed() then R.Zoom(1) end end
                R.frame.scripts.OnUpdate(R.frame, 0.3)
                corner("close in")
                for _ = 1, 8 do if R.Closed() then R.Zoom(-1) end end
                R.frame.scripts.OnUpdate(R.frame, 0.3)
                corner("out again")
                ns.MinimapInCorner = inCorner
                ns.SetOption("zoneRoute", "off")
                corner("home the console's, route off")
                ns.SetOption("zoneRoute", "well")
                corner("home the console's, route up")
                SetCVar("rotateMinimap", "1")
                for _ = 1, 6 do R.Zoom(1) end
                close("rotating minimap, in")
                SetCVar("rotateMinimap", "0")
                for _ = 1, 6 do R.Zoom(-1) end
                C_Map.GetMapWorldSize = worldSize
                R.ForgetYards()
                Minimap:SetZoom(0)
                while math.abs(tile.w - w0) > 0.5 and tile.w > w0 do R.Zoom(-1) end
                -- wide, and a step on (the strip at its foot gone, 2026-12-02:
                -- the tab's own > steps)
                R.Widen()
                settle()
                route("wide")
                if ns.questGuide.Next(R.HeadEntry()) then z.Refresh() end
                settle()
                route("wide, stepped on")
                -- (2026-12-02, the user's pick A) the line: solid legs over a
                -- shadow, your own the widest, warm to cool and fainter by
                -- step; each inside the frame; the head's time over its stop
                legs("wide, stepped on")
                -- (2026-12-01, the user's) pulled taller: the wide map grows to
                -- a square and stays; the list under it, the rest of the height
                local body = z.body
                local bw, bh = body.w, body.h
                local function shape(tag)
                    local rows = 0
                    for _, r in ipairs(list.all_) do
                        if r.kind == "Button" and r.shown and r.line then rows = rows + 1 end
                    end
                    local lp = list.points and list.points.TOPLEFT
                    print("zone shape " .. tag, string.format("body %.0fx%.0f well %.0fx%.0f", body.w, body.h,
                        well.w, well.h), "list shown=" .. tostring(list.shown ~= false),
                        string.format("list %.0fx%.0f off the well's %s rows=%d", list.w, list.h,
                            lp and lp[2] or "-", list.shown ~= false and rows or 0))
                end
                -- (2026-12-02, the user's) a row of the list under it always:
                -- the map gives way; the panel no shorter than the tab's least
                for _, h in ipairs({ bh, bw - 20, bw, bw + 40, bw + 200 }) do
                    body:SetSize(bw, h)
                    z.Resized()
                    z.Refresh()
                    shape(string.format("wide, %d tall", h))
                end
                -- (2026-12-02, the user's pick A) the wide map's step row: < n/m >,
                -- the head's title cut before the time, the time at the right;
                -- the counts and coordinates gone while it shows
                local row = R.row
                -- (2026-12-02, the user's pick 6 "A") the title off the plate: the
                -- route's steps as their badges, the head's lit, those before it
                -- dimmed; the list's row of the step edged in gold
                local function stepRow(tag)
                    local pips = {}
                    for _, b in ipairs(row.pip or {}) do
                        if b.shown ~= false and b.line then
                            pips[#pips + 1] = tostring(b.badge.label.text)
                                .. (b.badge.head and "*" or "") .. ((b.alpha or 1) < 1 and "~" or "")
                                .. "=" .. tostring(b.line.quest.title)
                        end
                    end
                    local edged = {}
                    for _, r in ipairs(list.all_) do
                        if r.kind == "Button" and r.shown and r.line and r.step and r.step[1].shown ~= false then
                            edged[#edged + 1] = tostring(r.line.quest.title)
                        end
                    end
                    print("zone step row " .. tag, "shown=" .. tostring(row.shown ~= false),
                        "count=" .. tostring(row.count.text), "pips=" .. table.concat(pips, " "),
                        "time=" .. tostring(row.time.text),
                        "back=" .. tostring(row.back:IsEnabled()) .. " next=" .. tostring(row.next:IsEnabled()),
                        "edged=" .. table.concat(edged, ","),
                        "counts=" .. tostring(z.counts.shown ~= false) .. " place=" .. tostring(z.place.shown ~= false),
                        (function()
                            -- the list's first row: under the plate's overhang while
                            -- the row shows, else under the head line
                            local lq, top = resolve(list), nil
                            for _, r in ipairs(list.all_) do
                                if r.kind == "Button" and r.shown and r.line then
                                    local y = resolve(r)[2] - lq[2]
                                    top = top and math.min(top, y) or y
                                end
                            end
                            return "first row " .. (top and string.format("%.0f", top) or "-") .. " under the list's top"
                        end)())
                end
                stepRow("wide")
                -- (picks 4 and 5 "A") each quest's progress hairline, filled to
                -- have / need; a finished objective dimmed, struck through
                ;(function()
                    local o = {}
                    for _, r in ipairs(list.all_) do
                        if r.kind == "Button" and r.shown and r.line then
                            local l = r.line
                            if l.objective then
                                o[#o + 1] = string.format("  %s %s a=%.2f strike=%s", tostring(r.text.text),
                                    tostring(r.count.text), r.text.textColor and r.text.textColor[4] or 1,
                                    tostring(r.strike.shown ~= false and r.strike.w and string.format("%.0f", r.strike.w) or "-"))
                            elseif not l.item then
                                local tr = r.track.shown ~= false and resolve(r.track)
                                o[#o + 1] = string.format("%s %s track=%s fill=%s", tostring(r.line.quest.title),
                                    tostring(r.count.text), tr and string.format("%.0f", tr[3] - tr[1]) or "-",
                                    r.fill.shown ~= false and r.track.shown ~= false and string.format("%.0f", r.fill.w or -1) or "-")
                            end
                        end
                    end
                    print("zone list progress, wide", table.concat(o, " | "))
                end)()
                -- (2026-12-02, the user's) the row as bar 1's plate: its ends at
                -- the art's scale either side of the holder, the body across,
                -- the face at bar 1's grain, bar 1's keys turned, the seats
                ;(function()
                    local function rr(t)
                        local q = resolve(t)
                        return string.format("%.1f,%.1f %.1fx%.1f", q[1], q[2], q[3] - q[1], q[4] - q[2])
                    end
                    -- (on the map's frame's foot and sides, whatever the zoom: here
                    -- the art drawn shorter than the frame; then zoomed out)
                    local fq, hq = resolve(_G.MedalUIZoneRoute), resolve(row.hold)
                    local tc = row.face.coords or {}
                    local edge = (48 - 16) * 22 / 224
                    print("zone step plate", "hold " .. rr(row.hold),
                        string.format("plate top %.1f under the frame's top, of %.1f", (hq[2] - 3) - fq[2], fq[4] - fq[2]),
                        string.format("visible ends %.1f, %.1f from the frame's sides", (hq[1] - edge) - fq[1], fq[3] - (hq[3] + edge)),
                        "ends " .. tostring(row.endL.texture):match("[^\\]*$") .. "/" .. tostring(row.endR.texture):match("[^\\]*$"),
                        "endL " .. rr(row.endL), "body " .. rr(row.body), "endR " .. rr(row.endR),
                        "face " .. rr(row.face), string.format("face coords %.3f-%.3f x %.3f-%.3f",
                            tc[1] or -1, tc[2] or -1, tc[3] or -1, tc[4] or -1),
                        "seat " .. rr(row.seat), "time's seat " .. rr(row.well),
                        (function()
                            R.Zoom(-1)
                            settle()
                            local q = resolve(row.hold)
                            local out = string.format("zoomed out: plate top %.1f, ends %.1f, %.1f",
                                (q[2] - 3) - fq[2], (q[1] - edge) - fq[1], fq[3] - (q[3] + edge))
                            R.Zoom(1)
                            settle()
                            return out
                        end)(),
                        "keys " .. tostring(row.back:GetNormalTexture() and row.back:GetNormalTexture().texture)
                            .. "@" .. tostring(row.back:GetNormalTexture() and row.back:GetNormalTexture().rotation)
                            .. " " .. tostring(row.next:GetNormalTexture() and row.next:GetNormalTexture().texture))
                end)()
                row.next.scripts.OnClick(row.next)
                settle()
                stepRow("wide, on a step")
                row.back.scripts.OnClick(row.back)
                settle()
                stepRow("wide, back")
                local sortWas = ns.db.zoneSort
                ns.SetOption("zoneSort", "log")
                z.Refresh()
                stepRow("wide, the log's order")
                ns.SetOption("zoneSort", sortWas)
                z.Refresh()
                print("zone shape wide, its least", "panel=" .. tostring(z.Least()),
                    "narrow's=" .. tostring((function()
                        R.Widen()
                        local n = z.Least()
                        R.Widen()
                        return n
                    end)()))
                R.Widen()
                settle()
                shape(string.format("narrow, %d tall", bw + 200))
                body:SetSize(bw, bh)
                z.Resized()
                z.Refresh()
                shape("narrow, as built")
                route("narrow")
                -- in a dungeon: the minimap back, the route aside
                harnessInstance = "party"
                fire("ZONE_CHANGED_NEW_AREA")
                route("in a dungeon")
                where("route in a dungeon")
                -- (2026-12-04, the user's) widened and back in a dungeon: the
                -- minimap over the list, then beside it again
                R.Widen()
                settle()
                z.Resized()
                shape("wide, in a dungeon")
                where("route wide in a dungeon")
                print("zone route widen in a dungeon", "button parent=" .. tostring(R.widen:GetParent() == R.frame:GetParent()),
                    "route shown=" .. tostring(R.frame.shown ~= false))
                R.Widen()
                settle()
                z.Resized()
                shape("narrow, in a dungeon")
                harnessInstance = "none"
                fire("ZONE_CHANGED_NEW_AREA")
                route("out again")
                R.Toggle()
                settle()
                route("off")
                where("route off")
                C_Map.GetMapArtLayers, C_Map.GetMapArtLayerTextures, C_Map.GetMapPosFromWorldPos,
                    GetPlayerFacing = unpack(kept, 1, 4)
                done[302] = true
                C_MapExplorationInfo = keptExplored
                G.Reset()
            end
            -- nothing at all: the log empty, nothing to take; the zone at your level named
            local was = {}
            for i = #log, 1, -1 do was[i] = table.remove(log, i) end
            for _, id in ipairs({ 303, 306, 307, 308, 309, 310 }) do done[id] = true end
            z.Refresh()
            print("zone guide empty", tostring(z.empty.text))
            -- without QuestieDB
            LibQuestieDB, QuestDB, NpcDB, ObjectDB, ItemDB = nil, nil, nil, nil, nil
            G.Reset()
            for i, e in ipairs(was) do log[i] = e end
            z.Refresh()
            rows("guide, no QuestieDB")
            print("zone guide no db", tostring(z.empty.text))
            -- back to the log's order, and its tracked set
            ns.SetOption("zoneSort", "log")
            G.Reset()
            for k in pairs(watched) do watched[k] = nil end
            for k, v in pairs(watchedBefore) do watched[k] = v end
            CreateVector2D, C_Map.GetWorldPosFromMapPos, UnitLevel, UnitRace, UnitClass,
                C_QuestLog.IsQuestFlaggedCompleted, C_SuperTrack, C_Map.SetUserWaypoint, C_Map.GetUserWaypoint,
                C_Map.ClearUserWaypoint, UiMapPoint, C_Map.GetPlayerMapPosition, C_Map.GetMapInfo, C_Timer
                = unpack(saved, 1, 14)
            for k in pairs(zoneDist) do zoneDist[k] = nil end
            z.Refresh()
        end)()
        -- a kill's line: a sword for "slain"; too long, the name's first word
        -- an initial (a short one keeps its words)
        fold(2)
        local fiend = log[5].objectives[1].text
        log[5].objectives[1].text = "Dragonmaw Shadowcaster Infiltrator Commander slain: 4/15"
        z.Refresh()
        rows("long objective")
        log[5].objectives[1].text = fiend
        fold(2)
        -- its item ends its open objectives, a secure button over the line;
        -- hidden in combat; the quest closed, the button away
        fold(2)
        rows("item")
        local use = _G.MedalUIZoneItem1
        print("zone item button", "shown=" .. tostring(use and use.shown),
            "item=" .. tostring(use and use:GetAttribute("item")),
            "driver=" .. tostring(_G.MedalUIZoneItems and _G.MedalUIZoneItems.stateDrivers
                and _G.MedalUIZoneItems.stateDrivers.visibility))
        -- (2026-11-23, the user's) usable in combat: the button stays out,
        -- and the rows under it stand still: a fold and a scroll wait for
        -- the end of combat, the count changes where it stands
        local function combat(on)
            if on then fire("PLAYER_REGEN_DISABLED") end       -- (before the lockdown, as the game's)
            harnessHolds.combat, inCombat = on or nil, on
            if not on then fire("PLAYER_REGEN_ENABLED") end
            stateTick()
        end
        local function button(tag)
            print("zone item " .. tag, "layer=" .. tostring(_G.MedalUIZoneItems.shown),
                "button=" .. tostring(use.shown) .. "@" .. tostring(use.atY) .. "/" .. tostring(use.atH))
        end
        combat(true)
        button("in combat")
        -- (2026-12-04, the user's: "can't switch zone tabs while in combat")
        -- the tabs covered by the gate's secure buttons: another tab hides
        -- the items' gate and is picked; the Zone's own shows it again
        do
            local gate = _G.MedalUIZoneItemGate
            local function gated(tag)
                local covered = {}
                for v, c in pairs(ns.side.Covers) do
                    if c.shown then table.insert(covered, v.key) end
                end
                table.sort(covered)
                print("zone gate " .. tag, "covers=" .. table.concat(covered, ","),
                    "gate=" .. tostring(gate and gate.shown ~= false), "up=" .. tostring(gate and gate:GetAttribute("up")),
                    "zone=" .. tostring(ns.side.IsCurrent(z)), "auras=" .. tostring(ns.side.IsCurrent(views.auras)),
                    "zone body=" .. tostring(z.body.shown ~= false), "holds=" .. tostring(ns.side.Holds()))
            end
            gated("in combat, armed")
            -- (the Classic world: no Auras tab to switch to)
            local cover = views.auras and ns.side.Covers[views.auras]
            if not cover then
                print("zone gate: no Auras tab, the switching skipped")
            else
            cover.scripts.OnClick(cover, "LeftButton")
            gated("auras picked in combat")
            cover = ns.side.Covers[z]
            cover.scripts.OnClick(cover, "LeftButton")
            gated("zone picked again")
            -- the fight over on another tab: the buttons away, then the gate
            -- up again, no cover; the Zone again and into the fight again
            cover = ns.side.Covers[views.auras]
            cover.scripts.OnClick(cover, "LeftButton")
            combat(false)
            gated("the fight over on auras")
            button("the fight over on auras")
            z.tab.scripts.OnClick(z.tab, "LeftButton")
            combat(true)
            gated("the zone, a fight again")
            button("in combat, again")
            end
        end
        -- a quest below with the same item, opened: the rows above stand
        -- as they are, its own row new and locked (the button out is the
        -- other row's); closed again
        local special = GetQuestLogSpecialItemInfo
        function GetQuestLogSpecialItemInfo(i)
            if i == 5 or i == 6 then return "|Hitem:5555|h[Night Lantern]|h", 1, 1, i == 6 end
        end
        local tall = select(2, z.body:GetChildren())
        local was = tall.h
        tall.h = was + 40
        fold(6)
        rows("item, a second one in combat")
        fold(6)
        tall.h = was
        GetQuestLogSpecialItemInfo = special
        z.Refresh()
        fold(1)
        rows("item, a fold in combat")
        z.Scroll(1)
        rows("item, a scroll in combat")
        local count = C_Item.GetItemCount
        C_Item.GetItemCount = function(id) return id == 5555 and 1 or 0 end
        log[5].objectives[1].text = "Skeletal Fiend slain: 5/15"
        fire("BAG_UPDATE_DELAYED")
        rows("item, its count in combat")
        log[5].objectives[1].text = fiend
        ns.SetOption("zoneFontSize", 13)
        print("zone item, larger in combat", "row h=" .. tostring(row(1).h))
        combat(false)
        print("zone item, larger after combat", "row h=" .. tostring(row(1).h))
        ns.SetOption("zoneFontSize", 11)
        rows("item, after combat")
        button("after combat")
        C_Item.GetItemCount = count
        z.Scroll(-1)
        fold(1)
        -- nothing armed: rows move in combat, and an item that comes into
        -- view then has no button: the bags' padlock on it until the end
        fold(2)
        combat(true)
        fold(2)
        rows("item, opened in combat")
        button("opened in combat")
        combat(false)
        rows("item, opened, after combat")
        button("opened, after combat")
        fold(2)
        print("zone item closed", "shown=" .. tostring(use and use.shown),
            "layer=" .. tostring(_G.MedalUIZoneItems and _G.MedalUIZoneItems.shown))
        -- (2026-11-23) the column's top button: the tab's controls, a drawer
        -- over the panel (strips/zonecontrols.lua); zoom's place, the wheel zooms
        ;(function()
            local C = ns.zoneControls
            local top = z.paint[1]
            local setCooldown = rawget(Region, "SetCooldown")
            function Region:SetCooldown(start, duration) self.start, self.duration = start, duration end
            local function ctl(text, size)
                for _, b in ipairs(C.Drawer().inner.all_) do
                    if b.spec and b.spec.text == text and b.spec.size == size then return b end
                end
            end
            local function drawer(tag)
                local d = C.Drawer()
                local out = {}
                for _, c in ipairs(d.inner.all_) do
                    if c.shown and c.spec then
                        out[#out + 1] = (c.spec.text or "{" .. c.spec.glyph .. "}") .. (c.mark.shown and "*" or "")
                            .. ((c.glyph or c.label).alpha == 1 and "" or "~")
                    elseif c.shown and c.icon then
                        local at = c.points and c.points.LEFT
                        out[#out + 1] = "[" .. (at and (at[2] .. "+" .. at[3] .. " ") or "") .. tostring(c.item) .. " "
                            .. tostring(c.icon.texture) .. " x"
                            .. tostring(c.count.text) .. (c.icon.desaturated and " grey" or "")
                            .. (c.cooldown.duration and (" cd=" .. c.cooldown.duration) or "")
                            .. (c.lock.shown and " lock" or "") .. "]"
                    end
                end
                local layer = C.Layer()
                local secure = {}
                for _, b in ipairs(layer and layer.buttons or {}) do
                    if b.shown then secure[#secure + 1] = tostring(b:GetAttribute("item")) end
                end
                local none = d.none.points and d.none.points.LEFT
                print("zone controls " .. tag, "open=" .. tostring(d.shown) .. " db=" .. tostring(ns.db.zoneControls)
                    .. " lit=" .. tostring(top.mark.shown), string.format("w=%.0f full=%.0f", d.w or 0, d.full or 0),
                    table.concat(out, " "), "none=" .. tostring(d.none.shown)
                    .. (d.none.shown and none and (" at " .. none[2] .. "+" .. none[3]) or ""),
                    "secure=" .. (#secure > 0 and table.concat(secure, ",") or "none")
                    .. " layer=" .. tostring(layer and layer.shown))
            end
            local function open()
                local d = C.Drawer()
                d.scripts.OnUpdate(d, 1)
            end
            print("zone controls glyph", top.glyph.texture:match("[^\\]+$"), "zoom buttons="
                .. tostring(z.paint[2].glyph.texture:match("zoom") ~= nil))
            top.scripts.OnClick(top, "LeftButton")
            local function placed()
                local n = 0
                for _, b in ipairs(C.Layer() and C.Layer().buttons or {}) do if b.shown then n = n + 1 end end
                return n
            end
            print("zone controls growing", "w=" .. tostring(C.Drawer().w), "secure=" .. placed())
            open()
            drawer("opened")
            -- (2026-11-24, the user's: look C) the panel's ink fading in from
            -- the left, each slot and button in the chamfered engraved frame,
            -- the faces inside it; a lit control a shade of gold
            ;(function()
                local d = C.Drawer()
                local slot, x = nil, ctl("x/y", 10)
                for _, c in ipairs(d.inner.all_) do if c.icon and c.shown then slot = c break end end
                local function frame(f)
                    local a, m, b = f.frame[1], f.frame[2], f.frame[3]
                    return tostring(a.texture):match("[^\\]+$") .. string.format(" ends %d/%d h%d %.3f-%.3f,%.3f-%.3f,%.3f-%.3f",
                        a.w, b.w, a.h, a.coords[1], a.coords[2], m.coords[1], m.coords[2], b.coords[1], b.coords[2])
                        .. " " .. a.points.TOPLEFT[2] .. "/" .. b.points.TOPRIGHT[2] .. " " .. m.points.TOPLEFT[2]
                        .. "-" .. m.points.TOPRIGHT[2]
                end
                local function inset(t)
                    local tl, br = t.points.TOPLEFT, t.points.BOTTOMRIGHT
                    return tl[3] .. "," .. tl[4] .. "/" .. br[3] .. "," .. br[4]
                end
                -- (2026-11-24, the user's) slimmer, the controls spaced out, the
                -- ink solid under the controls and fading to nothing leftward
                local edges = 0
                for _, t in ipairs(d.all_) do
                    if t.color and t.color[4] == 1 and (t.w == 1 or t.h == 1) then edges = edges + 1 end
                end
                local ink = { "h=" .. tostring(d.h), "edges=" .. edges,
                    string.format("solid w=%s a=%.2f", tostring(d.solid.w), d.solid.color[4]),
                    "fade to " .. tostring(d.fade.points.BOTTOMRIGHT[1] == d.solid and d.fade.points.BOTTOMRIGHT[2]) }
                ink[#ink + 1] = d.fade.gradient and string.format("fade %.2f-%.2f", d.fade.gradient[2][4],
                    d.fade.gradient[3][4]) or string.format("ink %.2f", d.fade.color[4])
                local xs = {}
                for _, c in ipairs(d.inner.all_) do
                    if c.spec and c.shown then xs[#xs + 1] = tostring(c.points.RIGHT[3]) end
                end
                ink[#ink + 1] = "controls at " .. table.concat(xs, ",")
                print("zone controls look", "slot " .. frame(slot) .. " icon " .. inset(slot.icon),
                    "button " .. frame(x) .. string.format(" mark %s %.2f", inset(x.mark), x.mark.color[4]),
                    table.concat(ink, " "))
            end)()
            -- the item on cooldown; in combat the secure buttons hide, the slot stays
            local cd = C_Container and C_Container.GetItemCooldown
            C_Container = C_Container or {}
            C_Container.GetItemCooldown = function(id) if id == 5555 then return 90, 30, 1 end return 0, 0, 1 end
            fire("BAG_UPDATE_COOLDOWN")
            inCombat = true
            harnessHolds.combat = true
            stateTick()
            drawer("in combat")
            -- (2026-11-23, the user's) its button stays out: the drawer and
            -- the panel stay as they are (their tooltips say why), a new
            -- item waits for the end, a count changes where it stands
            local function tipOf(f, enter)
                local tip = {}
                local st, al = GameTooltip.SetText, GameTooltip.AddLine
                function GameTooltip:SetText(t) tip = { tostring(t) } end
                function GameTooltip:AddLine(t) tip[#tip + 1] = tostring(t) end
                enter(f)
                GameTooltip.SetText, GameTooltip.AddLine = st, al
                return table.concat(tip, " | ")
            end
            top.scripts.OnClick(top, "LeftButton")
            print("zone controls toggled in combat", "db=" .. tostring(ns.db.zoneControls),
                tipOf(top, top.scripts.OnEnter))
            z.tab.scripts.OnClick(z.tab)
            print("zone controls tab in combat", "closed=" .. tostring(ns.side.Closed()), tipOf(z.tab, z.tab.OnEnter))
            local special, count = GetQuestLogSpecialItemInfo, C_Item.GetItemCount
            function GetQuestLogSpecialItemInfo(i)
                if i == 5 then return "|Hitem:5555|h[Night Lantern]|h", 1, 1, false end
                if i == 3 then return "|Hitem:5556|h[Dark Lantern]|h", 1, 1, false end
            end
            C_Item.GetItemCount = function(id) return (id == 5555 or id == 5556) and 1 or 0 end
            fire("QUEST_LOG_UPDATE")
            z.Refresh()
            drawer("a new item in combat")
            harnessHolds.combat = nil
            inCombat = false
            stateTick()
            fire("PLAYER_REGEN_ENABLED")
            drawer("a new item, after combat")
            -- with nothing out (closed in combat, opened in it): the slots locked
            top.scripts.OnClick(top, "LeftButton")
            inCombat, harnessHolds.combat = true, true
            stateTick()
            top.scripts.OnClick(top, "LeftButton")
            open()
            drawer("opened in combat")
            harnessHolds.combat, inCombat = nil, false
            stateTick()
            fire("PLAYER_REGEN_ENABLED")
            drawer("opened, after combat")
            GetQuestLogSpecialItemInfo, C_Item.GetItemCount = special, count
            fire("QUEST_LOG_UPDATE")
            z.Refresh()
            C_Container.GetItemCooldown = cd
            fire("BAG_UPDATE_COOLDOWN")
            drawer("after combat")
            -- the text a point larger: the rows taller, their text too
            local bigger, smaller = ctl("A", 14), ctl("A", 9)
            bigger.scripts.OnClick(bigger)
            local r = row(1)
            print("zone controls larger", "size=" .. tostring(ns.db.zoneFontSize), "row h=" .. tostring(r.h),
                "font=" .. tostring(r.text.font and r.text.font[2]), "count font=" .. tostring(r.count.font[2]))
            rows("larger")
            for _ = 1, 4 do bigger.scripts.OnClick(bigger) end
            drawer("largest")
            print("zone controls largest", "size=" .. tostring(ns.db.zoneFontSize), "row h=" .. tostring(row(1).h))
            for _ = 1, 9 do smaller.scripts.OnClick(smaller) end
            drawer("smallest")
            print("zone controls smallest", "size=" .. tostring(ns.db.zoneFontSize), "row h=" .. tostring(row(1).h))
            -- out of its range (a saved value): kept to it
            ns.SetOption("zoneFontSize", 30)
            print("zone controls too large", "row h=" .. tostring(row(1).h), "font=" .. tostring(row(1).text.font[2]))
            ns.SetOption("zoneFontSize", 11)
            print("zone controls back", "row h=" .. tostring(row(1).h), "font=" .. tostring(row(1).text.font[2]))
            -- where you stand: hidden, shown again
            local list = select(2, z.body:GetChildren())
            local xy = ctl("x/y", 10)
            xy.scripts.OnClick(xy)
            print("zone controls no coords", tostring(z.place.text), "db=" .. tostring(ns.db.zoneCoords))
            drawer("no coords")
            xy.scripts.OnClick(xy)
            print("zone controls coords", tostring(z.place.text))
            -- no quest with an item: the bar says so, its buttons away
            local special = GetQuestLogSpecialItemInfo
            GetQuestLogSpecialItemInfo = function() end
            fire("QUEST_LOG_UPDATE")
            drawer("no items")
            -- two quests with one item: one slot; a third quest's own after it
            GetQuestLogSpecialItemInfo = function(i)
                if i == 5 or i == 3 then return "|Hitem:5555|h[Night Lantern]|h", 1, 1, false end
                if i == 7 then return "|Hitem:5556|h[Star Chart]|h", 1, 1, false end
            end
            fire("QUEST_LOG_UPDATE")
            drawer("one item twice")
            -- a narrow panel: as many as fit
            local pw = side.panel.w
            side.panel:SetWidth(140)
            z.Refresh()
            drawer("narrow")
            -- (2026-11-24) the panel's width changed alone: the tray follows
            side.panel:SetWidth(200)
            side.panel.scripts.OnSizeChanged(side.panel, 200, side.panel.h)
            drawer("panel resized")
            -- twenty items: from the left edge, as many as fit before the controls
            GetQuestLogSpecialItemInfo = function(i)
                if i <= 20 then return "|Hitem:" .. (6000 + i) .. "|h[Thing]|h", 1, 1, false end
            end
            fire("QUEST_LOG_UPDATE")
            drawer("many items")
            side.panel:SetWidth(pw)
            GetQuestLogSpecialItemInfo = special
            fire("QUEST_LOG_UPDATE")
            drawer("items again")
            -- (2026-11-23, the user's) an item the quest needs that the game
            -- does not call its quest item: from QuestieDB, on the bar when in
            -- the bags and usable (a spell, or loot inside: the Gnarlpine
            -- Necklace); one with neither, or not carried, is not
            ;(function()
                local was = { lib = LibQuestieDB, db = QuestDB, cont = C_Container, count = C_Item.GetItemCount,
                    spell = C_Item.GetItemSpell, gspell = GetItemSpell }
                local rows = { [202] = { requiredSourceItems = { 8049, 7000, 7002 } },
                    [201] = { sourceItemId = 7001, requiredSourceItems = { 7001 } } }
                LibQuestieDB = { RequireContract = function(n) return n == 4 end }
                QuestDB = { Exists = function(id) return rows[id] ~= nil end,
                    Get = function(id, key) return rows[id] and rows[id][key] end }
                local bags = { [5555] = 3, [8049] = 1, [7000] = 1, [7001] = 2 }
                C_Item.GetItemCount = function(id) return bags[id] or 0 end
                C_Item.GetItemSpell = function(id) return id == 7001 and "Read Orders" or nil end
                GetItemSpell = nil
                C_Container = { GetContainerNumSlots = function(bag) return bag == 0 and 3 or 0 end,
                    GetContainerItemInfo = function(bag, slot)
                        if bag ~= 0 then return nil end
                        return ({ { itemID = 8049, hasLoot = true }, { itemID = 7000, hasLoot = false } })[slot]
                    end }
                fire("QUEST_LOG_UPDATE")
                drawer("needed items")
                bags[8049] = nil
                fire("BAG_UPDATE_DELAYED")
                drawer("necklace opened")
                LibQuestieDB, QuestDB, C_Container = was.lib, was.db, was.cont
                C_Item.GetItemCount, C_Item.GetItemSpell, GetItemSpell = was.count, was.spell, was.gspell
                fire("QUEST_LOG_UPDATE")
                drawer("without QuestieDB")
            end)()
            -- another tab: it goes with the tab, and comes back open
            pick(views.loot)
            drawer("loot picked")
            pick(z)
            open()
            drawer("zone again")
            -- closed
            top.scripts.OnClick(top, "LeftButton")
            drawer("closed")
            pick(views.loot)
            pick(z)
            drawer("closed, zone again")
            Region.SetCooldown = setCooldown
        end)()
        local foot = z.paint[#z.paint]
        foot.scripts.OnClick(foot, "LeftButton")
        print("zone foot", "lit=" .. tostring(foot.mark.shown), "watched 201-203=" .. tostring(watched[201])
            .. "," .. tostring(watched[202]) .. "," .. tostring(watched[203]) .. "," .. tostring(watched[102]))
        foot.scripts.OnClick(foot, "LeftButton")
        print("zone foot again", "lit=" .. tostring(foot.mark.shown), "watched=" .. tostring(next(watched)))
        -- another tab gives it back; the panel hidden does too
        pick(views.loot)
        where("loot picked")
        pick(z)
        where("zone again")
        side.panel:Hide()
        z.body.scripts.OnHide(z.body)
        where("panel hidden")
        side.panel:Show()
        z.body.scripts.OnShow(z.body)
        where("panel shown")
        -- the option off takes the tab away, and the map with it
        ns.SetOption("sideZone", false)
        where("tab off")
        return
    end
    local p = side.panel
    -- (the Classic world draws no gradient: "ink=none")
    local ink = side.dress.ink.gradient
    screen("sidePanel", p, string.format("strata=%s ink=%s rule=%s", tostring(p.strata),
        ink and string.format("%s %.2f>%.2f", ink[1], ink[2][4], ink[3][4]) or "none",
        tostring(side.dress.rule.points.BOTTOMLEFT[4])))
    screen("side area", side.area, "wheel=" .. tostring(side.area.wheel))
    screen("side row", side.row)
    -- the mirror of the chat box about the screen's middle (1920 wide)
    if ns.chat then
        local cl, ct, cr, cb = rect(ns.chat.box)
        local sl, st, sr, sb = rect(p)
        print("mirror", string.format("left=%.1f right=%.1f top=%.1f bottom=%.1f", sl - (1920 - cr),
            sr - (1920 - cl), st - ct, sb - cb))
    end
    local views = {}
    for _, v in ipairs(side.views) do views[v.key] = v end
    local function tabs()
        local list = {}
        for _, v in ipairs(side.views) do
            if v.tab and v.tab.shown then
                local l, _, r, b = rect(v.tab)
                local name = v.tab.glyph.texture:match("side%-(.*)$") or v.key
                table.insert(list, string.format("%s@%.0f-%.0f,%.0f(%.2f)%s", name, l, r, b,
                    v.tab.glyph.alpha or 1, v.tab.mark.shown and "*" or ""))
            end
        end
        print("tabs", p.shown and "panel" or "panel hidden", string.format("h=%d", p:GetHeight()),
            #list > 0 and table.concat(list, " ") or "none")
    end
    local function column(v)
        local list = {}
        for _, b in ipairs(v.paint) do
            local l, t, r, bt = rect(b)
            if b.step then
                local c = b.fill.color
                table.insert(list, string.format("step%d%s(%.2f,%.2f,%.2f/%.2f)@%.0f,%.0f", b.step,
                    b.mark.shown and "+" or "", c[1], c[2], c[3], c[4] or 1, (l + r) / 2, (t + bt) / 2))
            else
            table.insert(list, string.format("%s%s%s@%.0f,%.0f", (b.glyph.texture:match("side%-(.*)$") or b.glyph.texture:match("([^\\]+)$")),
                b.mark.shown and "+" or "", b.glyph.vertex and string.format("(%.2f,%.2f,%.2f)",
                b.glyph.vertex[1], b.glyph.vertex[2], b.glyph.vertex[3]) or "", (l + r) / 2, (t + bt) / 2))
            end
        end
        print("column " .. v.key, v.column.shown and "shown" or "hidden", table.concat(list, " "))
    end
    -- the scroll bar: its track, and the thumb when there is more than shows
    local track, bar
    for _, r in ipairs(side.area.all_) do
        if r.kind == "Texture" and r.w == 8 then track = r elseif r.kind == "Texture" and r.w == 6 then bar = r end
    end
    screen("track", track)
    local function thumb(tag)
        if not bar.shown then print("thumb " .. tag, "hidden") return end
        bar.rect = nil
        screen("thumb " .. tag, bar)
    end
    local function click(v, i, mouse)
        local b = v.paint[i]
        b.scripts.OnClick(b, mouse or "LeftButton")
    end
    tabs()
    for _, v in ipairs(side.views) do
        if v.body then
            screen("body " .. v.key, v.body)
            column(v)
        end
    end

    -- every tooltip the panel shows stands outside it, at its left, level
    -- with what is hovered: each frame in it with a hover that takes the
    -- tooltip, by its view
    local function sideTips(tag)
        local beside, other = {}, {}
        local panel = side.panel
        local function walk(f, view)
            for _, c in ipairs(f.all_ or {}) do
                local v = view
                for _, sv in ipairs(side.views) do
                    if c == sv.body or c == sv.column then v = sv.key end
                end
                if c.scripts and c.scripts.OnEnter then
                    GameTooltip.owner, GameTooltip.points = nil, {}
                    c.scripts.OnEnter(c)
                    if GameTooltip.owner == c then
                        local at = GameTooltip.points.TOPRIGHT
                        local top, edge = c:GetTop(), panel:GetTop()
                        local level = at and top and edge and math.abs(at[4] - (top - edge)
                            * panel:GetEffectiveScale() / GameTooltip:GetEffectiveScale()) < 0.01
                        local ok = at and at[1] == panel and at[2] == "TOPLEFT" and at[3] == -4 and level
                        local t = ok and beside or other
                        t[v or "panel"] = (t[v or "panel"] or 0) + 1
                    end
                    if c.scripts.OnLeave then c.scripts.OnLeave(c) end
                end
                walk(c, v)
            end
        end
        walk(panel)
        local function list(t)
            local o = {}
            for k, n in pairs(t) do table.insert(o, k .. "=" .. n) end
            table.sort(o)
            return #o > 0 and table.concat(o, ",") or "none"
        end
        print(tag, "beside: " .. list(beside), "elsewhere: " .. list(other))
    end
    -- ---------------------------------------------------------- loot
    local L = views.loot
    local function lootState(tag)
        print(tag)
        for _, f in ipairs(L.body.all_) do
            if f.kind == "FontString" and f.shown and f.text and f.points.TOPRIGHT then print("", "says", f.text) end
        end
        for _, f in ipairs(L.body.all_) do
            if f.shown and f.kind == "Frame" and f.title then
                local _, t = rect(f)
                print("", string.format("head@%.0f", t), f.title.text, f.when.text)
            elseif f.shown and f.kind == "Button" and f.item then
                local _, t = rect(f)
                print("", string.format("row@%.0f", t), f.link.text, string.format("edge=%.2f,%.2f,%.2f",
                    unpack(f.edge.color)), "icon=" .. tostring(f.icon.texture), f.who.text,
                    f.who.textColor and string.format("(%.2f,%.2f,%.2f)", unpack(f.who.textColor)) or "",
                    f.how.text, f.die.shown and tostring(f.die.texture):match("[^\\]+$") or "-", f.when.text)
            end
        end
        local _, shown, total = L.Thumb()
        print("", "thumb", L.Thumb(), shown, total)
    end
    -- the Loot tab open (a click on a tab already lit would fold the panel:
    -- in the Classic world, where Loot is the first tab and current)
    if ns.side.Closed() or ns.side.loot ~= side.views[1] or not ns.side.IsCurrent(ns.side.loot) then
        side.views[1].tab.scripts.OnClick(side.views[1].tab)
    end
    lootState("loot at login")
    -- chat lines: the player's loot, a group member's, a stack, trash money
    local function chat(e, msg) fire(e, msg, "") end
    chat("CHAT_MSG_LOOT", "You receive loot: " .. itemLink(30003, "Ashtongue Signet", 3) .. ".")
    chat("CHAT_MSG_LOOT", "Thalen-Realm receives loot: " .. itemLink(30004, "Felsteel Bar", 2) .. "x4.")
    chat("CHAT_MSG_LOOT", "You receive loot: " .. itemLink(30005, "Broken Fang", 0) .. ".")
    chat("CHAT_MSG_LOOT", "You receive loot: " .. itemLink(30099, "Uncached Thing", 2) .. ".")
    chat("CHAT_MSG_MONEY", "You loot 6 Gold, 75 Silver")
    chat("CHAT_MSG_MONEY", "Your share of the loot is 1 Gold, 5 Copper.")
    chat("CHAT_MSG_CURRENCY", "You receive currency: |cffffffff|Hcurrency:1792|h[Honor]|h|r x15.")
    chat("CHAT_MSG_LOOT", "Ahrymx creates: something.")        -- not loot: left to the chat
    lootState("loot after trash")
    -- (2026-11-22) a row's item: Shift links it, Ctrl tries it on; the
    -- game's other modified clicks after them
    do
        local r
        for _, f in ipairs(L.body.all_) do if f.shown and f.kind == "Button" and f.item then r = f; break end end
        local hm, last = HandleModifiedItemClick, nil
        HandleModifiedItemClick = function() last = "game's" end
        harnessItemClicks("loot row", function(b) r.scripts.OnClick(r, b) end,
            function() local o = last; last = nil; return o end)
        HandleModifiedItemClick = hm
    end
    -- a boss: its drop rolls, the chat tells the win first, then the history
    now = now + 300
    clock = "21:14"
    loot.encounters[2] = { encounterID = 602, encounterName = "Gurtogg Bloodboil", startTime = 9 }
    fire("ENCOUNTER_END", 602, "Gurtogg Bloodboil", 14, 25, 1)
    loot.drops[602] = { { lootListKey = 1, itemHyperlink = itemLink(30002, "Shoulderpads of Renewed Life", 4),
        allPassed = false, rollInfos = {} } }
    fire("LOOT_HISTORY_UPDATE_ENCOUNTER", 602)
    lootState("loot rolling")
    chat("CHAT_MSG_LOOT", "Mira-Realm receives loot: " .. itemLink(30002, "Shoulderpads of Renewed Life", 4) .. ".")
    loot.drops[602][1].winner = { playerName = "Mira-Realm", playerClass = "PRIEST", isSelf = false, state = 0,
        roll = 87 }
    fire("LOOT_HISTORY_UPDATE_DROP", 602, 1)
    -- a second drop the player wins on greed, the history first this time
    table.insert(loot.drops[602], { lootListKey = 2, itemHyperlink = itemLink(30006, "Bloodboil's Cord", 1),
        winner = { playerName = "Ahrymx", playerClass = "HUNTER", isSelf = true, state = 3, roll = 51 },
        allPassed = false, rollInfos = {} })
    fire("LOOT_HISTORY_UPDATE_DROP", 602, 2)
    chat("CHAT_MSG_LOOT", "You receive loot: " .. itemLink(30006, "Bloodboil's Cord", 1) .. ".")
    chat("CHAT_MSG_MONEY", "You loot 14 Gold, 20 Silver")
    lootState("loot after the boss")
    -- the item the client had not cached arrives
    loot.quality[30099] = 2
    fire("GET_ITEM_INFO_RECEIVED", 30099)
    -- the column: yours only, then the least quality up (and back), money off
    column(L)
    click(L, 1)
    column(L)
    lootState("loot mine")
    click(L, 1)
    -- the ladder: epic at the top (step 1), poor at the foot (step 5); found
    -- by step, the Rolls die (where there is a loot history) above it
    local function step(n)
        for i, b in ipairs(L.paint) do if b.step == n then return i end end
    end
    click(L, step(1))
    column(L)
    lootState("loot epic and up")
    click(L, step(4))
    column(L)
    click(L, step(5))
    print("lootQuality poor", ns.db.lootQuality)
    do
        local b = L.paint[step(3)]
        b.scripts.OnEnter(b)
        print("loot ladder tip", tostring(GameTooltip.text))
    end
    page.settings.lootQuality:Set(1)
    print("lootQuality", ns.db.lootQuality, "window shows", optionShows("lootQuality"),
        "lootWho window shows", optionShows("lootWho"))
    page.settings.lootMoney:Set(false)
    lootState("loot money off")
    page.settings.lootMoney:Set(true)
    -- the wheel: three lines down, then past the end
    thumb("loot")
    side.area.scripts.OnMouseWheel(side.area, -3)
    lootState("loot scrolled")
    sideTips("side tips with loot")
    -- a row passes the wheel on to the panel
    for _, f in ipairs(L.body.all_) do
        if f.kind == "Button" and f.item and f.shown then
            f.scripts.OnMouseWheel(f, -1)
            break
        end
    end
    print("loot scrolled from a row", L.Thumb())
    side.area.scripts.OnMouseWheel(side.area, 1)
    thumb("loot scrolled")
    side.area.scripts.OnMouseWheel(side.area, -50)
    print("loot scrolled to the end", L.Thumb())
    thumb("loot at the end")
    side.area.scripts.OnMouseWheel(side.area, 99)
    -- a chat line can be secret in combat: left to the chat
    fire("CHAT_MSG_LOOT", secret(), "")
    -- clear: the history's old rolls do not come back with its next update
    L.foot.click()
    side.Changed()
    lootState("loot cleared")
    fire("LOOT_HISTORY_UPDATE_DROP", 602, 2)
    lootState("loot after a stale update")
    -- money alone makes a heading, with its copper; the option takes it away
    chat("CHAT_MSG_MONEY", "You loot 42 Silver, 35 Copper")
    lootState("loot money only")
    page.settings.lootMoney:Set(false)
    lootState("loot money only, money off")
    page.settings.lootMoney:Set(true)

    -- ---------------------------------------------------------- rolls
    -- (2026-12-11, split) the roll cards (strips/rollcards.lua): a card a
    -- roll owed, in place of the game's roll frames; everyone's rolls in the
    -- Loot tab's Rolls view (strips/rolls.lua), the die switching it
    if not modern then
        print("rolls skipped: the Classic world stubs no loot rolls")
    elseif not (ns.rolls and ns.rolls.frame and ns.rollcards and ns.rollcards.frame) then
        print("rolls none")
    else
        local R = ns.rolls
        local C = ns.rollcards
        local win = R.frame
        local cardsF = C.frame
        -- the card of the roll a tab picked, else the first
        local function cardOf()
            local want = R.pick()
            local first
            for _, c in ipairs(C.cards) do
                if c:IsShown() and c.roll then
                    first = first or c
                    if want and c.roll.id == want then return c end
                end
            end
            return first
        end
        -- the items: their kind (instant), their level (once cached), and
        -- what the player wears
        local ITEMS = {
            [30002] = { "Weapon", "One-Handed Swords", "INVTYPE_WEAPON", 2, 7, 489 },
            [30003] = { "Armor", "Miscellaneous", "INVTYPE_FINGER", 4, 0, 476 },
            [30004] = { "Trade Goods", "Metal & Stone", "", 7, 7, 1 },
            [30005] = { "Armor", "Plate", "INVTYPE_HEAD", 4, 4, 470 },
            [30007] = { "Weapon", "Bows", "INVTYPE_RANGED", 2, 2, 480 },
        }
        local cached = {}
        local worn = { [1] = { "Warbringer Greathelm", 476 }, [11] = { "Ring of Arathi Warlords", 480 },
            [12] = { "Band of the Eternal", 476 }, [16] = { "Felsteel Edge", 476 }, [18] = { "Sunfury Bow", 478 } }
        local was = { C_Item.GetItemInfoInstant, GetDetailedItemLevelInfo, GetInventoryItemLink, ItemLocation,
            C_Item.GetCurrentItemLevel, GameTooltip.SetText, GameTooltip.AddLine, INVTYPE_WEAPON, INVTYPE_FINGER,
            INVTYPE_HEAD, LOOT_ROLL_INELIGIBLE_REASON1, INVTYPE_RANGED }
        local function id(link) return tonumber(tostring(link):match("item:(%d+)")) end
        C_Item.GetItemInfoInstant = function(link)
            local i = ITEMS[id(link)]
            if i then return id(link), i[1], i[2], i[3], "icon", i[4], i[5] end
        end
        C_Item.GetDetailedItemLevelInfo = nil
        function GetDetailedItemLevelInfo(link)
            local n = id(link)
            if cached[n] and ITEMS[n] then return ITEMS[n][6] end
            local w = n and n > 900000 and worn[n - 900000]
            return w and w[2]
        end
        function GetInventoryItemLink(_, slot)
            if worn[slot] then return string.format("|Hitem:%d::|h[%s]|h", 900000 + slot, worn[slot][1]) end
        end
        ItemLocation = nil
        INVTYPE_WEAPON, INVTYPE_FINGER, INVTYPE_HEAD, INVTYPE_RANGED = "One-Hand", "Finger", "Head", "Ranged"
        LOOT_ROLL_INELIGIBLE_REASON1 = "Your class may not roll need on this item."
        local tip = {}
        GameTooltip.SetText = function(_, t) tip = { tostring(t) } end
        GameTooltip.AddLine = function(_, t) table.insert(tip, tostring(t)) end
        -- (2026-11-28) where the tooltip stands: beside the window or its
        -- menu, never over it
        local function place()
            local pts = GameTooltip.points or {}
            local p = pts.TOPLEFT or pts.TOPRIGHT
            if GameTooltip.anchor ~= "ANCHOR_NONE" or not p then return "tip " .. tostring(GameTooltip.anchor) end
            local rel = p[1] == cardsF and "cards" or (R.menu and p[1] == R.menu()) and "menu"
                or (ns.side and p[1] == ns.side.panel) and "panel" or tostring(p[1])
            return string.format("tip %s of the %s x=%.0f y=%.0f", pts.TOPLEFT and "right" or "left",
                rel, p[3] or 0, p[4] or 0)
        end
        local function rollDie()
            for i, b in ipairs(L.paint) do
                if b.glyph and tostring(b.glyph.texture):match("side%-roll") then return i end
            end
        end
        local function update(dt)
            if win:IsShown() then win.scripts.OnUpdate(win, dt or 0.2) end
            if cardsF:IsShown() then cardsF.scripts.OnUpdate(cardsF, dt or 0.2) end
        end
        local function game()
            return string.format("game frames start=%s cancel=%s container start=%s cancel=%s dialog=%s",
                tostring(UIParent.gameRolls.START_LOOT_ROLL), tostring(UIParent.gameRolls.CANCEL_LOOT_ROLL),
                tostring(GroupLootContainer.rolls.START_LOOT_ROLL), tostring(GroupLootContainer.rolls.CANCEL_LOOT_ROLL),
                GroupLootFrame1:IsShown() and "shown" or "hidden")
        end
        local function y(f) return f.points.TOPLEFT and string.format("@%.0f", -f.points.TOPLEFT[4]) or "@-" end
        local function red(t) return t.textColor and t.textColor[1] > 0.75 and t.textColor[2] < 0.3 and "red" or "" end
        -- a glyph in a text, by its file's last word
        local function plain(t)
            return (tostring(t or ""):gsub("|T[^|]-([%w%-]+):%d+:%d+|t", "<%1>"):gsub("|c%x%x%x%x%x%x%x%x", "")
                :gsub("|r", ""))
        end
        -- a bar's colour: its gradient's end where it has one (the card's), else its fill
        local function barRed(t)
            local g = t.gradient and t.gradient[3]
            local c = g and { g[1], g[2] } or t.color
            return c and c[1] > 0.75 and c[2] < 0.3
        end
        -- (2026-11-28) the window's sounds, each played recorded by its name
        -- and printed under the case it played in
        local played = {}
        PlaySoundFile = function(path, channel)
            table.insert(played, tostring(path):match("([^\\/]+)%.ogg$") .. ":" .. tostring(channel))
        end
        local function rolls(tag)
            update()
            print(tag, "view " .. (win:IsShown() and "shown" or "hidden"),
                "cards " .. (cardsF:IsShown() and string.format("shown h=%.0f w=%.0f ground=%s", cardsF:GetHeight(),
                    cardsF:GetWidth(), tostring(cardsF.ink ~= nil and cardsF.ink:IsShown())) or "hidden"),
                "owed=" .. #R.owed(), "chosen=" .. #R.chosen(), "rolled=" .. table.concat(loot.rolled, ","))
            if #played > 0 then print("", "sounds", table.concat(played, ",")); played = {} end
            -- (2026-11-28) the kinds' buttons, the title line, the open menu
            for _, b in ipairs(R.cats) do
                if b:IsShown() then
                    local p = b.points.TOPLEFT
                    print("", string.format("kind@%.0f,%.0f %s", p and p[3] or 0, p and -(p[4] or 0) or 0, b.kind),
                        plain(b.word.text),
                        b.badge.n and ("owes " .. b.badge.n) or "", b.on and "on" or "", b.open and "open" or "",
                        b.any and "" or "dark", string.format("w=%.0f fill=%.2f", b:GetWidth(),
                            b.fill.color and b.fill.color[1] or -1), b.under.shown and "under" or "")
                end
            end
            -- (2026-12-11) the title line: the source's name, how long ago
            print("", "top", plain(R.top.title.text), plain(R.top.ago.text))
            local menu = R.menu()
            if menu and menu:IsShown() then
                -- (2026-12-11) outside the side panel, on the side facing the middle,
                -- its notch on that edge
                local panel = ns.side.panel
                local outside = menu.side == "left" and (menu:GetRight() or 1e9) <= (panel:GetLeft() or -1e9)
                    or menu.side == "right" and (menu:GetLeft() or -1e9) >= (panel:GetRight() or 1e9)
                local np = menu.notch.points.CENTER
                print("", "menu", plain(menu.word.text), plain(menu.note.text),
                    string.format("h=%.0f side=%s outside=%s notch=%s", menu:GetHeight(), tostring(menu.side),
                        tostring(outside), np and np[2] or "-"),
                    menu.more.shown and plain(menu.more.text) or "")
                for _, b in ipairs(R.sources) do
                    if b:IsShown() and b.id then
                        print("", "", "src " .. plain(b.text.text), plain(b.count.text),
                            b.badge.n and ("owes " .. b.badge.n) or "", plain(b.ago.text),
                            b.isLit and "lit" or "", b.decided and "x" or "x-off",
                            string.format("name=%.0f x=%dx%d", b.text:GetWidth(), b.close:GetWidth(),
                                b.close:GetHeight()))
                    end
                end
            end
            print("", "top h=" .. string.format("%.0f", R.top:GetHeight()))
            for _, c in ipairs(C.cards) do
                if c:IsShown() and c.roll then
                    local bs = {}
                    for _, b in ipairs(c.buttons) do
                        if b:IsShown() then
                            local p = b.points.BOTTOMLEFT
                            table.insert(bs, string.format("%s%s@%.0f", b.choice.word, b:IsEnabled() and "+" or "-",
                                p and p[3] or -1))
                        end
                    end
                    print("", "card" .. y(c), c.link.text, "|", c.meta.text, "|", tostring(c.way), c.up.text,
                        c.arrow:IsShown() and tostring(c.arrow.texture):match("[^\\]+$") or "-",
                        c == cardOf() and "(picked)" or "")
                    local tileTop
                    for _, b in ipairs(c.buttons) do
                        if b:IsShown() and b:GetTop() then tileTop = math.max(tileTop or -1e9, b:GetTop()) end
                    end
                    -- a text placed by its top has no height here: the name's top less
                    -- its size, the gap, the meta's size (as the game draws them)
                    local lt = c.link:GetTop()
                    local mb = lt and (lt - select(2, c.link:GetFont()) - 3 - select(2, c.meta:GetFont()))
                    local firstKey = 1e9
                    for _, b in ipairs(c.buttons) do
                        if b:IsShown() and b:GetLeft() then firstKey = math.min(firstKey, b:GetLeft()) end
                    end
                    local laneTop = c.lane:GetTop()
                    -- (2026-12-11) the clock and the keys in the lane, the lane under the meta,
                    -- the time line the plate's width
                    table.insert(bs, string.format("meta over lane=%s clock in lane=%s keys in lane=%s line=%.0f/%.0f",
                        tostring(mb ~= nil and laneTop ~= nil and mb >= laneTop),
                        tostring((c.sec:GetLeft() or 0) >= (c.lane:GetLeft() or 1e9)
                            and (c.sec:GetRight() or 1e9) <= firstKey),
                        tostring(firstKey >= (c.lane:GetLeft() or 1e9) and (tileTop or 1e9) <= (laneTop or -1e9)),
                        (c.track:GetRight() or 0) - (c.track:GetLeft() or 0), c:GetWidth()))
                    -- (2026-12-11) the meta on its own line, a long one drawn smaller; the
                    -- comparison under the icon, clear of the lane
                    table.insert(bs, string.format("meta size=%.1f w=%.0f up clear=%s",
                        select(2, c.meta:GetFont()), c.meta:GetWidth(),
                        tostring(c.up.text == "" or (c.up:GetRight() or 1e9) <= (c.lane:GetLeft() or -1e9))))
                    print("", "", table.concat(bs, " "), c.sec.text, red(c.sec),
                        string.format("bar=%.0f/%.0f", c.bar:GetWidth(), c.barW or 0), barRed(c.bar) and "red bar" or "")
                end
            end
            if C.more and C.more:IsShown() then print("", "cards more", C.more.text) end
            for _, tb in ipairs(R.tabs) do
                if tb:IsShown() and tb.item then
                    local it = tb.item
                    local p = tb.points.TOPLEFT
                    print("", string.format("tab@%.0f,%.0f", p and p[3] or 0, p and -(p[4] or 0) or 0),
                        it.roll and it.roll.name or tostring(it.link):match("%[(.-)%]") or "?",
                        it.roll and (it.chosen and "chosen" or "owed") or it.done and "decided" or "rolling",
                        tb.lit and ("pill=" .. tostring(tb.name.text) .. string.format(" w=%.0f", tb:GetWidth())
                            .. (tb.pedge:IsShown() and "" or " NOEDGE")) or "",
                        tb.bglyph:IsShown() and ("mine=" .. tostring(tb.bglyph.texture):match("[^\\]+$")
                            .. (tb.won and " won" or "")) or "",
                        tb.bar:IsShown() and string.format("bar=%.1f", tb.bar:GetWidth()) or "",
                        "icon=" .. tostring(tb.icon.texture),
                        "time=" .. tostring(tb.age.text) .. (tb.ageLate and " red" or ""))
                end
            end
            local h = R.head
            -- (2026-11-28) the rail wraps: its rows, and any item not shown
            do
                local tops, rows, off = {}, 0, 0
                for _, tb in ipairs(R.tabs) do
                    if tb.item and not tb:IsShown() then off = off + 1 end
                    local p = tb:IsShown() and tb.points.TOPLEFT
                    if p and not tops[p[4]] then tops[p[4]] = true; rows = rows + 1 end
                end
                if rows > 0 then print("", "rail", "rows=" .. rows, "off-rail=" .. off) end
                -- (2026-12-05) past two rows: the "+N" tile, or its fold
                local m = R.rail()
                if m and m:IsShown() then
                    local p = m.points.TOPLEFT
                    print("", string.format("rail tile@%.0f,%.0f", p[3], -p[4]), "count=" .. tostring(m.count.text),
                        "arrow=" .. tostring(m.arrow.texture):match("[^\\]+$"))
                end
            end
            print("", "head" .. y(h), string.format("h=%.0f", h:GetHeight()),
                R.empty:IsShown() and "empty" or "", h.drop and tostring(h.drop.itemHyperlink):match("%[(.-)%]") or "")
            -- the log: a heading per choice, then its rows: the roll as a bar
            -- (gold for the leader or winner), or what they are doing
            local drawn = {}
            for _, g in ipairs(R.heads) do
                if g:IsShown() then
                    table.insert(drawn, { at = -g.points.TOPLEFT[4], line = { "", "group" .. y(g), plain(g.text.text),
                        g.glyph:IsShown() and tostring(g.glyph.texture):match("[^\\]+$") or "-" } })
                end
            end
            for _, r in ipairs(R.rows) do
                if r:IsShown() then
                    local gr = r.bar.gradient
                    local gold = gr and gr[3] and gr[3][2] and gr[3][2] > 0.6
                    local bar = r.bar:IsShown() and string.format("bar=%.0f%s", r.bar:GetWidth(),
                        gold and "*" or "") or ("how=" .. tostring(r.how.text))
                    table.insert(drawn, { at = -r.points.TOPLEFT[4], line = { "", "row" .. y(r), r.who.text,
                        r.who.textColor and string.format("(%.2f,%.2f,%.2f)", unpack(r.who.textColor)) or "",
                        bar, r.roll.text, r.first and "first" or "", r.me:IsShown() and "me" or "",
                        string.format("a=%.1f", r:GetAlpha()) } })
                end
            end
            table.sort(drawn, function(a, b) return a.at < b.at end)
            for _, l in ipairs(drawn) do print(unpack(l.line)) end
            if R.more:IsShown() then print("", "more" .. y(R.more), R.more.text) end
            if R.foot:IsShown() then
                print("", "foot" .. y(R.foot), plain(R.foot.text.text), "|", plain(R.foot.state.text))
            end
        end
        -- a choice button on the card
        -- (2026-12-08, the user's) two taps: the first arms it (gold, its
        -- word "Confirm"), the second rolls; the first choice made shows
        -- the armed state, and an arm moving to another choice
        local armedShown
        local function choose(word)
            local card = cardOf()
            for _, b in ipairs(card and card.buttons or {}) do
                if b.choice.word == word and b:IsShown() then
                    local r = card.roll
                    b.scripts.OnClick(b)
                    if not armedShown then
                        armedShown = true
                        local other
                        for _, o in ipairs(card.buttons) do
                            if o ~= b and o:IsShown() and o:IsEnabled() then other = o; break end
                        end
                        local function glyph(t) return string.format("glyph=%.0f", t.glyph:GetWidth()) end
                        local one = string.format("%s ring=%.2f wash=%.2f still=%s", glyph(b),
                            b.ring[1].color[4] or 1, b.wash.color[4] or 1, tostring(card.roll == r))
                        local moved = "-"
                        if other then
                            other.scripts.OnClick(other)
                            moved = string.format("%s=%s %s=%s still=%s", other.choice.word, glyph(other),
                                word, glyph(b), tostring(card.roll == r))
                            b.scripts.OnClick(b)
                        end
                        print("rolls armed " .. word, one, "other tapped: " .. moved)
                    end
                    return b.scripts.OnClick(b)
                end
            end
            print("no " .. word .. " on the card")
        end
        local function hover(word)
            local card = cardOf()
            for _, b in ipairs(card and card.buttons or {}) do
                if b.choice.word == word and b:IsShown() then
                    b.scripts.OnEnter(b)
                    print("rolls tip " .. word, table.concat(tip, " / "),
                        string.format("ring=%.2f wash=%.2f", b.ring[1].color[4] or 1, b.wash.color[4] or 1))
                    b.scripts.OnLeave(b)
                    return
                end
            end
        end
        print("rolls at load", game())
        rolls("rolls at load")
        -- shown by hand: the latest item's log, nothing owed
        click(L, rollDie())
        column(L)
        rolls("rolls opened by hand")
        -- (2026-11-28) a kind with no source is dark: its button opens nothing
        for _, c in ipairs(R.cats) do
            if c:IsShown() and not c.any then
                c.scripts.OnClick(c)
                print("rolls a dark kind clicked", c.kind, R.menu() and R.menu():IsShown() and "open" or "shut",
                    c.open and "button open" or "button shut", c.under.shown and "underlined" or "")
            end
        end
        -- every decided boss cleared, nothing rolling: no cleared drop comes
        -- back to the log; then the clears undone for the cases below
        for _ = 1, 40 do
            local x
            for _, c in ipairs(R.cats) do
                if not x and c:IsShown() and c.any then
                    R.Menu(c.kind)
                    for _, b in ipairs(R.sources) do if b:IsShown() and b.decided then x = b; break end end
                end
            end
            if not x then break end
            x.close.scripts.OnClick(x.close)
        end
        R.Menu(nil)
        rolls("rolls opened by hand, every boss cleared")
        for k in pairs(R.cleared) do R.cleared[k] = nil end
        ns.rolls.Redraw()
        click(L, rollDie())
        column(L)
        -- a boss's item to roll on: the box pops up on a card (need / greed /
        -- pass; no transmog, no disenchant), its level not cached yet; the
        -- history has it rolling: a need, a greed, one not chosen, one
        -- passed, Alfa leading, you still choosing
        local t0 = now
        table.insert(loot.encounters, { encounterID = 603, encounterName = "Supremus", startTime = 900 })
        fire("ENCOUNTER_END", 603, "Supremus", 14, 25, 1)
        local blade = itemLink(30002, "Supremus Blade", 4)
        loot.rolls[11] = { link = blade, left = 30000,
            info = { "iconBlade", "Supremus Blade", 1, 4, true, true, true, false, nil, nil, nil, nil, false } }
        loot.drops[603] = { { lootListKey = 1, itemHyperlink = blade,
            startTime = t0, duration = 30, allPassed = false, currentLeader = { playerName = "Alfa-Realm" },
            rollInfos = {
                { playerName = "Bravo-Realm", playerClass = "PRIEST", state = 3, roll = 40 },
                { playerName = "Delta-Realm", playerClass = "MAGE", state = 5 },
                { playerName = "Charlie-Realm", playerClass = "ROGUE", state = 4 },
                { playerName = "Alfa-Realm", playerClass = "WARRIOR", state = 0, roll = 87 },
                { playerName = "Golf-Realm", playerClass = "HUNTER", state = 3, roll = 95 },
                { playerName = "Ahrymx", playerClass = "PALADIN", state = 4, isSelf = true },
            } } }
        fire("LOOT_HISTORY_UPDATE_ENCOUNTER", 603)
        fire("START_LOOT_ROLL", 11, 30000)
        column(L)
        rolls("rolls a roll owed, its level not cached")
        -- (2026-12-11) its card's key: the Loot tab's Rolls view on its item, the die lit
        do
            local k = C.cards[1].key
            tip = {}
            k.scripts.OnEnter(k)
            print("rolls the card's key tip", table.concat(tip, " / "), place())
            k.scripts.OnLeave(k)
            k.scripts.OnClick(k)
            column(L)
            print("rolls the card's key clicked", "view " .. (win:IsShown() and "shown" or "hidden"),
                "loot current=" .. tostring(ns.side.IsCurrent(L)), "rolls=" .. tostring(L.rolls),
                "viewed=" .. tostring(R.pick()), "shown by RollsShown=" .. tostring(ns.RollsShown()))
        end
        -- a client without the loot history: tabs for the rolls owed, no log,
        -- and no "No rolls yet." over the tabs
        ns.rolls.GAME.history = false
        ns.rolls.Redraw()
        rolls("rolls a roll owed, no loot history")
        ns.rolls.GAME.history = true
        ns.rolls.Redraw()
        -- its level arrives: 489 against the 476 sword in the main hand (the
        -- empty off hand passed over)
        cached[30002], cached[30003], cached[30005], cached[30004], cached[30007] = true, true, true, true, true
        fire("GET_ITEM_INFO_RECEIVED", 30002)
        rolls("rolls its level arrived")
        -- a second at once: transmog and disenchant offered, need refused
        -- for a reason the game names; two chips, the blade's ringed. The
        -- ring against the lower of two worn: the same
        local signet = itemLink(30003, "Ashtongue Signet", 3)
        loot.rolls[12] = { link = signet, left = 20000,
            info = { "iconSignet", "Ashtongue Signet", 1, 3, false, false, true, true, 1, nil, nil, nil, true } }
        fire("START_LOOT_ROLL", 12, 20000)
        loot.rolls[11].left = 15000
        now = now + 15
        rolls("rolls two owed, 15s on")
        -- its chip brings the signet to the card; the refused need says why
        if R.tabs[2] then R.tabs[2].scripts.OnClick(R.tabs[2]) else print("rolls no second tab") end
        rolls("rolls the signet's chip clicked")
        hover("Need")
        hover("Greed")
        -- one ring slot empty: a ring fills it
        local ring = worn[12]
        worn[12] = nil
        R.Redraw()
        print("rolls a ring slot empty", cardOf().way, cardOf().up.text)
        worn[12] = ring
        -- the blade's chip back; greed on it: a stamp, the card the signet's
        R.tabs[1].scripts.OnClick(R.tabs[1])
        choose("Greed")
        -- the history's timer in milliseconds, as the client may give it
        loot.drops[603][1].startTime, loot.drops[603][1].duration = now * 1000, 12000
        fire("LOOT_HISTORY_UPDATE_DROP", 603, 1)
        rolls("rolls greed on the blade, a timer in ms")
        -- the signet passed by its button: no stamp for a pass
        choose("Pass")
        rolls("rolls passed the signet")
        -- the blade won, its roll over (no time left): the stamp goes; the
        -- box lingers, its rule running out, then goes
        local d1 = loot.drops[603][1]
        d1.winner = { playerName = "Alfa-Realm", playerClass = "WARRIOR", state = 0, roll = 87 }
        d1.rollInfos[4].isWinner = true
        d1.rollInfos[6].state, d1.rollInfos[6].roll = 3, 12
        loot.rolls[11].left = 0
        fire("LOOT_HISTORY_UPDATE_DROP", 603, 1)
        rolls("rolls the blade won")
        -- (2026-12-11) nothing owed: the cards hide; the view stays as the die left it
        print("rolls nothing owed", "cards " .. (cardsF:IsShown() and "shown" or "hidden"),
            "view " .. (win:IsShown() and "shown" or "hidden"))
        -- (2026-12-11, the user's) the ledger's fold removed: the head folds nothing
        R.head.scripts.OnClick(R.head, "LeftButton")
        print("rolls head clicked", "fold gone=" .. tostring(R.foot.fold == nil))
        -- (2026-12-11) the die again: back to the loot log
        click(L, rollDie())
        print("rolls the die again: the log", win:IsShown() and "shown" or "hidden", "rolls=" .. tostring(L.rolls))
        column(L)
        -- and once more: everyone's rolls for the cases below
        click(L, rollDie())
        -- (2026-11-28) both sounds ticked off: a roll pops the window up
        -- with its time already short, and nothing plays
        ns.SetOption("rollsSoundOpen", false)
        ns.SetOption("rollsSoundLate", false)
        loot.rolls[14] = { link = blade, left = 8000,
            info = { "iconBlade", "Supremus Blade", 1, 4, true, true, true, false, nil, nil, nil, nil, false } }
        fire("START_LOOT_ROLL", 14, 30000)
        rolls("rolls popped, 8s left, both sounds off: silent")
        loot.rolls[14] = nil
        fire("CANCEL_LOOT_ROLL", 14)
        ns.SetOption("rollsSoundOpen", true)
        ns.SetOption("rollsSoundLate", true)
        -- (2026-11-29, the user's) the sounds' channel: Master by default,
        -- the option's choice otherwise
        print("rolls sound channel", tostring(ns.db.rollsSoundChannel))
        ns.SetOption("rollsSoundChannel", "SFX")
        loot.rolls[14] = { link = blade, left = 8000,
            info = { "iconBlade", "Supremus Blade", 1, 4, true, true, true, false, nil, nil, nil, nil, false } }
        fire("START_LOOT_ROLL", 14, 30000)
        rolls("rolls popped, 8s left, on the SFX channel")
        loot.rolls[14] = nil
        fire("CANCEL_LOOT_ROLL", 14)
        ns.SetOption("rollsSoundChannel", "Master")
        -- a greed-only roll, no reason given: need greyed, the game's
        -- sentence missing, ours; 8 s left: red. Cancelled by the game: gone
        loot.rolls[13] = { link = blade, left = 8000,
            info = { "iconBlade", "Supremus Blade", 1, 4, true, false, true, false, nil, nil, nil, nil, false } }
        fire("START_LOOT_ROLL", 13, 30000)
        rolls("rolls a greed-only roll, 8s left")
        hover("Need")
        fire("CANCEL_LOOT_ROLL", 13)
        rolls("rolls cancelled")
        -- two drops rolling at once: the log follows the one last updated
        table.insert(loot.drops[603], { lootListKey = 2, itemHyperlink = signet, startTime = now, duration = 20,
            allPassed = false, currentLeader = { playerName = "Bravo-Realm" }, rollInfos = {
                { playerName = "Kilo-Realm", playerClass = "MAGE", state = 0, roll = 30 },
                { playerName = "Bravo-Realm", playerClass = "PRIEST", state = 0, roll = secret() },
                { playerName = "Echo-Realm", playerClass = "DRUID", state = 4 },
                { playerName = "Foxtrot-Realm", playerClass = "HUNTER", state = secret() } } })
        table.insert(loot.drops[603], { lootListKey = 3, itemHyperlink = itemLink(30004, "Felsteel Bar", 2),
            startTime = now, duration = 20, allPassed = false,
            rollInfos = { { playerName = "Echo-Realm", playerClass = "DRUID", state = 3, roll = 7 } } })
        fire("LOOT_HISTORY_UPDATE_DROP", 603, 3)
        rolls("rolls two rolling, the bar updated")
        -- (2026-11-22) a drop still rolling is not cleared by a right-click
        do
            local n = 0
            for _, tb in ipairs(R.tabs) do
                if tb:IsShown() and tb.item and not tb.item.roll and not tb.item.done then
                    n = n + 1
                    tb.scripts.OnClick(tb, "RightButton")
                end
            end
            local keys = {}
            for k in pairs(R.cleared) do keys[#keys + 1] = k end
            print("rolls rolling tabs right-clicked", n, "cleared=" .. table.concat(keys, ","))
        end
        -- a secret roll and choice in the log, counted apart in the tally;
        -- the leader's roll secret, still above a need of 30
        fire("LOOT_HISTORY_UPDATE_DROP", 603, 2)
        rolls("rolls secrets in the log")
        -- greed on the signet: its stamp keeps the log on it, whatever drop
        -- was updated last; the game ends its roll: the stamp goes. All
        -- rolls cancelled: the stamps go too
        fire("START_LOOT_ROLL", 12, 20000)
        choose("Greed")
        fire("LOOT_HISTORY_UPDATE_DROP", 603, 3)
        rolls("rolls a stamp keeps the log")
        fire("CANCEL_LOOT_ROLL", 12)
        rolls("rolls the signet's roll ended")
        fire("START_LOOT_ROLL", 12, 20000)
        choose("Greed")
        fire("CANCEL_ALL_LOOT_ROLLS")
        print("rolls all cancelled", "owed=" .. #R.owed(), "chosen=" .. #R.chosen())
        cardsF:Hide()
        -- a raid's boss: a helm under what you wear and a bar not worn at
        -- all; twelve members: under the card the list stops at nine
        table.insert(loot.encounters, { encounterID = 604, encounterName = "Illidan Stormrage", startTime = 950 })
        local helm, bar = itemLink(30005, "Crown of the Shadow Council", 4), itemLink(30004, "Felsteel Bar", 2)
        local many = {}
        for i = 1, 12 do
            table.insert(many, { playerName = "Raider" .. i .. "-Realm", playerClass = "WARRIOR",
                state = i <= 3 and 0 or 4, roll = i <= 3 and 50 + i or nil })
        end
        loot.drops[604] = { { lootListKey = 1, itemHyperlink = helm, startTime = now, duration = 30,
            allPassed = false, rollInfos = many } }
        loot.rolls[14] = { link = helm, left = 30000,
            info = { "iconHelm", "Crown of the Shadow Council", 1, 4, true, true, true, false, nil, nil, nil, nil,
                false } }
        loot.rolls[15] = { link = bar, left = 30000,
            info = { "iconBar", "Felsteel Bar", 1, 2, false, true, true, true, nil, nil, nil, nil, false } }
        fire("LOOT_HISTORY_UPDATE_ENCOUNTER", 604)
        fire("START_LOOT_ROLL", 14, 30000)
        fire("START_LOOT_ROLL", 15, 30000)
        rolls("rolls a raid: a helm under yours, twelve members")
        rolls("rolls the bar's card: not worn")
        -- a bow against the ranged slot, not the main hand
        local bow = itemLink(30007, "Bow of the Black Temple", 4)
        loot.rolls[16] = { link = bow, left = 30000,
            info = { "iconBow", "Bow of the Black Temple", 1, 4, true, true, true, false, nil, nil, nil, nil, false } }
        fire("START_LOOT_ROLL", 16, 30000)
        local bowCard = C.cards[3]
        print("rolls a bow", bowCard.meta.text, bowCard.way, bowCard.up.text)
        fire("CANCEL_ALL_LOOT_ROLLS")
        loot.rolls[14], loot.rolls[15], loot.rolls[16] = nil, nil, nil
        -- no card: the raid's whole list
        fire("LOOT_HISTORY_UPDATE_DROP", 604, 1)
        rolls("rolls the raid's log, no card")
        loot.drops[604] = nil
        table.remove(loot.encounters)
        cardsF:Hide()
        -- opened in combat; dragged by its title band: its place kept
        inCombat = true
        fire("START_LOOT_ROLL", 12, 20000)
        rolls("rolls popped in combat: the owed signet logged, not the bar")
        inCombat = false
        harnessDropAt = { "TOPLEFT", "TOPLEFT", 300, -200 }
        -- (2026-12-04, the user's: a drag "will jump the window to the
        -- opposite side") where it was let go, it stays: its edges as
        -- dropped, and after the place is kept and laid again
        do
            local screenWas = UIParent.fixed
            UIParent.fixed = { 0, 0, 1920, 1080 }       -- (a screen of the game's: the edges meant)
            local function edges() return string.format("%.1f,%.1f", cardsF:GetLeft() or -1, cardsF:GetTop() or -1) end
            cardsF.scripts.OnDragStart(cardsF)
            local stop = cardsF.StopMovingOrSizing
            local dropped
            cardsF.StopMovingOrSizing = function(self) stop(self); dropped = edges() end
            cardsF.scripts.OnDragStop(cardsF)
            cardsF.StopMovingOrSizing = stop
            print("rolls dropped, stays", "let go at " .. tostring(dropped), "kept at " .. edges())
            -- a stop with no drag (another region's), and a drag whose stop
            -- never came: the button up ends it where it is
            cardsF.scripts.OnDragStop(cardsF)
            print("rolls a stray stop", "at " .. edges())
            cardsF.scripts.OnDragStart(cardsF)
            harnessButtonsDown.LeftButton = nil
            cardsF.scripts.OnUpdate(cardsF, 0.01)
            print("rolls a stop lost, the button up", "moving=" .. tostring(cardsF.isMoving == true), "at " .. edges())
            UIParent.fixed = screenWas
        end
        cardsF.scripts.OnDragStart(cardsF)
        cardsF.scripts.OnDragStop(cardsF)
        local at = ns.db.rollsPlace
        print("rolls dragged", type(at) == "table" and string.format("%s %s %s %s", tostring(at.point),
            tostring(at.relative), tostring(at.x), tostring(at.y)) or tostring(at))
        -- the option off: the game's frames back, ours shut and deaf
        page.settings.rollFrame:Set(false)
        print("rolls option off", cardsF:IsShown() and "shown" or "hidden", game(), "chosen=" .. #R.chosen())
        fire("START_LOOT_ROLL", 12, 20000)
        print("rolls option off, a roll", cardsF:IsShown() and "shown" or "hidden", "owed=" .. #R.owed())
        GroupLootFrame1:Show()
        print("rolls option off, the game's dialog", game())
        page.settings.rollFrame:Set(true)
        print("rolls option on", game())
        GroupLootFrame1:Show()
        print("rolls option on, the game's dialog shown anyway", game())
        loot.rolls = {}
        -- the window's scale and its text size: the place kept in the
        -- screen's units, so a drag at another scale stays put
        do
            local function size(fs) return string.format("%.1f", select(2, fs:GetFont())) end
            local function look(tag)
                local at = {}
                for name, p in pairs(cardsF.points) do
                    table.insert(at, string.format("%s>%s %.1f,%.1f", name, tostring(p[2]), p[3] or 0, p[4] or 0))
                end
                table.sort(at)
                print(tag, string.format("scale=%.2f", cardsF:GetScale()), table.concat(at, " "),
                    "title=" .. size(R.top.title), "card link=" .. size(C.cards[1].link), "foot=" .. size(R.foot.state),
                    "row=" .. (R.rows[1] and size(R.rows[1].who) or "-"), "empty=" .. size(R.empty))
            end
            local place = ns.db.rollsPlace
            look("rolls look at 100%")
            ns.SetOption("rollsTextSize", 1.45)
            look("rolls text larger")
            ns.SetOption("rollsScale", 1.25)
            look("rolls scale 125%")
            harnessDropAt = { "BOTTOM", "BOTTOM", 40, 200 }
            cardsF.scripts.OnDragStart(cardsF)
            cardsF.scripts.OnDragStop(cardsF)
            local at = ns.db.rollsPlace
            print("rolls dragged at 125%", string.format("%s %.1f,%.1f", at.point, at.x, at.y))
            look("rolls dragged at 125%")
            ns.SetOption("rollsScale", 1)
            look("rolls back to 100%: the place in screen units")
            ns.SetOption("rollsTextSize", 1.15)
            look("rolls text normal")
            ns.SetOption("rollsPlace", false)
            ns.SetOption("rollsScale", 1.25)
            look("rolls never dragged, at 125%: its top 640 above the bottom on screen")
            ns.SetOption("rollsScale", 1)
            -- (2026-12-08, the user's) its top stays as it grows: it reaches
            -- down; a place kept by its middle (before) becomes its top's
            local F = cardsF
            ns.SetOption("rollsPlace", { point = "CENTER", relative = "BOTTOMLEFT", x = 500, y = 600 })
            ns.SetOption("rollsScale", 1.25)            -- (placed again, as at a load)
            ns.SetOption("rollsScale", 1)
            local was = ns.db.rollsPlace
            local h, k = F:GetHeight(), F:GetEffectiveScale() / UIParent:GetEffectiveScale()
            print("rolls old middle place", string.format("%s y=%.1f (middle 600 + half of %.0f at %.2f)",
                tostring(was.point), was.y, h, k))
            local top0, bottom0 = F:GetTop(), F:GetBottom()
            F:SetHeight(h + 200)
            print("rolls grown 200", string.format("top %.1f -> %.1f, bottom %.1f -> %.1f",
                top0, F:GetTop(), bottom0, F:GetBottom()))
            F:SetHeight(h)
            ns.SetOption("rollsPlace", place)
        end
        -- Simulate rolls (strips/rolls_sim.lua): items drop on their own,
        -- the group answers one by one, the choices made go nowhere
        do
            local Sim = ns.rollsSim
            local clock = now          -- put back after: later passes read the time
            local spb = ns.simButtons
            cardsF:Hide()
            local function press(id) spb[id].scripts.OnClick(spb[id]) end
            local function tick(sec)
                for _ = 1, math.floor(sec / 0.1 + 0.5) do now = now + 0.1; Sim.Tick() end
            end
            local function simState(tag)
                local p = Sim.panel()
                local list = {}
                for i = -1, -4, -1 do
                    local r = Sim.rolls()[i]
                    if r then
                        local d = r.drop
                        local n = 0
                        for _, m in ipairs(d.rollInfos) do if m.state ~= 4 then n = n + 1 end end
                        table.insert(list, string.format("%d:%s %d/%d%s", i, r.item.name, n, #d.rollInfos,
                            d.winner and (" won by " .. tostring(d.winner.playerName)) or d.allPassed and " all passed"
                            or ""))
                    end
                end
                print(tag, "panel=" .. tostring(p and p:IsShown()), "sim=" .. tostring(ns.db.simRolls),
                    table.concat(list, "; "))
            end
            ns.SetOption("simRolls", true)
            simState("rolls sim on")
            rolls("rolls sim on: two items owed")
            tick(2)
            rolls("rolls sim two seconds on: the group answering")
            choose("Need")
            rolls("rolls sim needed the first")
            print("rolls sim sent to the game", "rolled=" .. table.concat(loot.rolled, ","))
            tick(4)
            simState("rolls sim all answered")
            rolls("rolls sim the first decided")
            -- the panel: more items, a refused need, transmog, a raid
            press("rolls.count.more")
            press("rolls.refused")
            press("rolls.mog")
            simState("rolls sim three items, need refused, transmog")
            rolls("rolls sim three items, need refused, transmog")
            hover("Need")
            press("rolls.raid")
            tick(8)
            rolls("rolls sim a raid, eight seconds on")
            -- (2026-11-28) the clock: silent until 20 s are left, then a tick
            -- each new second (a second already ticked ticks no more)
            do
                tick(31)
                rolls("rolls sim 21 s left: no tick yet")
                for k = 1, 3 do
                    tick(1)
                    rolls("rolls sim " .. (21 - k) .. " s left")
                end
                tick(0.4)
                rolls("rolls sim the same second: no tick")
            end
            -- a real roll meanwhile: the game's, kept when the simulation ends
            loot.rolls[11] = { link = blade, left = 30000,
                info = { "iconBlade", "Supremus Blade", 1, 4, true, true, true, false, nil, nil, nil, nil, false } }
            fire("START_LOOT_ROLL", 11, 30000)
            print("rolls sim a real roll too", "owed=" .. #R.owed())
            -- the time runs out: unanswered ones pass, you among them
            tick(61)
            simState("rolls sim timed out")
            rolls("rolls sim timed out")
            press("rolls.again")
            simState("rolls sim new rolls")
            -- the history: a boss a deal, the decided ones kept as title
            -- tabs, five at most, each with a cross; the tabs wrap when full
            press("rolls.count.more")
            tick(61)
            press("rolls.again")
            tick(61)
            press("rolls.again")
            rolls("rolls sim four owed, the bosses kept, elites and trash from the start")
            -- (2026-11-28) the rail has no chevrons: more items than a row
            -- holds wrap onto a second, every one shown
            for k = 1, 5 do
                local id = 40 + k
                loot.rolls[id] = { link = "|cffa335ee|Hitem:3101" .. k .. "::|h[Wrap Relic " .. k .. "]|h|r", left = 30000,
                    info = { "iconRelic" .. k, "Wrap Relic " .. k, 1, 4, true, true, true, false,
                        nil, nil, nil, nil, false } }
                fire("START_LOOT_ROLL", id, 30000)
            end
            rolls("rolls sim five real rolls more: the rail wraps")
            for k = 1, 5 do
                loot.rolls[40 + k] = nil
                fire("CANCEL_LOOT_ROLL", 40 + k)
            end
            rolls("rolls sim the five taken back: one row again")
            -- (2026-12-05, the user's: "two rows max before a chevron appears
            -- to show everything") twenty more: two rows, then "+N"; it opens
            -- them all, and folds them again
            for k = 1, 20 do
                local id = 60 + k
                loot.rolls[id] = { link = "|cff1eff00|Hitem:3201" .. k .. "::|h[Heap Ring " .. k .. "]|h|r", left = 30000,
                    info = { "iconRing" .. k, "Heap Ring " .. k, 1, 2, true, true, true, false,
                        nil, nil, nil, nil, false } }
                fire("START_LOOT_ROLL", id, 30000)
            end
            rolls("rolls sim twenty more: two rows and the tile")
            R.rail().scripts.OnClick(R.rail())
            rolls("rolls sim the tile clicked: all of them")
            R.rail().scripts.OnClick(R.rail())
            rolls("rolls sim folded again")
            for k = 1, 20 do
                loot.rolls[60 + k] = nil
                fire("CANCEL_LOOT_ROLL", 60 + k)
            end
            rolls("rolls sim the twenty taken back: no tile")
            -- (2026-11-28) a kind's button opens its menu; again shuts it;
            -- another kind's swaps it; a dark (empty) kind opens nothing
            do
                local cat = {}
                for _, c in ipairs(R.cats) do cat[c.kind] = c end
                cat.boss.scripts.OnClick(cat.boss)
                rolls("rolls sim Bosses clicked: its menu")
                cat.elite.scripts.OnClick(cat.elite)
                rolls("rolls sim Elites clicked: its menu instead")
                cat.elite.scripts.OnClick(cat.elite)
                print("rolls sim Elites again", R.menu():IsShown() and "open" or "shut")
                cat.misc.scripts.OnClick(cat.misc)
                -- a live source's cross does nothing: the boss menu's first row
                cat.boss.scripts.OnClick(cat.boss)
                local live
                for _, b in ipairs(R.sources) do if b:IsShown() and not b.decided then live = b; break end end
                if live then
                    tip = {}
                    live.close.scripts.OnEnter(live.close)
                    print("rolls sim a live source's cross", table.concat(tip, " / "), place())
                    live.close.scripts.OnClick(live.close)
                    print("rolls sim the live cross clicked", R.cleared[tostring(live.id)] and "cleared" or "kept")
                else
                    print("rolls sim no live source")
                end
                R.Menu(nil)
            end
            -- (2026-12-08, the user's) a kind of one source shows it at a
            -- press (again: its menu); the title band's chevrons and the
            -- wheel step through the sources, oldest to newest; the window
            -- glows in the card's quality while a roll is owed; idle with
            -- Close when decided off, it fades, the pointer bringing it back
            do
                local counts = {}
                for _, c in ipairs(R.cats) do
                    R.Menu(c.kind)
                    local n = 0
                    for _, b in ipairs(R.sources) do if b:IsShown() and b.id then n = n + 1 end end
                    counts[#counts + 1] = c.kind .. "=" .. n
                    R.Menu(nil)
                    if n == 1 and not R.oneDone then
                        R.oneDone = true
                        local was = R.shownId()
                        c.scripts.OnClick(c)
                        local after = R.shownId()
                        local menuShut = not (R.menu() and R.menu():IsShown())
                        c.scripts.OnClick(c)
                        print("rolls one press " .. c.kind, "shown " .. tostring(was) .. " -> " .. tostring(after),
                            "menu shut=" .. tostring(menuShut),
                            "again: menu " .. tostring(R.menu() and R.menu():IsShown()))
                        R.Menu(nil)
                    end
                end
                print("rolls sources by kind", table.concat(counts, " "), "one press tried=" .. tostring(R.oneDone))
                -- none of one: Elites' decided source cleared leaves one
                if not R.oneDone then
                    local cat
                    for _, c in ipairs(R.cats) do if c.kind == "elite" then cat = c end end
                    R.Menu("elite")
                    local gone
                    for _, b in ipairs(R.sources) do
                        if b:IsShown() and b.id and b.decided and not gone then gone = b.id end
                    end
                    R.Menu(nil)
                    if gone then
                        R.cleared[tostring(gone)] = true
                        R.Draw()
                        local was = R.shownId()
                        cat.scripts.OnClick(cat)
                        local after = R.shownId()
                        local menuShut = not (R.menu() and R.menu():IsShown())
                        cat.scripts.OnClick(cat)
                        print("rolls one press elite", "shown " .. tostring(was) .. " -> " .. tostring(after),
                            "menu shut=" .. tostring(menuShut),
                            "again: menu " .. tostring(R.menu() and R.menu():IsShown()))
                        R.Menu(nil)
                        R.cleared[tostring(gone)] = nil
                        R.Draw()
                    else
                        print("rolls one press", "no decided elite to clear")
                    end
                end
                local prev, next = R.steps()
                local function st() return string.format("shown=%s prev=%s next=%s", tostring(R.shownId()),
                    tostring(prev and prev:IsShown() and prev.on), tostring(next and next:IsShown() and next.on)) end
                if prev then
                    local seen = { st() }
                    prev.scripts.OnClick(prev); seen[#seen + 1] = "prev: " .. st()
                    prev.scripts.OnClick(prev); seen[#seen + 1] = "prev: " .. st()
                    next.scripts.OnClick(next); seen[#seen + 1] = "next: " .. st()
                    local band = R.steps and prev:GetParent()
                    band.scripts.OnMouseWheel(band, -1); seen[#seen + 1] = "wheel down: " .. st()
                    band.scripts.OnMouseWheel(band, 1); seen[#seen + 1] = "wheel up: " .. st()
                    print("rolls steps", table.concat(seen, " | "))
                else
                    print("rolls steps", "none")
                end
                local glow, on, q = C.glow()
                local f = cardsF
                local a0 = glow and glow[1]:GetAlpha() or -1
                f.scripts.OnUpdate(f, 0.4)
                print("rolls glow", "on=" .. tostring(on), "quality=" .. tostring(q), "pieces=" .. tostring(glow and #glow),
                    "shown=" .. tostring(glow and glow[1]:IsShown()), string.format("breath %.2f -> %.2f", a0,
                        glow and glow[1]:GetAlpha() or -1), "cards=" .. tostring(cardsF:IsShown()))
            end
            local function tabOf(kind, n)
                local k = 0
                for _, tb in ipairs(R.tabs) do
                    local it = tb.item -- on the rail or scrolled off it
                    if it and ((kind == "decided" and it.done) or (kind == "owed" and it.roll and not it.chosen)) then
                        k = k + 1
                        if k == n then return tb end
                    end
                end
            end
            local function srcOf(n)
                local k = 0
                R.Menu("boss")
                for _, b in ipairs(R.sources) do
                    if b:IsShown() and b.id and b.decided then
                        k = k + 1
                        if k == n then return b end
                    end
                end
            end
            -- (a missing tab is said, not crashed on: a mutant must show)
            local function click(b, what)
                if b then b.scripts.OnClick(b) else print("rolls sim no " .. what) end
                return b
            end
            local sb = click(srcOf(2), "second decided boss")
            rolls("rolls sim the second decided boss clicked: its items, its last listed")
            click(tabOf("decided", 2), "second decided item")
            rolls("rolls sim its second item clicked: its rolls listed")
            -- (2026-11-22) the card's icon, an owed tab, a decided tab and
            -- the log's head: Shift links the item, Ctrl tries it on; a
            -- plain click does what it did (the card's icon nothing, a tab
            -- lists, the head folds), and is put back after
            do
                local card = cardOf()
                harnessItemClicks("rolls card icon", function(b) card.hit.scripts.OnMouseUp(card.hit, b) end)
                -- a right click is not an item's, Ctrl held or not
                harnessItemClicks("rolls card icon, right button",
                    function() card.hit.scripts.OnMouseUp(card.hit, "RightButton") end)
                local pickWas = card.roll and card.roll.id
                local ot = tabOf("owed", 1)
                harnessItemClicks("rolls owed tab", function(b) ot.scripts.OnClick(ot, b) end,
                    function() return "viewed=" .. tostring(R.pick()) end)
                local dt = tabOf("decided", 1)
                harnessItemClicks("rolls decided tab", function(b) dt.scripts.OnClick(dt, b) end,
                    function() return dt.lit and "listed" or nil end,
                    function() click(tabOf("decided", 2), "second decided item") end)
                local h = R.head
                harnessItemClicks("rolls log head", function(b) h.scripts.OnClick(h, b) end,
                    function() return nil end,
                    function() ns.rolls.Draw() end)
                if pickWas then
                    for _, tb in ipairs(R.tabs) do
                        if tb:IsShown() and tb.item and tb.item.roll and tb.item.roll.id == pickWas then click(tb, "first owed") end
                    end
                end
                click(tabOf("decided", 2), "second decided item, back")
            end
            -- (2026-11-22) right-click: a decided item tab cleared (its tip
            -- says so; the one listed goes, the log moves on); an owed one
            -- stays; every one of a boss's items cleared, the boss goes too.
            -- The clears undone after, for the cases below
            do
                local was = {}
                for k, v in pairs(R.cleared) do was[k] = v end
                local function right(b, what)
                    if b then b.scripts.OnClick(b, "RightButton") else print("rolls sim no " .. what) end
                end
                local function tipOf(b, what)
                    if not b then print("rolls sim no " .. what) return end
                    tip = {}
                    b.scripts.OnEnter(b)
                    print("rolls sim tip " .. what, table.concat(tip, " / "), place(),
                        "clicks=" .. table.concat(b.clicks or {}, ","))
                    b.scripts.OnLeave(b)
                end
                tipOf(tabOf("decided", 2), "decided tab")
                tipOf(tabOf("owed", 1), "owed tab")
                -- (2026-11-28) every tooltip of the window stands outside
                -- it, towards the screen's middle, whichever half it is in;
                -- the menu's at the menu's left; with the menu open, the
                -- window's left ones past the menu
                do
                    local was = { cardsF:GetPoint(1) }
                    harnessBeside("rolls card tooltips, the cards left", cardsF)
                    cardsF:ClearAllPoints()
                    cardsF:SetPoint("RIGHT", UIParent, "RIGHT", -40, 0)
                    harnessBeside("rolls card tooltips, the cards right", cardsF)
                    R.Menu("boss")
                    harnessBeside("rolls menu tooltips", R.menu())
                    R.Menu(nil)
                    cardsF:ClearAllPoints()
                    cardsF:SetPoint(unpack(was))
                    ns.rolls.Redraw()
                end
                right(tabOf("decided", 2), "second decided item")
                rolls("rolls sim the second decided item right-clicked: gone, the log on another")
                local lastTab
                for k = 1, 10 do lastTab = tabOf("decided", k) or lastTab end
                click(lastTab, "last decided item")
                right(lastTab, "last decided item")
                rolls("rolls sim the last decided item right-clicked while listed: the log not back on it")
                right(tabOf("owed", 1), "owed tab")
                rolls("rolls sim an owed tab right-clicked: it stays")
                for _ = 1, 10 do
                    local tb = tabOf("decided", 1)
                    if not tb then break end
                    right(tb, "decided item")
                end
                rolls("rolls sim every item of the boss right-clicked: the boss gone too")
                for k in pairs(R.cleared) do R.cleared[k] = nil end
                for k, v in pairs(was) do R.cleared[k] = v end
                ns.rolls.Redraw()
                sb = click(srcOf(2), "second decided boss again")
                click(tabOf("decided", 2), "second decided item again")
            end
            if sb then click(sb.close, "cross") end
            rolls("rolls sim the boss's cross: cleared, the newest boss back, an older one in")
            -- an old boss up when new rolls come: theirs comes up instead
            click(srcOf(3), "third decided boss")
            press("rolls.again")
            rolls("rolls sim new rolls over an old boss: the new boss up")
            click(tabOf("owed", 3), "third owed tab")
            rolls("rolls sim the third owed tab: on the card")
            -- the card's item needed: its tab listed, the foot's clock runs
            -- with the time, no redraw between
            choose("Need")
            local ch
            for _, b in ipairs(R.tabs) do if b.item and b.item.chosen then ch = b end end
            click(ch, "chosen tab")
            rolls("rolls sim a needed item's tab: its log, the clock in the foot")
            now = now + 7
            win.scripts.OnUpdate(win, 0.2)
            print("rolls sim 7s on, no redraw: foot", plain(R.foot.state.text))
            press("rolls.count.less")
            press("rolls.end")
            simState("rolls sim ended")
            local ids = {}
            for _, r in ipairs(R.owed()) do table.insert(ids, r.id) end
            print("rolls sim ended: owed", table.concat(ids, ","), win:IsShown() and "shown" or "hidden")
            -- off with the Roll window
            ns.SetOption("simRolls", true)
            page.settings.rollFrame:Set(false)
            simState("rolls sim, roll window off")
            page.settings.rollFrame:Set(true)
            simState("rolls sim, roll window back")
            ns.SetOption("simRolls", false)
            print("rolls sim ended, nothing real owed", win:IsShown() and "shown" or "hidden", "owed=" .. #R.owed())
            cardsF:Hide()
            now = clock
        end
        C_Item.GetItemInfoInstant, GetDetailedItemLevelInfo, GetInventoryItemLink, ItemLocation,
            C_Item.GetCurrentItemLevel, GameTooltip.SetText, GameTooltip.AddLine, INVTYPE_WEAPON, INVTYPE_FINGER,
            INVTYPE_HEAD, LOOT_ROLL_INELIGIBLE_REASON1, INVTYPE_RANGED = unpack(was, 1, 12)
    end

    -- --------------------------------------------------------- meter
    local M = views.meter
    if not M.body then
        print("meter none")
    else
        local function meterState(tag)
            print(tag)
            for _, list in ipairs({ M.body.all_[1], M.body.all_[2] }) do
                if list.shown then
                    local head
                    for _, c in ipairs(list.all_) do if c.kind == "Button" then head = c end end
                    local l, _, r = rect(list)
                    local title, when
                    for _, fs in ipairs(head.all_) do
                        if fs.kind == "FontString" then
                            if not title then title = fs elseif not when then when = fs end
                        end
                    end
                    print("", string.format("list %.0f-%.0f", l, r), title.text, when.text)
                    for _, row in ipairs(list.all_) do
                        if row.bar and row.shown then
                            -- (2026-12-01) a row: its bar, the share, the "?" of no class, its height
                            local bar = row.bar
                            local _, t = rect(row)
                            print("", string.format("bar@%.0f h=%.0f", t, row.h or 0), tostring(row.label.text),
                                tostring(row.amount.text), tostring(row.share.text),
                                string.format("%s/%s", tostring(bar.value), tostring(bar.max)),
                                string.format("(%.2f,%.2f,%.2f)", unpack(bar.barColor)),
                                tostring(row.icon.atlas or row.icon.texture) .. (row.unknown.shown and " ?" or ""))
                        elseif row.kind == "FontString" and row.shown and row.text ~= "" then
                            print("", "empty", row.text)
                        end
                    end
                end
            end
        end
        local function tick(dt) M.body.scripts.OnUpdate(M.body, dt or 0.3) end
        side.views[2].tab.scripts.OnClick(side.views[2].tab)
        tabs()
        print("sideTab", ns.db.sideTab)
        column(M)
        meterState("meter")
        -- in combat: every amount and name secret
        local before = secretsUsed
        inCombat = true
        fire("PLAYER_REGEN_DISABLED")
        fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 1)
        tick()
        meterState("meter in combat")
        print("secrets to the meter", secretsUsed - before)
        -- the column: overall, totals, two lists
        click(M, 1)
        click(M, 2)
        click(M, 3)
        column(M)
        meterState("meter overall, totals, two lists, in combat")
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        tick()
        meterState("meter after combat")
        -- the headings step their lists; per second again
        local function heading(i, mouse)
            local list = M.body.all_[i]
            for _, c in ipairs(list.all_) do
                if c.kind == "Button" then c.scripts.OnClick(c, mouse or "LeftButton") end
            end
        end
        heading(2)
        heading(1, "RightButton")
        print("lists", ns.db.meterLeft, ns.db.meterRight)
        click(M, 2)
        click(M, 1)
        meterState("meter stepped, per second, current")
        heading(1)
        heading(2, "RightButton")
        click(M, 3)
        -- the wheel: ten sources, eight rows
        thumb("meter")
        side.area.scripts.OnMouseWheel(side.area, -1)
        meterState("meter scrolled one")
        thumb("meter scrolled one")
        side.area.scripts.OnMouseWheel(side.area, -10)
        print("meter scrolled to the end", M.Thumb())
        -- the clock ticks on its own; the bars only when told, and at most
        -- four times a second
        meter.asked = {}
        tick(1)
        print("asked on a quiet tick", #meter.asked)
        fire("DAMAGE_METER_CURRENT_SESSION_UPDATED")
        tick(0.01)
        print("asked when told", #meter.asked, table.concat(meter.asked, ","))
        fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 1)
        tick(0.1)
        print("asked again within a quarter second", #meter.asked)
        tick(0.2)
        print("asked after it", #meter.asked)
        -- reset
        M.foot.click()
        fire("DAMAGE_METER_RESET")
        tick()
        print("resets", meter.resets, "first", M.Thumb())
        meterState("meter reset")
        meterData()
        -- unavailable
        meter.available, meter.reason = false, "Not available in this instance."
        tick()
        fire("DAMAGE_METER_RESET")
        tick()
        meterState("meter unavailable")
        meter.available = true
        -- (2026-12-01, the user's) the rows fit the space: three sources, taller
        -- rows; the steps' look; ten again, the smallest
        meter.data = { [0] = { { "Thalen", "MAGE", 300, 61 }, { "Aldren", "WARRIOR", 200, 62 },
            { "Beast", "", 100, 0 } } }
        fire("DAMAGE_METER_RESET")
        tick()
        meterState("meter three, fitted")
        ns.SetOption("meterStyle", "steps")
        meterState("meter three, steps")
        local l1 = M.body.all_[1]
        local head
        for _, c in ipairs(l1.all_) do if c.kind == "Button" then head = c end end
        local arrows = {}
        for _, fs in ipairs(head.all_) do
            if fs.kind == "FontString" and fs.shown and (fs.text == "\226\128\185" or fs.text == "\226\128\186") then
                arrows[#arrows + 1] = fs.text
            end
        end
        print("meter steps heading", "arrows=" .. #arrows)
        meterData()
        fire("DAMAGE_METER_RESET")
        tick()
        meterState("meter ten, steps")
        ns.SetOption("meterStyle", "gilded")
        meterState("meter ten, gilded")
        -- (2026-12-01, the user's) the rows' heights: three sources, the most 22;
        -- not fitted, the least; the least raised past the most
        local function heights(tag)
            local o = {}
            for _, row in ipairs(M.body.all_[1].all_) do
                if row.bar and row.shown then o[#o + 1] = string.format("%.0f", row.h or 0) end
            end
            print("meter heights " .. tag, table.concat(o, ","))
        end
        meter.data = { [0] = { { "Thalen", "MAGE", 300, 61 }, { "Aldren", "WARRIOR", 200, 62 },
            { "Beast", "", 100, 0 } } }
        fire("DAMAGE_METER_RESET")
        tick()
        heights("three")
        ns.SetOption("meterRowMax", 22)
        heights("three, most 22")
        ns.SetOption("meterFit", false)
        heights("three, not fitted")
        ns.SetOption("meterRowMin", 30)
        heights("three, not fitted, least 30")
        ns.SetOption("meterFit", true)
        heights("three, fitted, least 30 over most 22")
        ns.SetOption("meterStyle", "steps")
        ns.SetOption("meterRowMin", 12)
        heights("three, steps, least 12 (its floor 22)")
        ns.SetOption("meterStyle", "gilded")
        for _, k in ipairs({ "meterRowMin", "meterRowMax", "meterFit" }) do ns.SetOption(k, nil) end
        ns.db.meterRowMin, ns.db.meterRowMax, ns.db.meterFit = 16, 28, true
        meterData()
        -- (2026-12-01, the user's) reset on entering an instance: zoning in and
        -- logging in inside one; not a reload, a ghost, the world, or off
        local function enter(tag, login, reload)
            local was = meter.resets
            fire("PLAYER_ENTERING_WORLD", login, reload)
            print("meter auto reset " .. tag, meter.resets - was)
        end
        enter("off, in a dungeon", false, false)
        ns.db.meterAutoReset = true
        local wasInstance = harnessInstance
        harnessInstance = "none"
        enter("in the world", false, false)
        harnessInstance = "party"
        enter("into a dungeon", false, false)
        enter("logging in inside", true, false)
        enter("a reload inside", false, true)
        local dead = UnitIsDeadOrGhost
        UnitIsDeadOrGhost = function(u) return u == "player" end
        enter("as a ghost", false, false)
        UnitIsDeadOrGhost = dead
        harnessInstance = wasInstance
        ns.db.meterAutoReset = false
        meterData()
        -- (2026-12-03, the user's pick B) the detail window: its button, a
        -- member's row opening it on them; the fights (Overall, Current, the
        -- client's, newest first), one chosen; the members, the chosen one
        -- lit; their spells (a totem's with its name), their bars and shares;
        -- the heading stepped; in combat, nothing read that is secret
        ;(function()
            local MW = ns.meterWindow
            if not MW then print("meter window none") return end
            local spellName, spellTex = C_Spell.GetSpellName, C_Spell.GetSpellTexture
            local NAMES = { [403] = "Lightning Bolt", [17364] = "Stormstrike", [6603] = "Auto Attack",
                [3606] = "Attack", [133] = "Fireball" }
            C_Spell.GetSpellName = function(id) return NAMES[id] end
            C_Spell.GetSpellTexture = function(id) return 5000 + id end
            local function words(r)
                return tostring(r.label.text) .. " " .. tostring(r.amount.text) .. " " .. tostring(r.share.text)
                    .. " " .. tostring(r.bar.value) .. "/" .. tostring(r.bar.max)
            end
            local function state(tag)
                MW.Refresh()
                local F, Mb, Sp = MW.Lists()
                local f = {}
                for _, b in ipairs(F.rows) do
                    if b.shown then
                        table.insert(f, (b.key[1].shown and "*" or "") .. tostring(b.name.text) .. " " .. tostring(b.time.text))
                    end
                end
                local m = {}
                for _, r in ipairs(Mb.rows) do
                    if r.shown then table.insert(m, (r.chosen.shown and "*" or "") .. words(r)) end
                end
                local sp = {}
                for _, r in ipairs(Sp.rows) do
                    if r.shown then table.insert(sp, words(r) .. " icon=" .. tostring(r.icon.texture)) end
                end
                print("meter window " .. tag, "shown=" .. tostring(MW.Shown()),
                    "fights[" .. table.concat(f, " | ") .. "]" .. " (" .. tostring(F.head.note.text) .. ")")
                print("", tostring(Mb.head.title.text) .. " / " .. tostring(Mb.head.note.text), table.concat(m, " | "))
                print("", tostring(Sp.head.title.text) .. " / " .. tostring(Sp.head.note.text), table.concat(sp, " | "),
                    Sp.empty.shown and ("empty: " .. tostring(Sp.empty.text)) or "")
            end
            -- the tab's Details button: first in its column
            local first = M.buttons[#M.buttons]
            print("meter details button", first.glyph(), "lit=" .. tostring(first.lit()), (first.tip()))
            -- a member's row in the tab: the window on them
            meterState("meter before the window")
            local list = M.body.all_[1]
            local thalen
            for _, row in ipairs(list.all_) do
                if row.bar and row.shown and row.label.text == "Thalen" then thalen = row end
            end
            print("meter row clickable", tostring(thalen and thalen.mouse), tostring(thalen and thalen.scripts.OnMouseUp ~= nil))
            if thalen then thalen.scripts.OnMouseUp(thalen, "LeftButton") end
            state("from Thalen's row")
            do
                local F, Mb, Sp = MW.Lists()
                print("meter window sizes", "fights=" .. tostring(F.height), "members=" .. tostring(Mb.height),
                    "spells=" .. tostring(Sp.height), "body=" .. tostring(F.frame.parent.parent.w) .. "x"
                    .. tostring(F.frame.parent.parent.h))
            end
            print("meter details button open", "lit=" .. tostring(first.lit()))
            -- (2026-12-06, the user's pick B) the iron: the plate bare (no
            -- ink page), a well under each list's heading, the chosen fight a
            -- key, the rows the meter's iron look (a socket, a groove)
            do
                local F, Mb, Sp = MW.Lists()
                local iron = MW.window.chrome and MW.window.chrome.iron
                local function sunk(l)
                    local tl = l.sunk.well[1]
                    local wr, pr = resolve(tl), resolve(l.page)
                    return string.format("well out=%.1f ink=%s", pr[1] - wr[1], tostring(l.sunk.ink.shown ~= false))
                end
                local r = Mb.rows[1]
                local keyed = 0
                for _, b in ipairs(F.rows) do if b.shown and b.key[1].shown then keyed = keyed + 1 end end
                print("meter window iron", "plate ink=" .. tostring(iron and iron.ink.shown),
                    "fights " .. sunk(F), "members " .. sunk(Mb), "spells " .. sunk(Sp),
                    "keys lit=" .. keyed, "row look=" .. tostring(r and r.look) .. " h=" .. tostring(r and r.h)
                    .. " socket=" .. tostring(r and r.socket and r.socket.shown) .. " groove=" .. tostring(r and r.bar.h)
                    .. " lip=" .. tostring(r and r.lip and r.lip.shown))
            end
            -- a fight chosen, then you
            local F, Mb = MW.Lists()
            for _, b in ipairs(F.rows) do
                if b.shown and b.name.text == "Jadefire Felsworn" then b.scripts.OnClick(b) end
            end
            for _, r in ipairs(Mb.rows) do
                if r.shown and r.label.text == "Ahrymx" then r.scripts.OnMouseUp(r, "LeftButton") end
            end
            state("Jadefire Felsworn, you")
            -- the heading stepped: healing
            Mb.head.scripts.OnClick(Mb.head, "LeftButton")
            state("stepped")
            Mb.head.scripts.OnClick(Mb.head, "RightButton")
            -- in combat: the secrets as they come, no shares, no clocks
            meter.asked = {}
            inCombat = true
            state("in combat")
            inCombat = false
            print("meter window asked in combat", table.concat(meter.asked, " "))
            -- (2026-12-06, the user's) the foot's keys: a kind each, Copy
            -- Result at the end; a kind's key shows it; the copy's lines
            do
                local band = MW.band
                local keys = {}
                for _, k in ipairs(band.buttons or {}) do
                    if k.shown ~= false then
                        table.insert(keys, (k.selected and "*" or "") .. tostring(k.label and k.label.text or k.key)
                            .. (k.enabled == false and "(off)" or ""))
                    end
                end
                print("meter window foot", table.concat(keys, " "))
                do
                    local d = band.byKey.damage
                    -- (2026-12-13) the held mark a 1 px border round the key
                    local g = d.mark.glow
                    print("meter window foot border", "line=" .. tostring(d.mark.line), "pieces=" .. #g,
                        "shown=" .. tostring(g[1].shown) .. "/" .. tostring(g[3].shown),
                        "healing's=" .. tostring(band.byKey.healing.mark.glow[1].shown))
                end
                do
                    local at = {}
                    for _, k in ipairs(band.buttons or {}) do
                        local r = resolve(k)
                        table.insert(at, string.format("%s %.0f-%.0f", tostring(k.label.text), r[1], r[3]))
                    end
                    local br = resolve(band)
                    print("meter window foot at", string.format("band %.0f-%.0f", br[1], br[3]), table.concat(at, " "))
                    -- wider: the whole words back
                    local win = MW.window.window
                    local w0 = win:GetWidth()
                    win:SetWidth(900)
                    band.scripts.OnSizeChanged(band)
                    print("meter window foot wide", "tier=" .. tostring(MW.Tier()), tostring(band.byKey.copy.label.text),
                        tostring(band.byKey.interrupts.label.text), "*" .. tostring(band.byKey.damage.selected))
                    win:SetWidth(480)
                    band.scripts.OnSizeChanged(band)
                    local last = band.buttons[#band.buttons]
                    print("meter window foot narrow", "tier=" .. tostring(MW.Tier()), tostring(band.byKey.interrupts.label.text),
                        string.format("copy ends %.0f, band %.0f", resolve(last)[3], resolve(band)[3]))
                    win:SetWidth(w0)
                    band.scripts.OnSizeChanged(band)
                end
                local heal = band.byKey.healing
                heal.scripts.OnClick(heal, "LeftButton")
                state("foot: Healing")
                local dmg = band.byKey.damage
                dmg.scripts.OnClick(dmg, "LeftButton")
                print("meter window copy text", (MW.Result():gsub("\n", " / ")))
                local c = band.byKey.copy
                c.scripts.OnClick(c, "LeftButton")
                local cp = MW.copy
                print("meter window copy plate", "shown=" .. tostring(cp and cp.catcher.shown),
                    "focus=" .. tostring(cp and cp.box:HasFocus()), "highlighted=" .. tostring(cp and cp.box.highlighted),
                    "same=" .. tostring(cp and cp.box.text == MW.Result()))
                if cp then cp.box.scripts.OnEscapePressed(cp.box) end
                print("meter window copy closed", "shown=" .. tostring(cp and cp.catcher.shown))
                inCombat = true
                MW.Refresh()
                print("meter window copy in combat", "enabled=" .. tostring(band.byKey.copy.enabled),
                    "lines=" .. tostring(MW.Lists and select(2, MW.Lists()).lines ~= nil))
                inCombat = false
            end
            -- a reset: back to the current fight
            fire("DAMAGE_METER_RESET")
            state("after a reset")
            meterData()
            first.click()
            print("meter details button closes", "shown=" .. tostring(MW.Shown()))
            C_Spell.GetSpellName, C_Spell.GetSpellTexture = spellName, spellTex
        end)()
    end

    -- --------------------------------------------------------- height
    -- (2026-12-01, the user's) a left drag on the top edge (no modifier):
    -- the panel's height, the meter's rows with it; near the chat's, it snaps
    -- back and letting go forgets it; in combat, nothing; the pointer over
    -- it, its line
    ;(function()
        local grip = side.grip
        local cy = 400
        local realCursor = GetCursorPosition
        GetCursorPosition = function() return 500, cy end
        local function state(tag)
            local _, top, _, bottom = rect(side.panel)
            local mb = views.meter and views.meter.body
            local n = 0
            if mb then
                for _, row in ipairs(mb.all_[1].all_) do if row.bar and row.shown then n = n + 1 end end
            end
            print("side height " .. tag, string.format("panel=%.0f body=%.0f", bottom - top, mb and mb.h or 0),
                "line=" .. tostring(grip.line.shown), "saved=" .. (function()
                    local t = ns.db.sideHeights or {}
                    return string.format("meter:%s zone:%s", tostring(t.meter), tostring(t.zone))
                end)(), "meter rows=" .. n)
        end
        local function drag(tag, by, combat)
            inCombat = combat or false
            cy = 400
            grip.scripts.OnMouseDown(grip, "LeftButton")
            cy = 400 + by
            if grip.scripts.OnUpdate then grip.scripts.OnUpdate(grip, 0.016) end
            state(tag .. ", held")
            grip.scripts.OnMouseUp(grip, "LeftButton")
            inCombat = false
            state(tag .. ", let go")
        end
        state("as built")
        grip.scripts.OnEnter(grip)
        state("the pointer over it")
        grip.scripts.OnLeave(grip)
        state("the pointer gone")
        drag("in combat, up 60", 60, true)
        drag("up 60", 60)
        drag("down 55 (near the chat's: snapped)", -55)
        drag("up 80", 80)
        drag("down 300 (the least)", -300)
        drag("up 2000 (the most)", 2000)
        -- (2026-12-01, the user's) the Zone tab but wide holds the chat's
        -- height; the dragged one back on the others, and wide
        drag("up 80 (on the meter)", 80)
        local zone, meter = views.zone, views.meter
        -- (the Classic world: no meter, so no Meter tab)
        if zone and meter and zone.tab and meter.tab then
            local wide = ns.zoneRoute.Wide
            zone.tab.scripts.OnClick(zone.tab, "LeftButton")
            state("the Zone tab")
            drag("the Zone tab, up 60", 60)
            ns.zoneRoute.Wide = function() return true end
            side.FitHeight()
            state("the Zone tab, wide (the old height: never dragged)")
            -- (2026-12-02, the user's) each tab its own height
            ns.db.sideHeights.meter = 300
            drag("the Zone tab, wide, up 200", 200)
            meter.tab.scripts.OnClick(meter.tab, "LeftButton")
            state("the meter")
            zone.tab.scripts.OnClick(zone.tab, "LeftButton")
            state("the Zone tab, wide again")
            ns.zoneRoute.Wide = wide
            side.FitHeight()
            state("the Zone tab, narrow again")
            inCombat = true
            meter.tab.scripts.OnClick(meter.tab, "LeftButton")
            state("the meter, in combat (waits)")
            inCombat = false
            fire("PLAYER_REGEN_ENABLED")
            state("the meter, combat over")
        end
        ns.db.sideHeight, ns.db.sideHeights = 0, nil
        side.Resize(side.Natural())
        state("back")
        GetCursorPosition = realCursor
    end)()

    -- --------------------------------------------------------- auto hide
    -- (2026-12-01, the user's) left alone sideHideAfter seconds, the panel
    -- fades to nothing but the current tab's glyph, lit (nothing hidden: the
    -- Zone tab keeps the minimap); the pointer where the tabs are, or
    -- combat, brings it back; off, never
    ;(function()
        local fin, fout = ns.db.sideFadeIn, ns.db.sideFadeOut
        ns.db.sideFadeIn, ns.db.sideFadeOut = 0, 0
        local function state(tag)
            local tabs, lit = {}, {}
            for _, v in ipairs(side.views) do
                if v.tab and v.tab.shown then
                    table.insert(tabs, v.key .. string.format("@%.1f", v.tab.glyph:GetAlpha()))
                    if v.tab.lit:GetAlpha() > 0 then table.insert(lit, v.key) end
                end
            end
            local zb = views.zone and views.zone.body
            print("side autohide " .. tag, "veiled=" .. tostring(side.Veiled()),
                string.format("area=%s@%.1f dress@%.1f", tostring(side.area.shown), side.area:GetAlpha(),
                    side.dress:GetAlpha()),
                "tabs=" .. table.concat(tabs, ","), "lit=" .. table.concat(lit, ","),
                "zone body shown=" .. tostring(zb and zb.shown), "minimap shown=" .. tostring(Minimap.shown ~= false))
        end
        local over = side.panel.IsMouseOver
        local rowOver = side.row.IsMouseOver
        side.panel.IsMouseOver = function() return false end
        side.row.IsMouseOver = function() return false end
        -- (2026-12-02, the user's) General's conditions hold it as they
        -- hold the background: no target here, but for the one check
        local hadTarget = hasTarget
        hasTarget = false
        ns.db.sideAutoHide = false
        side.AutoHide(30)
        state("off, 30s alone")
        ns.db.sideAutoHide, ns.db.sideHideAfter = true, 10
        side.AutoHide(4)
        state("on, 4s alone")
        side.AutoHide(7)
        state("on, 11s alone")
        side.panel.IsMouseOver = function() return true end
        side.AutoHide(0.1)
        state("the pointer where the panel was")
        side.panel.IsMouseOver = function() return false end
        side.AutoHide(11)
        state("11s alone again")
        fire("PLAYER_REGEN_DISABLED")
        inCombat = true
        side.AutoHide(0.1)
        state("combat")
        side.AutoHide(60)
        state("combat, 60s")
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        side.AutoHide(11)
        state("out of combat, 11s alone")
        hasTarget = true
        side.AutoHide(0.1)
        state("a target, With a target ticked")
        ns.db.sideShowTarget = false
        side.AutoHide(11)
        state("a target, With a target unticked, 11s alone")
        ns.db.sideShowTarget = true
        hasTarget = false
        ns.db.sideShowCombat = false
        fire("PLAYER_REGEN_DISABLED")
        inCombat = true
        side.Veil(false, true)
        side.AutoHide(11)
        state("combat, In combat unticked, 11s alone")
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        ns.db.sideShowCombat = true
        -- a click on a tab brings it back
        side.views[1].tab.scripts.OnClick(side.views[1].tab, "LeftButton")
        state("a tab clicked")
        side.AutoHide(11)
        -- (2026-12-02, the user's) faded to sideHideAlpha: above 0, all of it
        -- at that, the minimap kept
        ns.db.sideHideAlpha = 0.4
        side.Veil(true, true)
        state("faded opacity 40%")
        ns.db.sideHideAlpha = 0
        side.Veil(true, true)
        state("faded opacity 0%")
        -- the Zone tab with the Guide's route up: (2026-12-02, the user's)
        -- fades as any tab; another tab the same
        local zone = views.zone
        local was = ns.zoneRoute.Marks
        ns.zoneRoute.Marks = function() return true end
        if zone then
            local meter
            for _, v in ipairs(side.views) do if v.key == "meter" then meter = v end end
            zone.tab.scripts.OnClick(zone.tab, "LeftButton")
            side.AutoHide(30)
            state("zone, route on, 30s alone")
            ns.zoneRoute.Marks = function() return false end
            zone.Refresh()
            side.AutoHide(11)
            state("zone, route off, 11s alone")
            side.panel.IsMouseOver = function() return true end
            side.AutoHide(0.1)
            state("zone, the pointer where the panel was")
            side.panel.IsMouseOver = function() return false end
            ns.zoneRoute.Marks = function() return true end
            -- (the Classic world: no Meter tab, so none of what follows)
            if not (meter and meter.tab) then
                print("side autohide: no Meter tab, the rest skipped")
            else
            meter.tab.scripts.OnClick(meter.tab, "LeftButton")
            side.AutoHide(11)
            state("meter, route on, 11s alone")
            side.Veil(false)
            -- (2026-12-02, the user's) a tab left out of the fade: held on it;
            -- another tab fades as before
            ns.zoneRoute.Marks = function() return false end
            ns.db.sideHideExclude = { meter = true }
            side.AutoHide(30)
            state("meter excluded, 30s alone")
            zone.tab.scripts.OnClick(zone.tab, "LeftButton")
            side.AutoHide(11)
            state("zone not excluded, 11s alone")
            side.Veil(false)
            ns.db.sideHideExclude = false
            -- (2026-12-02, the user's) each tab's pin: there while the fade
            -- is on, lit on a tab kept out of it, faint under the pointer
            -- on one that is not; a click keeps it out, or lets it fade
            local function pins(tag)
                local out = {}
                for _, v in ipairs(side.views) do
                    local p = v.tab.pin
                    if v.tab.shown ~= false then
                        out[#out + 1] = v.key .. "=" .. (p.shown and string.format("%s@%.2f",
                            p.glyph.desaturated and "dim" or "gold", p.glyph:GetAlpha()) or "-")
                    end
                end
                local t, kept = ns.db.sideHideExclude, {}
                for k in pairs(type(t) == "table" and t or {}) do kept[#kept + 1] = k end
                table.sort(kept)
                print("side pins " .. tag, table.concat(out, " "), "kept=" .. table.concat(kept, ","))
            end
            local tabOver = meter.tab.IsMouseOver
            ns.SetOption("sideHideExclude", false)
            pins("none kept")
            meter.tab.IsMouseOver = function() return true end
            meter.tab.scripts.OnEnter(meter.tab)
            pins("pointer on meter")
            meter.tab.pin.scripts.OnClick(meter.tab.pin)
            pins("meter's pin clicked")
            meter.tab.IsMouseOver = tabOver
            meter.tab.scripts.OnLeave(meter.tab)
            pins("pointer off")
            side.AutoHide(30)
            pins("30s alone, meter not shown")
            ns.SetOption("sideAutoHide", false)
            pins("fade off")
            ns.SetOption("sideAutoHide", true)
            side.Veil(false, true)
            meter.tab.pin.scripts.OnClick(meter.tab.pin)
            pins("meter's pin clicked again")
            end
        end
        ns.zoneRoute.Marks = was
        ns.db.sideAutoHide = false
        side.AutoHide(0.1)
        state("off again")
        side.panel.IsMouseOver, side.row.IsMouseOver = over, rowOver
        ns.db.sideFadeIn, ns.db.sideFadeOut = fin, fout
        hasTarget = hadTarget
    end)()

    -- --------------------------------------------------------- auras
    local A = views.auras
    if not A or not A.body then
        print("auras none")
    else
        -- the player's auras: buffs and debuffs, as the client keeps them.
        -- The lists are the client's containers: they read these as the
        -- client does, in combat or not (harnessAuraSecure)
        local world = {
            HELPFUL = {
                { id = 31, name = "Swift Mount", icon = "mount" },
                { id = 17, name = "Bear Form", icon = "form", count = 3 },
                { id = 12, name = "Arcane Intellect", icon = "intellect", left = 3500, full = 3600 },
                { id = 40, name = "Flask of the Currents", icon = "flask", left = 4360, full = 7200 },
                { id = 41, name = "Bloodlust", icon = "lust", left = 28, full = 40, count = 1 },
                { id = 42, name = "Rejuvenation", icon = "rejuv", left = 11, full = 15 },
                { id = 44, name = "Mark of the Wild", icon = "mark", left = 1700, full = 1800 },
                { id = 45, name = "Power Word: Fortitude", icon = "fort", left = 1650, full = 1800 },
                { id = 46, name = "Blessing of Kings", icon = "kings", left = 500, full = 600 },
                { id = 47, name = "Well Fed", icon = "food", left = 3000, full = 3600 },
                { id = 48, name = "Thorns", icon = "thorns", left = 400, full = 600 },
            },
            HARMFUL = {
                { id = 50, name = "Sated", icon = "sated", left = 492, full = 600 },
                { id = 51, name = "Fel Rage", icon = "felrage", left = 18, full = 30, count = 3, dispel = "Magic" },
                { id = 52, name = "Crippling Poison", icon = "poison", left = 6, full = 12, dispel = "Poison" },
            },
        }
        local born = now
        local function data(a)
            return { auraInstanceID = a.id, name = a.name, icon = a.icon, applications = a.count or 0,
                dispelName = a.dispel, duration = a.full or 0, expirationTime = a.left and born + a.left or 0 }
        end
        -- the addon holds the client's table from load: change it in place.
        -- This addon's own reads of the player's auras in combat, counted
        -- and refused, as in the client
        local base, saved = C_UnitAuras, {}
        for k, v in pairs(C_UnitAuras) do saved[k] = v end
        local tabReads = 0
        base.GetUnitAuras = function(unit, filter, ...)
            if unit ~= "player" or not world[filter] then
                return saved.GetUnitAuras and saved.GetUnitAuras(unit, filter, ...) or {}
            end
            if not harnessAuraSecure and inCombat then
                tabReads = tabReads + 1
                error("refused")
            end
            local out = {}
            for i, a in ipairs(world[filter]) do out[i] = data(a) end
            return out
        end
        local function live(key)
            for _, c in ipairs(harnessContainers) do if c.groups[key] then return c, c.groups[key] end end
        end
        local function aurasState(tag)
            print(tag)
            for i, list in ipairs({ A.body.all_[1], A.body.all_[2] }) do
                local l, _, r = rect(list)
                local fs, scroll = {}, nil
                for _, c in ipairs(list.all_) do
                    if c.kind == "FontString" then table.insert(fs, c) end
                    if c.kind == "ScrollFrame" then scroll = c end
                end
                print("", string.format("list %.0f-%.0f", l, r), fs[1].text, tostring(fs[2].text),
                    fs[3].shown and ("empty: " .. fs[3].text) or "", "scroll=" .. tostring(scroll.scroll))
                local _, g = live(i == 1 and "buffs" or "debuffs")
                for n, btn in ipairs(g.frames) do
                    if btn.shown then
                        local bar = btn.barEl
                        local edge
                        for _, c in ipairs(bar.all_) do
                            if c.kind == "Texture" and c.w == 16 and c.h == 16 then edge = c end
                        end
                        local e = edge.vertex or edge.color
                        local tc = btn.timeEl.textColor
                        print("", string.format("%d %dx%d", n, btn.w, btn.h), tostring(btn.nameEl.text),
                            "x" .. tostring(btn.countEl.text), tostring(btn.iconEl.texture),
                            string.format("edge=%.2f,%.2f,%.2f", e[1], e[2], e[3]),
                            string.format("bar=%.2f,%.2f,%.2f", unpack(bar.barColor)),
                            "timer=" .. tostring(bar.timer and bar.timer[1]), tostring(btn.timeEl.text),
                            tc and string.format("(%.2f,%.2f,%.2f)", tc[1], tc[2], tc[3]) or "",
                            "cancel=" .. tostring(btn.cancel), "tip=" .. tostring(btn.tipAt))
                    end
                end
            end
            print("", "thumb", A.Thumb())
        end
        local function tick(dt) A.body.scripts.OnUpdate(A.body, dt or 0.3) end
        local unitAura = {}
        for _, f in ipairs(events.UNIT_AURA or {}) do table.insert(unitAura, f) end
        local function changed()
            for _, f in ipairs(unitAura) do f.scripts.OnEvent(f, "UNIT_AURA", "player", { isFullUpdate = true }) end
        end
        side.views[3].tab.scripts.OnClick(side.views[3].tab)
        tabs()
        print("sideTab", ns.db.sideTab)
        column(A)
        -- (the containers filled as they were made: these auras are news)
        changed()
        tick()
        aurasState("auras")
        local c, g = live("buffs")
        print("buffs container", "unit=" .. tostring(c.unit), "filter=" .. g.filter, "max=" .. g.max,
            "sort=" .. tostring(g.sort) .. "/" .. tostring(g.direction), "timeless left out=" .. tostring(
                g.cand ~= nil and g.cand.maxDuration == math.huge), "axis=" .. tostring(c.flow.axis),
            "way=" .. tostring(c.flow.h) .. "," .. tostring(c.flow.v), "point=" .. tostring(c.flow.point),
            "line=" .. tostring(c.flow.line), "element=" .. tostring(g.layout.elementWidth) .. "x"
                .. tostring(g.layout.elementHeight) .. "+" .. tostring(g.layout.elementSpacing))
        local dc, dg = live("debuffs")
        print("debuffs container", "unit=" .. tostring(dc.unit), "filter=" .. dg.filter, "max=" .. dg.max,
            "sort=" .. tostring(dg.sort) .. "/" .. tostring(dg.direction))
        -- the timeless ones listed, at the top
        click(A, 1)
        column(A)
        tick()
        aurasState("auras timeless")
        sideTips("side tips")
        -- the corner strips' own (their row, the clock, the medallions, the
        -- game's buttons on them): outside the panel above, towards the
        -- middle; under it, their feet level with the owner's
        ;(function()
            local hide, link = GameTooltip_Hide, GetInventoryItemLink
            GameTooltip_Hide = GameTooltip_Hide or function() GameTooltip:Hide() end
            GetInventoryItemLink = link or function() return nil end
            for _, s in ipairs({ 1, -1 }) do
                local strip, at = ns.strips[s], s > 0 and side.panel or ns.chat.box
                local k = at:GetEffectiveScale() / GameTooltip:GetEffectiveScale()
                local beside, other, seen = 0, {}, {}
                local function word(c)
                    return c.name or (c.shortcut and c.shortcut[2]) or (c.label and c.label.text) or "?"
                end
                -- the drawers' layers are named, but hold the keys: walked into
                local layer = {}
                for _, D in pairs(ns.stripDrawers) do layer[D.keys], layer[D.info] = true, true end
                local function walk(f)
                    for _, c in ipairs(f.all_ or {}) do
                        if c ~= at and (layer[c] or not (c.name and c.name:match("^MedalUI"))) then
                            if c.scripts and c.scripts.OnEnter then
                                GameTooltip.owner, GameTooltip.points = nil, {}
                                c.scripts.OnEnter(c)
                                if GameTooltip.owner == c and not c:GetBottom() then
                                    other[#other + 1] = word(c) .. " (unplaced)"
                                elseif GameTooltip.owner == c then
                                    local under = c:GetBottom() < at:GetBottom()
                                    local pt = under and (s > 0 and "BOTTOMRIGHT" or "BOTTOMLEFT")
                                        or (s > 0 and "TOPRIGHT" or "TOPLEFT")
                                    local rel = (s > 0 and "LEFT" or "RIGHT")
                                    rel = (under and "BOTTOM" or "TOP") .. rel
                                    local p = GameTooltip.points[pt]
                                    local want = under and (c:GetBottom() - at:GetBottom()) * k
                                        or (c:GetTop() - at:GetTop()) * k
                                    if p and p[1] == at and p[2] == rel and p[3] == -s * 4
                                        and math.abs(p[4] - want) < 0.01 then
                                        beside = beside + 1
                                        if under then seen[#seen + 1] = word(c) end
                                    else
                                        other[#other + 1] = word(c)
                                    end
                                end
                                if c.scripts.OnLeave then c.scripts.OnLeave(c) end
                            end
                            walk(c)
                        end
                    end
                end
                walk(strip)
                table.sort(seen)
                print("strip tips", s > 0 and "right" or "left", "beside=" .. beside,
                    "rising: " .. table.concat(seen, ", "),
                    "elsewhere: " .. (#other > 0 and table.concat(other, ", ") or "none"))
            end
            -- the screenshots' three: the backpack, the portrait, a key
            for _, b in ipairs({ MainMenuBarBackpackButton, CharacterMicroButton,
                ns.stripShortcuts.keys[1], ns.stripShortcuts.clock }) do
                GameTooltip.owner, GameTooltip.points = nil, {}
                if b.scripts.OnEnter then b.scripts.OnEnter(b) end
                local pt, p = next(GameTooltip.points)
                local rel = p and (p[1] == side.panel and "panel" or p[1] == ns.chat.box and "chat"
                    or p[1] == b and "itself" or tostring(p[1] and p[1].name))
                -- (its strip: the key's parent, or the drawer's layer's, strips/drawer.lua)
                local up = b:GetParent()
                if up and up ~= ns.strips[1] and up ~= ns.strips[-1] then up = up:GetParent() end
                print("strip tip", b.name or (b.shortcut and b.shortcut[2]) or "clock",
                    "parent=" .. tostring(up == ns.strips[1] and "right" or up == ns.strips[-1]
                        and "left" or "other"), "owned=" .. tostring(GameTooltip.owner == b),
                    "at=" .. tostring(pt) .. ">" .. tostring(rel) .. "." .. tostring(p and p[2]) .. " "
                        .. (p and string.format("%.1f,%.1f", p[3] or 0, p[4] or 0) or "-"),
                    "foot=" .. string.format("%.1f/%.1f", b:GetBottom() or -1,
                        (up == ns.strips[-1] and ns.chat.box or side.panel):GetBottom()))
                if b.scripts.OnLeave then b.scripts.OnLeave(b) end
            end
            -- the game's own (its OnEnter's SetOwner, by an anchor of its own):
            -- placed the same, by the SetOwner hook
            GameTooltip.points = {}
            GameTooltip:SetOwner(MainMenuBarBackpackButton, "ANCHOR_LEFT")
            local pt, p = next(GameTooltip.points)
            print("strip tip, the game's own", "at=" .. tostring(pt) .. ">"
                .. tostring(p and p[1] == side.panel and "panel" or "?") .. "." .. tostring(p and p[2]))
            GameTooltip:Hide()
            GameTooltip_Hide, GetInventoryItemLink = hide, link
        end)()
        -- the wheel: more auras than rows; a list passes it on
        local scroll1
        for _, ch in ipairs(A.body.all_[1].all_) do if ch.kind == "ScrollFrame" then scroll1 = ch end end
        scroll1.scripts.OnMouseWheel(scroll1, -2)
        aurasState("auras scrolled two")
        thumb("auras")
        side.area.scripts.OnMouseWheel(side.area, -50)
        print("auras scrolled to the end", A.Thumb())
        -- the list shrinks under the scroll: back to what it can show
        click(A, 1)
        print("auras scrolled, timeless off", A.Thumb())
        click(A, 1)
        side.area.scripts.OnMouseWheel(side.area, 99)
        -- in combat: the lists still follow the auras (the client fills
        -- them); a buff gained, a debuff gone. The headings keep the count
        -- read last, as the client keeps it to itself now
        inCombat = true
        fire("PLAYER_REGEN_DISABLED")
        table.insert(world.HELPFUL, { id = 43, name = "Mystery", icon = "mystery", left = 20, full = 30 })
        table.remove(world.HARMFUL, 1)
        changed()
        tick()
        aurasState("auras in combat, a buff gained and a debuff gone")
        -- the wheel goes as far as a list holds, the count not known
        side.area.scripts.OnMouseWheel(side.area, -99)
        print("auras in combat scrolled to the end", A.Thumb())
        side.area.scripts.OnMouseWheel(side.area, 99)
        print("aura reads by this addon in combat", tabReads)
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        tick()
        aurasState("auras after combat")
        -- a right click cancels a buff, not a debuff, and a left click nothing
        local bc, bg = live("buffs")
        local dbc, dbg = live("debuffs")
        bc:Click(bg.frames[1], "LeftButton")
        bc:Click(bg.frames[1], "RightButton")
        dbc:Click(dbg.frames[1], "RightButton")
        print("cancelled", table.concat(cancelled, ","))
        -- more buffs than a list holds: its heading and the wheel stop at
        -- the list's 40
        local many = {}
        for i = 1, 45 do many[i] = { id = 100 + i, name = "Buff " .. i, icon = "b" .. i, left = 100 + i, full = 200 } end
        world.HELPFUL = many
        changed()
        tick()
        local heads = {}
        for _, ch in ipairs(A.body.all_[1].all_) do
            if ch.kind == "FontString" then heads[#heads + 1] = tostring(ch.text) end
        end
        side.area.scripts.OnMouseWheel(side.area, -99)
        print("auras 45 buffs", heads[1], heads[2], "scrolled to the end", A.Thumb())
        side.area.scripts.OnMouseWheel(side.area, 99)
        -- nothing at all
        world.HELPFUL, world.HARMFUL = {}, {}
        changed()
        tick()
        aurasState("auras none")
        print("aurasTimeless window shows", optionShows("aurasTimeless"))
        for k in pairs(base) do base[k] = saved[k] end
    end

    -- the tabs come and go with their options; none, no panel
    page.settings.sideZone:Set(false)
    page.settings.sideMeter:Set(false)
    tabs()
    page.settings.sideLoot:Set(false)
    tabs()
    page.settings.sideAuras:Set(false)
    tabs()
    page.settings.sideMeter:Set(true)
    tabs()
    page.settings.sideLoot:Set(true)
    page.settings.sideAuras:Set(true)
    tabs()
    page.settings.sideZone:Set(true)
    tabs()
    SlashCmdList.MDLUI("meter")
    print("/mdlui meter opens", tostring(page.opened))
    -- Immersion Mode: faded when idle, whole when what is ticked is so
    do
        local function fire(e)
            for _, h in ipairs(events[e] or {}) do h.scripts.OnEvent(h, e) end
        end
        -- the box fades, the medallion's corner with it (strips/corners.lua);
        -- the panel, and what stands in it, stays whole
        local p, fader, watch = ns.side.dress, ns.sideFader, ns.sideFadeWatch
        p:Show()
        local function step(sec)
            for _ = 1, math.floor(sec * 10 + 0.5) do
                watch.scripts.OnUpdate(watch, 0.1)
                if fader.driver.shown then fader.driver.scripts.OnUpdate(fader.driver, 0.1) end
            end
        end
        -- what a frame shows: its alpha times its parents', up to one that
        -- ignores theirs; the tabs stay whole while the body fades
        local function shows(f)
            local a = 1
            while f do
                a = a * f:GetAlpha()
                if f.ignoreParentAlpha then break end
                f = f.parent
            end
            return a
        end
        local tab = ns.side.views[1].tab
        local function at(tag)
            local col = ns.side.views[1].column
            print("side immersion " .. tag, string.format(
                "box=%.2f divider=%.2f panel=%.2f body=%.2f buttons=%.2f tabs=%.2f well=%.2f", shows(p),
                shows(ns.side.divider), shows(ns.side.panel), shows(ns.side.area), shows(col), shows(tab),
                shows(ns.side.well)))
        end
        -- the medallion's corner: its rule meets the trim at the edge, the
        -- corner closed while the panel above it is faded
        print("side immersion well", string.format("rule %.1f..%.1f, edge %.1f; top %.1f, rule top %.1f",
            ns.side.well.rule:GetLeft(), ns.side.well.rule:GetRight(), ns.side.panel:GetRight(),
            ns.side.well:GetTop(), ns.side.well.rule:GetTop()))
        -- health in plain numbers (a secret says nothing either way)
        local health, most, wasTarget = UnitHealth, UnitHealthMax, hasTarget
        local function hurt() return 82 end
        UnitHealth, UnitHealthMax = function() return 100 end, function() return 100 end
        hasTarget, grouped, mouseOver = false, false, false
        at("off")
        ns.SetOption("sideImmersion", true)
        at("on, idle")
        step(1)
        at("idle 1s")
        local function brings(tag, key, on, off)
            on()
            step(0.1)
            local mid = p:GetAlpha()
            step(0.2)
            local whole = p:GetAlpha()
            ns.SetOption(key, not ns.db[key])
            local unticked = p:GetAlpha()
            ns.SetOption(key, not ns.db[key])
            off()
            fire("PLAYER_TARGET_CHANGED")
            step(0.3)
            local half = p:GetAlpha()
            step(0.4)
            print("side immersion " .. tag, string.format("tick in %.2f, then %.2f; key flipped %.2f; out 0.3s %.2f, 0.7s %.2f",
                mid, whole, unticked, half, p:GetAlpha()))
        end
        local combat = false
        brings("combat", "sideShowCombat", function()
            inCombat, combat = true, true
            fire("PLAYER_REGEN_DISABLED")
        end, function()
            inCombat = false
            fire("PLAYER_REGEN_ENABLED")
        end)
        brings("target", "sideShowTarget", function() hasTarget = true end, function() hasTarget = false end)
        brings("mouse", "sideShowMouse", function() mouseOver = ns.side.panel end, function() mouseOver = false end)
        brings("hurt (unticked)", "sideShowHurt", function() UnitHealth = hurt end,
            function() UnitHealth = function() return 100 end end)
        ns.SetOption("sideShowHurt", true)
        brings("hurt (ticked)", "sideShowHurt", function() UnitHealth = hurt end,
            function() UnitHealth = function() return 100 end end)
        ns.SetOption("sideShowHurt", false)
        brings("group (unticked)", "sideShowGroup", function() grouped = true end, function() grouped = false end)
        ns.SetOption("sideShowGroup", true)
        brings("group (ticked)", "sideShowGroup", function() grouped = true end, function() grouped = false end)
        ns.SetOption("sideShowGroup", false)
        ns.SetOption("sideFadedAlpha", 0.3)
        step(1)
        at("opacity 30%")
        ns.SetOption("sideFadeOut", 2)
        mouseOver = ns.side.panel
        step(0.3)
        mouseOver = false
        step(1)
        at("fade out 2s, 1s in")
        ns.SetOption("sideFadeOut", 0.6)
        ns.SetOption("sideFadedAlpha", 0.5)
        ns.SetOption("sideImmersion", false)
        at("turned off")
        step(1)
        at("off, idle 1s")
        UnitHealth, UnitHealthMax, hasTarget = health, most, wasTarget
        assert(combat)
    end
    -- a click on the lit tab closes the panel to its tab row (the corner
    -- over the medallion with it); a click on any tab opens it on that tab
    ;(function()
        local side = ns.side
        local function view(key)
            for _, v in ipairs(side.views) do if v.available and v.key == key then return v end end
        end
        local function click(v) v.tab.scripts.OnClick(v.tab) end
        local function state(tag)
            local lit = {}
            for _, v in ipairs(side.views) do
                if v.available and v.tab.mark:IsShown() then table.insert(lit, v.key) end
            end
            local cur = view(ns.db.sideTab)
            print("side close " .. tag, "closed=" .. tostring(side.Closed()), "saved=" .. tostring(ns.db.sideClosed),
                "body=" .. tostring(side.area:IsVisible()), "box=" .. tostring(side.dress:IsVisible()),
                "divider=" .. tostring(side.divider:IsShown()), "tabs=" .. tostring(side.row:IsVisible()),
                "corner=" .. tostring(side.well:IsVisible()), "lit=" .. table.concat(lit, ","),
                "tab=" .. tostring(ns.db.sideTab), "current=" .. tostring(cur and side.IsCurrent(cur)),
                "view body=" .. tostring(cur and cur.body:IsVisible()))
        end
        local others = {}
        for _, v in ipairs(side.views) do
            if v.available and v.key ~= ns.db.sideTab then table.insert(others, v) end
        end
        state("open")
        click(view(ns.db.sideTab))
        state("lit tab clicked")
        click(view(ns.db.sideTab))
        state("clicked again")
        click(others[1])
        state("another tab")
        click(view(ns.db.sideTab))
        state("closed")
        click(others[2] or others[1])
        state("opened on another")
        if view("zone") then
            -- the minimap lent to the Zone's body while it shows, home when closed
            local function lent(tag)
                local f, inSide = Minimap, false
                while f do
                    if f == side.panel then inSide = true end
                    f = f:GetParent()
                end
                print("side close " .. tag .. " minimap", "in the panel=" .. tostring(inSide),
                    "parent=" .. tostring(Minimap:GetParent() and Minimap:GetParent():GetName()))
            end
            click(view("zone"))
            lent("zone lit")
            click(view("zone"))
            state("zone closed")
            lent("zone closed")
            click(view("zone"))
            state("zone open")
            lent("zone open")
        end
    end)()
    return
end
return true
