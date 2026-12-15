-- tools/harness/spellbook.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local events, modsDown, ns, pass = H.events, H.modsDown, H.ns, H.pass
if pass.spell then
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local B = ns.spellbook
    local w = _G.MedalUISpellbook
    print("book", "window=" .. tostring(w ~= nil and B.layer ~= nil), "setting=" .. tostring(ns.db.spellbook))
    if not (w and B.layer) then return end
    local layer = B.layer
    local function where(r)
        local point, p = harnessFirstPoint(r.points)
        if not point then return "nowhere" end
        return string.format("%s %s %s %d,%d", point, p[1] and (p[1].name or (p[1] == r.parent and "parent")
            or "?") or "-", p[2] or "-", p[3] or 0, p[4] or 0)
    end
    local function frame()
        bookWorld.Tick()
        if w.shown and w.scripts.OnUpdate then w.scripts.OnUpdate(w, 0) end
    end
    local function state(tag)
        local p = B.Current()
        print(tag, "shown=" .. tostring(w.shown), "blizzard=" .. tostring(PlayerSpellsFrame
            and PlayerSpellsFrame.shown), "page=" .. (p and p.key or "none"),
            "layer=" .. tostring(layer.shown) .. "/" .. tostring(layer.stateDrivers
            and layer.stateDrivers.visibility or "-"))
    end
    local function tabs(tag)
        local list = {}
        for _, p in ipairs(B.pages) do
            if p.tab and p.tab.shown then
                table.insert(list, (p.label ~= "" and p.label or p.key) .. "=" .. tostring(p.tab.icon.texture)
                    .. (p.tab.mark.shown and "*" or "") .. "@" .. p.tab.w)
            end
        end
        print(tag, table.concat(list, " "))
    end
    -- the list: each row shown, top to bottom. A strip #Title{role
    -- count}<r,g,b>card=top+height~icon; a spell its stack (= a frame
    -- behind, * gold: open), name, sub, cast|cost, alpha, and the
    -- secure button over it (type2:spell, +left: if the left casts, or -
    -- for none); a rank " |Rank n(cast|cost)[button]"
    local function over(c)
        for _, b in ipairs(layer.buttons) do
            if b.shown and b.item == c.item then
                local o = harnessOver(b, c.hit)
                return (b.attrs.type2 or "none") .. ":" .. tostring(b.attrs.spell)
                    .. (b.attrs.type and "+left:" .. b.attrs.type or "") .. (o == "over" and "" or "!" .. o)
            end
        end
        return "-"
    end
    local function rows(tag, from, to)
        local p = B.Current()
        local list = {}
        -- the tabs first: each its name, count, gem's colour; * the open one
        if (from or 1) == 1 and p.specs then
            local tabs = {}
            for _, t in ipairs(p.specs.cells) do
                if t.shown then
                    local g = t.gem.stone.color
                    -- a glyph's: @icon(x0-x1) for its name and gem
                    if t.icon.shown then
                        local pt = t.points and t.points.TOPLEFT
                        table.insert(tabs, string.format("@%s(%s,%s+%s){%s}%s", tostring(t.icon.texture),
                            tostring(pt and pt[3]), tostring(pt and pt[4]), tostring(t.w), t.name.text,
                            t.wash.shown and "*" or ""))
                    else
                    table.insert(tabs, string.format("%s{%s}<%s>%s%s", t.name.text, t.count.text,
                        g and string.format("%.2f,%.2f,%.2f", g[1], g[2], g[3]) or "-",
                        t.wash.shown and "*" or "", t.name.font and t.name.font[2] ~= 12 and ("~" .. t.name.font[2]) or ""))
                    end
                end
            end
            table.insert(list, "#[" .. table.concat(tabs, " | ") .. "]")
        end
        -- (2026-11-26) each window first: =Title(count)! (red) h=its height
        -- (the frame's)/its list's height; then its rows. p.rows is both
        -- windows' rows in order; from/to count the rows shown, across them
        -- (as the one pool's index did: its shown rows were its first).
        local i = 0
        for _, win in ipairs(p.wins or {}) do
            local tc = win.frame.title.textColor
            local wr = tc and tc[1] > 0.8 and tc[2] < 0.5
            local shownAny = false
            for _, c in ipairs(win.rows) do
                if c.shown then
                    i = i + 1
                    if i >= (from or 1) and i <= (to or #p.rows) then shownAny = true end
                end
            end
            if shownAny or (from or 1) == 1 then
                table.insert(list, string.format("=%s(%s)%s h=%s/%s", win.frame.title.text, win.frame.count.text,
                    wr and "!" or "", tostring(win.frame.h), tostring(win.scroller.child.h)))
            end
            for _, c in ipairs(win.rows) do if c.shown then i = i - 1 end end
        for _, c in ipairs(win.rows) do
            if c.shown then i = i + 1 end
            if c.shown and i >= (from or 1) and i <= (to or #p.rows) then
                -- (2026-11-19) a heading #Name(n), red ! ; a spell's ranks [n] on
                -- its plate and its chevron v (open) or > ; an open group's
                -- rows | (the bar); a rank's stem ' when it stops (the last);
                -- an empty window's line ~None. (2026-11-26) a card's top ^
                -- and foot v; a spell's chips after its second line, {top}
                -- (blue) or {top~} (dim), {mouse:clicks}
                local g = c.bar.shown and "|" or ""
                local rims = c.rimT and ((c.rimT.shown and "^" or "") .. (c.rimB.shown and "v" or "")) or ""
                if c.kind == "none" then
                    table.insert(list, "~" .. c.empty.text .. (c.empty.shown and "" or "(hidden)"))
                elseif c.kind == "heading" then
                    local tc = c.hname.textColor
                    local red = tc and tc[1] > 0.8 and tc[2] < 0.5
                    table.insert(list, string.format("#%s(%s)%s", c.hname.text, c.hcount.text, red and "!" or ""))
                elseif c.kind == "rank" then
                    local last = c.stem.points.BOTTOMLEFT and c.stem.points.BOTTOMLEFT[2] == "LEFT"
                    table.insert(list, string.format("%s |%s%s(%s|%s%s)[%s]", g, last and "'" or "", c.rank.text,
                        c.rcast.text, c.rcost.text, "", over(c)) .. rims)
                else
                    local stack = ""
                    if c.plate.shown then
                        stack = "[" .. c.plate.text.text .. "]" .. (c.chev.shown and ((c.chev.rotation or 0) == 0
                            and "v" or ">") or "")
                    end
                    local chips = ""
                    if c.topChip.shown then
                        local v = c.topChip.glyph.vertex or {}
                        chips = chips .. ((v[3] and v[3] > 0.9 and v[1] < 0.5) and "{top}" or "{top~}")
                    end
                    if c.clickChip.shown then chips = chips .. "{mouse:" .. c.clickChip.text.text .. "}" end
                    table.insert(list, string.format("%s%s%s(%s%s|%s|%s,%.1f%s)[%s]%s", g, stack ~= "" and stack .. " " or "",
                        c.name.text, c.sub.text, chips, c.cast.text, c.cost.text, c.icon.alpha or 1,
                        "", over(c), rims))
                end
            end
        end
        end
        local function button(b)
            return b.shown == false and "-" or (b.mark.shown and "on" or "off")
        end
        print(tag, "band=trainer:" .. button(p.trainerButton), "list=" .. (function()
            local t = {}
            for _, win in ipairs(p.wins or {}) do table.insert(t, tostring(win.scroller.child.h)) end
            return table.concat(t, "+")
        end)(),
            table.concat(list, " "))
    end
    -- the foot: none on any page now (shown, and how tall the shell makes it)
    local function details(tag)
        local p = B.Current()
        print(tag .. " foot", "shown=" .. tostring(p.foot.shown), "height=" .. tostring(p.footHeight))
        local texts = {}
        for _, r in ipairs(p.foot.all_ or {}) do
            if r.kind == "FontString" and r.shown ~= false and r.text and r.text ~= "" then
                table.insert(texts, r.text)
            end
        end
        print(tag, table.concat(texts, " | "))
    end
    local function pageOf(key)
        for _, p in ipairs(B.pages) do
            if p.key == key then return p end
        end
    end
    -- a row by its spell's name (and rank, for a rank's row), and its button
    local function find(name, rank)
        for _, c in ipairs(B.Current().rows) do
            if c.shown and c.item and c.item.info.name == name
                and (rank == nil and c.kind == "spell" or rank and c.kind == "rank" and c.item.info.subName == rank) then
                return c
            end
        end
    end
    -- (the spell in another tab: that tab clicked open first, as a player would)
    local function row(name, rank)
        local c = find(name, rank)
        if c then return c end
        local p = B.Current()
        for _, t in ipairs(p.specs and p.specs.cells or {}) do
            local sec = t.shown and t.section
            for _, item in ipairs(sec and sec.list or {}) do
                if item.info.name == name then
                    t.scripts.OnClick(t, "LeftButton")
                    return find(name, rank)
                end
            end
        end
    end
    local function button(name, rank)
        local c = row(name, rank)
        for _, b in ipairs(layer.buttons) do
            if c and b.shown and b.item == c.item then return b end
        end
    end
    -- the scroll's height, as the anchors would give it (the mock's
    -- GetHeight does not resolve them)
    -- (2026-11-26) each window's scroll the height Layout gave its frame,
    -- less its title band and edges (TITLE_H + 2)
    -- (the mock's GetHeight does not resolve anchors: a window's scroll
    -- follows its frame's height, as its anchors would make it; a global,
    -- the main chunk is at Lua's 200)
    function harnessAnchorWins(p)
        for _, win in ipairs(p.wins or {}) do
            if not win.anchored_ then
                win.anchored_ = true
                local set = win.frame.SetHeight
                win.frame.SetHeight = function(f, h)
                    set(f, h)
                    -- (untitled, the trainer's: its edges alone, 2026-11-27)
                    win.scroller.scroll.h = math.max(0, h - (win.frame.title.shown == false and 2 or 28))
                end
            end
        end
    end
    local function tall(p, h)
        harnessAnchorWins(p)
        p.body.h = h
        p.Refresh()
    end
    local function ease(p)
        for _ = 1, 80 do
            for _, win in ipairs(p.wins) do
                local up = win.scroller.scroll.scripts.OnUpdate
                if up then up(win.scroller.scroll, 0.05) end
            end
        end
    end
    -- the window with the most to scroll (its list the longest)
    local function long(p)
        local best = p.wins[1]
        for _, win in ipairs(p.wins) do
            if (win.scroller.child.h or 0) > (best.scroller.child.h or 0) then best = win end
        end
        return best
    end

    -- 1. at login: Blizzard's book not loaded, nothing parked, ours closed
    state("book.login")
    print("book.anchor", where(w), "parent=" .. tostring(w.parent == ns.strips[1]),
        "medal=" .. where(w.medal), "medalUV=" .. table.concat(w.medal.all_[1].coords or {}, ","))
    -- the layer on the strip where the window stands, anchored to the strip
    -- alone (never the window: see harnessOver)
    print("book.layer", "parent=" .. tostring(layer.parent == ns.strips[1]), "at=" .. where(layer),
        "onWindow=" .. tostring(layer.all == w))
    tabs("book.tabs")

    -- 2. the key loads Blizzard_PlayerSpells: its frame is parked and followed
    bookWorld.Toggle("spellbook")
    frame()
    print("book.loaded", "parked=" .. tostring(PlayerSpellsFrame.parent == ns.hidden))
    -- the first show: Blizzard's own toggle opens before it turns the tab
    state("book.open")
    harnessBeside("book open tips", MedalUISpellbook)
    harnessBeside("book casts tips", MedalUISpellbook, nil, MedalUISpellbookCasts)
    print("book.backpack", tostring(MainMenuBarBackpackButton.strata) .. "/" .. tostring(MainMenuBarBackpackButton.level))
    tabs("book.tabs")
    -- one list: General, each specialisation; Healing Wave's five ranks
    -- folded under Rank 5
    local book = pageOf("book")
    tall(book, 900)
    rows("book.list")

    -- 3. a click casts through the layer and chooses the spell; with
    -- ActionButtonUseKeyDown on or off, the press casts nothing (a press is
    -- where a drag to a bar starts), the release casts (Forever's
    -- SecureActionButton_OnClick: the useOnKeyDown attribute, else the CVar)
    local b = layer.buttons[1]
    -- the right button casts; the left only drags
    local function hears(bb, button, down)
        for _, c in ipairs(bb.clicks or {}) do
            if c == (down and "AnyDown" or "AnyUp") or c == button .. (down and "Down" or "Up") then
                return true
            end
        end
        return false
    end
    for _, cvar in ipairs({ true, false }) do
        local use = b.attrs.useOnKeyDown
        if use == nil then use = cvar end
        for k, button in ipairs({ "LeftButton", "RightButton" }) do
            -- SecureButton_GetModifiedAttribute: type<n>, else type
            local acts = (b.attrs["type" .. k] or b.attrs.type) ~= nil
            print("book.press", "keydown=" .. tostring(cvar), button, "press casts=" .. tostring(hears(b, button, true)
                and use and acts), "release casts=" .. tostring(hears(b, button, false) and not use and acts),
                "heard=" .. tostring(hears(b, button, false)))
        end
    end
    print("book.drag button", table.concat(b.drag or {}, ","))
    -- the rows themselves: a heading's left click, a spell's left and right
    do
        local bp = pageOf("book")
        local out = {}
        for _, c in ipairs({ bp.rows[1], bp.rows[2] }) do
            table.insert(out, c.kind .. "=" .. table.concat(c.clicks or {}, ","))
        end
        print("book.row clicks", table.concat(out, " "))
    end
    -- the left button on a spell without ranks: nothing; the right chooses
    local bolt = button("Lightning Bolt")
    bolt.scripts.PostClick(bolt, "LeftButton", false)
    print("book.left on bolt", "rows=" .. #book.rows)
    bolt.scripts.PostClick(bolt, "RightButton", false)
    rows("book.right on bolt", 5, 7)
    details("book.details")

    -- 3b. (2026-11-19) a tab per section on the panel: a click opens its
    -- spells alone, the list back at its top; kept per page
    local function tab(name)
        for _, t in ipairs(book.specs.cells) do
            if t.shown and t.section and t.section.name == name then return t end
        end
    end
    local elemT = tab("Elemental")
    elemT.scripts.OnClick(elemT, "LeftButton")
    rows("book.tab elemental", 1, 6)
    print("book.tab kept", tostring(MedalUICharDB.bookTab and MedalUICharDB.bookTab.book),
        "buttons=" .. (function()
            local n = 0
            for _, bb in ipairs(layer.buttons) do if bb.shown then n = n + 1 end end
            return n
        end)(), "at=" .. book.wins[1].scroller.target .. "," .. book.wins[2].scroller.target)
    book.Refresh()
    rows("book.tab again", 1, 3)
    local function at(f, pt)
        local q = f.points[pt]
        return q and (pt .. ">" .. (q[1] == w and "window" or tostring(q[1])) .. ":" .. q[2] .. " " .. q[3] .. "," .. q[4])
            or (pt .. ">-")
    end
    local edges = {}
    for _, e in ipairs(book.panel.edges) do
        local a1 = harnessFirstPoint(e.points)
        edges[#edges + 1] = tostring(a1)
    end
    table.sort(edges)
    print("book.joined", at(book.panel, "TOPLEFT"), at(book.panel, "TOPRIGHT"), "h=" .. tostring(book.panel.h),
        "edges=" .. table.concat(edges, ","), "body=" .. at(book.body, "TOPLEFT"),
        "step=" .. tostring(w.dropdown and w.dropdown.head.step.shown)
        .. " fill=" .. tostring(w.dropdown and w.dropdown.head.step.fill.w) .. "+" .. tostring(w.dropdown and #w.dropdown.head.step.wedge)
        .. " art=" .. tostring(w.dropdown and w.dropdown.head.step.art.line.shown)
        .. " slant=" .. tostring(w.dropdown and w.dropdown.head.step.slant.shown))
    print("book.panel", "at=" .. tostring(book.specs == book.panel) .. " h="
        .. tostring(book.specs.h), "list=" .. tostring(book.wins[1].frame.points.TOPLEFT
            and book.wins[1].frame.points.TOPLEFT[4]),
        "bars=" .. (function()
            local t = {}
            for k, win in ipairs(book.wins) do
                local pt = win.scroller.bar.points.TOPLEFT
                table.insert(t, pt and ((pt[1] == win.inner and "inner" .. k or tostring(pt[1])) .. ":" .. pt[2]
                    .. " " .. pt[3]) or "-")
            end
            return table.concat(t, ",")
        end)(), "list@" .. tostring(book.wins[1].scroller.scroll.points.TOPLEFT[3]),
        "second under first=" .. tostring(book.wins[2].frame.points.TOPLEFT
            and book.wins[2].frame.points.TOPLEFT[1] == book.wins[1].frame and book.wins[2].frame.points.TOPLEFT[4]))

    -- 4. Healing Wave unfolds: its ranks, highest first, each its own cast
    -- and cost, each casting its own rank; remembered, and folds shut again
    -- (2026-11-27) its key lines too: two cells, each glyph as <button>
    -- ("{left}" a glyph whose path is not the mouse's), a blank cell "_"
    local function lines(c)
        local said, add, add2 = {}, GameTooltip.AddLine, GameTooltip.AddDoubleLine
        GameTooltip.AddLine = function(_, t) table.insert(said, tostring(t)) end
        GameTooltip.AddDoubleLine = function(_, a, b)
            local function cell(s)
                s = tostring(s or "")
                if s == "" then return "_" end
                -- a greyed cell (a key that does nothing here) as "~cell",
                -- if every piece is greyed and its glyph tinted ("<left~>")
                local off = s:find("|cff6b665b", 1, true) ~= nil
                s = s:gsub("|T(.-)|t", function(path)
                    local b = path:match("strips\\mouse%-(%a+):16:16:")
                    return b and "<" .. b .. (path:match(":5:27:107:102:91$") and "~" or "") .. ">"
                        or "{" .. path .. "}"
                end)
                local bare = s:gsub("|cff6b665b(.-)|r", "%1")
                if off and not bare:find("|c", 1, true) then
                    local loose = bare:gsub("<%a+~>", "")
                    if bare:find("<%a+~>") or not loose:find("<") then s = "~" .. bare end
                end
                return s
            end
            table.insert(said, "[" .. cell(a) .. " | " .. cell(b) .. "]")
        end
        c.scripts.OnEnter(c)
        c.scripts.OnLeave(c)
        GameTooltip.AddLine, GameTooltip.AddDoubleLine = add, add2
        return table.concat(said, " / ")
    end
    local wb = button("Healing Wave")
    print("book.ranks tip", lines(wb))
    -- its left click (the secure button's): the ranks
    wb.scripts.PostClick(wb, "LeftButton", false)
    rows("book.unfolded", 14)
    print("book.ranks tip open", lines(button("Healing Wave")))
    -- (2026-11-27) the clicks as glyph cells: a rank's own row (no fold, no
    -- mark); a spell without ranks; a passive (nothing casts: no Right)
    print("book.keys rank", lines(button("Healing Wave", "Rank 3")))
    print("book.keys bolt", lines(button("Lightning Bolt")))
    print("book.keys passive", lines(row("Elemental Focus")))
    print("book.keys flyout", lines(button("Teleports")))
    print("book.keys rockbiter", lines(button("Rockbiter Weapon")))
    harnessKeptUp = MedalUICharDB.upRank     -- (a global: the main chunk is at its local limit)
    MedalUICharDB.upRank = { ["Rockbiter Weapon"] = true }
    print("book.keys marked", lines(button("Rockbiter Weapon")))
    ns.SetOption("spellbookUpRank", "all")
    print("book.keys all", lines(button("Rockbiter Weapon")))
    ns.SetOption("spellbookUpRank", "marked")
    MedalUICharDB.upRank = harnessKeptUp
    row("Healing Wave")     -- (its tab open again, as the rest expects)
    print("book.unfolded kept", tostring(MedalUICharDB.bookOpen and MedalUICharDB.bookOpen["Healing Wave"]))
    book.Refresh()
    rows("book.unfolded again", 14)
    -- a rank's left click: nothing; its right chooses it
    local r3 = button("Healing Wave", "Rank 3")
    r3.scripts.PostClick(r3, "LeftButton", false)
    print("book.left on a rank", "rows=" .. #(function()
        local t = {}
        for _, c in ipairs(book.rows) do if c.shown then table.insert(t, c) end end
        return t
    end)())
    r3.scripts.PostClick(r3, "RightButton", false)
    rows("book.rank right", 14)
    -- the row's own left click (as in combat) folds it shut
    row("Healing Wave").scripts.OnClick(row("Healing Wave"), "LeftButton")
    rows("book.folded", 14)
    print("book.folded kept", tostring(MedalUICharDB.bookOpen["Healing Wave"]))
    -- Shift-click (2026-11-16): the spell linked, the chat opened with it
    -- (no box open), not unfolded; its secure button's the same
    ;(function()
        local opened, open, util, insert, active = {}, ChatFrame_OpenChat, ChatFrameUtil, ChatEdit_InsertLink,
            ChatEdit_GetActiveWindow
        local modified, getLink = IsModifiedClick, C_Spell.GetSpellLink
        ChatFrameUtil, ChatEdit_GetActiveWindow = nil, function() return nil end
        ChatEdit_InsertLink = function() return false end
        ChatFrame_OpenChat = function(l) table.insert(opened, tostring(l)) end
        C_Spell.GetSpellLink = function(id) return "spell:" .. tostring(id) end
        IsModifiedClick = function(action) return action == "CHATLINK" end
        row("Healing Wave").scripts.OnClick(row("Healing Wave"), "LeftButton")
        local hw = button("Healing Wave")
        if hw then hw.scripts.PostClick(hw, "LeftButton", false) end
        IsModifiedClick, C_Spell.GetSpellLink = modified, getLink
        ChatFrameUtil, ChatEdit_InsertLink, ChatEdit_GetActiveWindow = util, insert, active
        ChatFrame_OpenChat = open
        print("book.shift-click", "opened=" .. table.concat(opened, ","),
            "unfolded=" .. tostring(MedalUICharDB.bookOpen["Healing Wave"]))
    end)()

    -- 5. a short screen: only the rows wholly in view get a button; the
    -- wheel scrolls, and the buttons follow
    tall(book, 3 * 36)
    rows("book.short", 1, 6)
    do
    local lw = long(book)
    lw.inner.scripts.OnMouseWheel(lw.inner, -1)
    print("book.short wheel", lw.key, "target=" .. lw.scroller.target, "at=" .. lw.scroller.offset)
    ease(book)
    rows("book.short scrolled", 1, 6)
    for _ = 1, 20 do lw.inner.scripts.OnMouseWheel(lw.inner, -1) end
    ease(book)
    print("book.short bottom", "at=" .. lw.scroller.offset .. "/" .. lw.scroller.scroll:GetVerticalScrollRange())
    rows("book.short bottom", 10)
    tall(book, 900)
    print("book.tall again", "at=" .. lw.scroller.offset)
    end

    -- 6. a pet comes: its section last, Bite and Growl and their focus
    bookWorld.pet = 2
    fire("UNIT_PET", "player")
    frame()
    tabs("book.pet tabs")
    rows("book.pet", 13)
    -- (2026-11-23, the user's) General's and the pet's tabs glyphs, side
    -- by side on the left; the specs share the rest: each tab's x+width
    rows("book.pet glyphs", 1, 1)
    do
        local out = {}
        for _, t in ipairs(book.specs.cells) do
            if t.shown then
                local pt = t.points and t.points.TOPLEFT
                table.insert(out, string.format("%s@%s,%s+%sx%s", t.section.name, tostring(pt and pt[3]),
                    tostring(pt and pt[4]), tostring(t.w), tostring(t.h)))
            end
        end
        print("book.pet glyph places", table.concat(out, " "), "panel=" .. tostring(book.specs:GetWidth()))
    end
    -- and goes
    bookWorld.pet = 0
    fire("UNIT_PET", "player")
    frame()
    rows("book.pet gone", 13)

    -- 7. combat: the layer goes, the list still scrolls and chooses, nothing
    -- is re-armed
    local function combat(on)
        harnessHolds.combat = on or nil
        inCombat = on
        stateTick()
        if not on then fire("PLAYER_REGEN_ENABLED") end
    end
    combat(true)
    state("book.combat")
    tall(book, 3 * 36)
    local placed = {}
    for _, bb in ipairs(layer.buttons) do placed[bb] = bb.shown and bb.item and bb.item.info.name end
    long(book).inner.scripts.OnMouseWheel(long(book).inner, -1)
    ease(book)
    local moved = 0
    for _, bb in ipairs(layer.buttons) do
        if (bb.shown and bb.item and bb.item.info.name) ~= placed[bb] then moved = moved + 1 end
    end
    print("book.combat scrolled", long(book).key, "at=" .. long(book).scroller.offset, "buttons changed=" .. moved)
    local hs = row("Hearthstone")
    hs.scripts.OnClick(hs, "LeftButton")
    print("book.combat left", "rows=" .. #book.rows)
    hs.scripts.OnClick(hs, "RightButton")
    rows("book.combat clicked", 1, 4)
    layer.buttons[1].scripts.OnDragStart(layer.buttons[1])
    print("book.combat drag", table.concat(bookWorld.calls, ","))
    combat(false)
    state("book.after combat")
    rows("book.after combat", 1, 6)
    layer.buttons[1].scripts.OnDragStart(layer.buttons[1])
    print("book.drag", table.concat(bookWorld.calls, ","))
    tall(book, 900)

    -- the Macros tab: the game's macro window loaded as it first shows, in
    -- the page; none of the book's buttons
    local macros = pageOf("macros")
    print("book.macros before", "loaded=" .. tostring(MacroFrame ~= nil))
    macros.tab.scripts.OnClick(macros.tab)
    frame()
    local shown = 0
    for _, bb in ipairs(layer.buttons) do if bb.shown then shown = shown + 1 end end
    print("book.macros", "current=" .. B.Current().key, "loaded=" .. tostring(MacroFrame ~= nil),
        "inPage=" .. tostring(MacroFrame and MacroFrame.parent == macros.body),
        "shown=" .. tostring(MacroFrame and MacroFrame.shown), "buttons=" .. shown,
        "foot=" .. tostring(macros.foot.shown))
    tabs("book.macros tabs")
    book.tab.scripts.OnClick(book.tab)
    frame()
    state("book.back to spells")
    -- a spell the book knows by a replacement ID (Ghost Wolf's 1238640 for
    -- 2645): cast by its own
    do
        local it
        for _, x in pairs(bookWorld.items) do if x.name == "Lightning Shield" then it = x end end
        it.spellID = 1303
        book.Refresh()
        print("book.replaced", over(row("Lightning Shield")))
        it.spellID = 303
        book.Refresh()
    end
    print("book.macros left", "shown=" .. tostring(MacroFrame.shown), "calls=" .. table.concat(bookWorld.macros.calls, ","))

    -- 8. the talents' tab: Blizzard's frame comes back under UIParent and
    -- our book closes; N with the book open, then N from closed with the
    -- book the last tab (the frame shows before it turns its tab)
    local function held(tag)
        state(tag)
        print(tag .. " frame", "parent=" .. (PlayerSpellsFrame.parent == ns.hidden and "hidden"
            or PlayerSpellsFrame.parent == UIParent and "UIParent" or "?"),
            "talents=" .. tostring(PlayerSpellsFrame.TalentsFrame.shown))
    end
    bookWorld.Toggle("talents")
    frame()
    held("book.talents")
    bookWorld.Toggle("talents")
    frame()
    held("book.talents closed")
    bookWorld.Toggle("spellbook")
    frame()
    bookWorld.Toggle("spellbook")
    held("book.book closed")
    local opened = {}
    hooksecurefunc(w, "Show", function() table.insert(opened, "book") end)
    bookWorld.Toggle("talents")
    frame()
    held("book.N from closed")
    print("book.N from closed", "ours opened=" .. #opened)
    bookWorld.Toggle("spellbook")
    frame()
    held("book.again")
    -- in combat the frame cannot be moved: the talents wait for its end
    combat(true)
    bookWorld.Toggle("talents")
    frame()
    held("book.combat talents")
    combat(false)
    held("book.after combat talents")
    bookWorld.Toggle("spellbook")
    frame()
    held("book.back to book")
    -- 8b. a tab turn that leaves the book's page marked shown: the tab is
    -- the record, so N still opens the talents and closes ours
    bookWorld.stale = true
    bookWorld.Toggle("talents")
    frame()
    held("book.stale talents")
    bookWorld.Toggle("spellbook")
    frame()
    held("book.stale book")
    bookWorld.stale = false
    -- 10. ranks, bars and the trainer. The bars: Lightning Bolt on one,
    -- Earth Shock in a macro on one, Rockbiter's lower rank on one
    local calls = {}
    C_ActionBar = C_ActionBar or {}
    C_ActionBar.FindSpellActionButtons = function(id)
        local out = {}
        for slot, a in pairs(actionSlots) do if a[1] == "spell" and a[2] == id then table.insert(out, slot) end end
        return out
    end
    function GetMacroSpell(i) return i == 7 and 202 or nil end
    C_Spell.PickupSpell = function(id)
        table.insert(calls, "pickup " .. id)
        cursor = { "spell", id }
    end
    local place = PlaceAction
    function PlaceAction(slot)
        table.insert(calls, "place " .. slot)
        place(slot)
    end
    local function bars(tag)
        local out = {}
        for slot = 1, 3 do
            local a = actionSlots[slot]
            table.insert(out, slot .. "=" .. (a and a[1] .. ":" .. tostring(a[2]) or "-"))
        end
        print(tag, table.concat(out, " "), "calls=" .. (#calls > 0 and table.concat(calls, ",") or "none"))
        calls = {}
    end
    actionSlots[1], actionSlots[2], actionSlots[3] = { "spell", 201 }, { "macro", "Shock" }, { "spell", 301 }
    -- the edges: red on no bar; a tooltip says so, or names the lower rank
    local function edges(tag)
        local p = B.Current()
        local out = {}
        local add = GameTooltip.AddLine
        for _, c in ipairs(p.rows) do
            if c.shown and c.kind == "spell" then
                local red = c.edge.color and c.edge.color[1] > 0.8
                local said
                GameTooltip.AddLine = function(_, t) said = t end
                c.scripts.OnEnter(c)
                table.insert(out, c.name.text .. (red and "!" or "")
                    .. (red and "@" .. tostring(-c.edge.points.TOPLEFT[3]) or "") .. (said and "<" .. said .. ">" or ""))
            end
        end
        GameTooltip.AddLine = add
        print(tag, table.concat(out, " "))
    end
    book.Refresh()
    rows("book.ranks", 4)
    -- (2026-11-19, mockup B) a spell with ranks opened: the bar down its
    -- group, the plate and the chevron down, the tree's last stem stopping
    do
        local hw = row("Healing Wave")
        if hw then
            hw.scripts.OnClick(hw, "LeftButton")
            rows("book.grouped open")
            local r = row("Healing Wave", "Rank 4")
            print("book.grouped tree", r and ("wash=" .. tostring(r.gwash.shown) .. " branch=" .. tostring(r.branch.shown)
                .. " rhair=" .. tostring(r.rhair.shown)) or "no rank row")
            hw = row("Healing Wave")
            hw.scripts.OnClick(hw, "LeftButton")
            rows("book.grouped shut")
        else
            print("book.grouped open", "no row")
        end
    end
    edges("book.bars")
    -- (2026-11-29, the user's) the game's lookup stale, answering none: the
    -- slots themselves still say Lightning Bolt is on a bar
    do
        local find = C_ActionBar.FindSpellActionButtons
        C_ActionBar.FindSpellActionButtons = function() return {} end
        -- (on Elemental's tab: Lightning Bolt's; Restoration's again after)
        local function pick(name)
            for _, cell in ipairs(B.Current().specs.cells) do
                if cell.shown and cell.section and cell.section.name == name then
                    cell.scripts.OnClick(cell, "LeftButton")
                end
            end
        end
        pick("Elemental")
        book.Refresh()
        edges("book.bars, lookup stale")
        local counts = {}
        for _, win in ipairs(B.Current().wins or {}) do counts[#counts + 1] = tostring(win.frame.count.text) end
        print("book.bars, lookup stale counts", "not on bars / on bars=" .. table.concat(counts, "/"))
        C_ActionBar.FindSpellActionButtons = find
        pick("Restoration")
        book.Refresh()
    end
    -- (2026-11-26, /workspace/booklist-windows-sheet.png) the page: no
    -- parchment; the macros' floor (the stripes' hatch, the vignette) under
    -- the whole page, each window its four gold edges, its title band and
    -- rule; a spell a glass card (no heading is one), a heading's underline
    -- in its ink
    do
        local bp = B.Current()
        -- (Elemental's tab: spells in both windows, a passive under its heading)
        for _, cell in ipairs(bp.specs.cells) do
            if cell.shown and cell.section and cell.section.name == "Elemental" then
                cell.scripts.OnClick(cell, "LeftButton")
            end
        end
        local out = { "paper=" .. tostring(bp.paper ~= nil) }
        for k, win in ipairs(bp.wins) do
            local tex, edges = {}, 0
            for _, r in ipairs(win.frame.all_ or {}) do
                local name = r.texture and tostring(r.texture):match("[^\\]+$")
                if name then tex[#tex + 1] = name end
                if not r.texture and r.color and (r.w == 1 or r.h == 1) and r ~= win.frame.rule then
                    edges = edges + 1
                end
            end
            table.sort(tex)
            out[#out + 1] = string.format("%d:%s edges=%d band=%s rule=%s", k, table.concat(tex, ","), edges,
                tostring(win.frame.band.h), tostring(win.frame.rule.points.TOPLEFT and win.frame.rule.points.TOPLEFT[4]))
        end
        local hd, sp
        for _, c in ipairs(bp.rows) do
            if c.shown and c.kind == "heading" and not hd then hd = c end
            if c.shown and c.kind == "spell" and not sp then sp = c end
        end
        -- (2026-11-26, the user's) the floor is the page's; a card is glass:
        -- its tint's alpha, its rims, its light and the inset of its card
        local sf = {}
        for _, r in ipairs(bp.surface and bp.surface.all_ or {}) do
            local name = r.texture and tostring(r.texture):match("[^\\]+$")
            if name then sf[#sf + 1] = name end
        end
        table.sort(sf)
        print("book.page", table.concat(out, " "), "surface=" .. table.concat(sf, ","),
            "linen=" .. tostring(ns.spellbook.window.chrome.linen.shown == true),
            "card=" .. (sp and string.format("fill%s%.2f rims=%s%s%s%s sheen=%s shine=%s inset=%s,%s",
                sp.fill.shown and "" or "(hidden)", (sp.fill.color or {})[4] or -1, sp.rimL.shown and "L" or "", sp.rimR.shown and "R" or "",
                sp.rimT.shown and "T" or "", sp.rimB.shown and "B" or "", tostring(sp.sheen.shown),
                tostring(sp.shine.shown), tostring(sp.hit.points.TOPLEFT and sp.hit.points.TOPLEFT[3]),
                tostring(sp.hit.points.TOPLEFT and sp.hit.points.TOPLEFT[4])) or "-"),
            "heading=" .. (hd and (hd.hname.font and hd.hname.font[2] or "?") .. " under="
                .. tostring(hd.hunder.shown) .. " card=" .. tostring(hd.fill.shown or hd.rimL.shown) or "-"))
    end
    -- (2026-11-26, the user's) each window fits its rows while both fit;
    -- short of room, Not on your bars is the longer, neither under its
    -- title and two spells while the room holds both so, else split at
    -- 0.6. Each: missing/placed frame heights, the room, and how many
    -- secure buttons each window's rows have (only those wholly in view)
    do
        local bp = B.Current()
        local out = {}
        -- (the bars emptied: Elemental's three casts all not on them)
        -- (kept on bp, not a local: the main chunk is at Lua's 200)
        bp.kept_ = {}
        for k, v in pairs(actionSlots) do bp.kept_[k] = v end
        for k in pairs(bp.kept_) do actionSlots[k] = nil end
        for _, h in ipairs({ 900, 236, 160, 108 }) do
            tall(bp, h)
            local armed = {}
            for k, win in ipairs(bp.wins) do
                armed[k] = 0
                for _, c in ipairs(win.rows) do
                    for _, bb in ipairs(layer.buttons) do
                        if c.shown and c.item and bb.shown and bb.item == c.item then armed[k] = armed[k] + 1 end
                    end
                end
            end
            out[#out + 1] = string.format("%d:%s/%s(%d+%d)", h, tostring(bp.wins[1].frame.h),
                tostring(bp.wins[2].frame.h), armed[1], armed[2])
        end
        -- both windows scrolled down, then a tab clicked: both back at the top
        tall(bp, 160)
        for _, win in ipairs(bp.wins) do
            for _ = 1, 5 do win.inner.scripts.OnMouseWheel(win.inner, -1) end
        end
        ease(bp)
        local before = bp.wins[1].scroller.offset .. "," .. bp.wins[2].scroller.offset
        for _, cell in ipairs(bp.specs.cells) do
            if cell.shown and cell.section and cell.section.name == "Elemental" then
                cell.scripts.OnClick(cell, "LeftButton")
            end
        end
        print("book.fit tab", "scrolled=" .. before,
            "after=" .. bp.wins[1].scroller.offset .. "," .. bp.wins[2].scroller.offset)
        for k, v in pairs(bp.kept_) do actionSlots[k] = v end
        tall(bp, 900)
        print("book.fit", "Elemental", table.concat(out, " "))
    end
    -- no marks when asked for none
    ns.SetOption("spellbookMissing", false)
    edges("book.no marks")
    ns.SetOption("spellbookMissing", true)
    -- Top rank: Shift+Right-click marks a spell (its secure button casts
    -- nothing then: a shift-type2 no handler has), a chevron on its icon,
    -- and the lower rank on the bar rises at once
    do
        -- (each spell in its own tab: Lightning Bolt asked first, then
        -- Rockbiter's tab opened for the rest)
        local bolt = tostring(button("Lightning Bolt").attrs["shift-type2"])
        local rb = button("Rockbiter Weapon")
        print("book.toprank attrs", "shift-type2=" .. tostring(rb.attrs["shift-type2"]), "bolt=" .. bolt)
        local function chevron()
            local c = row("Rockbiter Weapon")
            if not c then return "no row" end
            local g = c.topChip.glyph.vertex or {}
            return tostring(c.topChip.shown) .. " blue=" .. tostring(g[3] and g[3] > 0.9 and g[1] < 0.5)
        end
        print("book.toprank mode", tostring(ns.db.spellbookUpRank), "chevron=" .. chevron())
        modsDown.SHIFT = true
        rb.scripts.PostClick(rb, "RightButton", true)     -- the press: nothing yet
        print("book.toprank press", tostring(MedalUICharDB.upRank and MedalUICharDB.upRank["Rockbiter Weapon"]))
        rb.scripts.PostClick(rb, "RightButton", false)
        modsDown.SHIFT = nil
        bars("book.uprank marked")
        print("book.toprank marked", "chevron=" .. chevron())
        -- None dims the chevron
        local margin = B.Current().margin
        ns.SetOption("spellbookUpRank", "none")
        print("book.toprank none", "chevron=" .. chevron())
        ns.SetOption("spellbookUpRank", "marked")
        -- the button opens its dialog over it (the quest log's Sort's): the
        -- mode's key held; a pick sets it and it stays; a click elsewhere
        -- shuts it, and so does the book closing
        local tb = margin.byKey.toprank
        local function dialog(tag)
            local O = B.topRank()
            local f_ = O and O.frame
            local out = {}
            for _, k in ipairs(O and O.keys or {}) do table.insert(out, k.word.text .. (k.held and "*" or "")) end
            local pt = f_ and f_.points.BOTTOM
            print(tag, "shown=" .. tostring(O and O.IsOpen()), "over=" .. tostring(pt and pt[1] == tb),
                "selected=" .. tostring(tb.selected), table.concat(out, " "), "mode=" .. tostring(ns.db.spellbookUpRank))
        end
        tb.scripts.OnClick(tb, "LeftButton")
        dialog("book.toprank open")
        for _, k in ipairs(B.topRank().keys) do
            if k.word.text == "Every spell" then k.scripts.OnClick(k) end
        end
        dialog("book.toprank picked")
        B.topRank().catcher.scripts.OnClick(B.topRank().catcher, "LeftButton")
        dialog("book.toprank elsewhere")
        tb.scripts.OnClick(tb, "LeftButton")
        tb.scripts.OnClick(tb, "LeftButton")
        dialog("book.toprank button again")
        ns.SetOption("spellbookUpRank", "marked")
    end
    B.UpRank()
    bars("book.uprank kept")
    print("book.uprank saved", tostring(MedalUICharDB.upRank and MedalUICharDB.upRank["Rockbiter Weapon"]))
    -- a busy cursor waits; combat waits for its end
    actionSlots[3] = { "spell", 301 }
    cursor = { "item", 6948 }
    fire("LEARNED_SPELL_IN_SKILL_LINE")
    bars("book.uprank busy")
    cursor = nil
    combat(true)
    fire("LEARNED_SPELL_IN_SKILL_LINE")
    bars("book.uprank combat")
    combat(false)
    bars("book.uprank after combat")
    -- not kept, nothing moves; every spell asked, it does
    MedalUICharDB.upRank = nil
    actionSlots[3] = { "spell", 301 }
    fire("LEARNED_SPELL_IN_SKILL_LINE")
    bars("book.uprank unticked")
    ns.SetOption("spellbookUpRank", "all")
    bars("book.uprank all")
    -- None: marked or not, nothing moves
    actionSlots[3] = { "spell", 301 }
    MedalUICharDB.upRank = { ["Rockbiter Weapon"] = true }
    ns.SetOption("spellbookUpRank", "none")
    fire("LEARNED_SPELL_IN_SKILL_LINE")
    bars("book.uprank none")
    MedalUICharDB.upRank = nil
    ns.SetOption("spellbookUpRank", "marked")
    -- the trainer: no tab until one is read; then what is left to learn,
    -- now first, the filter put back as the box's tab had it
    tabs("book.no trainer")
    local services = {
        { "Rockbiter Weapon", "used", 9, 1, "Rank 3", 0 }, { "Flame Shock", "available", 8, 10, "Rank 1", 800, "Elemental" },
        { "Frost Shock", "unavailable", 7, 20, "Rank 1", 1500, "Elemental" }, { "Purge", "available", 6, 12, "", 900 },
        { "Lightning Shield", "available", 5, 8, "", 100, "Enhancement" }, { "Ghost Wolf", "used", 4, 10, "", 0 },
        { "Earth Shock", "unavailable", 3, 30, "Rank 3", 2000 }, { "Rockbiter Weapon", "available", 9, 12, "Rank 4", 600 },
        -- (2026-11-29) a General one: General and Other share the strip
        { "Attack", "unavailable", 2, 40, "Rank 2", 0 },
    }
    -- (2026-12-12) the tree the trainer files a spell under (its 7th): Flame
    -- Shock, Frost Shock and Lightning Shield have no rank in the book, so
    -- only this puts them in a tree; Purge gives none and stays in Other
    -- as the game: an empty list at TRAINER_SHOW, the services with the
    -- TRAINER_UPDATE after; the filter Blizzard's window left, Available only
    local tfilter = { available = true, unavailable = false, used = false }
    local arrived = false
    local function listed()
        local out = {}
        for _, v in ipairs(arrived and services or {}) do if tfilter[v[2]] then table.insert(out, v) end end
        return out
    end
    function GetNumTrainerServices() return #listed() end
    function GetTrainerServiceInfo(i) local v = listed()[i] if v then return v[1], v[2], v[3], v[4], v[5] end end
    function GetTrainerServiceCost(i) return listed()[i][6] end
    function GetTrainerServiceSkillLine(i) return listed()[i][7] or "" end
    function GetTrainerServiceTypeFilter(t) return tfilter[t] end
    function SetTrainerServiceTypeFilter(t, on)
        if type(on) ~= "boolean" then error("Missing on/off parameter") end
        tfilter[t] = on
    end
    function IsTradeskillTrainer() return false end
    function UnitLevel() return 12 end
    fire("TRAINER_SHOW")
    tabs("book.trainer shown, empty")
    arrived = true
    fire("TRAINER_UPDATE")
    print("book.trainer read", "filter=" .. tostring(tfilter.available) .. "/" .. tostring(tfilter.unavailable)
        .. "/" .. tostring(tfilter.used))
    tabs("book.trainer tabs")
    -- no tab of its own: the margin's Trainer opens it, and goes back
    local tr = pageOf("trainer")
    print("book.trainer tab", tostring(tr.tab ~= nil))
    local from = B.Current()
    from.trainerButton.scripts.OnClick(from.trainerButton)
    frame()
    print("book.band trainer", "current=" .. B.Current().key)
    tr.trainerButton.scripts.OnClick(tr.trainerButton)
    print("book.band back", "current=" .. B.Current().key, "same=" .. tostring(B.Current() == from))
    from.trainerButton.scripts.OnClick(from.trainerButton)
    frame()
    rows("book.trainer")
    -- (2026-11-29, the user's) the main page's format: the trees in the
    -- top row, General and Other in the strip under them
    do
        local trp, out = pageOf("trainer"), {}
        for _, t in ipairs(trp.specs.cells) do
            if t.shown then
                local pt = t.points and t.points.TOPLEFT
                table.insert(out, string.format("%s@%s,%s+%sx%s[%s|%s]", t.section.name, tostring(pt and pt[3]),
                    tostring(pt and pt[4]), tostring(t.w), tostring(t.h), tostring(t.name.text),
                    tostring(t.count.shown ~= false and t.count.text or "-")))
            end
        end
        print("book.trainer tab places", table.concat(out, " "), "strip=" .. tostring(trp.specs.strip.fill.shown ~= false))
    end
    -- (2026-11-27, the user's) the trainer's list untitled: no Not on your
    -- bars, no title band on its one window, its rows from the top; the
    -- book's two windows keep theirs
    do
        local function titled(p)
            local w1, w2 = p.wins[1], p.wins[2]
            local f = w2.frame
            local at = w2.inner.points.TOPLEFT or {}
            local top = w2.frame.points.TOPLEFT or {}
            return "missing=" .. tostring(w1.frame.shown ~= false) .. " band=" .. tostring(f.band.shown ~= false)
                .. " rule=" .. tostring(f.rule.shown ~= false) .. " title=" .. tostring(f.title.shown ~= false)
                .. " count=" .. tostring(f.count.shown ~= false) .. " rows@" .. tostring(at[4])
                .. " window@" .. tostring(top[1] == p.listBody and "top" or top[1] == w1.frame and "under" or "?")
        end
        print("book.trainer untitled", "trainer " .. titled(tr), "book " .. titled(from))
    end
    details("book.trainer summary")
    for _, t in ipairs(tr.specs.cells) do
        if t.shown and t.section and t.section.name == "Elemental" then t.scripts.OnClick(t, "LeftButton") break end
    end
    rows("book.trainer elemental")
    print("book.trainer tab kept", tostring(MedalUICharDB.bookTab.trainer), "book's=" .. tostring(MedalUICharDB.bookTab.book))
    -- no secure buttons over the trainer's rows: they answer themselves
    local armed = 0
    for _, bb in ipairs(layer.buttons) do if bb.shown then armed = armed + 1 end end
    print("book.trainer secure buttons", armed)
    local first = row("Flame Shock")
    first.scripts.OnEnter(first)
    print("book.trainer tooltip", tostring(GameTooltip.shown))
    first.scripts.OnClick(first, "RightButton")
    -- a short body: the list scrolls, the bar at the left (2026-11-26: the
    -- trainer's spells all under On your bars, the second window)
    -- (kept on tr, not a local: the main chunk is at Lua's 200)
    tr.w2 = tr.wins[2]
    local function scrolled(tag)
        local bar, th = tr.w2.scroller.bar, tr.w2.scroller.bar.thumb
        print(tag, string.format("range=%d at=%.1f target=%.1f easing=%s bar=%s thumb=%.1f@%.1f",
            tr.w2.scroller.scroll:GetVerticalScrollRange(), tr.w2.scroller.scroll:GetVerticalScroll(), tr.w2.scroller.target or 0,
            tostring(tr.w2.scroller.scroll.scripts.OnUpdate ~= nil), tostring(bar.shown), th.h or 0,
            th.points.TOP and th.points.TOP[4] or 0), "bar@" .. tostring(bar.points.TOPLEFT and bar.points.TOPLEFT[3]),
            "list@" .. tostring(tr.w2.scroller.scroll.points.TOPLEFT[3]), "rows in list=" .. tostring(tr.w2.rows[1].parent == tr.w2.scroller.child))
    end
    scrolled("book.trainer tall")
    local trH = tr.body.h
    -- (one tab's spells now, Elemental's three: a body shorter than them;
    -- 2026-12-12: Other's three until the trainer's trees sorted them)
    for _, t in ipairs(tr.specs and tr.specs.cells or {}) do
        if t.shown and t.section and t.section.name == "Elemental" then t.scripts.OnClick(t, "LeftButton") end
    end
    -- (2026-11-27) a body that leaves the list's window 2 * 30 to scroll
    -- in: on the trainer's page one untitled window, its edges alone (2)
    harnessAnchorWins(tr)
    tr.body.h = 2 + 2 * 30
    tr.Refresh()
    scrolled("book.trainer short")
    tr.w2.inner.scripts.OnMouseWheel(tr.w2.inner, -1)
    scrolled("book.trainer wheel")
    tr.w2.scroller.scroll.scripts.OnUpdate(tr.w2.scroller.scroll, 0.05)
    scrolled("book.trainer easing")
    for _ = 1, 40 do if tr.w2.scroller.scroll.scripts.OnUpdate then tr.w2.scroller.scroll.scripts.OnUpdate(tr.w2.scroller.scroll, 0.05) end end
    scrolled("book.trainer eased")
    for _ = 1, 10 do tr.w2.inner.scripts.OnMouseWheel(tr.w2.inner, -1) end
    for _ = 1, 80 do if tr.w2.scroller.scroll.scripts.OnUpdate then tr.w2.scroller.scroll.scripts.OnUpdate(tr.w2.scroller.scroll, 0.05) end end
    scrolled("book.trainer bottom")
    -- the bar pressed at its top: the list there at once, and following
    local cursorAt = GetCursorPosition
    -- the cursor in the screen's units, as the game gives it
    function GetCursorPosition() return 0, tr.w2.scroller.bar:GetTop() * tr.w2.scroller.bar:GetEffectiveScale() end
    tr.w2.scroller.bar.scripts.OnMouseDown(tr.w2.scroller.bar)
    scrolled("book.trainer bar pressed")
    function GetCursorPosition() return 0, tr.w2.scroller.bar:GetBottom() * tr.w2.scroller.bar:GetEffectiveScale() end
    tr.w2.scroller.bar.scripts.OnUpdate(tr.w2.scroller.bar, 0.05)
    scrolled("book.trainer bar dragged")
    tr.w2.scroller.bar.scripts.OnMouseUp(tr.w2.scroller.bar)
    print("book.trainer bar let go", tostring(tr.w2.scroller.bar.scripts.OnUpdate ~= nil))
    GetCursorPosition = cursorAt
    tr.body.h = trH
    tr.Refresh()
    scrolled("book.trainer tall again")
    -- a level later: Frost Shock's time comes
    function UnitLevel() return 20 end
    tr.Refresh()
    rows("book.trainer level 20")
    details("book.trainer level 20 summary")
    -- a profession's trainer: its services kept by skill line, not the class's
    services = { { "Journeyman Mining", "available", 4, 10, "", 500 }, { "Smelt Tin", "available", 3, 0, "", 50 } }
    function IsTradeskillTrainer() return true end
    function GetTrainerServiceSkillLine() return "Mining" end
    function GetTrainerServiceSkillReq(i) return "Mining", ({ 50, 65 })[i] end
    -- (2026-11-23) what a service makes, kept for its row's tooltip
    function GetTrainerServiceItemLink(i) return i == 2 and "|cffffffff|Hitem:3576::::|h[Tin Bar]|h|r" or nil end
    fire("TRAINER_SHOW")
    GetTrainerServiceItemLink = nil
    local trade = {}
    for line, list in pairs(MedalUICharDB.trainer.trade) do
        for key, e in pairs(list) do
            table.insert(trade, line .. ":" .. key .. "@" .. tostring(e.skill) .. (e.item and ("=" .. e.item) or ""))
        end
    end
    table.sort(trade)
    local class = 0
    for _ in pairs(MedalUICharDB.trainer.class) do class = class + 1 end
    print("book.trade trainer", table.concat(trade, " "), "class=" .. class)
    -- 10. click casting (spells/clickcast.lua): a bound spell wears the
    -- mouse and its click after its rank (a binding on a lower rank marks
    -- the highest); Click Casting open, the book binds: its buttons cast
    -- nothing, what it can bind glows while a slot waits, the rest grey
    B.Select(book)
    frame()
    local function marks(tag)
        local p = B.Current()
        local out = {}
        for _, c in ipairs(p.rows) do
            if c.shown and c.kind == "spell" then
                -- (2026-11-26) = a name at the card's middle (nothing under
                -- it); {top} a Top rank chip
                table.insert(out, string.format("%s%s(%s)%s%s%s%s[%s]%s", c.name.text,
                    c.name.points.LEFT and "=" or "", c.sub.text, c.topChip.shown and " {top}" or "",
                    c.clickChip.shown and string.format(" mouse{%s}%dx%d/%d", c.clickChip.text.text,
                        c.clickChip.w or 0, c.clickChip.h or 0, c.clickChip.glyph.w or 0) or "",
                    c.halo.shown and " halo" or "",
                    c.icon.desaturated and " grey" or "", over(c),
                    c.clickChip.shown and string.format("@%d", c.clickChip.points.LEFT[3]) or ""))
            end
        end
        print(tag, table.concat(out, " "))
    end
    bookWorld.LoadCC()
    C_ClickBindings.SetProfileByInfo({ { type = 1, actionID = 401, button = "MiddleButton", modifiers = 1 },
        { type = 1, actionID = 301, button = "LeftButton", modifiers = 2 } })
    -- (2026-11-26) marked for top rank too: its chip, then the clicks'
    MedalUICharDB.upRank = { ["Rockbiter Weapon"] = true, ["Healing Wave"] = true }
    book.Refresh()
    marks("book.cc")
    -- a narrow list: the clicks' words shorten; narrower, their chip goes
    for _, w in ipairs({ 300, 160 }) do
        local was = ns.spellbook.width
        ns.spellbook.width = w
        book.Refresh()
        marks("book.cc narrow " .. w)
        ns.spellbook.width = was
    end
    book.Refresh()
    do
        local said, add = {}, GameTooltip.AddLine
        GameTooltip.AddLine = function(_, t) table.insert(said, tostring(t)) end
        local c = row("Healing Wave")
        c.scripts.OnEnter(c)
        c.scripts.OnLeave(c)
        GameTooltip.AddLine = add
        print("book.cc tooltip", table.concat(said, " / "))
    end
    -- Click Casting opens: the book binds
    bookWorld.calls = {}
    ClickBindingFrame:Show()
    frame()
    marks("book.cc bind mode")
    local function tip(c)
        local said, add = {}, GameTooltip.AddLine
        GameTooltip.AddLine = function(_, t) table.insert(said, tostring(t)) end
        c.scripts.OnEnter(c)
        c.scripts.OnLeave(c)
        GameTooltip.AddLine = add
        return said[#said]
    end
    local b1 = button("Lightning Bolt")
    -- (2026-11-27) every click binds: no key cells
    print("book.keys bind mode", lines(b1))
    print("book.cc bind tip", tip(b1), "clicks=" .. table.concat(b1.clicks, ","),
        "row=" .. table.concat(row("Lightning Bolt").clicks, ","))
    -- the press passes by; the release binds
    b1.scripts.PostClick(b1, "LeftButton", true)
    b1.scripts.PostClick(b1, "LeftButton", false)
    local focus = row("Elemental Focus")
    focus.scripts.OnClick(focus)
    local function holds()
        local t = ns.clickcast.target
        return "binder=" .. tostring(t and t.bindingInfo.actionID) .. " step=" .. tostring(ns.clickcast.Step())
    end
    print("book.cc binds", table.concat(bookWorld.calls, " "), holds())
    -- the slot filled, in the binder: no halo
    EventRegistry:TriggerEvent("ClickBindingFrame.UpdateFrames")
    marks("book.cc slot filled")
    -- a spell bound already (a higher rank shown): into the binder, nothing added
    bookWorld.calls = {}
    local hw = button("Healing Wave")
    print("book.cc bound tip", tip(hw))
    hw.scripts.PostClick(hw, "LeftButton", false)
    print("book.cc bound click", "calls=" .. table.concat(bookWorld.calls, " "), holds())
    -- no slot waiting (it became a binding): Add binding, then the spell
    local d = bookWorld.ccData
    d[#d].elementType = 4
    d[#d].bindingInfo.button = "LeftButton"
    local shock = button("Earth Shock")
    shock.scripts.PostClick(shock, "LeftButton", false)
    print("book.cc no slot", "calls=" .. table.concat(bookWorld.calls, " "), holds(), "rows=" .. #d)
    ClickBindingFrame:Hide()
    frame()
    marks("book.cc bind mode off")
    print("book.cc bind mode off clicks", table.concat(button("Lightning Bolt").clicks, ","),
        "row=" .. table.concat(row("Lightning Bolt").clicks, ","))
    ns.SetOption("spellbookClickCast", false)
    marks("book.cc option off")
    ns.SetOption("spellbookClickCast", true)
    C_ClickBindings.ResetCurrentProfile()
    marks("book.cc reset")
    MedalUICharDB.upRank = nil

    -- 8b. the Macros tab (spells/macros.lua): the switch, a card for each
    -- macro of the set, the editor under them; every save, delete and new
    -- the game's own buttons' (a function of its own: the chunk's locals
    -- are at Lua's limit)
    ;(function()
        local MM, MW = ns.macros, bookWorld.macros
        -- (the bars' section has its own)
        local spellOf = GetMacroSpell
        GetMacroSpell = function(i) return i == 1 and 401 or nil end
        local function calls()
            local out = table.concat(MW.calls, ",")
            MW.calls = {}
            return out
        end
        -- the switch: each set's words, * selected, - off
        local function switch()
            local out = {}
            for _, b in ipairs(MM.switch.buttons) do
                if b.shown then
                    table.insert(out, b.label.text .. (b.count and (" " .. tostring(b.count.text)) or "")
                        .. (b.selected and "*" or "") .. (b.enabled and "" or "-"))
                end
            end
            return table.concat(out, " | ")
        end
        -- a card: name (+/- folded or open), first line or whole text,
        -- [ed] the editor's (gold edge and bar), height, Delete, and the
        -- secure button over its head (type2:macro=index), or none
        local function cards(tag)
            local out = {}
            for _, c in ipairs(MM.cards) do
                if c.shown and c.i then
                    local sec = "none"
                    for _, b in ipairs(MM.layer.buttons) do
                        if b.shown and b.card == c then
                            sec = tostring(b.attrs.type2) .. ":" .. tostring(b.attrs.macro)
                                .. (b.attrs.type and "+left" or "") .. (harnessOver(b, c.hit) == "over" and "" or "!off")
                        end
                    end
                    table.insert(out, string.format("%s%s(%s)%s y=%d h=%d%s%s [%s]", c.label.text, c.sign.text,
                        c.text.shown and c.text.text:gsub("\n", "/") or c.first.text,
                        c.halo[1].shown and "[ed]" or "", c.y, c.h, c.delete.shown and " del" or "",
                        c.badge.shown and " mouse{" .. c.keys.text .. "}" or "", sec))
                end
            end
            print(tag, table.concat(out, "  "))
        end
        local function edit(tag)
            local e = MM.editor
            local b = e.buttons.byKey
            local function st(k) return k .. (b[k].selected and "*" or "") .. (b[k].enabled and "" or "-") end
            print(tag, "name=" .. tostring(e.name.text), "icon=" .. tostring(e.icon.shown and e.icon.texture),
                "pencil=" .. tostring(e.pencil.shown) .. "@" .. tostring(e.pencil:GetAlpha()),
                st("new") .. " " .. st("save") .. " " .. st("cancel"), "casts=" .. tostring(e.casts.text),
                "count=" .. tostring(e.count.text), "empty=" .. tostring(e.empty.shown),
                "text=" .. tostring(MacroFrameText.text):gsub("\n", "/"))
        end
        local function card(name)
            for _, c in ipairs(MM.cards) do if c.shown and c.name == name then return c end end
        end
        local function secure(name)
            for _, b in ipairs(MM.layer.buttons) do if b.shown and b.card and b.card.name == name then return b end end
        end
        macros.tab.scripts.OnClick(macros.tab)
        frame()
        calls()
        state("book.macros page")
        print("book.macros frame", "inPage=" .. tostring(MacroFrame.parent == macros.body),
            "linen=" .. tostring(ns.spellbook.window.chrome.linen.shown == true),
            "at=" .. where(MacroFrame), "mouse=" .. tostring(MacroFrame.mouse),
            "selector=" .. tostring(MacroFrame.MacroSelector.shown), "tabs=" .. tostring(MacroFrameTab1.shown),
            "art=" .. tostring(MacroFrame.NineSlice.shown) .. "/" .. tostring(MacroFrame.Bg:GetAlpha()),
            "edit=" .. tostring(MacroEditButton:GetAlpha()), "text in well=" .. where(MacroFrameScrollFrame),
            "box=" .. MacroFrameText.w .. "x" .. MacroFrameText.h .. " button mouse=" .. tostring(MacroFrameTextButton.mouse),
            "layer=" .. tostring(MM.layer.shown) .. "/" .. tostring(MM.layer.stateDrivers
                and MM.layer.stateDrivers.visibility or "-"))
        print("book.macros switch", switch())
        -- the tabs in the panel joined under the head, as the book's
        do
            local b1 = MM.switch.buttons[1]
            local pp = b1 and b1.parent
            print("book.macros tabs joined", "panel=" .. tostring(pp ~= nil and pp == MM.page.panel),
                "shown=" .. tostring(pp and pp.shown), "h=" .. tostring(b1 and b1.h),
                "wash=" .. tostring(b1 and b1.wash.shown) .. "/" .. tostring(MM.switch.buttons[2].wash.shown))
        end
        -- a press in the well off the text: the box focused, its cursor at the end
        do
            local c = MM.editor and MM.editor.catcher
            MacroFrameText:ClearFocus()
            if c then c.scripts.OnMouseDown(c, "LeftButton") end
            print("book.macros well press", "catcher=" .. tostring(c ~= nil)
                .. " over the well=" .. tostring(c ~= nil and c.all == MM.editor.well),
                "under=" .. tostring(c and c:GetFrameLevel() < MacroFrameText:GetFrameLevel()),
                "focus=" .. tostring(MacroFrameText:HasFocus()),
                "cursor=" .. tostring(MacroFrameText.cursor) .. "/" .. #(MacroFrameText:GetText() or ""))
            MacroFrameText:ClearFocus()
            -- a new macro: no text, the cursor at its start
            local was = MacroFrameText:GetText()
            MacroFrameText:SetText("")
            if c then c.scripts.OnMouseDown(c, "LeftButton") end
            print("book.macros well press empty", "focus=" .. tostring(MacroFrameText:HasFocus()),
                "cursor=" .. tostring(MacroFrameText.cursor))
            MacroFrameText:ClearFocus()
            MacroFrameText:SetText(was)
        end
        macros.body.h = 900
        MM.scroller.scroll.h = 900 - 26 - 8 - 232 - 10
        MM.Refresh()
        cards("book.macros cards")
        edit("book.macros editor")
        -- (2026-11-25, the plates look) the line numbers in the text's
        -- gutter: one a line, at the first row it wraps to (the long second
        -- line takes two), moved with the scroll; the cursor's line gold;
        -- the letters' gauge filled by their share
        do
            local function numbers(tag)
                MM.editor.Number()
                local out = {}
                for _, r in ipairs(MM.editor.gutter.all_ or {}) do
                    if r.kind == "FontString" and r.shown and r.text and r.points.TOPRIGHT then
                        local col = r.textColor or r.color or {}
                        table.insert(out, string.format("%s@%d%s", tostring(r.text), r.points.TOPRIGHT[4],
                            (col[1] == 0.941) and "*" or ""))
                    end
                end
                print(tag, table.concat(out, " "), "gauge=" .. string.format("%.1f", MM.editor.fill.w or 0)
                    .. "/" .. tostring(MM.editor.fill.shown))
            end
            local was = MacroFrameText:GetText()
            MacroFrameText:SetText("/focus\n" .. string.rep("a", 80) .. "\n/cast Hex")
            MacroFrameText.cursor = #"/focus\n" + 3
            numbers("book.macros numbers")
            MacroFrameScrollFrame.scroll = 14
            numbers("book.macros numbers scrolled")
            MacroFrameScrollFrame.scroll = 0
            MacroFrameText:SetText(was)
            MacroFrameText.cursor = 0
            MM.Refresh()
            numbers("book.macros numbers back")
        end
        -- bound in Click Casting (Focus twice): the mouse and its clicks,
        -- named in its tooltip
        C_ClickBindings.SetProfileByInfo({ { type = 2, actionID = 2, button = "MiddleButton", modifiers = 1 },
            { type = 2, actionID = 2, button = "Button4" }, { type = 1, actionID = 401, button = "LeftButton" } })
        cards("book.macros bound")
        do
            local said, add = {}, GameTooltip.AddLine
            GameTooltip.AddLine = function(_, t) table.insert(said, tostring(t)) end
            local c = card("Focus")
            c.scripts.OnEnter(c)
            c.scripts.OnLeave(c)
            GameTooltip.AddLine = add
            print("book.macros bound tip", table.concat(said, " / "))
        end
        -- a left click on a card: opened, in the editor, remembered
        local focus = card("Focus")
        focus.scripts.OnClick(focus, "LeftButton")
        cards("book.macros opened")
        edit("book.macros opened editor")
        print("book.macros remembered", tostring(MedalUICharDB.macroOpen and MedalUICharDB.macroOpen.Focus),
            "calls=" .. calls())
        -- the right on the card (the layer away): nothing
        focus.scripts.OnClick(focus, "RightButton")
        print("book.macros right on the card", "open=" .. tostring(MedalUICharDB.macroOpen.Focus), "calls=" .. calls())
        -- the secure button's left: as the card's (folds it again)
        local sb = secure("Focus")
        sb.scripts.PostClick(sb, "LeftButton", false)
        cards("book.macros folded")
        focus.scripts.OnClick(focus, "LeftButton")
        -- typed into: Save marked, Cancel on; Save saves
        bookWorld.Type("/focus\n/cast [@focus] Hex")
        edit("book.macros typed")
        MM.editor.buttons.byKey.save.scripts.OnClick(MM.editor.buttons.byKey.save, "LeftButton")
        edit("book.macros saved")
        cards("book.macros saved cards")
        print("book.macros save calls", calls())
        -- typed, then Cancel: the text as saved
        bookWorld.Type("/focus\n/oops")
        MM.editor.buttons.byKey.cancel.scripts.OnClick(MM.editor.buttons.byKey.cancel, "LeftButton")
        edit("book.macros cancelled")
        print("book.macros cancel calls", calls())
        -- the other set: the game's tab pressed, remembered
        MM.switch.buttons[2].scripts.OnClick(MM.switch.buttons[2], "LeftButton")
        print("book.macros character", switch(), "tab=" .. tostring(MedalUICharDB.macroTab), "calls=" .. calls())
        cards("book.macros character cards")
        edit("book.macros character editor")
        -- New: the picker, left of the book at the list's top, over it
        local new = MM.editor.buttons.byKey.new
        new.scripts.OnClick(new, "LeftButton")
        local pop = MacroPopupFrame
        print("book.macros new", "shown=" .. tostring(pop.shown), "strata=" .. tostring(pop.strata),
            "at=" .. where(pop), "left of book=" .. tostring(pop:GetRight() and w:GetLeft()
                and math.floor(w:GetLeft() - pop:GetRight() + 0.5)),
            "top=" .. tostring(pop:GetTop() and MM.list:GetTop() and math.floor(MM.list:GetTop() - pop:GetTop() + 0.5)),
            "calls=" .. calls())
        print("book.macros new switch", switch())
        do
            local bb = pop.BorderBox
            local function at(r)
                local x, y = r:GetLeft(), r:GetTop()
                return (x and y) and string.format("%d,%d", math.floor(x - pop:GetLeft() + 0.5),
                    math.floor(pop:GetTop() - y + 0.5)) .. (r.w > 0 and "/" .. r.w .. "x" .. r.h or "") or where(r)
            end
            local chosen = bb.SelectedIconArea.SelectedIconButton
            print("book.macros picker", "header=" .. tostring(bb.EditBoxHeaderText.text) .. "@" .. at(bb.EditBoxHeaderText),
                "box@" .. where(bb.IconSelectorEditBox), "chosen@" .. at(chosen),
                "glow=" .. tostring(chosen:GetHighlightTexture() and chosen:GetHighlightTexture():GetAlpha()),
                "words=" .. tostring(bb.SelectedIconArea.SelectedIconText.shown),
                "choose@" .. where(bb.IconSelectionText), "filter@" .. at(bb.IconTypeDropdown),
                "grid@" .. at(pop.IconSelector), "ok@" .. where(bb.OkayButton), "cancel@" .. where(bb.CancelButton))
        end
        edit("book.macros new editor")
        -- dragged by its title strip: held by its top left on the screen
        local top
        for _, k in ipairs(pop.all_) do if k.scripts.OnDragStart then top = k end end
        harnessDropAt = { "TOPLEFT", "TOPLEFT", 400, -300 }
        top.scripts.OnDragStart(top)
        top.scripts.OnDragStop(top)
        harnessDropAt = nil
        print("book.macros dragged", "at=" .. where(pop))
        pop.name = "Water"
        pop.BorderBox.OkayButton.scripts.OnClick(pop.BorderBox.OkayButton)
        print("book.macros created", "calls=" .. calls(), switch())
        cards("book.macros created cards")
        edit("book.macros created editor")
        -- the pencil: the picker again, to change, placed again
        MM.editor.pencil.scripts.OnClick(MM.editor.pencil)
        print("book.macros pencil", "mode=" .. tostring(pop.mode), "at=" .. where(pop), "calls=" .. calls())
        for _, k in ipairs(top.all_) do
            if k.kind == "Button" and k.scripts.OnClick then k.scripts.OnClick(k) end
        end
        print("book.macros cross", "shown=" .. tostring(pop.shown), "calls=" .. calls())
        -- Delete on an opened card: the game's confirm, then its delete
        local water = card("Water")
        water.scripts.OnClick(water, "LeftButton")
        water.delete.scripts.OnClick(water.delete)
        print("book.macros delete", "calls=" .. calls())
        bookWorld.confirm()
        cards("book.macros deleted")
        print("book.macros deleted", switch(), "calls=" .. calls())
        -- an empty set: only New
        local kept = MW.character
        MW.character = {}
        MacroFrame.textChanged = nil
        MacroFrame:ChangeTab(2)
        cards("book.macros empty")
        edit("book.macros empty editor")
        MW.character = kept
        MM.switch.buttons[1].scripts.OnClick(MM.switch.buttons[1], "LeftButton")
        calls()
        -- dragged to a bar: picked up, out of combat only
        local heal = card("Heal")
        heal.scripts.OnDragStart(heal)
        secure("Heal").scripts.OnDragStart(secure("Heal"))
        print("book.macros drag", "calls=" .. calls())
        combat(true)
        heal.scripts.OnDragStart(heal)
        print("book.macros combat", "drag calls=" .. calls(), "layer=" .. tostring(MM.layer.shown))
        heal.scripts.OnClick(heal, "LeftButton")
        cards("book.macros combat cards")
        combat(false)
        cards("book.macros after combat")
        -- combat: nothing the game would block. Typed before it, then:
        -- Save, New, the pencil, Delete, another macro and the other set
        -- each refused (said in chat), the typing kept; saved after it
        local function press(k) MM.editor.buttons.byKey[k].scripts.OnClick(MM.editor.buttons.byKey[k], "LeftButton") end
        local focusCard = card("Focus")
        focusCard.scripts.OnClick(focusCard, "LeftButton")
        calls()
        bookWorld.Type("/focus\n/cast [@focus] Frost Shock")
        fire("PLAYER_REGEN_DISABLED")
        combat(true)
        edit("book.macros fight editor")
        press("save")
        press("new")
        MM.editor.pencil.scripts.OnClick(MM.editor.pencil)
        focusCard.delete.scripts.OnClick(focusCard.delete)
        local healCard = card("Heal")
        healCard.scripts.OnClick(healCard, "LeftButton")
        MM.switch.buttons[2].scripts.OnClick(MM.switch.buttons[2], "LeftButton")
        bookWorld.Type("/focus\n/cast [@focus] Earth Shock")
        print("book.macros fight", "calls=" .. calls(), "tab=" .. tostring(PanelTemplates_GetSelectedTab(MacroFrame)),
            "changed=" .. tostring(MacroFrame.textChanged), "popup=" .. tostring(MacroPopupFrame.shown))
        edit("book.macros fight kept")
        combat(false)
        edit("book.macros fight over")
        press("save")
        print("book.macros fight saved", "calls=" .. calls(), "body=" .. tostring(select(3, GetMacroInfo(2))):gsub("\n", "/"))
        -- the picker open as combat starts: put away; typed, the book
        -- closed in combat: the game's save on hide does nothing
        press("new")
        calls()
        fire("PLAYER_REGEN_DISABLED")
        combat(true)
        print("book.macros fight picker", "shown=" .. tostring(MacroPopupFrame.shown))
        focusCard = card("Focus")
        focusCard.scripts.OnClick(focusCard, "LeftButton")
        bookWorld.Type("/focus\n/oops")
        MM.Showing(false)
        print("book.macros fight closed", "calls=" .. calls(), "changed=" .. tostring(MacroFrame.textChanged))
        combat(false)
        MM.Showing(true)
        print("book.macros fight reopened", "calls=" .. calls(), "body=" .. tostring(select(3, GetMacroInfo(2))):gsub("\n", "/"))
        cards("book.macros fight cards")
        MW.account[2][3] = "/focus\n/cast [@focus] Hex"
        MacroFrame:SelectMacro(MacroFrame:GetSelectedIndex())
        MM.Refresh()
        calls()
        -- the list scrolled: only heads wholly in view have a button
        MM.scroller.scroll.h = 60
        MM.Refresh()
        cards("book.macros short")
        MM.scroller.scroll.h = 900 - 26 - 8 - 232 - 10
        MM.Refresh()
        -- Click Casting open: either button binds the macro
        ClickBindingFrame:Show()
        frame()
        bookWorld.calls = {}
        cards("book.macros bind mode")
        C_ClickBindings.ResetCurrentProfile()
        local tb = secure("Totems")
        tb.scripts.PostClick(tb, "RightButton", true)
        tb.scripts.PostClick(tb, "RightButton", false)
        print("book.macros bind", table.concat(bookWorld.calls, " "), "clicks=" .. table.concat(tb.clicks, ","))
        edit("book.macros bind editor")
        ClickBindingFrame:Hide()
        frame()
        -- the game's own way in (/macro) with the book on its spells: the
        -- book turned to Macros, the frame kept in the page
        book.tab.scripts.OnClick(book.tab)
        frame()
        calls()
        ShowMacroFrame()
        print("book.macros /macro", "shown=" .. tostring(MacroFrame.shown), "page=" .. B.Current().key)
        frame()
        frame()
        print("book.macros /macro after", "shown=" .. tostring(MacroFrame.shown), "page=" .. B.Current().key,
            "inPage=" .. tostring(MacroFrame.parent == macros.body), "at=" .. where(MacroFrame), "calls=" .. calls())
        -- and with the book closed: opened on Macros
        bookWorld.Toggle("spellbook")
        frame()
        state("book.macros closed")
        bookWorld.calls = {}
        ShowMacroFrame()
        frame()
        frame()
        state("book.macros /macro closed")
        print("book.macros /macro closed", "shown=" .. tostring(MacroFrame.shown),
            "calls=" .. table.concat(bookWorld.calls, " ") .. " / " .. calls())
        book.tab.scripts.OnClick(book.tab)
        frame()
        GetMacroSpell = spellOf
    end)()

    -- 9. the close button
    w.close.scripts.OnClick(w.close)
    harnessBeside("book tips", MedalUISpellbook)
    state("book.closed")
    print("book.backpack", tostring(MainMenuBarBackpackButton.strata) .. "/" .. tostring(MainMenuBarBackpackButton.level))
end
return true
