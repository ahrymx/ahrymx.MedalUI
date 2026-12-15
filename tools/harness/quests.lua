-- tools/harness/quests.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local buffs, events, modsDown, ns, pass = H.buffs, H.events, H.modsDown, H.ns, H.pass
if pass.quest and not pass.questLog then
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local W = questWorld
    local T = ns.quests
    local f = _G.MedalUIQuests
    print("quests", "tracker=" .. tostring(f ~= nil), "setting=" .. tostring(ns.db.quests),
        "sort=" .. tostring(ns.db.questsSort))
    if not f then return end
    local list, layer = T.list, T.layer
    list.body.h = 22 * 12               -- twelve rows tall: the screen's height, which the mock has not
    T.Refresh()
    local function frame()
        if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, 0) end
    end
    local function where(r)
        local out = {}
        for point, p in pairs(r.points) do
            table.insert(out, string.format("%s>%s:%s %d,%d", point, p[1] and (p[1].name or (p[1] == r.parent
                and "parent") or "?") or "-", p[2] or "-", p[3] or 0, p[4] or 0))
        end
        table.sort(out)
        return table.concat(out, " ")
    end
    local function c3(c) return c and string.format("%.2f,%.2f,%.2f", c[1], c[2], c[3]) or "-" end
    -- a footer button's tooltip
    local function tip(b)
        b.scripts.OnEnter(b)
        local text = GameTooltip.text
        b.scripts.OnLeave(b)
        return tostring(text)
    end
    local function state(tag)
        print(tag, "shown=" .. tostring(f.shown), "sort=" .. tip(T.sort),
            "minimised=" .. tostring(ns.db.questsMinimised), "all=" .. T.foldAll.glyph,
            "view=" .. T.view.glyph, "body=" .. tostring(list.body.shown), "foot=" .. tostring(T.footer.shown),
            "empty=" .. tostring(list.empty.shown), "offset=" .. list.offset)
    end
    local function plain(t) return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    local LEADS = { bullet = "* ", mid = "|- ", last = "`- ", pass = "|  ", blank = "   " }
    local function rows(tag)
        local out = {}
        for _, r in ipairs(list.rows) do
            if r.shown then
                local d = r.data
                table.insert(out, d.header and (harnessSign(r) .. plain(r.label.text) .. (d.bright and "(bright)" or "")
                    .. (harnessWash(r) and string.format(" a=%.2f", harnessWash(r)[2][4]) or ""))
                    or (string.rep(">", d.depth or 0) .. (r.badge.shown and ("{" .. tostring(r.badge.atlas or tostring(r.badge.texture):match("[^\\]+$")) .. "} ")
                        or "")
                        .. (LEADS[d.lead] or "") .. plain(r.label.text)
                        .. (d.quest and ("(" .. c3(r.label.textColor) .. ")") or (d.dim and "(dim)" or ""))
                        .. (d.quest and r.value.text ~= "" and (" @" .. r.value.text) or "")))
            end
        end
        print(tag, #out > 0 and table.concat(out, " | ") or "none")
        print(tag .. " look", harnessLook(list))
    end
    -- each shown item button: its item, the row it stands beside, its count
    local function items(tag)
        local out = {}
        for i, b in ipairs(layer.buttons) do
            if b.shown then
                local p = b.points.TOPRIGHT
                local at = (-p[4] - T.top - (list.row - 20) / 2) / list.row + 1
                local r = list.rows[at]
                table.insert(out, string.format("%d:%s %s,%d row%s=%s n=%s%s%s", i, b.attrs.type, tostring(b.attrs.item),
                    p[3], at, r and r.data and r.data.quest and r.data.quest.id or "?", b.count.text or "",
                    b.icon.desaturated and " dim" or "", b.cooldown.start and (" cd" .. b.cooldown.start) or ""))
            end
        end
        print(tag, "layer=" .. where(layer) .. (layer.all == f and " all" or ""), #out > 0 and table.concat(out, " ")
            or "none")
    end
    local function calls(tag)
        print(tag, #W.calls > 0 and table.concat(W.calls, ", ") or "none")
        W.calls = {}
    end
    local function row(label, button)
        for _, r in ipairs(list.rows) do
            if r.shown and r.label.text:find(label, 1, true) then
                r.scripts.OnClick(r, button or "LeftButton")
                return
            end
        end
        print("  no row " .. label)
    end
    local Z = W.questie

    -- 1. at login: the frame's place, the game's tracked quests by level,
    -- Blizzard's tracker gone
    local blizzard = ObjectiveTrackerFrame
    print("quests.blizzard", "shown=" .. tostring(blizzard.shown), "parent=" .. tostring(blizzard.parent == UIParent))
    print("quests.frame", "width=" .. f.w, "strata=" .. tostring(f.strata), "mouse=" .. tostring(f.mouse),
        where(f), "parent=" .. tostring(f.parent == ns.strips[-1]))
    state("quests.login")
    rows("quests.level")
    -- a heading's band: full at the left, clear at the right
    local fill = list.rows[1].fill
    local g = fill.gradient
    print("quests.heading", g and string.format("%s %.2f>%.2f", g[1], g[2][4], g[3][4]) or ("flat "
        .. tostring(fill.color and fill.color[4])))
    -- the shade: as tall as what shows, up under the pointer, away after
    local shade = T.shade
    local sg = shade.fill.gradient
    local function shaded(tag)
        print(tag, "h=" .. shade.h, string.format("alpha=%.2f", shade:GetAlpha()),
            sg and string.format("%s %.2f>%.2f", sg[1], sg[2][4], sg[3][4]) or "flat")
    end
    local function tick(n)
        for _ = 1, n do f.scripts.OnUpdate(f, 0.05) end
    end
    shaded("quests.shade")
    mouseOver = shade
    tick(1)
    shaded("quests.shade, pointer over")
    tick(3)
    shaded("quests.shade, a moment on")
    mouseOver = false
    tick(1)
    shaded("quests.shade, pointer gone")
    tick(4)
    shaded("quests.shade, gone")
    items("quests.items")
    harnessBeside("quests item tips", ns.quests.layer)

    -- 2. Questie ready: its set, its items
    if Z then
        Z.Ready()
        frame()
        state("quests.questie ready")
        rows("quests.questie")
        items("quests.questie items")
    end

    -- 3. the sorts: the button opens a dialog over it (the quest log's), a
    -- key for each; a pick sorts and the dialog stays; the button again shuts it
    do
    local orders = T.sort.orders
    local function held()
        local o = {}
        for _, k in ipairs(orders.keys or {}) do o[#o + 1] = k.word.text .. (k.held and "*" or "") end
        return table.concat(o, " ")
    end
    T.sort.scripts.OnClick(T.sort, "LeftButton")
    local p = orders.frame.points.BOTTOM
    print("quests.orders", "open=" .. tostring(orders.IsOpen()), "keys=" .. held(),
        "at=" .. tostring(p and p[1] == T.sort and p[2]) .. "," .. tostring(p and p[4]))
    for i = 2, 3 do
        orders.keys[i].scripts.OnClick(orders.keys[i], "LeftButton")
        frame()
        print("quests.orders picked", "open=" .. tostring(orders.IsOpen()), "keys=" .. held())
        state("quests.sorted")
        rows("quests.sorted")
    end
    T.sort.scripts.OnClick(T.sort, "LeftButton")
    print("quests.orders again", "open=" .. tostring(orders.IsOpen()))
    end
    print("quests.saved sort", ns.db.questsSort)
    -- 3b. by distance (the third click): the zones by their nearest quest,
    -- those without a marker after, by level; a look every two seconds
    -- redraws only when the order moved, and never in combat
    ;(function()
        local set, drawnN = list.Set, 0
        list.Set = function(...) drawnN = drawnN + 1 return set(...) end
        local function tick(tag)
            drawnN = 0
            f.scripts.OnUpdate(f, 2.1)
            print("quests.distance " .. tag, "drawn=" .. drawnN)
            rows("quests.distance " .. tag)
        end
        W.dist = { [101] = 300, [102] = false, [103] = 40, [201] = 120, [202] = 125, [203] = 128, [301] = "far" }
        T.Refresh()
        rows("quests.distance")
        tick("still")
        W.dist[202] = 85                        -- Westfall Stew comes nearest
        tick("stew nearer")
        W.dist[201] = 89                        -- the same ten yards as the stew: the order it had stands
        tick("same step")
        W.dist[101] = 60                        -- Elwynn's nearest now nearer than Westfall's
        tick("elwynn nearer")
        inCombat = true
        W.dist[101] = 300
        tick("in combat")
        -- a count changing in combat draws in place: the order frozen, so the
        -- rows' shape stands
        drawnN = 0
        T.Refresh()
        print("quests.distance in combat, a count changed", "drawn=" .. drawnN)
        local Q_ = ns.questSource
        print("quests.distance in combat, frozen", (function()
            local out = {}
            for _, q in ipairs((Q_.ByDistance({ { id = 9, title = "b", level = 1 }, { id = 8, title = "a", level = 2 } },
                { [9] = 1 }, true))) do table.insert(out, q.id) end
            return table.concat(out, ",")
        end)())
        inCombat = false
        tick("after combat")
        W.dist[202] = "secret"
        tick("a secret distance")
        -- Westfall's all unmeasured (none, none, another continent): by level
        W.dist[201], W.dist[202], W.dist[203] = false, false, "far"
        tick("westfall unmeasured")
        W.dist = nil
        list.Set = set
    end)()
    if ns.db.questsSort ~= "level" then        -- back to level, where every quest shows
        T.sort.scripts.OnClick(T.sort, "LeftButton")
        T.sort.orders.keys[1].scripts.OnClick(T.sort.orders.keys[1], "LeftButton")
        T.sort.scripts.OnClick(T.sort, "LeftButton")
        frame()
    end

    -- 4. Westfall folds, and is remembered; the whole tracker minimises
    row("Westfall")
    frame()
    rows("quests.westfall folded")
    items("quests.folded items")
    print("quests.saved folds", tostring(ns.db.questsFolded and ns.db.questsFolded.Westfall))
    row("Westfall")
    frame()
    T.head.scripts.OnClick(T.head, "LeftButton")
    frame()
    state("quests.minimised")
    rows("quests.minimised")
    print("quests.minimised shade", "h=" .. T.shade.h)
    -- (2026-11-24) the counts under the heading: shown folded too, and the
    -- list's top under them
    print("quests.counts", tostring(T.counts.text), "shown=" .. tostring(T.counts:IsVisible()),
        "top=" .. tostring(T.top), "body=" .. tostring(list.body.points.TOPLEFT and list.body.points.TOPLEFT[4]))
    items("quests.minimised items")
    T.head.scripts.OnClick(T.head, "LeftButton")
    frame()
    state("quests.restored")

    -- 5. the clicks: the quest log, a link, Alt's focus, a right click
    row("The Fargodeep Mine")
    calls("quests.click")
    charWorld.modified = true
    row("The Fargodeep Mine")
    charWorld.modified = false
    calls("quests.shift")
    modsDown.ALT = true
    row("The Fargodeep Mine")
    modsDown.ALT = nil
    calls("quests.alt")
    -- Ctrl: the waypoint, its rows washed blue, its distance after the title,
    -- kept up twice a second; again, cleared
    local function washed(tag)
        local out = {}
        for _, r in ipairs(list.rows) do
            local c = r.shown and r.data and r.data.wash and r.fill.color
            if c then table.insert(out, plain(r.label.text) .. string.format(" (%.2f,%.2f,%.2f,%.2f)", c[1], c[2], c[3], c[4])) end
        end
        print(tag, #out > 0 and table.concat(out, " | ") or "none")
    end
    modsDown.CTRL = true
    row("The Fargodeep Mine")
    calls("quests.ctrl")
    fire("SUPER_TRACKING_CHANGED")
    frame()
    washed("quests.waypoint")
    W.far = 57
    ns.waypoint.clock.scripts.OnUpdate(ns.waypoint.clock, 1)
    washed("quests.waypoint nearer")
    row("The Fargodeep Mine")
    modsDown.CTRL = nil
    calls("quests.ctrl again")
    fire("SUPER_TRACKING_CHANGED")
    frame()
    washed("quests.waypoint cleared")
    print("quests.waypoint clock", "shown=" .. tostring(ns.waypoint.clock.shown))
    W.far = 142.4
    -- a middle click: the world map at its zone (Questie knowing no place)
    do
        local was = { C_Map, MapUtil, OpenWorldMap, Enum.UIMapType, WorldMapFrame }
        Enum.UIMapType = Enum.UIMapType or { Cosmic = 0, World = 1, Continent = 2, Zone = 3 }
        WorldMapFrame = WorldMapFrame or {}
        C_Map = { GetBestMapForUnit = function() return 1429 end, GetMapChildrenInfo = function(top, _, all)
            if top ~= 947 or not all then return {} end
            return { { mapID = 1429, name = "Elwynn Forest", mapType = 3 }, { mapID = 1436, name = "Westfall", mapType = 3 } }
        end }
        MapUtil = { GetMapParentInfo = function(_, kind) return kind == 1 and { mapID = 947 } or nil end }
        function OpenWorldMap(id) table.insert(W.calls, "map " .. id) end
        row("The Fargodeep Mine", "MiddleButton")
        calls("quests.middle")
        C_Map, MapUtil, OpenWorldMap, Enum.UIMapType, WorldMapFrame = was[1], was[2], was[3], was[4], was[5]
    end
    -- the quest's tooltip: its clicks as key lines, a mouse glyph each (the log's and the Zone tab's)
    ;(function()
        local keys, two = {}, GameTooltip.AddDoubleLine
        GameTooltip.AddDoubleLine = function(_, l, r)
            table.insert(keys, (tostring(l):gsub("|T[^|]*mouse%-(%a+)[^|]*|t", "[%1]")) .. " || " .. (tostring(r):gsub("|T[^|]*mouse%-(%a+)[^|]*|t", "[%1]")))
        end
        for _, r in ipairs(list.rows) do
            if r.shown and r.label.text:find("The Defias Brotherhood", 1, true) then
                r.scripts.OnEnter(r)
                if r.scripts.OnLeave then r.scripts.OnLeave(r) end
                break
            end
        end
        GameTooltip.AddDoubleLine = two
        print("quests.keys", table.concat(keys, " | "))
    end)()
    -- (2026-11-29) a plain right click leaves a tracked quest tracked;
    -- Ctrl+right untracks it
    row("The Defias Brotherhood", "RightButton")
    calls("quests.right plain")
    modsDown.CTRL = true
    row("The Defias Brotherhood", "RightButton")
    modsDown.CTRL = nil
    calls("quests.right")
    -- Questie's untrack leaves the game's watches alone: only its own update says so
    if Z and not Z.broken then Z.Changed() else fire("QUEST_WATCH_LIST_CHANGED") end
    frame()
    rows("quests.untracked")
    items("quests.untracked items")

    -- 6. combat: counts change in place, a quest gone waits for the end,
    -- sort, fold and scroll do nothing, the items keep their places
    inCombat = true
    fire("PLAYER_REGEN_DISABLED")
    W.byId(101).objectives[1].text = "Kobold Laborer slain: 5/10"
    W.bags[5001] = 2
    fire("QUEST_LOG_UPDATE")
    frame()
    rows("quests.combat count")
    items("quests.combat items")
    -- (2026-11-23) usable in combat: no driver takes the layer away unless
    -- the view is hidden in combat (its option)
    harnessHolds.combat = true
    stateTick()
    print("quests.combat layer", "shown=" .. tostring(layer.shown), "driver=" .. tostring(layer.stateDrivers
        and layer.stateDrivers.visibility))
    W.watched[203] = nil
    if Z then Z.tracked[103] = nil end
    fire("QUEST_WATCH_LIST_CHANGED")
    frame()
    rows("quests.combat removed")
    T.sort.scripts.OnClick(T.sort, "LeftButton")
    print("quests.combat orders", "open=" .. tostring(T.sort.orders.IsOpen()))
    T.head.scripts.OnClick(T.head, "LeftButton")
    T.foldAll.scripts.OnClick(T.foldAll, "LeftButton")
    list:Scroll(2)
    row("Elwynn Forest")
    frame()
    state("quests.combat")
    print("quests.combat folds", tostring(ns.db.questsFolded and ns.db.questsFolded["Elwynn Forest"]))
    items("quests.combat still")
    inCombat, harnessHolds.combat = false, nil
    stateTick()
    fire("PLAYER_REGEN_ENABLED")
    frame()
    state("quests.after combat")
    rows("quests.after combat")
    items("quests.after combat items")

    -- (2026-11-23, the user's) the game's marker in the world at the
    -- waypoint: on at login while the option is; switched off, off once,
    -- then left alone (a /console of the player's own holds); a CVar that
    -- reads nil (Forever's since its 21 November update) is never written,
    -- the option shown greyed; a client that cannot set CVars hides it
    ;(function()
        local P = ns.waypoint
        local get, set, cc = GetCVar, SetCVar, C_CVar
        local cv, writes = { showInGameNavigation = "0" }, 0
        C_CVar = nil
        function GetCVar(k) return cv[k] end
        function SetCVar(k, v) writes = writes + 1; cv[k] = tostring(v) end
        -- the login as waypoint.lua heard it (its own handlers, not the rest)
        local function login()
            for _, fn in ipairs(harnessOnBy["quests\\waypoint.lua"].PLAYER_LOGIN) do fn("PLAYER_LOGIN") end
        end
        local function nav(tag)
            print("quests.navigation " .. tag, "cvar=" .. tostring(cv.showInGameNavigation),
                "option=" .. tostring(ns.db.questsNavigation), "writes=" .. writes,
                "has=" .. tostring(P.Navigation()), "works=" .. tostring(P.NavigationWorks()))
        end
        login()
        nav("login")
        login()
        nav("login again")
        ns.SetOption("questsNavigation", false)
        nav("switched off")
        cv.showInGameNavigation = "1"
        login()
        nav("on by hand, login with it off")
        ns.SetOption("questsNavigation", true)
        cv.showInGameNavigation = "0"
        login()
        nav("on again, login")
        -- Forever's since 21 November: reads nil, nothing written
        cv.showInGameNavigation = nil
        login()
        nav("broken, login")
        ns.SetOption("questsNavigation", false)
        nav("broken, switched off")
        ns.SetOption("questsNavigation", true)
        nav("broken, switched on")
        local read = GetCVar
        GetCVar = nil
        login()
        nav("no reader, login")
        GetCVar = read
        cv.showInGameNavigation, SetCVar = "0", nil
        login()
        nav("reads it but cannot set it")
        GetCVar, SetCVar, C_CVar = get, set, cc
    end)()

    -- 7. the character window stands over it, and its items go
    ToggleCharacter("PaperDollFrame")
    frame()
    state("quests.character")
    items("quests.character items")
    ToggleCharacter("PaperDollFrame")
    frame()
    state("quests.character closed")
    items("quests.character closed items")

    -- 7b. Blizzard's tracker shows itself again: hidden at once, and when
    -- it is protected, in combat, at combat's end
    blizzard:Show()
    print("quests.blizzard again", "shown=" .. tostring(blizzard.shown))
    W.protected, inCombat = true, true
    blizzard:Show()
    print("quests.blizzard combat", "shown=" .. tostring(blizzard.shown))
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    print("quests.blizzard after combat", "shown=" .. tostring(blizzard.shown))
    W.protected = false

    -- 8. a shorter screen: the wheel over a row scrolls, and the items follow
    list.body.h = 22 * 4
    T.Refresh()
    items("quests.short items")
    local first = list.rows[1]
    first.scripts.OnMouseWheel(first, -1)
    frame()
    state("quests.scrolled")
    rows("quests.scrolled")
    items("quests.scrolled items")
    list:Scroll(-5)
    list.body.h = 22 * 12
    T.Refresh()

    -- 9. Questie redrawn, and its own tracker off
    W.watched[201], W.watched[203] = true, true
    if Z then
        Z.tracked[201], Z.tracked[103] = true, true
        Z.Redrawn()
        frame()
        rows("quests.questie redrawn")
    end
    -- Questie's own tracker off: it no longer hears the quest log's track
    -- box, so its set is stale (102 ticked again, never in it) and the
    -- game's watch decides; the untrack is the game's too, even of a
    -- quest Questie's set still holds (101)
    if Z and not Z.broken then
        Questie.db.profile.trackerEnabled = false
        fire("QUEST_WATCH_LIST_CHANGED")
        frame()
        rows("quests.questie off")
        row("The Fargodeep Mine", "RightButton")
        calls("quests.questie off untrack")
        W.watched[101], Z.tracked[101] = true, true
        Questie.db.profile.trackerEnabled = true
        fire("QUEST_WATCH_LIST_CHANGED")
        frame()
    end
    -- a Questie that raised, mended
    if Z and Z.broken then
        Z.broken = false
        fire("QUEST_LOG_UPDATE")
        frame()
        state("quests.mended")
        rows("quests.mended")
    end

    -- 10. the views. The full one: the ink, fading to the right; the footer
    -- above the medallion's lip, the list down to its rule
    ns.db.questsSort = "level"
    T.Refresh()
    local function view(tag)
        local ink = T.ink
        local g = ink.gradient
        print(tag, "strata=" .. tostring(f.strata) .. "/" .. tostring(layer.strata),
            string.format("scale=%.2f/%.2f", f:GetScale(), layer:GetScale()), "size=" .. tostring(f.w) .. "x" .. tostring(f.h),
            where(f), "dress=" .. tostring(T.dress.shown) .. (g and string.format(" %.2f>%.2f", g[2][4], g[3][4]) or ""),
            "grip=" .. tostring(T.grip.shown), "foot=" .. where(T.footer), "body=" .. where(list.body))
        local icons = {}
        for _, b in ipairs(ns.buffs or {}) do
            if b.shown then icons[#icons + 1] = tostring(b.icon.texture) .. "@" .. where(b) end
        end
        print(tag .. " buffs", #icons > 0 and table.concat(icons, " ") or "none")
        if ns.chat then
            local box = ns.chat.box
            print(tag .. " chat", "box=" .. where(box), "h=" .. tostring(box.h), "level=" .. box:GetFrameLevel()
                .. "<" .. f:GetFrameLevel(), "panel=" .. where(ns.chat.panel), "rule=" .. tostring(T.chatRule.shown)
                .. " " .. where(T.chatRule))
        end
    end
    view("quests.full")
    -- the footer: the settings and the quest log at the left, the list's
    -- own three at the right, each its glyph and its tooltip
    for _, k in ipairs({ "gear", "book", "sort", "foldAll", "view" }) do
        local b = T[k]
        print("quests.footer " .. k, b.glyph, b.w .. "x" .. b.h, where(b), tip(b))
    end
    SetBinding("L", "TOGGLEQUESTLOG")
    print("quests.footer book bound", tip(T.book))
    local open, toggled = ns.OpenOptions, 0
    ns.OpenOptions = function(path) print("quests.footer gear opens", tostring(path)) end
    T.gear.scripts.OnClick(T.gear, "LeftButton")
    ns.OpenOptions = open
    ToggleQuestLog = function() toggled = toggled + 1 end
    T.book.scripts.OnClick(T.book, "LeftButton")
    ToggleQuestLog = nil
    -- MedalUI's own log, while its option is on; Blizzard's when it is off
    print("quests.footer book toggles", toggled, "ours=" .. tostring(_G.MedalUIQuestLog and _G.MedalUIQuestLog.shown))
    _G.MedalUIQuestLog:Hide()
    ns.db.questLog = false
    ToggleQuestLog = function() toggled = toggled + 1 end
    T.book.scripts.OnClick(T.book, "LeftButton")
    ToggleQuestLog = nil
    ns.db.questLog = true
    print("quests.footer book toggles (log off)", toggled)
    -- the Defias Brotherhood's report, as the lines it wraps to
    local function wrapped(tag)
        local out, on = {}, false
        for _, d in ipairs(list.data) do
            if d.quest then on = d.quest.id == 201 elseif on and d.dim then table.insert(out, d.label) end
        end
        print(tag, #out .. " lines", table.concat(out, " / "))
    end
    wrapped("quests.full wrap")
    -- no timeless buffs: the divider from the margin's edge, and back
    local had = {}
    for i = #buffs, 1, -1 do table.insert(had, 1, table.remove(buffs, i)) end
    local function auras()
        for _, u in ipairs(events.UNIT_AURA or {}) do
            u.scripts.OnEvent(u, "UNIT_AURA", "player", { isFullUpdate = true })
        end
    end
    auras()
    view("quests.no buffs")
    for _, b in ipairs(had) do table.insert(buffs, b) end
    auras()
    -- every quest's title stops short of the item column, item or not
    local edges = {}
    for _, r in ipairs(list.rows) do
        if r.shown and r.data.quest then edges[#edges + 1] = tostring(r.label.points.RIGHT[3]) end
    end
    print("quests.title edges", table.concat(edges, " "))
    -- the full view does not move
    T.head.scripts.OnDragStart(T.head)
    print("quests.full drag", "moving=" .. tostring(f.isMoving))
    T.head.scripts.OnDragStop(T.head)
    -- every zone folded, then every zone open
    T.foldAll.scripts.OnClick(T.foldAll, "LeftButton")
    frame()
    state("quests.fold all")
    rows("quests.fold all")
    T.foldAll.scripts.OnClick(T.foldAll, "LeftButton")
    frame()
    state("quests.open all")
    print("quests.open all saved", tostring(ns.db.questsFolded))
    -- the minimal view: its button, its first place and size
    T.view.scripts.OnClick(T.view, "LeftButton")
    frame()
    state("quests.minimal")
    view("quests.minimal")
    -- its shade comes up under the pointer; the box's height
    mouseOver = T.shade
    tick(4)
    shaded("quests.minimal shade")
    mouseOver = false
    tick(5)
    -- a drag by the heading: kept where it was dropped
    harnessDropAt = { "TOPLEFT", "BOTTOMLEFT", 120, 700 }
    T.head.scripts.OnDragStart(T.head)
    T.head.scripts.OnDragStop(T.head)
    harnessDropAt = nil
    local function place(tag)
        local at = ns.db.questsPlace
        print(tag, at and string.format("%s>%s %d,%d %sx%s scale=%s", at.point, at.relative, at.x, at.y,
            tostring(at.w), tostring(at.h), tostring(at.scale)) or "none")
    end
    place("quests.dragged")
    view("quests.dragged")
    -- the grip: a narrower box, and the long objective wraps to it
    harnessSizeTo = { 340, 300 }
    T.grip.scripts.OnMouseDown(T.grip, "LeftButton")
    T.grip.scripts.OnMouseUp(T.grip, "LeftButton")
    harnessSizeTo = nil
    frame()
    place("quests.sized")
    view("quests.sized")
    wrapped("quests.sized wrap")
    items("quests.sized items")
    -- Ctrl-wheel scales, the anchor staying put on the screen; a plain
    -- wheel scrolls
    modsDown.CTRL = true
    T.head.scripts.OnMouseWheel(T.head, 1)
    place("quests.scaled")
    view("quests.scaled")
    for _ = 1, 30 do T.head.scripts.OnMouseWheel(T.head, 1) end
    place("quests.scaled most")
    for _ = 1, 30 do T.head.scripts.OnMouseWheel(T.head, -1) end
    place("quests.scaled least")
    modsDown.CTRL = nil
    list.body.h = 22 * 4
    T.Refresh()
    T.head.scripts.OnMouseWheel(T.head, -1)
    frame()
    state("quests.heading wheel")
    list:Scroll(-5)
    list.body.h = 22 * 12
    -- in combat: the view, a drag, the grip and the scale change nothing
    inCombat = true
    fire("PLAYER_REGEN_DISABLED")
    T.view.scripts.OnClick(T.view, "LeftButton")
    T.head.scripts.OnDragStart(T.head)
    print("quests.combat drag", "moving=" .. tostring(f.isMoving))
    T.head.scripts.OnDragStop(T.head)
    harnessSizeTo = { 500, 500 }
    T.grip.scripts.OnMouseDown(T.grip, "LeftButton")
    T.grip.scripts.OnMouseUp(T.grip, "LeftButton")
    harnessSizeTo = nil
    modsDown.CTRL = true
    T.head.scripts.OnMouseWheel(T.head, 1)
    modsDown.CTRL = nil
    frame()
    print("quests.combat view", tostring(ns.db.questsView))
    place("quests.combat place")
    view("quests.combat view")
    -- the options page in combat: the view waits for regen
    ns.SetOption("questsView", "full")
    frame()
    view("quests.combat option")
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    frame()
    view("quests.regen option")
    ns.SetOption("questsView", "minimal")
    frame()
    -- the options' Reset, then the full view again
    ns.SetOption("questsPlace", false)
    frame()
    place("quests.reset")
    view("quests.reset")
    T.view.scripts.OnClick(T.view, "LeftButton")
    frame()
    state("quests.full again")
    view("quests.full again")
    mouseOver = T.shade
    tick(4)
    shaded("quests.full shade")
    mouseOver = false
    -- with no chat box (the chat panel off), the full view is a frame of
    -- its own on the strip, the margin and the buffs at its foot; and back
    local chat = ns.chat
    ns.chat = nil
    T.Layout()
    view("quests.no chat")
    T.view.scripts.OnClick(T.view, "LeftButton")
    frame()
    view("quests.no chat minimal")
    T.view.scripts.OnClick(T.view, "LeftButton")
    ns.chat = chat
    T.Layout()
    view("quests.chat again")
    do
        -- the reach: a box of its own from the screen's top to the chat
        -- box's top edge, its foot open (no band rule)
        local r = ns.chat.reach
        local pts = {}
        for i = 1, r:GetNumPoints() do
            local p, rel, rp, x, y = r:GetPoint(i)
            pts[#pts + 1] = string.format("%s>%s:%s %d,%d", p, rel and rel:GetName() or "?", rp, x, y)
        end
        table.sort(pts)
        local dress
        for _, c in ipairs({ r:GetChildren() }) do if c.rule then dress = c end end
        print("quests.reach", table.concat(pts, " "), "level=" .. r:GetFrameLevel() .. "/" .. ns.chat.box:GetFrameLevel(),
            "rule=" .. tostring(dress.rule.shown))
    end

    -- each view hidden on its own options: until the pointer is over it, and
    -- in combat (the secure items by the game's driver, the rest taking no mouse)
    local function hidden(tag)
        tick(10)
        print(tag, string.format("alpha=%.2f items=%.2f", f:GetAlpha(), layer:GetAlpha()),
            "items shown=" .. tostring(layer.shown),
            "driver=" .. tostring(layer.stateDrivers and layer.stateDrivers.visibility),
            "head mouse=" .. tostring(T.head.mouse), "footer mouse=" .. tostring(T.gear.mouse),
            "row mouse=" .. tostring(list.rows[1] and list.rows[1].mouse),
            string.format("reach=%s %.2f", tostring(ns.chat.reach.shown), ns.chat.reach:GetAlpha()))
    end
    local function combat(on)
        inCombat = on
        harnessHolds.combat = on or nil
        fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        stateTick()
    end
    hidden("quests.hide none")
    ns.SetOption("questsFullMouseover", true)
    hidden("quests.hide mouseover away")
    -- laid out again while hidden: the reach stays as faded as the list
    T.Layout()
    print("quests.hide relaid", string.format("reach=%.2f", ns.chat.reach:GetAlpha()))
    mouseOver = f
    hidden("quests.hide mouseover over")
    -- the pointer against the screen's edge, beside the tracker (2026-11-11:
    -- it hid there): still over it
    mouseOver = { beside = f }
    hidden("quests.hide mouseover at the screen's edge")
    mouseOver = false
    ns.SetOption("questsFullMouseover", false)
    ns.SetOption("questsFullCombat", true)
    hidden("quests.hide combat, out of it")
    combat(true)
    hidden("quests.hide combat, in it")
    combat(false)
    hidden("quests.hide combat, after it")
    -- turned off in combat: it waits for combat's end, and the items come
    -- back then, before the driver's next update
    combat(true)
    ns.SetOption("questsFullCombat", false)
    inCombat, harnessHolds.combat = false, nil
    fire("PLAYER_REGEN_ENABLED")
    hidden("quests.hide combat, turned off in it")
    ns.SetOption("questsFullCombat", true)
    -- the minimal view: its own options, not the full view's
    T.view.scripts.OnClick(T.view, "LeftButton")
    frame()
    combat(true)
    hidden("quests.hide minimal, in combat")
    combat(false)
    ns.SetOption("questsMinimalMouseover", true)
    hidden("quests.hide minimal mouseover")
    ns.SetOption("questsMinimalMouseover", false)
    ns.SetOption("questsFullCombat", false)
    T.view.scripts.OnClick(T.view, "LeftButton")
    frame()
    hidden("quests.hide off again")

    -- 12. reading. The pointer over an objective lights its quest and all
    -- its objectives; away, none. Each row's glow (glows=, every row that
    -- may glow) is its HIGHLIGHT, the game's under the pointer alone: the
    -- row under it shows over its quest's light
    T.Refresh()
    local function lit(tag)
        local out = {}
        for i, r in ipairs(list.rows) do
            if r.shown and r.lit.shown then table.insert(out, i .. ":" .. plain(r.label.text):sub(1, 12)) end
        end
        local glows = 0
        for _, r in ipairs(list.rows) do if r.shown and r.glow.shown then glows = glows + 1 end end
        print(tag, #out > 0 and table.concat(out, " ") or "none", "glows=" .. glows)
    end
    local over
    for _, r in ipairs(list.rows) do
        if r.shown and r.label.text:find("Defias Messenger", 1, true) then over = r end
    end
    over.scripts.OnEnter(over)
    lit("quests.lit")
    print("quests.lit tip", "owner=" .. tostring(GameTooltip.owner == over))
    over.scripts.OnClick(over, "LeftButton")
    calls("quests.lit click")
    -- an objective's row: Shift puts its line in the chat box (as the quest
    -- page's button), its tooltip saying so; Shift+right still tracks
    ;(function()
        local orow
        for _, r in ipairs(list.rows) do
            if r.shown and r.data and r.data.objective then orow = r break end
        end
        local linked, insert, modified, tipKeys = {}, ChatEdit_InsertLink, IsModifiedClick, ns.TipKeys
        ChatEdit_InsertLink = function(l) table.insert(linked, tostring(l)) return true end
        local shift = "?"
        ns.TipKeys = function(keys)
            for _, k in ipairs(keys) do if k[3] == "Shift" then shift = k[4] end end
            return tipKeys(keys)
        end
        orow.scripts.OnEnter(orow)
        ns.TipKeys = tipKeys
        IsModifiedClick = function(action) return action == "CHATLINK" and modsDown.SHIFT end
        modsDown.SHIFT = true
        orow.scripts.OnClick(orow, "LeftButton")
        modsDown.SHIFT = false
        print("quests.objective shift-click", "row=" .. plain(orow.label.text), "linked=" .. table.concat(linked, ","),
            "tip shift=" .. shift)
        IsModifiedClick, ChatEdit_InsertLink = modified, insert
        print("quests.objective glow", "mouse=" .. tostring(orow:IsMouseEnabled()),
            "glow=" .. tostring(orow.glow.shown) .. " layer=" .. tostring(orow.glow.layer),
            "lit=" .. tostring(orow.lit.shown))
        orow.scripts.OnLeave(orow)
        over.scripts.OnEnter(over)
    end)()
    -- the rows drawn again under it (a scroll): the light keeps to its quest
    list:Scroll(1)
    lit("quests.lit scrolled")
    list:Scroll(-1)
    over.scripts.OnLeave(over)
    lit("quests.unlit")
    -- one quest's rows, shown or scrolled past: its lead and words
    local function quest(tag, id)
        local out = {}
        for _, d in ipairs(list.data) do
            if d.group == id then
                table.insert(out, (d.badge and ("{" .. (d.badge.atlas or d.badge.file:match("[^\\]+$")) .. "} ") or "") .. (LEADS[d.lead] or "")
                    .. plain(d.label) .. (d.dim and "(dim)" or ""))
            end
        end
        print(tag, table.concat(out, " | "))
    end
    -- each lead as drawn: the dot, the stem (to the middle on the last), the
    -- branch to the words, and where the words start
    local function leads(tag)
        local seen, out = {}, {}
        for _, r in ipairs(list.rows) do
            local kind = r.shown and r.data.lead
            if kind and not seen[kind] then
                seen[kind] = true
                local st, sb, b = r.stem.points.TOPLEFT, r.stem.points.BOTTOMLEFT, r.branch.points
                table.insert(out, string.format("%s dot=%s stem=%s branch=%s label=%d", kind,
                    r.dot.shown and tostring(r.dot.points.CENTER[3]) or "-",
                    r.stem.shown and (st[3] .. ":" .. st[4] .. ">" .. sb[4]) or "-",
                    r.branch.shown and (b.LEFT[3] .. ">" .. b.RIGHT[3]) or "-", r.label.points.LEFT[3]))
            end
        end
        print(tag, table.concat(out, " | "))
    end
    quest("quests.bullets 201", 201)
    leads("quests.bullet leads")
    -- the tree: the finished objectives risen, on its branches
    ns.SetOption("questsTree", true)
    frame()
    rows("quests.tree")
    quest("quests.tree 201", 201)
    list:Scroll(8)
    leads("quests.tree leads")
    list:Scroll(-8)
    -- a daily's marks, blue: its ! and, once it is done, its ?
    W.byId(101).frequency = 1
    fire("QUEST_LOG_UPDATE")
    frame()
    rows("quests.daily")
    W.byId(101).complete = true
    fire("QUEST_LOG_UPDATE")
    frame()
    rows("quests.daily ready")
    W.byId(101).complete, W.byId(101).frequency = nil, nil
    -- the marks without the client's atlases: the gossip window's, tinted
    -- (the Classic world has no C_Texture: the same, with none at all)
    local hadTexture = C_Texture
    C_Texture = C_Texture or {}
    local atlases = C_Texture.GetAtlasInfo
    C_Texture.GetAtlasInfo = function() end
    T.Refresh()
    local marks = {}
    for _, r in ipairs(list.rows) do
        if r.shown and r.badge.shown then
            table.insert(marks, string.format("%s %s %s%s", tostring(r.data.quest.id), tostring(r.badge.texture):match("[^\\]+$"),
                c3(r.badge.vertex), r.badge.desaturated and " desat" or ""))
        end
    end
    print("quests.marks filed", table.concat(marks, " | "))
    C_Texture.GetAtlasInfo = atlases
    C_Texture = hadTexture
    -- the fonts and sizes: every row as tall as the larger, the marks and
    -- the items with them; in combat, waiting for its end
    local function type_(tag)
        local q, o
        for _, r in ipairs(list.rows) do
            if r.shown and r.data.quest and not q then q = r end
            if r.shown and r.data.lead and not o then o = r end
        end
        print(tag, "row=" .. list.row, "h=" .. tostring(q.h), "title=" .. tostring(q.label.font[1]):match("[^\\]+$")
            .. "/" .. q.label.font[2], "objective=" .. tostring(o.label.font[1]):match("[^\\]+$") .. "/" .. o.label.font[2],
            "mark=" .. tostring(q.badge.w), "wrap=" .. tostring(T.measure.font[1]):match("[^\\]+$") .. "/"
            .. T.measure.font[2])
    end
    type_("quests.type")
    combat(true)
    ns.SetOption("questsTitleSize", 18)
    frame()
    -- a quest's count changing then redraws in place: the size still waits
    fire("QUEST_LOG_UPDATE")
    type_("quests.type combat")
    combat(false)
    frame()
    type_("quests.type after combat")
    ns.SetOption("questsObjectiveFont", "friz")
    ns.SetOption("questsObjectiveSize", 20)
    frame()
    type_("quests.type objectives")
    rows("quests.type rows")
    items("quests.type items")
    ns.SetOption("questsObjectiveFont", "lsm:Gone")
    frame()
    harnessBeside("quests tips", MedalUIQuests)
    type_("quests.type font gone")

    -- the left-edge tray (strips/tray.lua): out of sight; the pointer at
    -- the left edge, mid-height, slides it out; its tabs, lit when open; a
    -- click on the character's opens and closes the window, the tracker's
    -- hides and shows the tracker (the chat box down with it); the pointer
    -- away, it goes after a moment; not with the game menu open, nor with
    -- something on the cursor; the other tabs added
    do
        local Y = ns.tray
        local rail, driver = Y.rail, Y.driver
        local cx, cy = 600, 384
        local cursorWas = GetCursorPosition
        function GetCursorPosition() return cx, cy end
        local charFrame = _G.CharacterFrame or CreateFrame("Frame", "CharacterFrame", UIParent)
        charFrame:Hide()
        local toggleWas = ToggleCharacter
        function ToggleCharacter(page)
            table.insert(W.calls, "ToggleCharacter " .. tostring(page))
            charFrame:SetShown(not charFrame:IsShown())
        end
        local reach = {}
        local reachWas = ns.chat and ns.chat.Reach
        if ns.chat then ns.chat.Reach = function(up, alpha) table.insert(reach, tostring(up)); reachWas(up, alpha) end end
        Y.Layout()
        local function tick(n, dt) for _ = 1, n or 1 do driver.scripts.OnUpdate(driver, dt or 0.05) end end
        local function state(tag)
            local tabs = {}
            for i, tab in ipairs(Y.used) do
                tabs[i] = tab.key .. (tab.IsOpen() and "*" or "")
            end
            local p = rail.points and rail.points.LEFT
            print(tag, "shown=" .. tostring(rail.shown), "alpha=" .. string.format("%.2f", rail.alpha or 1),
                "x=" .. tostring(p and p[3]) .. ",y=" .. (p and p[4] and string.format("%.0f", p[4]) or "nil"), "size=" .. tostring(rail.w) .. "x" .. tostring(rail.h),
                table.concat(tabs, " "), "tracker=" .. tostring(f.shown), "hidden=" .. tostring(ns.db.questsHidden),
                #W.calls > 0 and table.concat(W.calls, ", ") or "", #reach > 0 and ("reach=" .. table.concat(reach, ",")) or "")
            W.calls, reach = {}, {}
        end
        local function tab(key)
            for _, b in ipairs({ rail:GetChildren() }) do
                if b.tab and b.tab.key == key and b.shown then return b end
            end
        end
        local function tip(b)
            local lines, add = {}, GameTooltip.AddLine
            GameTooltip.AddLine = function(_, t) table.insert(lines, t) end
            b.scripts.OnEnter(b)
            GameTooltip.AddLine = add
            b.scripts.OnLeave(b)
            return tostring(GameTooltip.text) .. (#lines > 0 and (" / " .. table.concat(lines, " / ")) or "")
        end
        W.calls = {}
        tick(3)
        state("tray at rest")
        cx = 1
        tick(6)                 -- Time to appear (0.15s by default), then the slide
        state("tray at the edge")
        local cb = tab("character")
        print("tray glyphs", tab("character").glyph.texture:match("[^\\]+$"), tab("quests").glyph.texture:match("[^\\]+$"),
            "tab=" .. tostring(cb.w) .. "x" .. tostring(cb.h))
        print("tray tips", tip(cb), tip(tab("quests")))
        cb.scripts.OnClick(cb)
        print("tray tip open", tip(cb))
        tick()
        state("tray character opened")
        print("tray character lit", "wash=" .. tostring(cb.wash.shown), "bar=" .. tostring(cb.bar.shown),
            "glyph=" .. string.format("%.2f,%.2f,%.2f@%.2f", cb.glyph.vertex[1], cb.glyph.vertex[2], cb.glyph.vertex[3],
            cb.glyph.alpha or 1))
        -- closed by its key (or Escape): the tab unlit at the next poll
        charFrame:Hide()
        tick()
        print("tray character closed elsewhere", "lit=" .. tostring(cb.lit), "wash=" .. tostring(cb.wash.shown))
        local qb = tab("quests")
        qb.scripts.OnClick(qb)
        tick()
        state("tray tracker hidden")
        qb.scripts.OnClick(qb)
        tick()
        state("tray tracker shown")
        -- the pointer away: it stays a moment, then goes
        cx = 600
        tick(2)
        state("tray pointer away, a moment")
        tick(12)
        state("tray pointer away")
        -- Time to appear: held at the edge that long first; a pass along it
        -- brings nothing, and the rail on its way out comes back at once
        ns.SetOption("trayDelay", 0.5)
        cx = 1
        tick(4)
        state("tray delay, at the edge 0.2s")
        cx = 600
        tick(2)
        cx = 1
        tick(4)
        state("tray delay, passed by and back 0.2s")
        tick(10)
        state("tray delay, at the edge 0.7s")
        cx = 600
        tick(9)
        state("tray delay, going")
        cx = 1
        tick(1)
        state("tray delay, on its way out, back")
        cx = 600
        tick(30)
        ns.SetOption("trayDelay", 0.15)
        -- the game menu open, or something held: the edge does nothing
        cx = 1
        GameMenuFrame = GameMenuFrame or CreateFrame("Frame", "GameMenuFrame", UIParent)
        GameMenuFrame:Show()
        tick(6)
        state("tray with the game menu")
        GameMenuFrame:Hide()
        local infoWas = GetCursorInfo
        function GetCursorInfo() return "item", 6948 end
        tick(6)
        state("tray with an item held")
        GetCursorInfo = infoWas
        -- it opens where the pointer touches the edge, kept on screen: near
        -- the top, held under it; low, held over the strip; touched along
        -- the edge elsewhere, it moves there; on the rail, it stays
        cx = 600
        tick(20)
        cx, cy = 1, 740
        tick(6)
        state("tray at the edge, near the top")
        cy = 5
        tick(2)
        state("tray at the edge, by the strip")
        cy = 500
        tick(2)
        state("tray moved along the edge")
        cy = 384
        -- every tab on: the rail taller, the tabs in order
        ns.SetOption("trayLFG", true)
        ns.SetOption("trayChatLog", true)
        tick(6)
        state("tray more tabs")
        ns.SetOption("trayLFG", false)
        ns.SetOption("trayChatLog", false)
        ns.SetOption("trayCharacter", false)
        ns.SetOption("trayQuests", false)
        cx = 1
        tick(20)
        state("tray no tabs")
        ns.SetOption("trayCharacter", true)
        ns.SetOption("trayQuests", true)
        -- (2026-12-12) the left edge's own switch: off, no rail
        ns.SetOption("trayLeft", false)
        cx, cy = 1, 384
        tick(20)
        state("tray left edge off")
        ns.SetOption("trayLeft", true)
        cx = 600
        tick(20)

        -- (in a function of its own: the main chunk's locals are at Lua's limit)
        ;(function()
        -- the top edge's draw (strips/traytop.lua): the pointer at the top
        -- slides it down there, centred, kept on screen; its tabs the quick
        -- windows (options/quick.lua), each opened under its tab, lit, a
        -- second click closing it, one at a time; the top-left corner the
        -- left draw's; a tab unticked drops; the edge off, nothing
        local Z, Q = ns.trayTop, ns.quick
        local top = Z.rail
        -- this pass's screen has no width: a 16:9 one for the top edge
        local widthWas = UIParent.GetWidth
        function UIParent:GetWidth() return 1365 end
        local sh, sw = UIParent:GetHeight(), UIParent:GetWidth()
        local function ztick(n) for _ = 1, n or 1 do Z.driver.scripts.OnUpdate(Z.driver, 0.05) end end
        local function both(n) tick(n); ztick(n) end
        local function zstate(tag)
            local tabs = {}
            for i, t in ipairs(Z.used) do tabs[i] = t.key .. (t.IsOpen() and "*" or "") end
            local p = top.points and top.points.TOP
            print(tag, "top=" .. tostring(top.shown) .. "@" .. (p and string.format("%.0f,%.0f", p[3], p[4]) or "-")
                .. " " .. tostring(top.w) .. "x" .. tostring(top.h),
                "left=" .. tostring(rail.shown), table.concat(tabs, " "),
                "quick=" .. tostring(Q.IsOpen() and Q.window.title.text or "-"))
        end
        local function ztab(key)
            for _, b in ipairs({ top:GetChildren() }) do
                if b.tab and b.tab.key == key and b.shown then return b end
            end
        end
        cx, cy = 400, sh - 1
        both(6)
        zstate("traytop at the top edge")
        cx = 2
        both(20)
        zstate("traytop corner")
        cx = sw - 2
        both(20)
        zstate("traytop near the right")
        cx = 400
        both(4)
        local gb = ztab("groups")
        gb.scripts.OnClick(gb)
        ztick()
        local wp = Q.window.points and Q.window.points.TOP
        print("traytop groups opened", "lit=" .. tostring(gb.lit), "bar=" .. tostring(gb.bar.shown),
            "window at=" .. (wp and string.format("%.0f,%.0f", wp[3], wp[4]) or "-"),
            "tab at=" .. string.format("%.0f", Z.TabX(gb)), "h=" .. tostring(Q.window.h))
        zstate("traytop groups open")
        local ob = ztab("overhead")
        ob.scripts.OnClick(ob)
        ztick()
        zstate("traytop overhead open")
        ob.scripts.OnClick(ob)
        ztick()
        zstate("traytop overhead closed")
        ns.SetOption("trayTopResource", false)
        ztick()
        zstate("traytop resource unticked")
        ns.SetOption("trayTopResource", true)
        ns.SetOption("trayTop", false)
        cx = 400
        both(20)
        zstate("traytop edge off")
        ns.SetOption("trayTop", true)
        cx, cy = 600, 384
        both(30)

        -- the quick windows' rows: the pages' own specs, a click setting the
        -- option, a change elsewhere redrawn, greyed with their part
        for _, set in ipairs(Q.SETS) do
            Q.Show(set.id, 400, 40)
            local o, same = {}, true
            for _, row in ipairs(set.rows) do
                local spec = row.key and ns.OptionSpec(row.key) or ns.OptionSpec(nil, row.button)
                o[#o + 1] = (row.key or row.button) .. (spec and "" or "(missing)")
            end
            local on = 0
            for _, r in ipairs(Q.bodies[set.id].rows) do if r.on then on = on + 1 end end
            print("quick " .. set.id, Q.window.title.text, Q.window.where.text, "rows=" .. table.concat(o, ","),
                "drawn=" .. #Q.bodies[set.id].rows, "on=" .. on, "h=" .. tostring(Q.window.h))
        end
        Q.Show("groups", 400, 40)
        local spec = ns.OptionSpec("groupManaBright")
        local was = ns.db.groupManaBright
        ns.SetOption("groupManaBright", not was)
        print("quick set elsewhere", "db=" .. tostring(ns.db.groupManaBright), "spec same=" .. tostring(
            spec == ns.OptionSpec("groupManaBright")))
        ns.SetOption("groupManaBright", was)
        -- greyed with their part: the overhead's rows hang on its page's
        -- switch, not on needs of their own
        Q.Show("overhead", 400, 40)
        local wasPart = ns.db.overhead
        ns.db.overhead = false
        Q.Refresh("overhead")
        local on = 0
        for _, r in ipairs(Q.bodies.overhead.rows) do if r.on then on = on + 1 end end
        print("quick part off", "open=" .. tostring(Q.IsOpen("overhead")), "on=" .. on)
        ns.db.overhead = wasPart
        Q.Refresh("overhead")
        Q.Close()
        print("quick closed", "open=" .. tostring(Q.IsOpen()), "lit=" .. tostring(ztab("resource")
            and ztab("resource").lit))
        UIParent.GetWidth = widthWas
        end)()
        GetCursorPosition, ToggleCharacter = cursorWas, toggleWas
        if reachWas then ns.chat.Reach = reachWas end
    end
end
-- the scroll bars built so far: an iron window's (the quest log's, the
-- drop quests') with the steel pill, the others with the gold line
-- (window/scroller.lua asks window/shell.lua which it is building)
if pass.quest then
    local iron, gold = 0, 0
    for _, sc in ipairs(ns.window.harnessBars or {}) do
        if sc.bar and sc.bar.pill then iron = iron + 1 else gold = gold + 1 end
    end
    print("scroll bars", "iron=" .. iron, "gold=" .. gold)
end
return true
