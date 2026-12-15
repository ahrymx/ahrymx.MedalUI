-- tools/harness/questlog.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local events, modsDown, ns, pass, secret = H.events, H.modsDown, H.ns, H.pass, H.secret
if pass.questLog then (function()
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local W = questWorld
    local QL, QD, QP = ns.questLog, ns.questDrop, ns.questPage
    local f = _G.MedalUIQuestLog
    print("questlog", "box=" .. tostring(f ~= nil), "setting=" .. tostring(ns.db.questLog),
        "shown=" .. tostring(f and f.shown))
    if not f then return end
    local function calls(tag)
        print(tag, #W.calls > 0 and table.concat(W.calls, ", ") or "none")
        W.calls = {}
    end
    local function box(tag, r)
        local ok, q = pcall(resolve, r)
        print(tag, ok and q and string.format("%.0f,%.0f-%.0f,%.0f", q[1], q[2], q[3], q[4]) or "unresolved")
    end
    local function c3(c) return c and string.format("%.2f,%.2f,%.2f", c[1], c[2], c[3]) or "-" end
    local function tipOf(b)
        local lines, add, two = {}, GameTooltip.AddLine, GameTooltip.AddDoubleLine
        GameTooltip.AddLine = function(_, t) table.insert(lines, t) end
        -- a key line: its mouse glyph as [left], [right] or [middle]
        GameTooltip.AddDoubleLine = function(_, l, r)
            table.insert(lines, (tostring(l):gsub("|T[^|]*mouse%-(%a+)[^|]*|t", "[%1]")) .. " || " .. (tostring(r):gsub("|T[^|]*mouse%-(%a+)[^|]*|t", "[%1]")))
        end
        b.scripts.OnEnter(b)
        GameTooltip.AddLine, GameTooltip.AddDoubleLine = add, two
        local t = tostring(GameTooltip.text) .. (#lines > 0 and (" / " .. table.concat(lines, " / ")) or "")
        if b.scripts.OnLeave then b.scripts.OnLeave(b) end
        return t
    end
    local function rows(tag)
        local out = {}
        for _, r in ipairs(QL.rows) do
            if r.shown then
                local d = r.data
                -- (2026-11-27) a zone: its plate's chevron (+ turned a quarter:
                -- folded), name, count chip and levels; its card's foot: "_"
                if d.zone then
                    table.insert(out, ((r.chev.rotation or 0) ~= 0 and "+" or "-") .. r.zone.text .. " ("
                        .. r.count.text .. ") " .. tostring(r.levels.text) .. " [" .. r.eye.glyph
                        .. string.format("@%.2f", r.eye.icon.alpha or 1) .. "]")
                elseif d.foot then
                    table.insert(out, "_")
                else
                    table.insert(out, string.format("%s%s%s %s(%s) xp=%s item=%s coin=%s%s%s", tostring(r.lvl.text),
                        r.dark.shown and "/" or " ", r.title.text, r.badge.shown and "{mark}" or "",
                        c3(r.title.textColor), r.xp.text, tostring(r.item.text):find("\\tick:") and "yes" or "no",
                        r.coin.text, r.rule.shown and "" or " norule", r.mark.shown and " OPEN" or ""))
                end
            end
        end
        print(tag, "count=" .. tostring(QL.count.text), #out > 0 and table.concat(out, " | ") or "none")
    end
    local function row(label)
        for _, r in ipairs(QL.rows) do
            local d = r.shown and r.data
            if d and (d.zone and d.zone.name == label or d.quest and d.quest.title == label) then return r end
        end
    end
    local function watched()
        local ids = {}
        for id in pairs(W.watched) do table.insert(ids, id) end
        table.sort(ids)
        return table.concat(ids, ",")
    end
    local function seg(row_, key) return row_.byKey[key] end
    local function segState(row_)
        local out = {}
        for _, b in ipairs(row_.buttons) do
            if b.shown then
                local icon = b.icon.shown and b.icon.texture and ("<" .. tostring(b.icon.texture):match("[^\\]+$") .. ">")
                -- (2026-12-06, iron) a glyph and its word: both
                if icon and b.glyphed then icon = icon .. " " .. tostring(b.label.text) end
                table.insert(out, (icon or b.label.text) .. (b.enabled and "" or "/off") .. (b.selected and "*" or "")
                    .. (b.lit and "~lit" or ""))
            end
        end
        return table.concat(out, " | ")
    end

    -- 1. at login: built, hidden; the key bound to ours, the map's panel gone
    print("questlog keys", "L=" .. tostring(W.bound.L), "map cvar=" .. tostring(W.cvars and W.cvars.questLogOpen),
        "panel toggle=" .. tostring(WorldMapFrame and WorldMapFrame.SidePanelToggle.shown),
        "escape=" .. tostring(UISpecialFrames and table.concat(UISpecialFrames, ","):find("MedalUIQuestLog") ~= nil))
    -- 2. the key opens it, over the side panel
    MedalUIToggleQuestLog()
    -- (2026-11-27) tall enough for every zone's card and its quests
    QL.body.h = 20 * 20
    QL.Refresh()
    print("questlog open", "shown=" .. tostring(f.shown))
    box("questlog window", f)
    do
        local bg
        for _, t in ipairs(f.all_ or {}) do
            if t.kind == "Texture" and t.color and t.color[4] and t.color[1] == ns.colors.ink[1] then bg = t end
        end
        print("questlog ink", bg and string.format("%.2f", bg.color[4]) or "none")
        local out = {}
        for _, b in ipairs(QL.foot.buttons) do
            if b.shown then table.insert(out, b.label.text .. "@" .. b.points.TOPLEFT[3] .. "+" .. tostring(b.w)) end
        end
        print("questlog margin", "h=" .. tostring(QL.foot.h), table.concat(out, " "))
    end
    rows("questlog rows")
    -- (2026-11-27, pick D) the look: leather under a vignette, the search in
    -- its rail, the fold on its knob, each zone a glass card with a plate
    -- along its top, its quests inside, a foot closing it
    QL_look = function(tag)
        local function tex(t)
            if not t then return "nil" end
            local c = t.color or t.vertex
            return tostring(t.texture and t.texture:match("[^\\]+$") or "color")
                .. (c and string.format(" %.2f,%.2f,%.2f@%.2f", c[1], c[2], c[3], c[4] or 1) or "")
                .. (t.shown == false and " HIDDEN" or "")
        end
        local function cut(t) return t.coords and (t.coords[1] .. "-" .. t.coords[2]) or "all" end
        local rl = QL.rail
        local function fall(t)
            local g = t.gradient
            return g and string.format(" fall %.2f,%.2f,%.2f %.2f>%.2f", g[3][1], g[3][2], g[3][3], g[3][4], g[2][4])
                or ""
        end
        print(tag .. " ground", tex(QL.ground), "window's=" .. tostring(QL.ground:GetParent() == f
            and QL.ground.all == f.chrome.bg and QL.shade.all == f.chrome.bg),
            "linen=" .. tostring(f.chrome and f.chrome.linen and f.chrome.linen.shown),
            "shade=" .. tex(QL.shade))
        print(tag .. " rail", "h=" .. tostring(rl.h), rl.slices[1].w .. "|*|" .. rl.slices[3].w,
            tex(rl.slices[1]) .. " " .. cut(rl.slices[1]) .. "/" .. cut(rl.slices[2]) .. "/" .. cut(rl.slices[3]),
            "search in rail=" .. tostring(QL.search:GetParent() == rl),
            "frame hidden=" .. tostring(QL.search.Left.shown == false and QL.search.Middle.shown == false
                and QL.search.Right.shown == false), "glass=" .. tex(QL.search.searchIcon))
        -- where each row sits: its kind's letter and its top
        local at = {}
        for _, r in ipairs(QL.rows) do
            if r.shown and r.data then table.insert(at, r.kind:sub(1, 1) .. -r.points.TOPLEFT[4]) end
        end
        print(tag .. " rows at", table.concat(at, " "))
        print(tag .. " knob", tex(QL.foldAll.knob), QL.foldAll.w .. "x" .. QL.foldAll.h, "glyph=" .. tostring(QL.foldAll.glyph))
        print(tag .. " columns", "lvl x=" .. tostring(QL.columns.lvl.points.LEFT and QL.columns.lvl.points.LEFT[3]),
            "groove=" .. tex(QL.columns.under), "lip=" .. tex(QL.columns.lip))
        local seen = {}
        for _, r in ipairs(QL.rows) do
            local key = r.kind .. (r.glass.shown == false and " bare" or "")
                .. (r.kind == "quest" and r.dark.shown and " untracked" or "")
            if r.shown and r.data and not seen[key] then
                seen[key] = true
                local parts = {}
                for _, k in ipairs({ "glass", "rimL", "rimR", "shadow", "plate", "rule", "lvlBox", "dark" }) do
                    if r[k].shown ~= false then table.insert(parts, k) end
                end
                local tl, br = r.card.points.TOPLEFT, r.card.points.BOTTOMRIGHT
                table.insert(parts, string.format("card %s%s,%s..%s,%s", tl[1] == r.plate and "plate:" or "",
                    tostring(tl[3]), tostring(tl[4]), tostring(br[3]), tostring(br[4])))
                local extra = ""
                if r.kind == "zone" then
                    extra = string.format("chev=%.2f chip w=%s levels=%s plate=%s", r.chev.rotation or 0,
                        tostring(r.chip.w), tostring(r.levels.text), tex(r.plate.slices[2]))
                elseif r.kind == "quest" then
                    extra = "badge=" .. tex(r.lvlFill) .. " rule=" .. tex(r.rule) .. " dark=" .. tex(r.dark)
                        .. string.format(" faded=%.2f,%.2f,%.2f,%.2f,%.2f", r.lvlBox.alpha or 1, r.badge.alpha or 1,
                            r.xp.alpha or 1, r.item.alpha or 1, r.coin.alpha or 1)
                end
                print(tag .. " card " .. key, "h=" .. tostring(r.h), "glass=" .. tex(r.glass) .. fall(r.glass),
                    "rim=" .. tex(r.rimL) .. fall(r.rimL), table.concat(parts, ","), extra)
            end
        end
    end
    QL_look("questlog look")
    print("questlog foot", segState(QL.foot))
    print("questlog tips", "eye=" .. tipOf(row("Elwynn Forest").eye), "row=" .. tipOf(row("The Defias Brotherhood")))
    -- (2026-11-24, the user's: Forever tracks 25 of the log's 40) the
    -- log's count and the tracked count, a half red when full; with no
    -- limit known the tracked count alone; the tip says both
    do
        local function counts(tag)
            QL.Refresh()
            print("questlog counts " .. tag, tostring(QL.count.text), "hold=" .. tostring(QL.count.hold.w))
        end
        counts("under")
        -- (2026-11-24, the user's) under the list, over the margin's
        -- buttons; the search box takes the head's left
        do
            local c, b = QL.count.points.BOTTOMLEFT, QL.body.points.BOTTOMRIGHT
            local sl = QL.search.points.LEFT
            print("questlog counts placed", "count=" .. (c and (tostring(c[1] == QL.body:GetParent()) .. " " .. c[2]
                .. " " .. c[3] .. "," .. c[4]) or "-"), "body foot=" .. (b and tostring(b[4]) or "-"),
                "search left=" .. (sl and tostring(sl[3]) or "-"))
        end
        print("questlog counts tip", tipOf(QL.count.hold))
        -- the tracked count is the rows' ticks (Questie's set while it keeps
        -- one), not the game's own count of its watch
        local num = C_QuestLog.GetNumQuestWatches
        C_QuestLog.GetNumQuestWatches = function() return 2 end
        counts("the game's watch says 2")
        C_QuestLog.GetNumQuestWatches = num
        W.limit = 6
        counts("tracking full")
        W.limit = nil
        local was = MAX_WATCHABLE_QUESTS
        MAX_WATCHABLE_QUESTS = nil
        -- (2026-11-24) Forever says neither limit (nil nil in game) but stops at 25
        counts("no limit given")
        MAX_WATCHABLE_QUESTS = was
        local accept = C_QuestLog.GetMaxNumQuestsCanAccept
        C_QuestLog.GetMaxNumQuestsCanAccept = function() return 7 end
        W.limit = 25
        counts("log full")
        C_QuestLog.GetMaxNumQuestsCanAccept = nil
        local most = MAX_QUESTLOG_QUESTS
        MAX_QUESTLOG_QUESTS = 20
        counts("the old limit")
        MAX_QUESTLOG_QUESTS = most
        C_QuestLog.GetMaxNumQuestsCanAccept = accept
        QL.Refresh()
    end
    -- 3. a fold, and every zone folded and opened
    row("Westfall").scripts.OnClick(row("Westfall"), "LeftButton")
    rows("questlog folded westfall")
    print("questlog fold all tip", tipOf(QL.foldAll))
    QL.foldAll.scripts.OnClick(QL.foldAll)
    rows("questlog all folded")
    QL_look("questlog look folded")
    QL.foldAll.scripts.OnClick(QL.foldAll)
    rows("questlog all open")
    -- 3b. the headings sort each zone's quests: XP, most first; reversed;
    -- back to the log's order; the level, low first; the gold chevron on
    -- the sorted heading, its tip saying what the next click does
    do
        local cols = QL.columns
        local function heads()
            local out = {}
            for _, h in ipairs(cols.heads) do
                table.insert(out, h.text.text .. (h.chev.shown and ("^" .. tostring(h.chev.texture):match("chevron%-(%a+)")) or "")
                    .. (h.text.textColor and h.text.textColor[1] > 0.9 and "*" or ""))
            end
            return table.concat(out, " ")
        end
        local function click(h, tag)
            h.scripts.OnClick(h)
            print(tag .. " heads", heads(), "saved=" .. (ns.db.questLogSort and (ns.db.questLogSort.key .. "/"
                .. ns.db.questLogSort.dir) or "false"))
            rows(tag)
        end
        print("questlog sort tip", tipOf(cols.xp))
        click(cols.xp, "questlog sort xp")
        print("questlog sort tip sorted", tipOf(cols.xp))
        click(cols.xp, "questlog sort xp reversed")
        print("questlog sort tip reversed", tipOf(cols.xp))
        click(cols.xp, "questlog sort none")
        click(cols.lvl, "questlog sort level")
        click(cols.coin, "questlog sort coin")
        click(cols.item, "questlog sort item")
        click(cols.quest, "questlog sort title")
        ns.db.questLogSort = false
        QL.Refresh()
    end
    -- 3c. the sort button by Track all: its dialog over it (the game
    -- menu's options), the tracker's orders as joined keys; a pick sorts
    -- and it stays, the pick held; a click elsewhere shuts it
    do
        local O = QL.orders
        local sortB = QL.foot.byKey.sort
        local function dialog(tag)
            local f_ = O.frame
            local out = {}
            for _, k in ipairs(O.keys) do
                table.insert(out, k.word.text .. (k.held and "*" or "") .. "+" .. tostring(k.w))
            end
            local p = f_.points.BOTTOM
            print(tag, "shown=" .. tostring(O.catcher.shown and f_.shown),
                "at=" .. tostring(p and p[1] == sortB and "sort") .. ":" .. tostring(p and p[2]) .. ","
                .. tostring(p and p[3]) .. "," .. tostring(p and p[4]), "size=" .. tostring(f_.w) .. "x" .. tostring(f_.h),
                table.concat(out, " "), "foot=" .. segState(QL.foot))
        end
        local function pick(word, tag)
            for _, k in ipairs(O.keys) do
                if k.word.text == word then k.scripts.OnClick(k) end
            end
            dialog(tag)
            print(tag, "saved=" .. tostring(ns.db.questLogOrder))
            rows(tag)
        end
        print("questlog order tip", tipOf(sortB))
        sortB.scripts.OnClick(sortB, "LeftButton")
        dialog("questlog order open")
        pick("Level", "questlog order level")
        print("questlog order tip level", tipOf(sortB))
        local realZone = GetRealZoneText
        GetRealZoneText = function() return "Westfall" end
        pick("Zone", "questlog order zone")
        GetRealZoneText = realZone
        O.catcher.scripts.OnClick(O.catcher, "LeftButton")
        dialog("questlog order elsewhere")
        sortB.scripts.OnClick(sortB, "LeftButton")
        pick("Log order", "questlog order log")
        sortB.scripts.OnClick(sortB, "LeftButton")
        dialog("questlog order button again")
    end
    -- 4. a zone's eye: some tracked, so a click tracks the rest; all tracked,
    -- so a click stops tracking them all (the eye struck)
    W.calls = {}
    local eye = row("Elwynn Forest").eye
    eye.scripts.OnClick(eye)
    calls("questlog eye some: track the rest")
    rows("questlog elwynn all tracked")
    eye = row("Elwynn Forest").eye
    eye.scripts.OnClick(eye)
    calls("questlog eye all: untrack")
    rows("questlog elwynn none tracked")
    -- 5. the foot: one button (2026-11-28): Track all while it could track
    -- more, then Untrack all; then track all up to a limit of 4
    local trackB = QL.foot.byKey.track
    print("questlog track button some", trackB.label.text, tipOf(trackB))
    trackB.scripts.OnClick(trackB)
    calls("questlog track all")
    print("questlog track button all", trackB.label.text, tipOf(trackB))
    trackB.scripts.OnClick(trackB)
    calls("questlog untrack all")
    print("questlog track button none", trackB.label.text)
    W.limit = 4
    print("questlog track tip", tipOf(QL.foot.byKey.track))
    QL.foot.byKey.track.scripts.OnClick(QL.foot.byKey.track)
    calls("questlog track all (limit 4)")
    print("questlog watched", watched())
    print("questlog track button at limit", trackB.label.text)
    W.limit = 25
    -- 6. (2026-12-02, the user's: "never just right click by itself") a
    -- plain right click does nothing; Ctrl+right tracks; again, stops
    local r = row("Seek Out the Ashtongue")
    r.scripts.OnClick(r, "RightButton")
    calls("questlog right click")
    r = row("Seek Out the Ashtongue")
    modsDown.CTRL = true
    r.scripts.OnClick(r, "RightButton")
    modsDown.CTRL = nil
    calls("questlog ctrl+right click")
    r = row("Seek Out the Ashtongue")
    modsDown.CTRL = true
    r.scripts.OnClick(r, "RightButton")
    modsDown.CTRL = nil
    calls("questlog right click again")
    -- Ctrl: the waypoint, its row washed, its distance after its title; again, cleared
    modsDown.CTRL = true
    r = row("Red Leather Bandanas")
    r.scripts.OnClick(r, "LeftButton")
    calls("questlog ctrl")
    fire("SUPER_TRACKING_CHANGED")
    QL.Refresh()
    r = row("Red Leather Bandanas")
    print("questlog waypoint", "wash=" .. tostring(r.wash.shown), "far=" .. tostring(r.far.shown and r.far.text),
        "after=" .. tostring(r.far.points.LEFT[1] == r.badge and "mark" or r.far.points.LEFT[1] == r.title and "title"),
        "title w=" .. tostring(r.title.w))
    W.far = 57
    ns.waypoint.clock.scripts.OnUpdate(ns.waypoint.clock, 1)
    print("questlog waypoint nearer", "far=" .. tostring(row("Red Leather Bandanas").far.text))
    r.scripts.OnClick(r, "LeftButton")
    modsDown.CTRL = nil
    calls("questlog ctrl again")
    fire("SUPER_TRACKING_CHANGED")
    QL.Refresh()
    print("questlog waypoint cleared", "wash=" .. tostring(row("Red Leather Bandanas").wash.shown))
    W.far = 142.4
    -- 7. the search: the words in any order, folded zones too
    QL.foldAll.scripts.OnClick(QL.foldAll)
    QL.search:SetText("bandanas red")
    QL.search.scripts.OnTextChanged(QL.search)
    rows("questlog search")
    QL.search:SetText("nothing like it")
    QL.search.scripts.OnTextChanged(QL.search)
    rows("questlog search none")
    QL.search:SetText("")
    QL.search.scripts.OnTextChanged(QL.search)
    QL.foldAll.scripts.OnClick(QL.foldAll)

    -- 8. a quest's page: its words, rewards and buttons
    r = row("Princess Must Die!")
    r.scripts.OnClick(r, "LeftButton")
    local page = _G.MedalUIQuestPage
    QP.child.w = 400
    -- (2026-12-06) the foot's row measured by its anchors, as the game does
    -- (its keys drop their words when they would not fit)
    QP.band.predict = true
    QP.Refresh()
    -- Escape (the game hides UISpecialFrames' shown frames, the page's
    -- stand-in among them): the floating page closes its own way, and opens
    -- again on a click
    do
        local listed = false
        for _, n in ipairs(UISpecialFrames) do if n == "MedalUIQuestPageEscape" then listed = true end end
        local before = page.shown ~= false
        -- only the page's: the log, listed too, stays open for what follows
        _G.MedalUIQuestPageEscape:Hide()
        print("questpage.escape", "listed=" .. tostring(listed), "open=" .. tostring(before)
            .. ">" .. tostring(page.shown ~= false), "stand-in=" .. tostring(page.shown == false
            and _G.MedalUIQuestPageEscape.shown ~= false))
        r.scripts.OnClick(r, "LeftButton")
        QP.Refresh()
        print("questpage.escape reopened", "open=" .. tostring(page.shown ~= false),
            "stand-in=" .. tostring(_G.MedalUIQuestPageEscape.shown ~= false))
    end
    -- the head (its tab: mark and title), then the page's words, edit
    -- boxes and texts, top down; a tile with its column
    local function headOf()
        for _, c in ipairs(page and page.all_ or {}) do
            if c.shown and c.headText and c.headText.shown then
                return c.headText.text .. (c.headBadge.shown and " {mark}" or "") .. " ("
                    .. string.format("%.2f,%.2f,%.2f", unpack(c.headText.textColor or { 0, 0, 0 })) .. ")"
                    .. (c.icon.shown and " +glyph" or "")
            end
        end
        return "none"
    end
    local function pageText(tag)
        local out = {}
        for _, c in ipairs(QP.child.all_ or {}) do
            if c.shown and (c.kind == "FontString" or c.kind == "EditBox") and c.text and c.text ~= "" then
                table.insert(out, (c.kind == "EditBox" and "'" or "") .. c.text)
            end
            -- (2026-12-06, iron) a heading: its words over a hairline
            if c.shown and c.kind == "Frame" and c.rule and type(c.text) == "table" and c.text.text then
                table.insert(out, c.text.text)
            end
            if c.shown and c.kind == "Button" and c.name then
                local p_ = c.points.TOPLEFT
                table.insert(out, "[" .. c.name.text .. (p_ and p_[3] > 10 and " >" or "") .. "]")
            end
        end
        print(tag, "shown=" .. tostring(page and page.shown), "current=" .. tostring(QP.Current()),
            "head=" .. headOf(), table.concat(out, " ~ "))
        print(tag .. " band", segState(QP.band))
    end
    pageText("questlog page")
    rows("questlog page open")
    -- (2026-11-22) a reward's item: Shift links it, Ctrl tries it on; the
    -- game's other modified clicks after them
    do
        local it
        for _, c in ipairs(QP.child.all_ or {}) do
            if c.shown and c.kind == "Button" and c.item and c.item.link then it = it or c end
        end
        if it then
            local hm, last = HandleModifiedItemClick, nil
            HandleModifiedItemClick = function() last = "game's" end
            harnessItemClicks("questlog page reward", function(b) it.scripts.OnClick(it, b) end,
                function() local o = last; last = nil; return o end)
            HandleModifiedItemClick = hm
        else
            print("item clicks questlog page reward", "no item")
        end
    end
    -- a right click on a quest on the world map: its page, when the quest is in
    -- the log (the game's pin, a Questie icon's texture); anything else is the map's
    if W.mapClicks then
        local was = QP.Current()
        print("questlog map handlers", #W.mapClicks, W.mapClicks[1] and W.mapClicks[1].priority)
        local focus
        local fociWas = GetMouseFoci
        GetMouseFoci = function() return { focus } end
        local function click(tag, f, button)
            focus = f
            local took = W.mapClicks[1] and W.mapClicks[1].fn(WorldMapFrame, button or "RightButton", 0.5, 0.5)
            print("questlog map " .. tag, "took=" .. tostring(took), "current=" .. tostring(QP.Current()))
        end
        local pin = new("Button", WorldMapFrame)
        local pinQuest = 201
        function pin:GetQuestID() return pinQuest end
        click("game pin", pin)
        local icon = new("Button", WorldMapFrame)
        icon.data = { Id = 202, Type = "monster", QuestData = {} }
        local tex = new("Frame", icon)
        click("questie icon's texture", tex)
        icon.data = { Id = 203, Type = "monster" }
        click("icon without quest data", icon)
        pinQuest = 999
        click("quest not in the log", pin)
        pinQuest = secret(201)
        click("secret quest id", pin)
        pinQuest = 201
        click("left button", pin, "LeftButton")
        -- (2026-12-05, the user's) OpenMap's own quest marker: its quest in
        -- data.id under a state mark; another of its pins (no mark) is not one
        local openPin = new("Button", WorldMapFrame)
        openPin.data, openPin.questMark = { id = 201, complete = false, map = 1426 }, new("Texture", openPin)
        click("openmap marker", openPin)
        openPin.data = { id = 999 }
        click("openmap marker, not in the log", openPin)
        local flight = new("Button", WorldMapFrame)
        flight.data = { id = 201 }
        click("openmap's other pin", flight)
        click("bare map", WorldMapFrame)
        -- (2026-11-22) what the tooltips companion asks before its foot names
        -- the right click: in the log, a number, not a secret
        print("questlog map page asked", "in log=" .. tostring(MedalUI_MapQuestPage(201)),
            "not in log=" .. tostring(MedalUI_MapQuestPage(999)), "secret=" .. tostring(MedalUI_MapQuestPage(secret(201))),
            "string=" .. tostring(MedalUI_MapQuestPage("201")))
        -- (2026-11-22) with OpenMap, whose handler (1000) zooms out on every
        -- right click: the game's order, the highest priority asked first
        -- until one takes it; a quest's page first, the zoom for the rest
        local zooms = 0
        table.insert(W.mapClicks, { priority = 1000, fn = function(_, button)
            if button == "RightButton" then zooms = zooms + 1 end
            return true
        end })
        local function chain(tag, f)
            focus = f
            local order = {}
            for i, h in ipairs(W.mapClicks) do order[i] = h end
            table.sort(order, function(a, b) return a.priority > b.priority end)
            for _, h in ipairs(order) do
                if h.fn(WorldMapFrame, "RightButton", 0.5, 0.5) then break end
            end
            print("questlog map with OpenMap " .. tag, "zooms=" .. zooms, "current=" .. tostring(QP.Current()))
        end
        -- (2026-11-22) the page over what it is opened from: the quest log
        -- and the other windows (MEDIUM), and the world map at its strata
        local function over(tag)
            local f = _G.MedalUIQuestPage
            print("questlog page over " .. tag, "strata=" .. tostring(f and f:GetFrameStrata()),
                "raised=" .. tostring(f and f.raised and f.raised > 0))
        end
        local mapStrata, mapShown = WorldMapFrame.strata, WorldMapFrame.shown
        WorldMapFrame.shown = true
        for _, s in ipairs({ "HIGH", "FULLSCREEN", "FULLSCREEN_DIALOG", "MEDIUM" }) do
            WorldMapFrame.strata = s
            QP.Close()
            click("map at " .. s, pin)
            over("map at " .. s)
        end
        -- closed, whatever its strata: DIALOG
        WorldMapFrame.shown, WorldMapFrame.strata = false, "FULLSCREEN"
        QP.Close()
        click("map closed", pin)
        over("map closed")
        WorldMapFrame.strata, WorldMapFrame.shown = mapStrata, mapShown
        QP.Close()
        chain("game pin", pin)
        QP.Close()
        icon.data = { Id = 202, Type = "monster", QuestData = {} }
        chain("questie icon's texture", tex)
        QP.Close()
        chain("bare map", WorldMapFrame)
        table.remove(W.mapClicks)
        GetMouseFoci = fociWas
        if was then QP.Open(was) else QP.Close() end
    end
    -- the facts' tiles under the head: level, zone, giver, chain, status
    ;(function()
        local function facts(tag)
            local out = {}
            for _, t in ipairs(QP.facts.all_ or {}) do
                if t.shown and t.label and t.value and t.label.text then
                    local _, _, _, x = t:GetPoint(1)
                    table.insert(out, t.label.text .. "=" .. tostring(t.value.text) .. "@" .. x
                        .. (t.tip and " (tip)" or ""))
                end
            end
            print(tag, table.concat(out, " | "))
        end
        -- the chain's steps: box, title (its colour), level, the box lit, the rail on
        local function steps(tag)
            local out = {}
            for _, c in ipairs(QP.child.all_ or {}) do
                local at = c.points and c.points.TOPLEFT
                local y_ = at and -(at[4] or 0) or 0
                if c.shown and c.kind == "Button" and c.num then
                    -- (2026-12-06, iron) this one's on its key
                    local lit = c.key and (c.key[1].alpha or 1) > 0.5
                    table.insert(out, string.format("(%s%s) %s [%s] %s%s%s", ((c.num.text or ""):gsub("|T.-\\(%a+):.-|t", "<%1>")), lit and "*" or "",
                        tostring(c.name.text), c3(c.name.textColor), c.lvl.text ~= "" and ("lvl " .. c.lvl.text) or "-",
                        c.rail.shown and " |" or "", c.go and " >" or ""))
                    if (c.xp.text or "") ~= "" then
                        out[#out] = out[#out] .. string.format(" {%s a=%.1f name-right=%s}", c.xp.text, c.xp.alpha or 1,
                            tostring(c.name.points.RIGHT and c.name.points.RIGHT[3]))
                    end
                    out[#out] = { y_, out[#out] }
                elseif c.shown and c.kind == "FontString" and c.text and c.text:find("^\226\128\166") then
                    table.insert(out, { y_, c.text })
                end
            end
            table.sort(out, function(a, b) return a[1] < b[1] end)
            for i, o in ipairs(out) do out[i] = o[2] end
            print(tag, table.concat(out, " ; "))
        end
        facts("questlog page facts")
        local headBox
        for _, c in ipairs(page.all_) do
            if c.shown and c.headText and c.headText.shown then headBox = c.edge and c.edge.shown end
        end
        print("questlog page head box", tostring(headBox))
        -- the giver: noted as it is offered, kept as it is accepted
        local name_ = UnitName
        UnitName = function(u) if u == "questnpc" then return "Tirion Fordring" end return name_(u) end
        fire("QUEST_DETAIL")
        UnitName = name_
        fire("QUEST_ACCEPTED", 102)
        QP.Refresh()
        facts("questlog page facts giver")
        -- its chain: the game's line, its step, spelt out over the objectives
        local was = { C_QuestLine, C_QuestLog.GetTitleForQuestID, C_QuestLog.IsQuestFlaggedCompleted,
            GetQuestUiMapID }
        GetQuestUiMapID = function() return 1429 end
        C_QuestLine = {
            GetQuestLineInfo = function(id) return id == 102 and { questLineID = 7, questLineName = "The Princess" }
                or nil end,
            GetQuestLineQuests = function() return { 101, 102, 103, 104 } end,
        }
        C_QuestLog.GetTitleForQuestID = function(id)
            return ({ [101] = "A Royal Summons", [102] = "Princess Must Die!", [103] = "Her Bones" })[id]
        end
        C_QuestLog.IsQuestFlaggedCompleted = function(id) return id == 101 end
        local asked = {}
        local load_ = C_QuestLog.RequestLoadQuestByID
        C_QuestLog.RequestLoadQuestByID = function(id) table.insert(asked, id) end
        QP.Refresh()
        facts("questlog page facts chain")
        pageText("questlog page chain")
        steps("questlog page chain steps")
        print("questlog page chain asked", table.concat(asked, ","))
        -- a step in the log, no Questie: a click opens its page
        ;(function()
            local herBones
            for _, c in ipairs(QP.child.all_) do
                if c.shown and c.num and c.id == 103 then herBones = c end
            end
            print("questlog page chain step tip", tipOf(herBones))
            herBones.scripts.OnClick(herBones)
            print("questlog page chain step click", "current=" .. tostring(QP.Current()))
            QP.Open(102)
        end)()
        C_QuestLine.GetQuestLineInfo = function() return nil end
        QP.Refresh()
        facts("questlog page facts no chain")
        -- QuestieDB's chain when the game has no line for it (quests/chains.lua):
        -- the Alliance Call of Air (here 102), its masks as QuestieDB has them
        ;(function()
            local ALLY, HORDE = 4294967373, 8589934770          -- races 1,3,4,7 (+33); 2,5,6,8 (+34)
            local rows = {
                [102] = { name = "Call of Air", requiredRaces = ALLY, requiredClasses = 64, nextQuestInChain = 96264 },
                [96264] = { name = "Elemental Aid", requiredRaces = ALLY, requiredClasses = 64,
                    preQuestSingle = { 102 }, nextQuestInChain = 79358 },
                [79358] = { name = "Storm, Earth, and Fire", preQuestSingle = { 96264 } },
                [1516] = { name = "Call of Earth (Horde)", requiredRaces = HORDE, nextQuestInChain = 102 },
                [1519] = { name = "Call of Earth (Alliance)", requiredRaces = ALLY, nextQuestInChain = 102 },
                [79360] = { name = "Elemental Aid (Horde)", requiredRaces = HORDE },
                [555] = { name = "Druids only", requiredClasses = 1024 },
            }
            local contract = true
            -- its quest xp table: { level, xp }; the player (30) five levels or
            -- less over the first, six over the second (a fifth off, rounded)
            -- (this quest's own, 102, is the game's: QuestieDB's 2000 is not read;
            -- and with the game saying none, none is shown)
            local xpdb = { [96264] = { 28, 1050 }, [79358] = { 24, 1050 }, [102] = { 30, 2000 } }
            local levelAt = UnitLevel
            UnitLevel = function() return 30 end
            LibQuestieDB = { RequireContract = function(n) return contract and n == 4 end,
                Support = { Get = function(name) return name == "QuestXP" and { db = xpdb } or nil end } }
            QuestDB = {
                Exists = function(id) return rows[id] ~= nil end,
                Get = function(id, key) return rows[id] and rows[id][key] end,
            }
            local race, class = 3, 7                            -- a Dwarf shaman
            local raceWas, classWas = UnitRace, UnitClass
            UnitRace = function() return "Dwarf", "Dwarf", race end
            UnitClass = function() return "Shaman", "SHAMAN", class end
            local done = {}
            C_QuestLog.IsQuestFlaggedCompleted = function(id) return done[id] or false end
            C_QuestLog.GetTitleForQuestID = function(id) return id == 102 and "Call of Air" or nil end
            local function show(tag)
                fire("QUEST_TURNED_IN", 0)                      -- (drops the walks kept)
                QP.Refresh()
                facts("questlog page facts " .. tag)
                local c = ns.questChains.Of(102)
                print("questlog chain " .. tag, c == nil and "nil" or c == false and "false"
                    or (table.concat(c.ids, ",") .. " at " .. c.at))
            end
            show("questiedb")
            pageText("questlog page questiedb")
            steps("questlog page questiedb steps")
            -- a step done: its xp dimmed; at the top level, none
            done[96264] = true
            QP.Refresh()
            steps("questlog page questiedb steps, one done")
            done[96264] = nil
            print("questlog chain xp scaled", ns.questChains.Scale(1050, 24, 30), ns.questChains.Scale(1050, 20, 30),
                ns.questChains.Scale(1050, 10, 30), ns.questChains.Scale(88, 10, 9), ns.questChains.Scale(4400, 48, 60, 60))
            local levelWas = UnitLevel
            UnitLevel = function() return 60 end
            QP.Refresh()
            steps("questlog page questiedb steps, top level")
            UnitLevel = levelWas
            local xpWas = W.rewards[102].xp
            W.rewards[102].xp = 0
            fire("PLAYER_LEVEL_UP", 30)                     -- (drops the rewards kept)
            QP.Refresh()
            steps("questlog page questiedb steps, this one gives none")
            W.rewards[102].xp = xpWas
            fire("PLAYER_LEVEL_UP", 30)
            xpdb[79358] = { 24 }
            QP.Refresh()
            steps("questlog page questiedb steps, a broken xp row")
            xpdb[79358] = { 24, 1050 }
            -- a step, Questie there or not: a click opens it in Questie's Journey, at the quest
            ;(function()
                local function step(id)
                    for _, c in ipairs(QP.child.all_) do
                        if c.shown and c.num and c.id == id then return c end
                    end
                end
                local aid = step(96264)
                print("questlog page step tip, no questie", tipOf(aid))
                W.calls = {}
                aid.scripts.OnClick(aid)
                print("questlog page step click, no questie", #W.calls > 0 and table.concat(W.calls, ", ") or "none",
                    "current=" .. tostring(QP.Current()))
                local was = { _G.Questie, QuestieLoader }
                local shown, broken = false, false
                local journey = {
                    IsShown = function() return shown end,
                    ToggleJourneyWindow = function() shown = not shown; table.insert(W.calls, "journey toggled") end,
                    tabGroup = { SelectTab = function(_, t) table.insert(W.calls, "journey tab " .. t) end },
                }
                local results = { SetSearch = function(_, kind, id)
                    if broken then error("SetSearch changed") end
                    table.insert(W.calls, "journey " .. kind .. " " .. id)
                end }
                local mods = { QuestieJourney = journey, QuestieSearchResults = results }
                QuestieLoader = { ImportModule = function(_, name) return mods[name] end }
                _G.Questie = { started = false }
                QP.Refresh()
                aid = step(96264)
                print("questlog page step tip, questie loading", tipOf(aid))
                _G.Questie.started = true
                QP.Refresh()
                steps("questlog page questiedb steps, questie")
                aid = step(96264)
                print("questlog page step tip, questie", tipOf(aid))
                W.calls = {}
                aid.scripts.OnClick(aid)
                print("questlog page step click, questie", table.concat(W.calls, ", "))
                W.calls = {}
                aid.scripts.OnClick(aid)
                print("questlog page step click, journey open", table.concat(W.calls, ", "))
                broken = true
                W.calls = {}
                print("questlog page step questie broken", tostring(ns.questSource.ShowInQuestie(96264)),
                    #W.calls > 0 and table.concat(W.calls, ", ") or "none", "current=" .. tostring(QP.Current()))
                _G.Questie, QuestieLoader = was[1], was[2]
                QP.Refresh()
            end)()
            -- a long chain: round this one, the rest counted
            ;(function()
                local saved = {}
                for k, v in pairs(rows) do saved[k] = v end
                for i = 1, 10 do
                    local id = 900 + i
                    rows[id] = { name = "Step " .. i, questLevel = 20 + i, preQuestSingle = i > 1 and { id - 1 } or nil,
                        nextQuestInChain = i < 10 and id + 1 or nil }
                end
                rows[909].nextQuestInChain = 102
                rows[102] = { name = "Call of Air", questLevel = 30, preQuestSingle = { 909 }, nextQuestInChain = 910 }
                rows[910].preQuestSingle = { 102 }
                done[901], done[905] = true, true
                show("questiedb long")
                steps("questlog page questiedb long steps")
                -- this one near the start: the rest after it counted
                rows[909].nextQuestInChain, rows[910].preQuestSingle = 910, { 909 }
                rows[102].preQuestSingle, rows[102].nextQuestInChain = { 901 }, 902
                rows[901].nextQuestInChain, rows[902].preQuestSingle = 102, { 102 }
                show("questiedb long, early")
                steps("questlog page questiedb long early steps")
                done[901], done[905] = nil, nil
                for k in pairs(rows) do rows[k] = saved[k] end
            end)()
            -- two before it, one per faction: the one done, else the one the player can take
            rows[102].preQuestSingle = { 1516, 1519 }
            show("questiedb by race")
            done[1516] = true
            show("questiedb by done")
            done[1516] = nil
            race = 33                                           -- a bit past 32 (the Alliance's: 1519, not the first)
            show("questiedb race 33")
            race = 3
            -- prerequisites that are all needed, when none is an alternative
            rows[102].preQuestSingle, rows[102].preQuestGroup = nil, { 1519 }
            show("questiedb group")
            rows[102].preQuestSingle, rows[102].preQuestGroup = { 1516, 1519 }, nil
            -- a next quest the player cannot take ends it
            rows[79358].nextQuestInChain = 555
            show("questiedb class ends")
            -- a loop in the data ends
            rows[79358].nextQuestInChain = 1519
            rows[1519].preQuestSingle = { 79358 }
            show("questiedb loop")
            rows[79358].nextQuestInChain, rows[1519].preQuestSingle, rows[102].preQuestSingle = nil, nil, nil
            -- alone in QuestieDB: "1 of 1"; unknown to it: as the game says
            rows[102].nextQuestInChain = nil
            show("questiedb alone")
            rows[102] = nil
            show("questiedb unknown")
            rows[102] = { name = "Call of Air", nextQuestInChain = 96264 }
            -- a QuestieDB of another contract is not read
            contract = false
            show("questiedb contract")
            contract = true
            -- the game's own line, where it has one, comes first
            C_QuestLine.GetQuestLineInfo = function(id) return id == 102 and { questLineID = 7, questLineName = "The Princess" }
                or nil end
            show("questiedb game first")
            C_QuestLine.GetQuestLineInfo = function() return nil end
            LibQuestieDB, QuestDB, UnitRace, UnitClass = nil, nil, raceWas, classWas
            UnitLevel = levelAt
            show("questiedb gone")
        end)()
        -- a quest item's drop rates from QuestieDB (quests/drops.lua): a
        -- correction first (a number, or the table it points to), else the
        -- server's, else Wowhead's; the objective found by its item's name
        ;(function()
            local qd = ns.questDrops
            print("quest drops without questiedb", tostring(qd.For(400, "Gnoll Paw: 3/8")))
            local quests = { [400] = { objectives = { nil, nil, { { 725 }, { 726 } } } },
                [401] = { objectives = { nil, nil, { { 727 } } } } }
            local items = { [725] = { name = "Gnoll Paw", npcDrops = { 117, 123, 124 } },
                [726] = { name = "Gnoll Paw Bracer", npcDrops = { 117 } },
                [727] = { name = "Murloc Fin", npcDrops = { 456 } } }
            local npcs = { [117] = "Riverpaw Gnoll", [123] = "Riverpaw Mongrel", [124] = "Riverpaw Brute",
                [456] = "Murloc Coastrunner" }
            local support = {
                QuestieClassicItemDrops = {
                    wowheadData = "return { [725] = { [117] = 18.2, [123] = 9.6, [124] = 30 }, [727] = { [456] = 41.4 } }",
                    cmangosData = "return { [725] = { [117] = 25, [123] = 12 }, [726] = { [117] = 0.4 } }",
                },
                -- 117: Wowhead's, over the server's; 124: the server has none, Wowhead's
                QuestieItemDropCorrections = { Era = { [725] = { [117] = -1 } } },
                DropDB = { correctionKeys = { WOWHEAD = -1, PSERVER = -2 } },
            }
            LibQuestieDB = { RequireContract = function(n) return n == 4 end,
                Support = { Get = function(name) return support[name] end } }
            QuestDB = { Get = function(id, key) return quests[id] and quests[id][key] end }
            ItemDB = { Get = function(id, key) return items[id] and items[id][key] end }
            NpcDB = { Get = function(id, key) return key == "name" and npcs[id] or nil end }
            local function rates(info)
                if not info then return "none" end
                local o = {}
                for _, r in ipairs(info.rates) do o[#o + 1] = r.name .. "=" .. r.rate end
                return qd.Range(info) .. " " .. table.concat(o, ", ")
            end
            print("quest drops paw", rates(qd.For(400, "Gnoll Paw: 3/8")))
            print("quest drops bracer, the longer name", rates(qd.For(400, "Gnoll Paw Bracer: 0/1")))
            print("quest drops one item, its own words", rates(qd.For(401, "Fins collected: 2/12", "item")))
            print("quest drops one item, a kill beside it", rates(qd.For(401, "Murlocs slain: 2/10", "monster")))
            print("quest drops not an item", rates(qd.For(400, "Riverpaw Gnoll slain: 2/10", "monster")))
            print("quest drops tag", qd.Tag(400, { text = "Gnoll Paw: 3/8" }),
                "done=" .. qd.Tag(400, { text = "Gnoll Paw: 8/8", done = true }))
            local tip = { lines = {} }
            function tip:AddLine(s) self.lines[#self.lines + 1] = s end
            function tip:AddDoubleLine(a, b) self.lines[#self.lines + 1] = a .. " " .. b end
            qd.AddTooltip(tip, 400, { text = "Gnoll Paw: 3/8" })
            print("quest drops tooltip", table.concat(tip.lines, " | "))
            -- (2026-11-30, the user's) a creature's own rate under its name:
            -- the quest found in the log by the tooltip's title, the
            -- objective by its words with the count first; none for a kill,
            -- a finished one, a creature that does not drop it, a quest not
            -- in the log
            do
                local log = { { title = "Riverpaw", isHeader = true },
                    { title = "Paws", questID = 400, objectives = {
                        { text = "Gnoll Paw: 3/8", type = "item", finished = false },
                        { text = "Riverpaw Gnoll slain: 2/10", type = "monster", finished = false },
                        { text = "Gnoll Paw Bracer: 1/1", type = "item", finished = true } } } }
                local was = { C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo, C_QuestLog.GetQuestObjectives }
                C_QuestLog.GetNumQuestLogEntries = function() return #log end
                C_QuestLog.GetInfo = function(i) return log[i] end
                C_QuestLog.GetQuestObjectives = function(id)
                    for _, q in ipairs(log) do if q.questID == id then return q.objectives end end
                end
                local function unit(tag, title, text, npc)
                    local r = qd.ForUnit(title, text, npc)
                    print("quest drops unit " .. tag, tostring(r), r and qd.Pct(r) or "-")
                end
                unit("gnoll", "Paws", "3/8 Gnoll Paw", 117)
                unit("brute, wowhead only", "Paws", "3/8 Gnoll Paw", 124)
                unit("mongrel, the server's", "Paws", " - 3/8 Gnoll Paw", 123)
                unit("coloured words", "|cffffd100Paws|r", "|cffffffff3/8 Gnoll Paw|r", 117)
                unit("not a dropper", "Paws", "3/8 Gnoll Paw", 456)
                unit("a kill", "Paws", "2/10 Riverpaw Gnoll slain", 117)
                unit("finished", "Paws", "1/1 Gnoll Paw Bracer", 117)
                unit("not in the log", "Other Paws", "3/8 Gnoll Paw", 117)
                unit("a header's name", "Riverpaw", "3/8 Gnoll Paw", 117)
                unit("no npc", "Paws", "3/8 Gnoll Paw", nil)
                print("quest drops unit under one", qd.Pct(0.4), qd.Pct(41.4))
                C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo, C_QuestLog.GetQuestObjectives =
                    was[1], was[2], was[3]
            end
            LibQuestieDB, QuestDB, ItemDB, NpcDB = nil, nil, nil, nil
        end)()
        C_QuestLine,C_QuestLog.GetTitleForQuestID, C_QuestLog.IsQuestFlaggedCompleted, GetQuestUiMapID =
            was[1], was[2], was[3], was[4]
        C_QuestLog.RequestLoadQuestByID = load_
        -- the waypoint: its tile while the quest has it
        if C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then
            C_SuperTrack.SetSuperTrackedQuestID(102)
            fire("SUPER_TRACKING_CHANGED")
            facts("questlog page facts waypoint")
            C_SuperTrack.SetSuperTrackedQuestID(0)
            fire("SUPER_TRACKING_CHANGED")
        end
        MedalUIDB.questGivers = nil
        QP.Refresh()
        W.calls = {}                    -- (the waypoint's, not the head's)
    end)()
    -- the head: Shift links the quest; a plain click does nothing
    do
        local tab
        for _, c in ipairs(page.all_) do if c.shown and c.headText and c.headText.shown then tab = c end end
        local was = ChatEdit_InsertLink
        ChatEdit_InsertLink = function(link)
            table.insert(W.calls, "link " .. tostring(link))
            return true                 -- (the game's: an input box was open)
        end
        tab.scripts.OnClick(tab, "LeftButton")
        calls("questlog page head click")
        charWorld.modified = true
        tab.scripts.OnClick(tab, "LeftButton")
        charWorld.modified = false
        calls("questlog page head shift")
        -- no box open: the chat opened with the link
        ChatEdit_InsertLink = function() return false end
        local openHead, utilHead = ChatFrame_OpenChat, ChatFrameUtil
        ChatFrameUtil = nil
        ChatFrame_OpenChat = function(link) table.insert(W.calls, "open " .. tostring(link)) end
        charWorld.modified = true
        tab.scripts.OnClick(tab, "LeftButton")
        charWorld.modified = false
        calls("questlog page head shift, no box open")
        ChatFrame_OpenChat, ChatFrameUtil = openHead, utilHead
        ChatEdit_InsertLink = function(link)
            table.insert(W.calls, "link " .. tostring(link))
            return true
        end
        print("questlog page head tip", tipOf(tab))
        -- an objective's bubble: its line into the chat box (open: inserted;
        -- none open: the chat opened with it)
        local send
        for _, c in ipairs(QP.child.all_) do if c.shown and c.line then send = c end end
        local open_ = ChatFrame_OpenChat
        ChatFrame_OpenChat = function(text) table.insert(W.calls, "open chat " .. text) end
        send.scripts.OnClick(send, "LeftButton")
        calls("questlog page objective to chat")
        local insert_ = ChatEdit_InsertLink
        ChatEdit_InsertLink = function() return false end
        send.scripts.OnClick(send, "LeftButton")
        calls("questlog page objective to chat, none open")
        ChatEdit_InsertLink, ChatFrame_OpenChat = insert_, open_
        -- a drag on it moves the window (Shift held too: no link)
        local moved = {}
        local start, stop = page.scripts.OnDragStart, page.scripts.OnDragStop
        page.scripts.OnDragStart = function() table.insert(moved, "start") end
        page.scripts.OnDragStop = function() table.insert(moved, "stop") end
        charWorld.modified = true
        tab.scripts.OnMouseDown(tab, "LeftButton")
        tab.scripts.OnDragStart(tab)
        tab.scripts.OnDragStop(tab)
        tab.scripts.OnClick(tab, "LeftButton")
        charWorld.modified = false
        print("questlog page head drag", "drag=" .. tostring(tab.drag and tab.drag[1]), table.concat(moved, ","))
        calls("questlog page head drag click")
        page.scripts.OnDragStart, page.scripts.OnDragStop = start, stop
        charWorld.modified = true
        tab.scripts.OnMouseDown(tab, "LeftButton")
        tab.scripts.OnClick(tab, "LeftButton")
        charWorld.modified = false
        calls("questlog page head shift after drag")
        ChatEdit_InsertLink = was
    end
    -- the words: a key's change put back; a refresh waits while one is
    -- selected, and comes as it is left
    do
        local box
        for _, c in ipairs(QP.child.all_) do
            if c.shown and c.kind == "EditBox" and c.text and c.text:find("About quest") then box = c end
        end
        box:SetText("typed")
        box.scripts.OnTextChanged(box, true)
        print("questlog page words", "typed back=" .. tostring(box.text))
        box:SetFocus()
        W.byId(102).objectives[1].text = "Princess slain: 1/1 (again)"
        QP.Refresh()
        pageText("questlog page selecting")
        box:ClearFocus()
        pageText("questlog page selection left")
        W.byId(102).objectives[1].text = "Princess slain: 1/1"
        QP.Refresh()
    end
    -- the pin: the waypoint set, lit, its distance after the facts; kept up; cleared
    do
        local pin = QP.band.byKey.waypoint
        print("questlog page pin tip", tipOf(pin))
        pin.scripts.OnClick(pin, "LeftButton")
        calls("questlog page pin")
        fire("SUPER_TRACKING_CHANGED")
        pageText("questlog page waypoint")
        W.far = 57
        ns.waypoint.clock.scripts.OnUpdate(ns.waypoint.clock, 1)
        pageText("questlog page waypoint nearer")
        pin.scripts.OnClick(pin, "LeftButton")
        calls("questlog page pin again")
        fire("SUPER_TRACKING_CHANGED")
        pageText("questlog page waypoint cleared")
        W.far = 142.4
    end
    -- its reward's tooltip, and Share in a group
    W.group = true
    QP.Refresh()
    print("questlog page share", segState(QP.band), tipOf(QP.band.byKey.share))
    QP.band.byKey.share.scripts.OnClick(QP.band.byKey.share)
    calls("questlog shared")
    -- Track: it stops tracking it, and again
    QP.band.byKey.track.scripts.OnClick(QP.band.byKey.track)
    calls("questlog page untrack")
    pageText("questlog page untracked")
    QP.band.byKey.track.scripts.OnClick(QP.band.byKey.track)
    calls("questlog page track")
    -- View on map: the world map at its zone, found by name under the
    -- world (a zone's map before a dungeon's of the same name); the log's
    -- middle click the same; a zone with no map: off, and no middle click
    local function called(c) table.insert(W.calls, c) end
    local mapWas = { C_Map, MapUtil, OpenWorldMap, Enum.UIMapType }
    Enum.UIMapType = Enum.UIMapType or { Cosmic = 0, World = 1, Continent = 2, Zone = 3 }
    C_Map = {
        GetBestMapForUnit = function() return 1429 end,
        GetMapChildrenInfo = function(top, _, all)
            if top ~= 947 or not all then return {} end
            return { { mapID = 9999, name = "Elwynn Forest", mapType = 4 }, { mapID = 1429, name = "Elwynn Forest", mapType = 3 },
                { mapID = 1436, name = "Westfall", mapType = 3 }, { mapID = 1415, name = "Eastern Kingdoms", mapType = 2 } }
        end,
    }
    MapUtil = { GetMapParentInfo = function(_, kind) return kind == 1 and { mapID = 947 } or nil end }
    function OpenWorldMap(id) called("map " .. id) end
    QP.Refresh()
    print("questlog page map", segState(QP.band), tipOf(QP.band.byKey.map))
    QP.band.byKey.map.scripts.OnClick(QP.band.byKey.map)
    calls("questlog page view on map")
    for _, title in ipairs({ "The Defias Brotherhood", "Seek Out the Ashtongue" }) do
        r = row(title)
        print("questlog middle tip " .. title, tipOf(r))
        if title == "Seek Out the Ashtongue" then
            -- a lone key before another kind of line keeps its place: written
            -- alone first, never paired across the line
            local got, add, two = {}, GameTooltip.AddLine, GameTooltip.AddDoubleLine
            GameTooltip.AddLine = function(_, t) table.insert(got, tostring(t)) end
            GameTooltip.AddDoubleLine = function(_, l, rr)
                table.insert(got, (tostring(l):gsub("|T[^|]*mouse%-(%a+)[^|]*|t", "[%1]")) .. " || "
                    .. (tostring(rr):gsub("|T[^|]*mouse%-(%a+)[^|]*|t", "[%1]")))
            end
            ns.Tip(r, "ANCHOR_RIGHT", { title = "t", { "key", "left", nil, "Page" }, { "body", "between" },
                { "key", "right", "Alt", "Track" } })
            print("questlog keys around a line", table.concat(got, " / "))
            -- the grid's empty slots: a row of two is left out, as is a lone
            -- one at the end; the rest keep their places
            got = {}
            ns.Tip(r, "ANCHOR_RIGHT", { title = "t", { "key", "left", nil, "Page" }, { "key", "left", "Shift", "Link" },
                { "key" }, { "key" }, { "key", "right", nil, "Track" }, { "key" } })
            print("questlog keys empty slots", table.concat(got, " / "))
            got = {}
            ns.Tip(r, "ANCHOR_RIGHT", { title = "t", { "key", "left", nil, "Page" }, { "key", "right", nil, "Track" },
                { "key" } })
            print("questlog keys lone empty slot", table.concat(got, " / "))
            GameTooltip.AddLine, GameTooltip.AddDoubleLine = add, two
            -- Ctrl's word is the same with the waypoint set: one word a cell
            local WP, has, is = ns.waypoint, ns.waypoint.Has, ns.waypoint.Is
            WP.Has, WP.Is = function() return true end, function() return true end
            local k = ns.questSource.Keys(r.quest or { id = 1 })
            WP.Has, WP.Is = has, is
            print("questlog keys waypoint set", tostring(k[3] and k[3][4]))
        end
        r.scripts.OnClick(r, "MiddleButton")
        calls("questlog middle click " .. title)
    end
    r = row("Seek Out the Ashtongue")
    r.scripts.OnClick(r, "LeftButton")
    print("questlog page no map", segState(QP.band), tipOf(QP.band.byKey.map))
    r = row("Princess Must Die!")
    r.scripts.OnClick(r, "LeftButton")
    C_Map, MapUtil, OpenWorldMap, Enum.UIMapType = mapWas[1], mapWas[2], mapWas[3], mapWas[4]
    -- the same quest again closes it; another opens on it
    r = row("Princess Must Die!")
    r.scripts.OnClick(r, "LeftButton")
    print("questlog page toggled", "shown=" .. tostring(page.shown), "current=" .. tostring(QP.Current()))
    r = row("Westfall Stew")
    r.scripts.OnClick(r, "LeftButton")
    pageText("questlog page failed quest")
    -- F1 Comments' key over our frames (quests/f1comments.lua): its walk up
    -- from the frame under the mouse finds a tracker block, and its quest;
    -- nothing while neither F1 addon is loaded
    do
        local function f1(f)
            for _ = 1, 24 do
                if not f or f == UIParent then return "-" end
                local b = f.parentBlock or f
                if b.parentModule ~= nil and b.parentModule == _G.QuestObjectiveTracker then return tostring(b.id) end
                f = f:GetParent()
            end
            return "-"
        end
        local function sweep(tag)
            local zone, quest
            for _, r_ in ipairs(QL.rows) do
                if r_.shown and r_.data then
                    if r_.data.zone and not zone then zone = r_ end
                    if r_.data.quest and r_.data.quest.title == "Westfall Stew" then quest = r_ end
                end
            end
            print(tag, "row=" .. f1(quest and quest.title), "zone=" .. f1(zone),
                "page=" .. f1(QP.band.byKey.track), "stew=" .. tostring(quest and quest.data.quest.id))
        end
        local loaded, tracker = C_AddOns.IsAddOnLoaded, _G.QuestObjectiveTracker
        sweep("questlog f1 none")
        _G.QuestObjectiveTracker = tracker or {}
        C_AddOns.IsAddOnLoaded = function(n) return n == "F1Comments" or (loaded and loaded(n)) end
        QL.Refresh()
        QP.Refresh()
        sweep("questlog f1 loaded")
        -- Alt-click: F1 Comments' slash command, which finds the row's quest;
        -- the key lines say so
        do
            local slash, ran = SlashCmdList.F1COMMENTS, {}
            SlashCmdList.F1COMMENTS = function() table.insert(ran, f1(GetMouseFoci and GetMouseFoci()[1] or nil)) end
            local stew = row("Westfall Stew")
            local foci = GetMouseFoci
            GetMouseFoci = function() return { stew } end
            modsDown.ALT = true
            stew.scripts.OnClick(stew, "LeftButton")
            modsDown.ALT = nil
            GetMouseFoci = foci
            local keys = {}
            for _, k in ipairs(ns.questSource.Keys(stew.data.quest)) do
                if k[3] == "Alt" then table.insert(keys, k[3] .. "=" .. k[4]) end
            end
            print("questlog f1 alt-click", "ran=" .. table.concat(ran, ","), "page=" .. tostring(QP.Current()),
                "keys=" .. table.concat(keys, ","))
            -- F1 Forever: its lookup key's button, which finds the row's
            -- quest as the slash did (F1 Comments stands aside, no slash)
            SlashCmdList.F1COMMENTS = nil
            local forever = {}
            local was = C_AddOns.IsAddOnLoaded
            C_AddOns.IsAddOnLoaded = function(n) return n == "F1Forever" or (loaded and loaded(n)) end
            _G.ForeverDBHelpButton = { Click = function(_, mouse)
                table.insert(forever, f1(GetMouseFoci()[1]) .. "/" .. tostring(mouse)) end }
            GetMouseFoci = function() return { stew } end
            modsDown.ALT = true
            stew.scripts.OnClick(stew, "LeftButton")
            modsDown.ALT = nil
            GetMouseFoci = foci
            print("questlog f1 forever alt-click", "clicked=" .. table.concat(forever, ","),
                "page=" .. tostring(QP.Current()))
            -- (2026-12-11, the user's) Alt+left on a map marker: the map's
            -- watch, on the left button's press, asks F1 Forever for the
            -- marker's quest (in the log or not); the marker let go after
            do
                local Q, watch = ns.questSource, ns.questSource.mapAltWatch
                local mapShown, mapOver = WorldMapFrame.shown, WorldMapFrame.IsMouseOver
                WorldMapFrame.shown = true
                WorldMapFrame:GetScript("OnShow")(WorldMapFrame)
                WorldMapFrame.IsMouseOver = function() return true end
                local mpin = new("Button", WorldMapFrame)
                local mq = 201
                function mpin:GetQuestID() return mq end
                local function press(tag, f, alt)
                    for k = #forever, 1, -1 do forever[k] = nil end
                    GetMouseFoci = function() return { f } end
                    modsDown.ALT = alt
                    harnessButtonsDown.LeftButton = true
                    watch:GetScript("OnUpdate")(watch, 0)
                    watch:GetScript("OnUpdate")(watch, 0)          -- held: once
                    harnessButtonsDown.LeftButton = nil
                    watch:GetScript("OnUpdate")(watch, 0)
                    modsDown.ALT = nil
                    GetMouseFoci = foci
                    print("questlog map alt-left " .. tag, "watching=" .. tostring(watch.shown),
                        "clicked=" .. table.concat(forever, ","), "let go=" .. tostring(f.parentBlock == nil))
                end
                press("game pin", mpin, true)
                mq = 999
                press("quest not in the log", mpin, true)
                mq = 201
                press("no Alt", mpin, nil)
                press("bare map", WorldMapFrame, true)
                -- /mdlui mapclick: the trace, on a miss and on a hit
                SlashCmdList.MEDALUI("mapclick")
                local said = {}
                local realPrint = print
                print = function(...) table.insert(said, (select(1, ...))) end
                press("bare map traced", WorldMapFrame, true)
                press("game pin traced", mpin, true)
                print = realPrint
                SlashCmdList.MEDALUI("mapclick")
                print("questlog map alt-left trace", #said .. " lines", tostring(said[1]):gsub("|c%x+", ""):gsub("|r", ""),
                    tostring(said[#said]):gsub("|c%x+", ""):gsub("|r", ""))
                -- (2026-12-11, the user's: objectives, pick-ups and turn-ins)
                -- Questie's icons of each kind, and the game's pins that keep
                -- their quest as a field
                for _, kind in ipairs({ { "available", 301 }, { "complete", 302 }, { "monster", 303 },
                    { "item", 304 } }) do
                    local icon = new("Button", WorldMapFrame)
                    icon.data = { Id = kind[2], Type = kind[1], QuestData = { Id = kind[2] } }
                    press("questie " .. kind[1], icon, true)
                end
                local blob = new("Frame", WorldMapFrame)
                blob.questID = 305
                press("game pin questID", blob, true)
                local offer = new("Frame", WorldMapFrame)
                offer.questOffer = { questID = 307 }
                press("game offer pin", offer, true)
                local inner = new("Frame", new("Frame", new("Frame", new("Button", WorldMapFrame))))
                inner:GetParent():GetParent():GetParent().data = { Id = 306, Type = "event", QuestData = {} }
                press("questie icon's inner part", inner, true)
                WorldMapFrame:GetScript("OnHide")(WorldMapFrame)
                print("questlog map alt-left closed", "watching=" .. tostring(watch.shown))
                WorldMapFrame.shown, WorldMapFrame.IsMouseOver = mapShown, mapOver
            end
            _G.ForeverDBHelpButton, C_AddOns.IsAddOnLoaded = nil, was
            SlashCmdList.F1COMMENTS = slash
        end
        C_AddOns.IsAddOnLoaded, _G.QuestObjectiveTracker = loaded, tracker
        QL.Refresh()
        QP.Refresh()
        sweep("questlog f1 gone")
    end
    -- Abandon asks once more; the confirm lapses; then twice abandons
    QP.band.byKey.abandon.scripts.OnClick(QP.band.byKey.abandon)
    print("questlog page confirm", segState(QP.band))
    -- the keys at the window's least width: none over another; the left
    -- ones' words dropped to make room for "Confirm: abandon"
    do
        local out, prev = {}, nil
        for _, b_ in ipairs(QP.band.buttons) do
            local r_ = resolve(b_)
            table.insert(out, string.format("%s%s %.0f-%.0f", tostring(b_.label.text), b_.compact and " (glyph)" or "",
                r_[1], r_[3]))
            if prev and r_[1] < prev then table.insert(out, "OVERLAP") end
            prev = r_[3]
        end
        print("questlog page confirm keys", table.concat(out, " | "))
    end
    for _, fn in ipairs(W.timers) do fn() end
    W.timers = {}
    print("questlog page lapsed", segState(QP.band))
    calls("questlog page nothing yet")
    QP.band.byKey.abandon.scripts.OnClick(QP.band.byKey.abandon)
    QP.band.byKey.abandon.scripts.OnClick(QP.band.byKey.abandon)
    calls("questlog page abandoned")
    print("questlog page after", "shown=" .. tostring(page.shown))
    rows("questlog after page abandon")

    -- 9. Drop: the picks, a zone's tick, the confirm, and the abandon
    QL.foot.byKey.drop.scripts.OnClick(QL.foot.byKey.drop)
    local dropFrame = _G.MedalUIQuestDrop
    QD.list.h = 20 * 14
    QD.Refresh()
    -- (2026-12-06, the user's pick B) the iron: the picks and the foot iron
    -- keys, the intro and picks on the bare plate over the ink
    do
        local chrome = QD.window.window.chrome
        local iron = chrome and chrome.iron
        local ir, pr, br = resolve(QD.picks), resolve(QD.list), iron and resolve(iron.page)
        print("questdrop iron", "iron=" .. tostring(iron ~= nil), "ink=" .. tostring(iron and iron.ink.shown),
            "picks keys=" .. tostring(QD.picks.byKey.all.key ~= nil), "foot keys=" .. tostring(QD.band.byKey.cancel.key ~= nil),
            string.format("picks above the ink=%s list inside=%s", tostring(br and ir[4] <= br[2]),
                tostring(br and pr[2] >= br[2] and pr[4] <= br[4])),
            "tick socket=" .. tostring(QD.rows[1] and QD.rows[1].tick.socket ~= nil),
            string.format("picks %.0f-%.0f ink %.0f-%.0f", ir[2], ir[4], br and br[2] or -1, br and br[4] or -1))
    end
    local function picked()
        local ids = {}
        for id in pairs(QD.picked) do table.insert(ids, id) end
        table.sort(ids)
        return #ids > 0 and table.concat(ids, ",") or "none"
    end
    local function drows(tag)
        local out = {}
        for _, rr in ipairs(QD.rows) do
            if rr.shown then
                local d = rr.data
                -- (2026-12-06, the user's pick B) a zone a raised key, lit while any is ticked
                table.insert(out, (d.zone and ((rr.key[1].shown and "[key" .. (rr.lit[1].shown and "*" or "") .. "] " or "")
                    .. rr.zone.text .. " " .. rr.count.text) or rr.label.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
                    .. "<" .. rr.tick.state .. ">" .. (rr.wash.shown and "red" or "") .. (not d.zone and rr.key[1].shown and "KEY" or ""))
            end
        end
        print(tag, "shown=" .. tostring(dropFrame and dropFrame.shown), "picked=" .. picked(), table.concat(out, " | "))
        print(tag .. " band", segState(QD.band))
    end
    drows("questdrop open")
    QD.picks.byKey.grey.scripts.OnClick(QD.picks.byKey.grey)
    drows("questdrop grey")
    local function drow(label)
        for _, rr in ipairs(QD.rows) do
            local d = rr.shown and rr.data
            if d and (d.zone and d.zone.name == label or d.quest and d.quest.title == label) then return rr end
        end
    end
    local wz = drow("Westfall")
    wz.scripts.OnClick(wz)
    drows("questdrop westfall picked")
    wz = drow("Westfall")
    wz.scripts.OnClick(wz)
    drows("questdrop westfall unpicked")
    QD.picks.byKey.failed.scripts.OnClick(QD.picks.byKey.failed)
    drows("questdrop failed")
    QD.picks.byKey.all.scripts.OnClick(QD.picks.byKey.all)
    drows("questdrop all")
    QD.picks.byKey.none.scripts.OnClick(QD.picks.byKey.none)
    local one = drow("The Fargodeep Mine")
    one.scripts.OnClick(one)
    one = drow("Red Leather Bandanas")
    one.scripts.OnClick(one)
    drows("questdrop two")
    QD.band.byKey.abandon.scripts.OnClick(QD.band.byKey.abandon)
    print("questdrop confirm", segState(QD.band), tipOf(QD.band.byKey.abandon))
    -- a pick changed: the confirm goes
    one = drow("A Threat Within")
    one.scripts.OnClick(one)
    print("questdrop disarmed", segState(QD.band))
    QD.band.byKey.abandon.scripts.OnClick(QD.band.byKey.abandon)
    QD.band.byKey.abandon.scripts.OnClick(QD.band.byKey.abandon)
    calls("questdrop abandoned")
    print("questdrop after", "shown=" .. tostring(dropFrame.shown), "picked=" .. picked())
    rows("questlog after drop")
    -- Cancel closes, abandoning nothing
    QD.Open()
    QD.picks.byKey.all.scripts.OnClick(QD.picks.byKey.all)
    QD.band.byKey.cancel.scripts.OnClick(QD.band.byKey.cancel)
    calls("questdrop cancelled")
    print("questdrop cancel", "shown=" .. tostring(dropFrame.shown))

    -- 9b. Share (2026-11-28): the same window, its green mode; the rail's
    -- far left; out of a group greyed; in one, each ticked quest offered
    local railOrder = {}
    for _, b in ipairs(QL.foot.buttons) do if b.shown then table.insert(railOrder, b.label.text) end end
    print("questlog rail", table.concat(railOrder, ","), "share colour=" .. table.concat(QL.foot.byKey.share.color, ","))
    W.group = false
    QL.foot.byKey.share.scripts.OnClick(QL.foot.byKey.share)
    -- the words the window shows: its head and its intro
    local function words(fr, acc)
        acc = acc or {}
        for _, rg in ipairs({ fr:GetRegions() }) do
            if rg.text and rg.shown ~= false and tostring(rg.text):match("quests") then acc[#acc + 1] = rg.text end
        end
        for _, kid in ipairs({ fr:GetChildren() }) do if kid ~= QD.list then words(kid, acc) end end
        return acc
    end
    print("questshare open", "mode=" .. QD.Mode(), table.concat(words(dropFrame), " / "))
    do
        local k = QD.band.byKey.share
        local kr = resolve(k)
        print("questshare key fits at open", tostring(k.label.text), string.format("key=%.0f words=%.0f", kr[3] - kr[1],
            k.label:GetStringWidth()), "fits=" .. tostring(kr[3] - kr[1] >= k.label:GetStringWidth() + 10))
    end
    drows("questshare open")
    print("questshare picks", segState(QD.picks))
    QD.picks.byKey.all.scripts.OnClick(QD.picks.byKey.all)
    drows("questshare all, no group")
    print("questshare tip", tipOf(QD.band.byKey.share))
    W.group = true
    QD.Refresh()
    print("questshare grouped band", segState(QD.band))
    -- (2026-12-06, the user's: "Fix share quest text") the key as wide as
    -- its words now, not as "Share" was
    do
        local k = QD.band.byKey.share
        local kr = resolve(k)
        print("questshare key fits", tostring(k.label.text), string.format("key=%.0f words=%.0f", kr[3] - kr[1],
            k.label:GetStringWidth()), "fits=" .. tostring(kr[3] - kr[1] >= k.label:GetStringWidth() + 10))
    end
    W.calls = {}
    QD.band.byKey.share.scripts.OnClick(QD.band.byKey.share)
    for _, fn in ipairs(W.timers) do fn() end
    W.timers = {}
    calls("questshare shared")
    print("questshare after", "shown=" .. tostring(dropFrame.shown), "picked=" .. picked())
    -- Drop again from the rail: its own mode back, no ticks carried
    QL.foot.byKey.drop.scripts.OnClick(QL.foot.byKey.drop)
    print("questdrop again", "mode=" .. QD.Mode(), table.concat(words(dropFrame), " / "))
    print("questdrop again picks", segState(QD.picks))
    QD.Close()
    W.group = false

    -- 10. the game's ways in: ToggleQuestLog (the button), its frame or map
    print("questlog before toggle", "shown=" .. tostring(f.shown))
    ToggleQuestLog()
    print("questlog toggled by the game", "ours=" .. tostring(f.shown),
        "map=" .. tostring(WorldMapFrame and WorldMapFrame.shown), "classic=" .. tostring(QuestLogFrame and QuestLogFrame.shown))
    ToggleQuestLog()
    print("questlog toggled again", "ours=" .. tostring(f.shown),
        "map=" .. tostring(WorldMapFrame and WorldMapFrame.shown), "classic=" .. tostring(QuestLogFrame and QuestLogFrame.shown))
    calls("questlog game calls")
    if WorldMapFrame then
        -- the map opened on its own: its quest panel folds away
        ShowUIPanel(WorldMapFrame)
        QuestMapFrame:Show()
        print("questlog map", "map=" .. tostring(WorldMapFrame.shown), "panel=" .. tostring(QuestMapFrame.shown),
            "toggle=" .. tostring(WorldMapFrame.SidePanelToggle.shown))
        WorldMapFrame.SidePanelToggle:Show()
        print("questlog map toggle shown again", tostring(WorldMapFrame.SidePanelToggle.shown))
        HideUIPanel(WorldMapFrame)
        calls("questlog map calls")
    end
    -- 11. exclusive: another window docked on the right closes it as it
    -- opens, and it closes the other as it opens
    QL.Open()
    local other = ns.Window{ name = "HarnessRightWindow", side = 1, closeTip = "x",
        Close = function() called_close = (called_close or 0) + 1; _G.HarnessRightWindow:Hide() end,
        Lifted = function() return {} end }
    other.Page({ key = "x", label = "X", glyph = "misc", order = 1, height = 50, Available = function() return true end,
        Build = function() end, Refresh = function() end })
    other.Build()
    other.SetShown(true)
    print("questlog exclusive: other opened", "ours=" .. tostring(f.shown), "other=" .. tostring(_G.HarnessRightWindow.shown))
    QL.Open()
    print("questlog exclusive: ours opened", "ours=" .. tostring(f.shown), "other=" .. tostring(_G.HarnessRightWindow.shown),
        "closes=" .. tostring(called_close))
    -- 12. the bindings change: bound again only if the keys did
    local sets = overrideSets
    fire("UPDATE_BINDINGS")
    print("questlog rebind same keys", overrideSets - sets)
    bindings.K = "TOGGLEQUESTLOG"
    fire("UPDATE_BINDINGS")
    print("questlog rebind new key", overrideSets - sets, "K=" .. tostring(W.bound.K))
    -- 13. View on map, Questie's way (last: its modules are kept once
    -- read): the objectives not done, flashing; ready to hand in, who
    -- takes it; Questie knowing no place, the zone's map
    do
        local function called(c) table.insert(W.calls, c) end
        local utils = {
            ShowQuestObjectivesOnMap = function(_, list) called("questie objectives " .. #list) end,
            ShowFinisherOnMap = function(_, q) called("questie finisher " .. q.id) end,
        }
        local records = {}
        local modules = { QuestieTracker = {}, TrackerUtils = utils,
            TrackerData = { GetQuest = function(id) return records[id] end } }
        local was = { _G.Questie, QuestieLoader, OpenWorldMap }
        _G.Questie = { API = { isReady = true } }
        QuestieLoader = { ImportModule = function(_, name) return modules[name] end }
        function OpenWorldMap(id) called("map " .. id) end
        for _, q in ipairs(ns.questSource.All()) do
            records[q.id] = { id = q.id, Finisher = { NPC = { 1 } }, Objectives = {
                { Completed = false, spawnList = { [1] = {} } }, { Completed = true, spawnList = { [2] = {} } },
                { Completed = false, spawnList = {} } } }
            ns.questSource.ShowOnMap(q)
            calls("questlog questie map " .. q.title .. (q.state == 1 and " (ready)" or ""))
        end
        local q = ns.questSource.All()[1]
        records[q.id] = { id = q.id, Objectives = {} }
        print("questlog questie no place", tostring(ns.questSource.CanMap(q)))
        _G.Questie, QuestieLoader, OpenWorldMap = was[1], was[2], was[3]
    end
    -- Escape's list, and tooltips standing outside
    harnessBeside("questlog tips", f)
end)() end
return true
