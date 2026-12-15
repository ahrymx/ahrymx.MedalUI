-- tools/harness/professions.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local buffs, events, ns, pass = H.buffs, H.events, H.ns, H.pass
if pass.prof then
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local P = profWorld
    local W = ns.professions
    local w = _G.MedalUIProfessions
    print("prof", "window=" .. tostring(w ~= nil), "setting=" .. tostring(ns.db.professions))
    -- (2026-11-30, the user's) a profession's skill rising sounds, once,
    -- on its channel; learning one, training (the most raised), a second
    -- rise too soon after and the option off do not
    do
        local heard, real, t0 = {}, PlaySoundFile, GetTime()
        PlaySoundFile = function(path, ch) heard[#heard + 1] = tostring(path):match("([^\\/]+)$") .. ":" .. tostring(ch) end
        local function skill(tag)
            fire("SKILL_LINES_CHANGED")
            local r = {}
            for name, rank in pairs(ns.skillUp.Ranks() or {}) do r[#r + 1] = name .. "=" .. rank end
            table.sort(r)
            print("prof.skillup " .. tag, #heard > 0 and table.concat(heard, ",") or "silent", table.concat(r, " "))
            heard = {}
        end
        local clockAt = now
        -- the first rise since login sounds: the login read knew the ranks
        P.info[5][3] = 81
        skill("cooking up, the first rise since login")
        P.info[2][3] = 121
        skill("mining up straight after: once is enough")
        now = now + 1
        P.info[1][4] = 225
        skill("blacksmithing trained, its most raised")
        P.learned[3] = 3
        skill("first aid learned")
        P.info[3][3] = 61
        P.info[5][3] = 82
        P.info[2][3] = 122
        skill("three up together: one sound")
        now = now + 1
        ns.SetOption("skillUpSoundChannel", "SFX")
        P.info[5][3] = 83
        skill("on the SFX channel")
        now = now + 1
        P.info[5][3] = 82
        skill("cooking lower: no sound")
        now = now + 1
        ns.SetOption("skillUpSound", false)
        P.info[5][3] = 84
        skill("the option off")
        ns.SetOption("skillUpSound", true)
        ns.SetOption("skillUpSoundChannel", "Master")
        P.info[5][3], P.info[2][3], P.info[1][4], P.info[3][3], P.learned[3] = 80, 120, 150, 60, nil
        now = clockAt + 3
        fire("SKILL_LINES_CHANGED")
        heard = {}
        PlaySoundFile = real
    end
    if not w then return end
    local layer = W.layer
    local book = _G.MedalUISpellbook
    local function frame()
        bookWorld.Tick()
        if w.shown and w.scripts.OnUpdate then w.scripts.OnUpdate(w, 0) end
    end
    local function where(r)
        local point, p = next(r.points)
        if not point then return "nowhere" end
        return string.format("%s %s %s %d,%d", point, p[1] and (p[1].name or (p[1] == r.parent and "parent")
            or "?") or "-", p[2] or "-", p[3] or 0, p[4] or 0)
    end
    local function state(tag)
        local p = W.Current()
        print(tag, "shown=" .. tostring(w.shown), "book=" .. tostring(book and book.shown),
            "blizzard=" .. tostring(ProfessionsFrame and ProfessionsFrame.shown),
            "parked=" .. tostring(ProfessionsFrame and ProfessionsFrame.parent == ns.hidden),
            "spells=" .. tostring(PlayerSpellsFrame and PlayerSpellsFrame.shown),
            "page=" .. (p and p.key or "none"), "layer=" .. tostring(layer.shown))
    end
    local function tabs(tag)
        local list = {}
        for _, p in ipairs(W.pages) do
            if p.tab and p.tab.shown then
                -- a row's first tab says where the row stands
                local at, _, _, _, y = p.tab:GetPoint()
                table.insert(list, p.label .. "=" .. tostring(p.tab.icon.texture):gsub(".*\\", "")
                    .. (p.tab.mark.shown and "*" or "") .. "@" .. p.tab.w
                    .. (at == "TOPLEFT" and ("," .. y) or ""))
            end
        end
        local _, _, _, _, top = W.Current().body:GetPoint()
        -- open tabs: no box (a face over the mark), the rows on hairs
        local hairs = {}
        for _, h in ipairs(W.window.hairs or {}) do
            local _, _, _, _, hy = h:GetPoint()
            table.insert(hairs, h.shown and tostring(hy) or "hidden")
        end
        print(tag, table.concat(list, " "), "top=" .. top, "chevron=" .. tostring(W.window.chevron ~= nil),
            "open=" .. tostring(W.pages[1].tab.top ~= nil and W.window.close.top ~= nil),
            "hairs=" .. table.concat(hairs, ","), "cross=" .. W.window.close.w .. "x" .. W.window.close.h)
    end
    local function c3(c) return c and string.format("%.2f,%.2f,%.2f", c[1], c[2], c[3]) or "-" end
    local function pageOf(key)
        for _, p in ipairs(W.pages) do
            if p.key == key then return p end
        end
    end
    local function cards(tag)
        for i, c in ipairs(pageOf("overview").cards) do
            if c.shown then
                -- a pillar's spells by their x across it, a line's by their
                -- place from the right
                local spells = {}
                for _, sp in ipairs(c.spells) do
                    if sp.shown then
                        local at = sp.points.TOPLEFT or sp.points.RIGHT
                        table.insert(spells, sp.slot .. "@" .. at[3] .. (at[1] == c.unlearn and "<x" or ""))
                    end
                end
                local _, _, _, x, y = c:GetPoint()
                local rank = c.rank.text ~= "" and (c.rank.text .. "(" .. c3(c.rank.textColor) .. ")"
                    .. (c.rank.shown and ((c.rank.points.TOP or {})[1] == c.bar and "" or "!loose") or ":tip"))
                    or "rank=-"
                print(tag .. i, (c.pillar and "pillar" or "medal") .. string.format("@%d,%d", x, y)
                    .. (c.pillar and ("w" .. c.w) or "") .. (c.hair and c.hair.shown and "~" or ""),
                    c.name.text, c.icon.desaturated and "dim" or "lit",
                    c.bar and (c.bar.shown and c.bar.text.text or ("none: " .. c.none.text))
                        or (c.value.text .. " dial=" .. (c.dial.arc.shown and c.dial.lit or 0) .. "/32"),
                    rank, "spells=" .. table.concat(spells, ","), "unlearn=" .. tostring(c.unlearn.shown))
            end
        end
        local secure = {}
        for _, b in ipairs(layer.buttons) do
            if b.shown then
                table.insert(secure, b.attrs.type .. ":" .. tostring(b.attrs.spell)
                    .. (harnessOver(b, b.cell) == "over" and "" or "!" .. harnessOver(b, b.cell)))
            end
        end
        print(tag .. " layer", "parent=" .. tostring(layer.parent == ns.strips[1]),
            "driver=" .. tostring(layer.stateDrivers and layer.stateDrivers.visibility), table.concat(secure, " "))
    end
    local function rows(tag)
        local p = W.Current()
        local list = {}
        for _, r in ipairs(p.list.rows) do
            if r.shown then
                table.insert(list, (r.data.header and (harnessSign(r) .. r.label.text)
                    or (r.label.text .. "(" .. c3(r.label.textColor) .. ")" .. (r.value.shown and r.value.text or "")
                    .. (r.mark.shown and "*" or ""))))
            end
        end
        print(tag, #list > 0 and table.concat(list, " | ") or ("empty: " .. p.list.empty.text))
        print(tag .. " look", harnessLook(p.list))
    end
    local function foot(tag)
        local p = W.Current()
        local d = p.details
        -- the strip: each slot (name, had/needed, icon, x, width), the
        -- arrow's shaft x, then what it makes (name, makes, can make)
        local tree = {}
        local t = p.strip
        if t.shown then
            for _, b in ipairs(t.slots) do
                if b.shown then
                    local _, _, _, x = b:GetPoint()
                    table.insert(tree, string.format("[%s %s icon=%s @%d w%d]", tostring(b.name.text),
                        tostring(b.count.text), tostring(b.icon.texture), x, b.w))
                end
            end
            local _, _, _, sx, sy = t.shaft:GetPoint()
            local _, _, _, mx = t.made:GetPoint()
            local c = t.made.can.textColor or {}
            table.insert(tree, string.format("--@%d,%d--> [%s icon=%s @%d] %s; %s (%.2f,%.2f)", sx, sy,
                tostring(t.made.name.text), tostring(t.made.icon.texture), mx, tostring(t.made.makes.text),
                tostring(t.made.can.text), c[1] or -1, c[2] or -1))
        end
        print(tag, d.nothing.shown and ("nothing: " .. d.nothing.text)
            or (d.title.text .. " | " .. d.sub.text .. " | " .. d.text.text:gsub("\n", "; ")
                .. (#tree > 0 and " | " .. table.concat(tree, "; ") or "")),
            "have=" .. tostring(C_TradeSkillUI.GetOnlyShowMakeableRecipes()), "count=" .. tostring(p.counter:GetText()),
            string.format("create=%.1f all=%.1f %q w%d", p.create.alpha or 1, p.createAll.alpha or 1,
                tostring(p.createAll.label.text), p.createAll.w or 0),
            "calls=" .. table.concat(P.calls, ","))
    end
    local function row(label)
        for _, r in ipairs(W.Current().list.rows) do
            if r.shown and r.label.text == label then
                r.scripts.OnClick(r, "LeftButton")
                frame()
                return
            end
        end
        print("no row " .. label)
    end
    local function click(b)
        b.scripts.OnClick(b, "LeftButton")
        frame()
    end

    -- 1. at login: Overview and a tab per profession that crafts (Fishing none)
    state("prof.login")
    print("prof.anchor", where(w), "parent=" .. tostring(w.parent == ns.strips[1]),
        "linen=" .. tostring(w.chrome.linen.shown == true))
    tabs("prof.tabs")

    -- 2. the key loads Blizzard_Professions on its book: parked, Overview
    P.Toggle()
    frame()
    state("prof.open")
    cards("prof.card")
    -- a spell's secure button casts; Unlearn asks Blizzard's question
    click(pageOf("overview").cards[2].unlearn)
    print("prof.unlearn", table.concat(P.calls, ","))
    P.calls = {}
    -- in combat the cross asks nothing
    inCombat = true
    click(pageOf("overview").cards[2].unlearn)
    print("prof.unlearn combat", table.concat(P.calls, ","))
    inCombat = false
    P.calls = {}
    -- (2026-12-04, the user's) a medallion opens its tab: out of combat a
    -- secure button over it casts the profession, then turns the page; in
    -- combat it turns the page alone. Each profession tab has an Overview
    -- button at its band's end, back to the Overview.
    do
        local ov = pageOf("overview")
        local goes = {}
        for _, c in ipairs(ov.cards) do
            if c.shown ~= false and c.prof and c.prof.name then
                table.insert(goes, c.prof.name .. "=" .. (c.go.shown and c.page and c.page.label or "-"))
            end
        end
        local armed
        for _, b in ipairs(W.layer.buttons) do
            if b.shown and b.page then armed = b break end
        end
        local cast = armed and armed:GetAttribute("spell")
        if armed then armed.scripts.PostClick(armed, "LeftButton") frame() end
        local after = W.Current().label
        local back = W.Current().back
        local backAt = back and select(3, back:GetPoint(1)) or "-"
        if back then click(back) end
        local home = W.Current() == ov
        inCombat = true
        local c1 = ov.cards[1]
        if c1.page then click(c1.go) end
        local combat = W.Current().label
        inCombat = false
        W.Select(ov)
        frame()
        now = now + 5                   -- past the tab's wait for the profession asked
        print("prof.medallions", table.concat(goes, ", "), "cast=" .. tostring(cast), "then=" .. tostring(after),
            "back=" .. tostring(back and back.label.text) .. "@" .. tostring(backAt), "home=" .. tostring(home),
            "combat=" .. tostring(combat))
        P.calls = {}
    end
    -- (2026-12-01, the user's: ADDON_ACTION_BLOCKED ProfessionsFrame:SetParent)
    -- a protected frame parked in combat: not moved then, see-through till
    -- combat ends, parked after it, its alpha back
    do
        local f = new("Frame", UIParent)
        function f:IsProtected() return true end
        f:SetAlpha(0.8)
        inCombat = true
        ns.Park(f)
        local during = string.format("parent=%s alpha=%.1f", f.parent == UIParent and "UIParent" or "moved",
            f:GetAlpha())
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        print("park protected in combat", during, string.format("after: parent=%s alpha=%.1f",
            f.parent == ns.hidden and "hidden" or "?", f:GetAlpha()))
    end

    -- 2b. the next rank: red near the cap, dim when the level or skill is
    -- short, none at the expansion's top; a trainer's list says instead
    local function card(tag, i)
        local c = pageOf("overview").cards[i]
        fire("SKILL_LINES_CHANGED")
        frame()
        print(tag, c.name.text, c.bar and c.bar.text.text or c.value.text, c.rank.shown and (c.rank.text .. "(" .. c3(c.rank.textColor) .. ")")
            or "rank=-")
    end
    local smithInfo = P.info[1]
    P.info[1] = { "Blacksmithing", 136241, 145, 150, 1, 50, 164, 0 }
    card("prof.rank cap", 1)
    P.info[1] = { "Blacksmithing", 136241, 144, 150, 1, 50, 164, 0 }
    card("prof.rank under cap", 1)
    P.info[1] = { "Blacksmithing", 136241, 124, 150, 1, 50, 164, 0 }
    card("prof.rank skill short", 1)
    P.info[1] = { "Blacksmithing", 136241, 30, 75, 1, 50, 164, 0 }
    card("prof.rank journeyman", 1)
    local level = UnitLevel
    UnitLevel = function() return 19 end
    P.info[1] = { "Blacksmithing", 136241, 130, 150, 1, 50, 164, 0 }
    card("prof.rank level short", 1)
    UnitLevel = level
    P.info[1] = { "Blacksmithing", 136241, 290, 300, 1, 50, 164, 0 }
    card("prof.rank top", 1)
    GetMaxLevelForPlayerExpansion = function() return 70 end
    card("prof.rank master", 1)
    GetMaxLevelForPlayerExpansion = function() return 80 end
    P.info[1] = { "Blacksmithing", 136241, 370, 375, 1, 50, 164, 0 }
    card("prof.rank grand master", 1)
    GetMaxLevelForPlayerExpansion = nil
    MedalUICharDB.trainer = { class = {}, trade = { Blacksmithing = {
        ["Blacksmithing|Expert"] = { name = "Blacksmithing", rank = "Expert", level = 22, skill = 130, icon = 1 } } } }
    P.info[1] = { "Blacksmithing", 136241, 128, 150, 1, 50, 164, 0 }
    card("prof.rank trainer", 1)
    P.info[1] = { "Blacksmithing", 136241, 131, 150, 1, 50, 164, 0 }
    card("prof.rank trainer met", 1)
    MedalUICharDB.trainer = nil
    P.info[1] = smithInfo
    card("prof.rank back", 1)

    -- 3. Blacksmithing's tab opens it: the crafting page follows
    local smith = pageOf("craft1")
    click(smith.tab)
    -- (2026-11-26) the linen: off on Overview (its cards' art), on a craft's page
    print("prof.opened", table.concat(P.calls, ","), "linen=" .. tostring(w.chrome.linen.shown == true))
    P.calls = {}
    rows("prof.waiting")
    P.Show(164)
    frame()
    state("prof.smith")
    rows("prof.rows")
    foot("prof.none chosen")

    -- 4. a recipe chosen: its reagents; the count, Create, Create all
    row("Copper Chain Pants")
    rows("prof.chosen")
    foot("prof.pants")
    -- the craft buttons along the foot's bottom, under the tree; the tick in the band
    print("prof.foot", "height=" .. smith.footHeight, "create in foot=" .. tostring(smith.create.parent == smith.foot),
        "filter in band=" .. tostring(smith.margin.parent == smith.band))
    click(smith.create)
    for _ = 1, 3 do click(smith.more) end
    foot("prof.count 4")
    click(smith.createAll)
    foot("prof.created")
    P.calls = {}
    row("Heavy Copper Maul")
    foot("prof.maul")
    click(smith.create)
    print("prof.no craft", table.concat(P.calls, ","))
    row("Rough Sharpening Stone")
    foot("prof.stone")
    -- 4b. the count, typed: held to what the bags make (3), one at least;
    -- Escape gives the last back; the wheel over any of it steps it
    do
        local box = smith.counter
        local function typed(tag, text)
            box:SetFocus()
            box:SetText(text)
            box.scripts.OnEnterPressed(box)
            print("prof.count " .. tag, "count=" .. smith.count, "box=" .. tostring(box:GetText()))
        end
        typed("typed 50, 3 makeable", "50")
        typed("typed 0", "0")
        typed("typed 2", "2")
        box:SetFocus()
        box:SetText("7")
        box.scripts.OnEscapePressed(box)
        print("prof.count escape", "count=" .. smith.count, "box=" .. tostring(box:GetText()),
            "focus=" .. tostring(box:HasFocus()))
        box.scripts.OnMouseWheel(box, 1)
        local up = smith.count
        smith.stepper.scripts.OnMouseWheel(smith.stepper, -1)
        smith.less.scripts.OnMouseWheel(smith.less, -1)
        print("prof.count wheel", "up=" .. up, "down twice=" .. smith.count)
        -- the strip's tooltips, each placed beside the window first; the
        -- product's: the item it makes, or (none) the recipe's spell
        local shown
        local was = { GameTooltip.SetItemByID, GameTooltip.SetSpellByID }
        local function took(kind, id)
            shown[#shown + 1] = kind .. "=" .. tostring(id) .. (GameTooltip.owner and "" or " unowned")
        end
        function GameTooltip:SetItemByID(id) took("item", id) end
        function GameTooltip:SetSpellByID(id) took("spell", id) end
        local function tip(tag, b)
            shown, GameTooltip.owner = {}, nil
            b.scripts.OnEnter(b)
            print("prof.strip tip " .. tag, table.concat(shown, ","))
            b.scripts.OnLeave(b)
        end
        tip("slot", smith.strip.slots[1])
        tip("made, no item", smith.strip.made)
        local schematic = C_TradeSkillUI.GetRecipeSchematic
        C_TradeSkillUI.GetRecipeSchematic = function(id, ...)
            local t = schematic(id, ...)
            if t then t.outputItemID = 2862 end
            return t
        end
        tip("made, an item", smith.strip.made)
        -- an item's clicks (ns.ItemClick: Shift links, Ctrl previews); the
        -- product with no item links the recipe on Shift
        local info, recipeLink = C_Item.GetItemInfo, C_TradeSkillUI.GetRecipeLink
        C_Item.GetItemInfo = function(id) return "item " .. id, "[item " .. id .. "]" end
        C_TradeSkillUI.GetRecipeLink = function(id) return "[recipe " .. id .. "]" end
        local made = smith.strip.made
        harnessItemClicks("prof strip made, an item", function(b) made.scripts.OnClick(made, b) end)
        C_TradeSkillUI.GetRecipeSchematic = schematic
        GameTooltip.SetItemByID, GameTooltip.SetSpellByID = was[1], was[2]
        local slot = smith.strip.slots[1]
        harnessItemClicks("prof strip slot", function(b) slot.scripts.OnClick(slot, b) end)
        harnessItemClicks("prof strip made, no item", function(b) made.scripts.OnClick(made, b) end)
        C_Item.GetItemInfo, C_TradeSkillUI.GetRecipeLink = info, recipeLink
        -- a reagent the game has not loaded: "Item <id>" and asked for; its
        -- name once it comes (GET_ITEM_INFO_RECEIVED redraws the page)
        local nameOf, asked = C_Item.GetItemNameByID, {}
        local request = C_Item.RequestLoadItemDataByID
        C_Item.GetItemNameByID = function(id) if id ~= 2880 then return nameOf(id) end end
        C_Item.RequestLoadItemDataByID = function(id) asked[#asked + 1] = id end
        row("Heavy Copper Maul")
        print("prof.strip unloaded", tostring(smith.strip.slots[2].name.text), "asked=" .. table.concat(asked, ","))
        C_Item.GetItemNameByID = nameOf
        fire("GET_ITEM_INFO_RECEIVED", 2880, true)
        frame()
        print("prof.strip loaded", tostring(smith.strip.slots[2].name.text))
        C_Item.RequestLoadItemDataByID = request
        -- a narrow window: the slots narrowed alike, never under their least
        local strip = smith.strip
        local left = strip:GetLeft()
        local function narrow(w)
            strip.GetRight = function() return left + w end
            strip.Fit()
            local o = {}
            for i = 1, strip.n do
                local _, _, _, x = strip.slots[i]:GetPoint()
                o[#o + 1] = string.format("@%d w%d", x, strip.slots[i].w)
            end
            local _, _, _, mx = strip.made:GetPoint()
            print("prof.strip " .. w .. " wide", table.concat(o, " "), "made@" .. mx)
        end
        narrow(300)
        narrow(150)
        strip.GetRight = nil
        strip.Fit()
        row("Rough Sharpening Stone")
    end

    -- 5. the filters: Have materials, the search, a heading folded
    C_TradeSkillUI.SetOnlyShowMakeableRecipes(true); smith.Refresh()
    rows("prof.makeable")
    C_TradeSkillUI.SetOnlyShowMakeableRecipes(false); smith.Refresh()
    smith.search:SetText("copper")
    smith.search.scripts.OnTextChanged(smith.search)
    rows("prof.search")
    smith.search:SetText("")
    smith.search.scripts.OnTextChanged(smith.search)
    row("Armor")
    rows("prof.folded")
    row("Armor")

    -- 5b. favourites: a right-click stars a recipe, listed first and not
    -- again in its category; its tooltip says so
    local tipLines = {}
    local addLine = GameTooltip.AddLine
    GameTooltip.AddLine = function(_, t) table.insert(tipLines, tostring(t)) end
    local function rowOf(label)
        for _, r in ipairs(W.Current().list.rows) do
            if r.shown and r.label.text == label then return r end
        end
    end
    local function hint(label)
        tipLines = {}
        local r = rowOf(label)
        -- (2026-11-23) what the tooltip is of: the item made, else the spell
        local shown = {}
        local was = { GameTooltip.SetItemByID, GameTooltip.SetSpellByID, GameTooltip.SetHyperlink, GameTooltip.SetText }
        function GameTooltip:SetItemByID(id) shown[#shown + 1] = "item=" .. tostring(id) end
        function GameTooltip:SetSpellByID(id) shown[#shown + 1] = "spell=" .. tostring(id) end
        function GameTooltip:SetHyperlink(l) shown[#shown + 1] = "link=" .. tostring(l) end
        function GameTooltip:SetText(t) shown[#shown + 1] = "text=" .. tostring(t) end
        r.scripts.OnEnter(r)
        r.scripts.OnLeave(r)
        GameTooltip.SetItemByID, GameTooltip.SetSpellByID, GameTooltip.SetHyperlink, GameTooltip.SetText =
            was[1], was[2], was[3], was[4]
        print("prof.hint " .. label, table.concat(shown, ","), table.concat(tipLines, ";"))
    end
    hint("Copper Bracers")
    -- one that makes an item: the item's tooltip
    do
        local schematic = C_TradeSkillUI.GetRecipeSchematic
        C_TradeSkillUI.GetRecipeSchematic = function(id, ...)
            local t = schematic(id, ...)
            if id == 2663 then t.outputItemID = 2853 end
            return t
        end
        hint("Copper Bracers")
        C_TradeSkillUI.GetRecipeSchematic = schematic
    end
    local function right(label)
        local r = rowOf(label)
        if not r then print("no row " .. label) return end
        r.scripts.OnClick(r, "RightButton")
        frame()
    end
    right("Copper Bracers")
    rows("prof.starred")
    hint("Copper Bracers")
    print("prof.favourites", tostring(MedalUICharDB.recipeFavourites and MedalUICharDB.recipeFavourites[2663]),
        "chosen=" .. tostring(smith.chosen))
    right("Heavy Copper Maul")
    rows("prof.starred two")
    row("Favourites")
    rows("prof.favourites folded")
    row("Favourites")
    right("Copper Bracers")
    right("Heavy Copper Maul")
    rows("prof.unstarred")
    -- the skill-up line: greys at, points a craft, none left
    row("Copper Chain Pants")
    foot("prof.worth pants")
    row("Copper Bracers")
    foot("prof.worth trivial")
    row("Rough Sharpening Stone")
    foot("prof.worth no skill-up")

    -- 5c. at the trainer: the services not learned, those allowed first
    MedalUICharDB.trainer = { class = {}, trade = { Blacksmithing = {
        ["Copper Mace|"] = { name = "Copper Mace", level = 1, skill = 15, cost = 100, icon = 11, item = 2844 },
        ["Copper Bracers|"] = { name = "Copper Bracers", level = 1, skill = 1, cost = 10, icon = 12 },
        ["Copper Axe|"] = { name = "Copper Axe", level = 1, skill = 35, cost = 50, icon = 13, known = true },
        ["Iron Buckle|"] = { name = "Iron Buckle", level = 1, skill = 150, cost = 900, icon = 14 },
        ["Silver Rod|"] = { name = "Silver Rod", level = 40, skill = 100, cost = 500, icon = 15 },
        ["Blacksmithing|Expert"] = { name = "Blacksmithing", rank = "Expert", level = 20, skill = 125,
            cost = 10000, icon = 16 },
    } } }
    local tall = smith.list.body.h
    smith.list.body.h = 22 * 20
    fire("TRAINER_UPDATE")
    frame()
    rows("prof.trainer")
    -- (2026-11-23) a service's tooltip: the item it makes, kept from the
    -- trainer; a list read before that, the item of its name if the game
    -- knows it; else its name
    do
        local info = C_Item.GetItemInfo
        C_Item.GetItemInfo = function(id)
            if id == "Silver Rod" then return "Silver Rod", "|Hitem:6338|h[Silver Rod]|h" end
            if type(id) == "string" then return nil end
            return info(id)
        end
        hint("Copper Mace")
        hint("Silver Rod")
        hint("Iron Buckle")
        C_Item.GetItemInfo = info
    end
    row("Iron Buckle")
    rows("prof.trainer picked")
    foot("prof.trainer later")
    click(smith.create)
    click(smith.createAll)
    print("prof.trainer craft", table.concat(P.calls, ","))
    row("Blacksmithing (Expert)")
    foot("prof.trainer now")
    right("Copper Mace")
    print("prof.trainer right", tostring(MedalUICharDB.recipeFavourites[11]), "trained=" .. tostring(smith.trained))
    row("Copper Chain Pants")
    foot("prof.trainer back to a recipe")
    smith.search:SetText("mace")
    smith.search.scripts.OnTextChanged(smith.search)
    rows("prof.trainer search")
    smith.search:SetText("")
    smith.search.scripts.OnTextChanged(smith.search)
    -- (2026-12-13) Filter and Show: buttons opening a dialog each
    do
    local Wc = ns.professions
    local function pick(pop, v)
        local key
        for _, k in ipairs(pop.keys) do if k.value == v then key = k end end
        if key then click(key) else print("prof.menu no key", v) end
    end
    local fb, sb = smith.margin.byKey.filter, smith.margin.byKey.show
    print("prof.menu buttons", fb and fb.label:GetText(), sb and sb.label:GetText(),
        "ticks=" .. tostring(smith.have ~= nil or smith.unknown ~= nil))
    click(fb)
    local fp = Wc.craftFilter()
    print("prof.menu filter open", tostring(fp.IsOpen()), "anchored=" .. tostring(fp.frame:GetNumPoints() > 0),
        "keys=" .. #fp.keys, "selected=" .. tostring(fb.selected))
    pick(fp, "have")
    rows("prof.trainer makeable")
    print("prof.unknown makeable", "show enabled=" .. tostring(sb.enabled),
        "game=" .. tostring(C_TradeSkillUI.GetOnlyShowMakeableRecipes()))
    click(sb)
    print("prof.unknown show while have", "open=" .. tostring(Wc.craftShow() and Wc.craftShow().IsOpen()))
    pick(fp, "all")
    fp.Close()
    -- Show's Known only: the trainer's services go, until Known and unknown
    click(sb)
    local sp = Wc.craftShow()
    pick(sp, "known")
    frame()
    rows("prof.unknown off")
    print("prof.unknown off", "show enabled=" .. tostring(sb.enabled),
        "kept=" .. tostring(MedalUICharDB.recipesUnknownHidden), "open=" .. tostring(sp.IsOpen()))
    pick(sp, "unknown")
    sp.Close()
    -- (2026-12-13) Filter's level toggles: by the level the made item asks
    -- (yours 20): Pants 10 under, Maul 25 above, Bracers 20 kept, the rest none
    local was = { C_TradeSkillUI.GetRecipeSchematic, C_Item.GetItemInfo, UnitLevel }
    local need = {}
    for _, id in ipairs(C_TradeSkillUI.GetAllRecipeIDs and C_TradeSkillUI.GetAllRecipeIDs()
        or C_TradeSkillUI.GetFilteredRecipeIDs()) do
        local name = C_TradeSkillUI.GetRecipeInfo(id).name
        need[id] = ({ ["Copper Chain Pants"] = 10, ["Heavy Copper Maul"] = 25, ["Copper Bracers"] = 20 })[name]
    end
    C_TradeSkillUI.GetRecipeSchematic = function(id, ...)
        local t = was[1](id, ...)
        if t and need[id] then t.outputItemID = 90000 + id end
        return t
    end
    C_Item.GetItemInfo = function(id)
        local n = type(id) == "number" and id > 90000 and need[id - 90000]
        if n then return "made", nil, 1, 1, n end
        if was[2] then return was[2](id) end
    end
    UnitLevel = function() return 20 end
    click(fb)
    print("prof.level keys", #fp.toggles, fp.toggles[1] and fp.toggles[1].word:GetText(),
        fp.toggles[2] and fp.toggles[2].word:GetText(), "h=" .. fp.frame:GetHeight())
    -- (2026-12-13, look A) the keys as wide as their words, none spilling;
    -- the plate as wide as the widest part
    do
        local fits, ws = true, {}
        for _, pop in ipairs({ fp, Wc.craftShow() }) do
            if not pop.frame then pop.Open() pop.Close() end
            for _, k in ipairs(pop.keys) do
                fits = fits and k.word:GetStringWidth() + 20 <= k:GetWidth()
                table.insert(ws, k.word:GetText() .. "=" .. k:GetWidth())
            end
            table.insert(ws, "plate=" .. pop.frame:GetWidth() .. "x" .. pop.frame:GetHeight())
        end
        print("prof.look keys", "fit=" .. tostring(fits), table.concat(ws, " "))
    end
    click(fp.toggles[1])
    rows("prof.level under")
    print("prof.level under", "held=" .. tostring(fp.toggles[1].held), "kept=" .. tostring(MedalUICharDB.recipesHideUnder))
    click(fp.toggles[2])
    rows("prof.level both")
    click(fp.toggles[1])
    rows("prof.level above")
    print("prof.level above", "held=" .. tostring(fp.toggles[1].held) .. "," .. tostring(fp.toggles[2].held))
    click(fp.toggles[2])
    rows("prof.level off")
    -- (2026-12-13) by skill: grey recipes, and the trainer's beyond your skill
    print("prof.skill keys", #fp.toggles, fp.toggles[3] and fp.toggles[3].word:GetText(),
        fp.toggles[4] and fp.toggles[4].word:GetText(), "rank=" .. tostring(smith.prof and smith.prof.rank))
    click(fp.toggles[3])
    rows("prof.skill under")
    click(fp.toggles[3])
    click(fp.toggles[4])
    rows("prof.skill above")
    print("prof.skill kept", tostring(MedalUICharDB.recipesHideUnderSkill), tostring(MedalUICharDB.recipesHideAboveSkill))
    click(fp.toggles[4])
    rows("prof.skill off")
    fp.Close()
    C_TradeSkillUI.GetRecipeSchematic, C_Item.GetItemInfo, UnitLevel = was[1], was[2], was[3]
    end
    frame()
    row("At the trainer (4)")
    rows("prof.trainer folded")
    row("At the trainer (4)")
    -- a picked service gone from the list: the details let it go
    row("Iron Buckle")
    MedalUICharDB.trainer.trade.Blacksmithing["Iron Buckle|"].known = true
    fire("TRAINER_UPDATE")
    frame()
    foot("prof.trainer learned")
    -- back on the list (forgotten, say): no longer picked
    MedalUICharDB.trainer.trade.Blacksmithing["Iron Buckle|"].known = nil
    fire("TRAINER_UPDATE")
    frame()
    rows("prof.trainer unpicked")
    -- the tab taken by another profession: what was picked there goes
    row("Iron Buckle")
    P.learned[1] = nil
    smith.Available()
    print("prof.trainer retabbed", smith.label, "trained=" .. tostring(smith.trained))
    P.learned[1] = 1
    smith.Available()
    print("prof.trainer tab back", smith.label, "trained=" .. tostring(smith.trained))
    MedalUICharDB.trainer = nil
    smith.list.body.h = tall
    GameTooltip.AddLine = addLine
    smith.chosen, smith.trained = nil, nil
    fire("TRAINER_UPDATE")
    frame()
    rows("prof.trainer gone")

    -- 6. Cooking's spell cast: Blizzard opens it, the window follows
    P.Show(185)
    frame()
    state("prof.cooking")
    tabs("prof.tabs")
    rows("prof.cooking")
    -- the pages' list: a profession's row casts its spell through a secure
    -- button over it (the game opens its window); the open one's has none;
    -- OpenTradeSkill never called from the list. In combat none are armed.
    do
        local d = W.dropdown
        local opened = {}
        local real = C_TradeSkillUI.OpenTradeSkill
        C_TradeSkillUI.OpenTradeSkill = function(id) table.insert(opened, id) return real and real(id) end
        local was = W.Current()
        local function armed(tag)
            local list = {}
            for _, r in ipairs(d.rows) do
                if r.shown then
                    local over
                    for _, b in ipairs(d.holder and d.holder.buttons or {}) do
                        if b.shown and b.row == r then over = b end
                    end
                    table.insert(list, r.label.text .. (r.mark.shown and "*" or "")
                        .. (over and ("[" .. tostring(over.attrs.type) .. ":" .. tostring(over.attrs.spell)
                            -- over its row by numbers, anchored to the holder, never to the row
                            .. "@" .. (select(2, over:GetPoint(1)) == d.holder and "holder" or "row") .. "]") or ""))
                end
            end
            print(tag, "open=" .. tostring(d.IsOpen()), table.concat(list, " "),
                "driver=" .. tostring(d.holder and d.holder.stateDrivers and d.holder.stateDrivers.visibility))
        end
        d.head.scripts.OnClick(d.head, "LeftButton")
        armed("prof.list armed")
        -- a right-hand window: its fades bright at the right, the list's too
        print("prof.medal", "medal=" .. tostring(select(3, d.head.medal:GetPoint(1))) .. " "
            .. tostring(select(4, d.head.medal:GetPoint(1))) .. "," .. tostring(select(5, d.head.medal:GetPoint(1))),
            "step=" .. tostring(select(1, d.head.step:GetPoint(1))), "count=" .. tostring(select(1, d.head.count:GetPoint(1))))
        print("prof.fades", "metal=" .. harnessMetal(d.head),
            "held=" .. fadeDir(d.rows[1].fill), "bar=" .. tostring(d.list.edge))
        local bs
        for _, b in ipairs(d.holder.buttons) do
            if b.shown and b.row and b.row.label.text == "Blacksmithing" then bs = b end
        end
        bs.scripts.PostClick(bs, "LeftButton", false)
        armed("prof.list cast")
        print("prof.list page", W.Current().label, "opentradeskill=" .. #opened)
        -- in combat: nothing armed, a row turns the page alone
        harnessHolds.combat, inCombat = true, true
        stateTick()
        d.head.scripts.OnClick(d.head, "LeftButton")
        armed("prof.list combat")
        d.catcher.scripts.OnClick(d.catcher, "LeftButton")
        harnessHolds.combat, inCombat = nil, false
        stateTick()
        fire("PLAYER_REGEN_ENABLED")
        armed("prof.list after combat")
        C_TradeSkillUI.OpenTradeSkill = real
        W.Select(was)
    end
    -- Overview turns our page alone
    click(pageOf("overview").tab)
    state("prof.overview")

    -- 6b. the Overview's sections: the primaries, the secondaries, Camping
    local ov = pageOf("overview")
    local function overview(tag)
        local function y(f)
            local _, _, _, _, at = f:GetPoint()
            return f.shown and tostring(-at) or "hidden"
        end
        local cards = {}
        for _, c in ipairs(ov.cards) do
            if c.shown then table.insert(cards, c.name.text .. "@" .. y(c)) end
        end
        -- the banner in the panel joined under the head; the hair down
        -- between the pillars
        print(tag, "need=" .. ov.height, "window=" .. w.h, "primary@" .. y(ov.heads.primary), "secondary@" .. y(ov.heads.secondary),
            "camp@" .. y(ov.heads.camp) .. "/" .. y(ov.camp), table.concat(cards, " "),
            "banner in panel=" .. tostring(ov.banner.parent == ov.panel) .. " h" .. tostring(ov.panel and ov.panel.h),
            "split@" .. y(ov.split) .. "h" .. ov.split.h)
        -- what Fit shared out: the pillars' height, the cooldowns' room and
        -- its hourglass, Camping's foot against the body's; the notches
        local c1, bar = ov.cards[1], ov.cards[1].bar
        local ticks = {}
        for _, t in ipairs(bar.ticks) do
            if t.shown then table.insert(ticks, t.points.TOP[3]) end
        end
        local _, _, _, _, campY = ov.camp:GetPoint()
        print(tag .. " fit", "room=" .. tostring(ov.room), "pillar=" .. c1.h, "cool=" .. ov.cooldowns.h,
            "glass=" .. tostring(ov.cooldowns.glass.shown), "campFoot=" .. (-campY + ov.campH) .. "/" .. ov.body.h,
            "notches=" .. table.concat(ticks, ",") .. " lit=" .. tostring(bar.lit and bar.lit.shown),
            string.format("night=%.0f+%.0f/%s%.0f/%.0f+%.0f", -select(5, ov.sky:GetPoint(1)), ov.sky:GetHeight(),
                ov.horizon.shown and "hz" or "-", ov.horizon.shown and ov.horizon:GetHeight() or 0,
                -select(5, ov.land:GetPoint(1)), ov.land:GetHeight()),
            string.format("sleek=%s fill=(%.2f,%.2f,%.2f) text=(%.2f,%.2f,%.2f)", tostring(bar.sleek),
                bar.bar.barColor and bar.bar.barColor[1] or -1, bar.bar.barColor and bar.bar.barColor[2] or -1,
                bar.bar.barColor and bar.bar.barColor[3] or -1, unpack(bar.text.textColor)))
        local slots, tiles = {}, {}
        for _, s in ipairs(ov.camp.slots) do
            table.insert(slots, s.spec.name .. "=" .. s.time.text .. (s.icon.desaturated and "(grey)" or ""))
        end
        for _, tile in ipairs(ov.camp.tiles) do
            if tile.shown then
                local _, _, _, x, ty = tile:GetPoint()
                table.insert(tiles, string.format("%s[%s|%s]%s@%d,%d", tile.name, tile.sub, tile.corner.text,
                    tile.mark.shown and "*" or "", x, -ty))
            end
        end
        print(tag .. " camp", table.concat(slots, " | "), "h=" .. ov.camp.h)
        print(tag .. " objects", table.concat(tiles, " | "))
        local d = ov.camp.drawer
        if d.shown then
            local rows = {}
            for _, r in ipairs(d.rows) do
                if r.shown then
                    table.insert(rows, r.name.text .. " {" .. r.state.text .. "} " .. r.what.text
                        .. (r.tier and " (makes)" or ""))
                end
            end
            local _, _, _, _, dy = d:GetPoint()
            print(tag .. " drawer", "@" .. -dy, "h=" .. d.h, table.concat(rows, " | "))
        end
    end
    overview("prof.sections")
    -- a very tall screen: the horizon's colour between the sky and the land
    local room = ov.room
    ov.Fit(1500)
    local _, _, _, _, hy = ov.horizon:GetPoint(1)
    print("prof.tall night", "room=1500", string.format("sky=%.0f+%.0f horizon=%s@%.0f+%.0f land=%.0f+%.0f",
        -select(5, ov.sky:GetPoint(1)), ov.sky:GetHeight(), tostring(ov.horizon.shown), -hy, ov.horizon:GetHeight(),
        -select(5, ov.land:GetPoint(1)), ov.land:GetHeight()))
    ov.Fit(room)
    -- every tooltip the window shows stands outside it, at its left, level
    -- with what is hovered
    local function beside(tag, region)
        GameTooltip.points = {}
        region.scripts.OnEnter(region)
        local at = GameTooltip.points.TOPRIGHT
        local top, edge = region:GetTop(), w:GetTop()
        print(tag, "anchor=" .. tostring(GameTooltip.anchor), at and string.format("TOPRIGHT>%s %s %d,%d",
            at[1] == w and "window" or "?", at[2], at[3], at[4]) or "unplaced",
            -- the window's offset, in the tooltip's scale
            "level=" .. tostring(at and top and edge and math.abs(at[4] - (top - edge) * w:GetEffectiveScale()
                / GameTooltip:GetEffectiveScale()) < 0.01))
        region.scripts.OnLeave(region)
    end
    beside("prof.tip spell", ov.cards[1].spells[1])
    beside("prof.tip cross", ov.cards[2].unlearn)
    beside("prof.tip line", ov.cards[3])
    beside("prof.tip buff", ov.camp.slots[1])
    beside("prof.tip object", ov.camp.tiles[1])
    beside("prof.tip tab", W.dropdown.head)
    beside("prof.tip close", W.window.close)
    -- a short screen: the window is as tall as what the Overview shows,
    -- running past the screen only by that, not by the most it could show
    do
        local tall = UIParent.GetHeight
        UIParent.GetHeight = function() return 400 end
        W.Retab()
        frame()
        overview("prof.short screen")
        UIParent.GetHeight = tall
        W.Retab()
        frame()
    end
    -- the banner, and this character as its alts will read it
    do
        local b = ov.banner
        print("prof.banner me", b.what.text, b.guild.shown and b.guild.text or "-",
            "what@" .. b.what.points.TOP[4], "in panel=" .. tostring(b.parent == ov.panel))
        local realm = GetRealmName and GetRealmName() or "?"
        local me = MedalUIDB.roster[realm][UnitName("player")]
        local profs = {}
        for _, p in ipairs(me.primaries) do table.insert(profs, p.name .. " " .. p.rank .. "/" .. p.max) end
        print("prof.roster me", me.class, me.level, table.concat(profs, ", "))
        -- two alts recorded: listed, most recently played first, a click opens one's window
        local roster = MedalUIDB.roster[realm]
        roster.Barkhide = { class = "DRUID", className = "Druid", level = 40, seen = 5,
            primaries = { { name = "Herbalism", icon = 1, rank = 200, max = 225 },
                { name = "Alchemy", icon = 2, rank = 190, max = 225 } } }
        roster.MedalUI = { class = "PRIEST", className = "Priest", level = 60, seen = 9,
            primaries = { { name = "Tailoring", icon = 3, rank = 300, max = 300 } } }
        roster.Newbie = { class = "MAGE", className = "Mage", level = 1, seen = 1, primaries = {} }
        fire("SKILL_LINES_CHANGED")
        frame()
        click(pageOf("overview").tab)
        frame()
        -- the Alts, in the band beside the medallion: counted, named in its
        -- tooltip and beside it; none, neither. The band has no ornament.
        local function alts(tag)
            local f = ov.alts
            local a = f.button
            local p, rel, _, x, y = a:GetPoint(1)
            local ornament = 0
            for _, k in ipairs({ ov.band:GetChildren() }) do
                if k ~= f then ornament = ornament + 1 end
            end
            print(tag, "button=" .. tostring(a.shown), a.label.text, p .. "@" .. x .. "," .. y,
                "inBand=" .. tostring(f:GetParent() == ov.band and (rel == nil or rel == f)),
                "others=" .. ornament, "span=" .. tostring(a.points.TOPLEFT ~= nil and a.points.BOTTOMRIGHT ~= nil
                    and a.points.BOTTOMRIGHT[3] == -3) .. "/slot=" .. tostring(a.slot ~= nil) .. ":" .. tostring(f.who == nil and "alone" or "names"),
                "glyph=" .. tostring(a.glyph.texture))
        end
        alts("prof.alts")
        beside("prof.tip alts", ov.alts.button)
        overview("prof.alts")
        local aw = function()
            local f = _G.MedalUIAlt
            return f and f.shown and (W.altWindow.Current().key .. ":" .. W.altWindow.Current().who.text) or "closed"
        end
        -- the Characters tab: every character, the playing one first; the
        -- one shown marked; a click shows it on its Professions
        local function chars(tag)
            local R
            for _, p in ipairs(W.altPages) do if p.key == "roster" then R = p end end
            local o = {}
            for _, r in ipairs(R.parts.char or {}) do
                if r.shown then
                    local _, _, _, _, y = r:GetPoint()
                    table.insert(o, string.format("%s%s %s [%s] %s %s@%d", r.mark.shown and "*" or "", r.name.text,
                        r.what.text, r.profs.text, r.seen.text, r.cd.text, -y))
                end
            end
            print(tag, aw(), "order=" .. R.order, "note=" .. R.note.text, table.concat(o, " | "))
            return R
        end
        local function row(R, name)
            for _, r in ipairs(R.parts.char) do if r.shown and r.alt.name == name then return r end end
        end
        click(ov.alts.button)
        local R = chars("prof.alt roster")
        beside("prof.tip char", row(R, "Barkhide"))
        click(row(R, "MedalUI"))
        print("prof.alt open", aw())
        click(ov.alts.button)
        chars("prof.alt roster again")
        click(row(R, "Barkhide"))
        print("prof.alt other", aw())
        W.OpenAlt({ name = "Barkhide", e = roster.Barkhide })
        print("prof.alt again", aw())
        -- an alt's pages, from what it recorded (professions/altdata.lua)
        do
            local clock = time
            time = function() return 1000000 end            -- (a fixed now)
            roster.MedalUI.seen = time() - 3 * 86400
            local d = ns.alts.Data("MedalUI")
            d.skills = { { name = "Tailoring", icon = 3, rank = 287, max = 300, primary = true },
                { name = "Cooking", icon = 4, rank = 150, max = 300 } }
            d.recipes = { Tailoring = { { id = 1, name = "Mooncloth Robe", icon = 11, item = 9001 },
                { id = 3, name = "Runecloth Bag", icon = 12, item = 9002, difficulty = 3 } },
                Cooking = { { id = 2, name = "Spiced Bread", icon = 13 } } }
            d.recipesSeen = { Tailoring = time() - 3 * 86400 }
            d.bags, d.bank = { [9101] = 4, [9102] = 1 }, { [9101] = 8, [9103] = 2 }
            d.bankSeen, d.money = time() - 86400, 41218
            local names = { [9001] = "Mooncloth Robe", [9002] = "Runecloth Bag", [9101] = "Runecloth",
                [9102] = "Robe of the Void", [9103] = "Major Healing Potion" }
            local class = { [9101] = 7, [9102] = 4, [9103] = 0 }
            local was = { C_Item.GetItemNameByID, C_Item.GetItemInfoInstant, C_Item.GetItemQualityByID,
                C_Item.GetItemIconByID, GetCoinTextureString }
            C_Item.GetItemNameByID = function(id) return names[id] end
            C_Item.GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, class[id] end
            C_Item.GetItemQualityByID = function(id) return (id == 9102 or id == 9002) and 4 or 1 end
            C_Item.GetItemIconByID = function(id) return id end
            GetCoinTextureString = function(c) return c .. "c" end
            local AW = W.altWindow
            local function page(key) for _, p in ipairs(W.altPages) do if p.key == key then return p end end end
            local function dump(tag, p)
                local out = {}
                for _, c in ipairs(p.child and p.child.all_ or {}) do
                    if c.shown then
                        if c.kind == "FontString" and c.text and c.text ~= "" then table.insert(out, c.text)
                        elseif c.name and c.name.shown then
                            local cols = {}
                            for _, t in ipairs(c.cols or {}) do table.insert(cols, t.text) end
                            table.insert(out, "[" .. (c.sign and (c.sign.text .. " ") or "") .. c.name.text
                                .. (c.value and (" " .. c.value.text) or "")
                                .. (c.count and c.count.text ~= "" and (" " .. c.count.text) or "")
                                .. (#cols > 0 and (" " .. table.concat(cols, "/")) or "") .. "]")
                        elseif c.it then
                            table.insert(out, "<" .. c.it.name .. " " .. tostring(c.count.text) .. ">")
                        end
                    end
                end
                print(tag, p.who.text, p.what.text, table.concat(out, " ~ "), "note=" .. tostring(p.note.text))
            end
            local P, I, N = page("professions"), page("items"), page("notes")
            W.ShowAlt({ name = "MedalUI", e = roster.MedalUI }, P)
            frame()
            P.Refresh()
            dump("prof.alt professions", P)
            -- (2026-12-04, the user's: "make the medallions clickable to
            -- shortcut to their windows" on the playing character) a secure
            -- cast over each that crafts; none on another character's
            do
                local function casts()
                    local o = {}
                    for _, b in ipairs(_G.MedalUIAltCasts and _G.MedalUIAltCasts.buttons or {}) do
                        if b.shown then table.insert(o, tostring(b.attrs and b.attrs.spell)) end
                    end
                    return table.concat(o, ",")
                end
                print("prof.alt casts other", "[" .. casts() .. "]")
                local learned = W.Learned
                W.Learned = function() return { { name = "Blacksmithing", crafts = true, spell = 2018 },
                    { name = "Mining", crafts = false, spell = 2575 }, { name = "Cooking", crafts = true, spell = 2550 } } end
                W.ShowAlt({ name = UnitName("player"), me = true, e = {} }, P)
                frame()
                P.Refresh()
                print("prof.alt casts mine", "[" .. casts() .. "]")
                W.Learned = learned
                W.ShowAlt({ name = "MedalUI", e = roster.MedalUI }, P)
                frame()
                P.Refresh()
            end
            -- the skills two a row over the Recipes strip; the strip edge to edge
            ;(function()
            local cells = {}
            for _, r in ipairs(P.parts.skill or {}) do
                if r.shown then
                    local _, _, _, x, y = r:GetPoint(1)
                    -- (2026-12-04, the user's pick A of /workspace/alt-medals-sheet.png) a
                    -- medallion each, across one row: its ticks lit by its skill
                    -- (its ring the dial atlas's frame lit of 32, art/window/gen_dial.py)
                    local lit = r.arc.shown and r.lit or 0
                    table.insert(cells, r.name.text .. "@" .. string.format("%.0f", x) .. "," .. y .. " " .. r.count.text
                        .. " " .. r.value.text .. " ring=" .. lit .. "/32 " .. tostring(r.arc.texture):match("[^\\]+$"))
                end
            end
            local _, _, _, sx, sy = P.strip:GetPoint(1)
            local _, _, _, ex = P.strip:GetPoint(2)
            print("prof.alt skills", table.concat(cells, " | "), "block=" .. tostring(P.skills:GetHeight()),
                "strip=" .. sx .. "," .. sy .. ".." .. ex, "sorts=" .. tostring(P.sort:GetParent() == P.strip),
                "search=" .. tostring(P.search:GetParent() == P.strip))
            -- the floating chrome: no boxes, the page's tab underlined, a shadow
            local ch = AW.chrome
            -- (the pages' dropdown: its head unboxed and underlined, the
            -- page's row held)
            local function tabs()
                local h = AW.dropdown.head
                local out = { "head[box=" .. tostring(h.edge.shown) .. " mark=" .. tostring(h.mark.shown)
                    .. " under=" .. tostring(h.under.shown) .. " " .. h.label.text
                    -- (2026-11-26) floating: no bronze, the title gold
                    .. " metal=" .. harnessMetal(h) .. " title=" .. string.format("%.2f,%.2f,%.2f",
                        unpack(h.label.textColor or { -1, -1, -1 })) .. "]" }
                for _, p in ipairs(W.altPages) do
                    table.insert(out, p.key .. (p.tab.mark.shown and "*" or ""))
                end
                return table.concat(out, " ")
            end
            local _, _, _, bx = AW.window.bandRule:GetPoint(1)
            print("prof.alt chrome", tabs(), "shadow=" .. tostring(ch.shadow ~= nil),
                "head=" .. tostring(ch.head.shown), "lit=" .. tostring(ch.lit.shown), "edge=" .. ch.edge.alpha,
                "close box=" .. tostring(AW.window.close.edge.shown), "close metal=" .. harnessMetal(AW.window.close),
                "band@" .. bx)
            -- (2026-12-04, the user's pick B of /workspace/alts-iron-sheet.png)
            -- in iron: the plate, its band, the ink chrome parked; the cross
            -- and the chevron on keys on the band; the pages on ink sunk in
            -- the plate, from the page's top; a foot plate, the grip on its
            -- end; the strips dark bands on the ink; the rows as they were
            local iron = ch.iron
            local function parked(t) return tostring(t:GetParent() == iron.park) end
            local cw, chh = AW.window.close:GetWidth(), AW.window.close:GetHeight()
            local _, _, _, cx, cy = AW.window.close:GetPoint(1)
            local _, _, _, gx, gy = AW.window.grip:GetPoint(1)
            local _, _, _, fx, fy = iron.foot:GetPoint(1)
            local _, _, _, px, py = iron.page:GetPoint(1)
            local _, _, _, qx, qy = iron.page:GetPoint(2)
            local h = AW.dropdown.head
            local wells = {}
            for _, r in ipairs(page("roster").parts.char or {}) do
                if r.shown then table.insert(wells, (r.alt and r.alt.name or "?") .. "=" .. tostring(r.mark.shown)
                    .. "/" .. tostring(r.line.shown)) end
            end
            print("prof.alt iron", "box=" .. tostring(iron.box ~= nil), "band=" .. tostring(iron.band ~= nil),
                "parked ink=" .. parked(ch.bg) .. " edge=" .. parked(ch.edge) .. " step=" .. parked(h.step),
                "close=" .. cw .. "x" .. chh .. "@" .. tostring(cx) .. "," .. tostring(cy), "chevron key=" .. tostring(h.chevronKey.shown),
                "page@" .. px .. "," .. py .. ".." .. qx .. "," .. qy, "foot@" .. fx .. "," .. fy,
                "grip@" .. gx .. "," .. gy, "strip band=" .. tostring(P.strip.band ~= nil), "bar pill=" .. tostring(P.scroller.bar.pill ~= nil and #P.scroller.bar.pill)
                    .. " thumb w=" .. tostring(P.scroller.bar.thumb:GetWidth()),
                "roster marked/ruled=" .. table.concat(wells, " "))
            -- (2026-12-04, the user's: "two chevrons to cycle through
            -- horizontally") < and >: the page before and after, round
            do
                local k, seen = h.chevronKey, {}
                local function at() return AW.Current() and AW.Current().key or "?" end
                table.insert(seen, at())
                for _ = 1, 4 do k.next.scripts.OnClick(k.next, "LeftButton"); table.insert(seen, at()) end
                local back = {}
                for _ = 1, 2 do k.prev.scripts.OnClick(k.prev, "LeftButton"); table.insert(back, at()) end
                print("prof.alt turn", "next=" .. table.concat(seen, ">"), "prev=" .. table.concat(back, "<"),
                    "chevron=" .. tostring(h.chevron.shown), "glyphs=" .. tostring(k.prev.glyph.texture):match("[^\\]+$"))
            end
            AW.Select(page("items"))
            print("prof.alt chrome items", tabs())
            AW.Select(P)
            end)()
            -- (2026-11-22) a recipe's item: Shift links it, Ctrl tries it on (a function: the main
            -- chunk is at Lua's 200 locals)
            ;(function()
                local info = C_Item.GetItemInfo
                C_Item.GetItemInfo = function(id) return "item " .. id, "[item " .. id .. "]" end
                local r
                for _, x in ipairs(P.parts.recipe or {}) do if x.shown and x.recipe and x.recipe.item then r = r or x end end
                if r then harnessItemClicks("prof.alt recipe", function(b) r.scripts.OnClick(r, b) end)
                else print("item clicks prof.alt recipe", "no row") end
                C_Item.GetItemInfo = info
            end)()
            P.search:SetText("bag")
            P.search.scripts.OnTextChanged(P.search, true)
            dump("prof.alt professions search", P)
            -- folded: the heading alone, remembered; a search opens it
            local tail = P.parts.fold[1]
            tail.scripts.OnClick(tail, "LeftButton")
            dump("prof.alt professions folded", P)
            print("prof.alt folded saved", tostring(ns.db.altRecipesFolded.Tailoring))
            P.search:SetText("")
            P.search.scripts.OnTextChanged(P.search, true)
            dump("prof.alt professions folded unsearched", P)
            for _, h in ipairs(P.parts.fold) do
                if h.shown and h.prof == "Tailoring" then tail = h end
            end
            tail.scripts.OnClick(tail, "LeftButton")
            -- the sorts (2026-12-04, the user's pick B of /workspace/recipe-drops-sheet.png:
            -- one dropdown, a pick shuts it): the best made first, the newest first, and back
            local function pick(drop, n)
                drop.scripts.OnClick(drop, "LeftButton")
                local r = drop.menu.rows[n]
                r.scripts.OnClick(r, "LeftButton")
            end
            local function menu(drop)
                local out = {}
                for _, r in ipairs(drop.menu.rows) do
                    if r.shown then table.insert(out, (r.check.shown and "x " or "- ") .. r.word.text) end
                end
                return drop.menu.title.text .. ": " .. table.concat(out, ", ")
            end
            pick(P.sort, 2)
            dump("prof.alt professions quality", P)
            print("prof.alt sort saved", ns.db.altRecipesSort, "word=" .. P.sort.word.text,
                "open=" .. tostring(P.sort.IsOpen()))
            pick(P.sort, 3)
            dump("prof.alt professions newest", P)
            P.sort.scripts.OnClick(P.sort, "LeftButton")
            print("prof.alt sort menu", menu(P.sort))
            P.sort.menu.rows[1].scripts.OnClick(P.sort.menu.rows[1], "LeftButton")
            -- the Hide menu: grey recipes (as recorded), then those above its level (60;
            -- the Robe needs 61); it stays open, its word counts them; both off again
            local itemInfo = C_Item.GetItemInfo
            C_Item.GetItemInfo = function(id) if id == 9001 then return "Mooncloth Robe", nil, 4, 61, 61 end end
            pick(P.hide, 1)
            dump("prof.alt professions hide grey", P)
            P.hide.menu.rows[2].scripts.OnClick(P.hide.menu.rows[2], "LeftButton")
            dump("prof.alt professions hide level", P)
            print("prof.alt hide", menu(P.hide), "word=" .. P.hide.word.text, "open=" .. tostring(P.hide.IsOpen()),
                "saved=" .. tostring(ns.db.altRecipesHide.grey) .. "," .. tostring(ns.db.altRecipesHide.level))
            P.hide.menu.rows[1].scripts.OnClick(P.hide.menu.rows[1], "LeftButton")
            P.hide.menu.rows[2].scripts.OnClick(P.hide.menu.rows[2], "LeftButton")
            P.hide.Close()
            print("prof.alt hide off", "word=" .. P.hide.word.text, "open=" .. tostring(P.hide.IsOpen()))
            -- none recorded grey or not yet (its professions not opened since): the menu says so
            do
                local bag = ns.alts.Data("MedalUI").recipes.Tailoring[2]
                bag.difficulty = nil
                P.hide.scripts.OnClick(P.hide, "LeftButton")
                print("prof.alt hide unrecorded", menu(P.hide))
                P.hide.Close()
                bag.difficulty = 3
            end
            C_Item.GetItemInfo = itemInfo
            AW.Select(I)
            ns.db.altItemsFilter, ns.db.altItemsView = "all", "list"
            I.Refresh()
            dump("prof.alt items", I)
            -- (2026-11-22) an item's row, and below a slot of the grid:
            -- Shift links it, Ctrl tries it on
            ;(function()
                local info = C_Item.GetItemInfo
                C_Item.GetItemInfo = function(id) return "item " .. id, "[item " .. id .. "]" end
                local x
                for _, y in ipairs(I.parts.row or {}) do if y.shown and y.it then x = x or y end end
                if x then harnessItemClicks("prof.alt items row", function(b) x.scripts.OnClick(x, b) end)
                else print("item clicks prof.alt items row", "none") end
                C_Item.GetItemInfo = info
            end)()
            I.filters.byKey.trade.scripts.OnClick(I.filters.byKey.trade, "LeftButton")
            dump("prof.alt items trade", I)
            print("prof.alt items saved", ns.db.altItemsFilter)
            I.filters.byKey.all.scripts.OnClick(I.filters.byKey.all, "LeftButton")
            I.view.byKey.grid.scripts.OnClick(I.view.byKey.grid, "LeftButton")
            dump("prof.alt items grid", I)
            ;(function()
                local info = C_Item.GetItemInfo
                C_Item.GetItemInfo = function(id) return "item " .. id, "[item " .. id .. "]" end
                local x
                for _, y in ipairs(I.parts.slot or {}) do if y.shown and y.it then x = x or y end end
                if x then harnessItemClicks("prof.alt items slot", function(b) x.scripts.OnClick(x, b) end)
                else print("item clicks prof.alt items slot", "none") end
                C_Item.GetItemInfo = info
            end)()
            print("prof.alt items view", ns.db.altItemsView)
            ns.db.altItemsView = "list"
            AW.Select(N)
            N.Refresh()
            N.box:SetText("Dire Maul on Thursday")
            N.box.scripts.OnTextChanged(N.box, true)
            print("prof.alt notes saved", tostring(ns.alts.Data("MedalUI").notes[1]), "note=" .. N.note.text)
            -- (2026-12-04, the user's pick A of /workspace/notes-tabs-sheet.png) its
            -- notes a tab each: a note of before kept as the first; + a new one, its
            -- first line its tab's words (20 characters, then an ellipsis); a tab's
            -- cross asks first, No keeps it, Yes deletes it
            local function tabs()
                local out = {}
                for _, t in ipairs(N.noteTabs) do
                    if t.shown then table.insert(out, (t.on and "*" or "") .. t.word.text) end
                end
                return table.concat(out, " | ")
            end
            local nd = ns.alts.Data("MedalUI")
            print("prof.alt notes tabs", tabs(), "at=" .. tostring(nd.notesAt))
            N.plus.scripts.OnClick(N.plus, "LeftButton")
            N.box:SetText("A very long first line for this note\nand more")
            N.box.scripts.OnTextChanged(N.box, true)
            print("prof.alt notes new", tabs(), "at=" .. tostring(nd.notesAt), "n=" .. #nd.notes,
                "focus=" .. tostring(N.box:HasFocus()))
            N.noteTabs[1].scripts.OnClick(N.noteTabs[1], "LeftButton")
            print("prof.alt notes back", tabs(), "box=" .. N.box:GetText())
            local cross = N.noteTabs[2].close
            cross.scripts.OnClick(cross, "LeftButton")
            print("prof.alt notes ask", "open=" .. tostring(N.confirm.IsOpen()), N.confirm.title.text,
                N.confirm.text.text, N.confirm.yes.word.text .. "/" .. N.confirm.no.word.text)
            N.confirm.no.scripts.OnClick(N.confirm.no, "LeftButton")
            print("prof.alt notes kept", tabs(), "open=" .. tostring(N.confirm.IsOpen()))
            cross.scripts.OnClick(cross, "LeftButton")
            N.confirm.yes.scripts.OnClick(N.confirm.yes, "LeftButton")
            print("prof.alt notes deleted", tabs(), "n=" .. #nd.notes, "box=" .. N.box:GetText())
            N.noteTabs[1].close.scripts.OnClick(N.noteTabs[1].close, "LeftButton")
            N.confirm.yes.scripts.OnClick(N.confirm.yes, "LeftButton")
            print("prof.alt notes last deleted", tabs(), "n=" .. #nd.notes)
            nd.notes, nd.notesAt = "Dire Maul on Thursday", nil       -- (a note of before, again)
            N.Refresh()
            print("prof.alt notes kept from before", tabs(), "box=" .. N.box:GetText())
            -- the pad's caret: shown with the focus, where the cursor is, blinking
            local function caret(tag)
                local _, _, _, x, y = N.caret:GetPoint(1)
                print(tag, "shown=" .. tostring(N.caret:IsShown()), "at=" .. tostring(x) .. "," .. tostring(y),
                    "h=" .. tostring(N.caret:GetHeight()))
            end
            caret("prof.alt caret idle")
            N.box:SetFocus()
            caret("prof.alt caret focus")
            N.box.scripts.OnCursorChanged(N.box, 48, -20, 0, 14)
            caret("prof.alt caret moved")
            N.box.scripts.OnUpdate(N.box, 0.7)
            caret("prof.alt caret blink")
            N.box.scripts.OnCursorChanged(N.box, 48, -20, 0, 14)
            caret("prof.alt caret same place")
            N.box.scripts.OnUpdate(N.box, 0.5)
            caret("prof.alt caret back")
            N.box:ClearFocus()
            caret("prof.alt caret left")
            AW.Select(P)
            -- the cooldowns: recorded as a profession is read, kept fresh
            -- from their spells; ready first, then the soonest
            ;(function()
            local T = C_TradeSkillUI
            local was = { T.GetAllRecipeIDs, T.GetRecipeInfo, T.GetBaseProfessionInfo, T.GetRecipeCooldown,
                C_Spell and C_Spell.GetSpellCooldown, C_Timer and C_Timer.After, GetTime, T.GetRecipeSchematic }
            T.GetRecipeSchematic = function() return nil end
            T.GetAllRecipeIDs = function() return { 501, 502 } end
            -- (Iron Bar: no skill-up left, though its colour says one: recorded grey)
            T.GetRecipeInfo = function(id)
                return { learned = true, name = id == 501 and "Transmute: Arcanite" or "Iron Bar", icon = id,
                    relativeDifficulty = id == 501 and 1 or 2, canSkillUp = id == 501 }
            end
            T.GetAllRecipeIDs = function() return { 501, 502, 503 } end
            local info = T.GetRecipeInfo
            -- (Arcane Dust: an older client's word for it, no number)
            T.GetRecipeInfo = function(id)
                if id == 503 then return { learned = true, name = "Arcane Dust", icon = id, difficulty = "trivial" } end
                return info(id)
            end
            T.GetBaseProfessionInfo = function() return { professionID = 171, professionName = "Alchemy" } end
            T.GetRecipeCooldown = function(id) return id == 501 and 7200 or nil end
            C_Timer = C_Timer or {}
            C_Timer.After = function(_, fn) fn() end
            fire("TRADE_SKILL_LIST_UPDATE")
            local mine = ns.alts.Data(UnitName("player")).cooldowns
            print("prof.cool recorded", mine[501] and (mine[501].name .. " ready+" .. (mine[501].ready - time())),
                "iron=" .. tostring(mine[502]))
            local diff = {}
            for _, rec in ipairs(ns.alts.Data(UnitName("player")).recipes.Alchemy or {}) do
                table.insert(diff, rec.name .. "=" .. tostring(rec.difficulty))
            end
            print("prof.alt recipes difficulty", table.concat(diff, " "))
            C_Spell = C_Spell or {}
            GetTime = function() return 500 end
            C_Spell.GetSpellCooldown = function(id) return id == 501 and { startTime = 400, duration = 3700 } or nil end
            fire("SPELL_UPDATE_COOLDOWN")
            print("prof.cool refreshed", mine[501].ready - time())
            ns.alts.Data("MedalUI").cooldowns = { [601] = { name = "Mooncloth", icon = 61, ready = time() - 5 } }
            ns.alts.Data("Barkhide").cooldowns = { [501] = { name = "Transmute: Arcanite", icon = 62,
                ready = time() + 86400 + 6 * 3600 } }
            for i = 1, 6 do
                ns.alts.Data("Newbie").cooldowns = ns.alts.Data("Newbie").cooldowns or {}
                ns.alts.Data("Newbie").cooldowns[700 + i] = { name = "Spark " .. i, icon = 7, ready = time() + i * 600 }
            end
            ov.Refresh()
            local cd = ov.cooldowns
            local o = {}
            for _, r in ipairs(cd.rows) do
                if r.shown then table.insert(o, r.name.text .. " " .. r.who.text .. " " .. r.left.text) end
            end
            local _, _, _, _, hy = ov.heads.cooldowns:GetPoint()
            local _, _, _, _, cy = ov.heads.camp:GetPoint()
            print("prof.cool rows", #ns.alts.Cooldowns(), "head@" .. -hy, "camp@" .. -cy, "none=" .. tostring(cd.none.shown),
                table.concat(o, " | "))
            local rest, double = {}, GameTooltip.AddDoubleLine
            GameTooltip.AddDoubleLine = function(_, l, r) table.insert(rest, l .. " = " .. r) end
            ov.heads.cooldowns.scripts.OnEnter(ov.heads.cooldowns)
            GameTooltip.AddDoubleLine = double
            print("prof.cool rest", table.concat(rest, " | "))
            GameTooltip:Hide()
            beside("prof.tip cooldown", cd.rows[1])
            local R = chars("prof.cool roster")
            R.Refresh()
            chars("prof.cool roster")
            ns.alts.Data("MedalUI").cooldowns, ns.alts.Data("Barkhide").cooldowns = nil, nil
            ns.alts.Data("Newbie").cooldowns, ns.alts.Data(UnitName("player")).cooldowns = nil, nil
            ov.Refresh()
            print("prof.cool none", "rows=" .. #ns.alts.Cooldowns(), "none=" .. tostring(cd.none.shown),
                cd.none.text, "h=" .. cd:GetHeight())
            -- the 30s tick refreshes the times alone: the room, and the
            -- hourglass, stay as laid out
            local before = cd:GetHeight() .. "/" .. tostring(cd.glass.shown)
            cd.Refresh()
            print("prof.cool tick", "before=" .. before, "after=" .. cd:GetHeight() .. "/" .. tostring(cd.glass.shown))
            T.GetAllRecipeIDs, T.GetRecipeInfo, T.GetBaseProfessionInfo, T.GetRecipeCooldown = was[1], was[2], was[3],
                was[4]
            C_Spell.GetSpellCooldown, C_Timer.After, GetTime, T.GetRecipeSchematic = was[5], was[6], was[7], was[8]
            end)()
            W.OpenAlt({ name = "MedalUI", e = roster.MedalUI })
            print("prof.alt closed", aw())
            -- the banner: the playing character's own window
            ov.banner.scripts.OnMouseUp(ov.banner, "LeftButton")
            print("prof.alt mine", aw(), W.altWindow.Current().what.text)
            ov.banner.scripts.OnMouseUp(ov.banner, "LeftButton")
            C_Item.GetItemNameByID, C_Item.GetItemInfoInstant, C_Item.GetItemQualityByID, C_Item.GetItemIconByID,
                GetCoinTextureString = was[1], was[2], was[3], was[4], was[5]
            time = clock
        end
        roster.Barkhide, roster.MedalUI, roster.Newbie = nil, nil, nil
        fire("SKILL_LINES_CHANGED")
        frame()
        click(pageOf("overview").tab)
        frame()
        alts("prof.alts gone")
    end
    -- no secondary learned: no heading for them
    P.learned[4], P.learned[5] = nil, nil
    fire("SKILL_LINES_CHANGED")
    frame()
    overview("prof.no secondaries")
    tabs("prof.no secondaries")
    P.learned[4], P.learned[5] = 4, 5
    fire("SKILL_LINES_CHANGED")
    frame()
    click(pageOf("overview").tab)
    frame()
    -- the camp's buffs: near the fire, settling in, then Camp Benefits and food, ticking down
    local camp = { name = "Campfire Nearby", id = 90, icon = "fire" }
    table.insert(buffs, camp)
    now = now + 1
    frame()
    overview("prof.camp near")
    camp.name = "Welcoming Campfire"
    now = now + 1
    frame()
    overview("prof.camp welcome")
    camp.name, camp.expires = "Camp Benefits", now + 3600
    table.insert(buffs, { name = "Well Fed", id = 91, icon = "fed", expires = now + 600 })
    now = now + 1
    frame()
    overview("prof.camp benefits")
    now = now + 1200
    frame()
    overview("prof.camp later")
    table.remove(buffs)
    table.remove(buffs)
    -- an object's drawer: its tiers; a known one is made on its tab
    local cook
    for _, tile in ipairs(ov.camp.tiles) do
        if tile.shown and tile.name == "Basic Campfire" then cook = tile end
    end
    click(cook)
    overview("prof.drawer")
    click(cook)
    overview("prof.drawer shut")
    click(cook)
    P.calls = {}
    local made = ov.camp.drawer.rows[1]
    made.scripts.OnClick(made, "LeftButton")
    frame()
    P.Show(185)
    frame()
    print("prof.drawer made", "page=" .. W.Current().key, "chosen=" .. tostring(W.Current().chosen),
        "calls=" .. table.concat(P.calls, ","))
    foot("prof.drawer made")
    -- the kit forgotten: the tile says how to learn it
    local kit = P.recipes[185][2]
    table.remove(P.recipes[185])
    fire("TRADE_SKILL_LIST_UPDATE")
    frame()
    click(pageOf("overview").tab)
    frame()
    overview("prof.kit forgotten")
    table.insert(P.recipes[185], kit)
    P.Show(185)
    frame()
    click(pageOf("overview").tab)
    frame()

    -- 7. First Aid learned: a fifth tab, the others narrower
    P.learned[3] = 3
    fire("SKILL_LINES_CHANGED")
    frame()
    tabs("prof.first aid")
    cards("prof.card")
    -- Mining forgotten: its card says how to learn one, its tab goes
    -- the pillars' scenes: the craft's, none on an unlearned pillar, each
    -- its foot as tall as the pillar; the night behind the rest, its sky
    -- from the first heading under the pillars, its land on Camping's foot
    local function art(tag)
        local o = {}
        for i = 1, 2 do
            local a = ov.cards[i].art
            table.insert(o, tostring(a.shown) .. ":" .. tostring(a.texture) .. string.format(" h=%.1f/%d v0=%.3f",
                a:GetHeight(), ov.cards[i].h, a.coords and a.coords[3] or -1))
        end
        local function at(t)
            local _, _, _, _, y = t:GetPoint(1)
            return string.format("%s@%.1fh%.1f", t.shown and "on" or "off", -y, t:GetHeight())
        end
        local _, _, _, _, campY = ov.camp:GetPoint()
        print(tag, table.concat(o, " | "), "sky=" .. at(ov.sky), "horizon=" .. at(ov.horizon),
            "land=" .. at(ov.land), "foot=" .. (-campY + ov.campH), "secondary@" .. select(5, ov.heads.secondary:GetPoint()),
            "camp art=" .. tostring(ov.camp.art))
    end
    art("prof.pillar art")
    P.learned[2] = nil
    fire("SKILL_LINES_CHANGED")
    frame()
    tabs("prof.no mining")
    cards("prof.card")
    art("prof.pillar art unlearned")
    P.learned[2] = 2
    fire("SKILL_LINES_CHANGED")
    frame()
    -- the Overview art option: each style's scenes and horizon, at once
    for _, style in ipairs({ "painted", "poster", "engraved" }) do
        ns.SetOption("professionsArt", style)
        local hz = ov.horizon.color or {}
        print("prof.art style", style, tostring(ov.cards[1].art.texture), tostring(ov.sky.texture),
            tostring(ov.land.texture), string.format("horizon=%.3f,%.3f,%.3f", hz[1] or -1, hz[2] or -1, hz[3] or -1))
    end

    -- 8. combat: the list waits, Create does nothing, the layer goes
    click(pageOf("craft1").tab)
    P.Show(164)
    frame()
    inCombat = true
    fire("PLAYER_REGEN_DISABLED")
    frame()
    P.calls = {}
    row("Copper Chain Pants")
    rows("prof.combat")
    foot("prof.combat")
    click(smith.create)
    click(smith.createAll)
    click(pageOf("craft2").tab)
    rows("prof.combat mining")
    print("prof.combat calls", table.concat(P.calls, ","))
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    frame()
    print("prof.after combat calls", table.concat(P.calls, ","))
    P.Show(186)
    frame()
    state("prof.after combat")
    rows("prof.mining")
    -- the banner: the profession, its next rank, its skill across
    do
        local b = W.Current().banner
        -- the title, the bar centred under it and the next rank under the
        -- bar; the icon on the rule; the search under the icon
        local function banner(tag)
            local _, _, _, _, sy = W.Current().search:GetPoint(1)
            -- (the harness measures no anchors: the window's width given)
            b.scripts.OnSizeChanged(b, 600)
            print(tag, b.rank.text, string.format("(%.2f,%.2f,%.2f)", unpack(b.rank.textColor)),
                b.bar.text.text, "bar=" .. tostring(b.bar.bar.value) .. "/" .. tostring(b.bar.bar.max)
                .. " w" .. b.bar:GetWidth() .. "@" .. b.bar.points.TOP[4],
                "in panel=" .. tostring(b.parent == W.Current().panel) .. " h" .. W.Current().panel.h,
                "search@" .. -sy)
        end
        banner("prof.banner")
        -- (2026-11-26) its gilded frame: a gold ring two out, a dark gap one
        -- out, both behind the bar
        do
            local function out(t) local p = t.points.TOPLEFT or {} return tostring(p[3]) .. "," .. tostring(p[4]) end
            print("prof.banner frame", "ring=" .. out(b.ring) .. " " .. string.format("%.2f", b.ring.color[1])
                .. " sub" .. tostring(b.ring.sub), "gap=" .. out(b.gap) .. " sub" .. tostring(b.gap.sub),
                "on=" .. tostring(b.ring.points.TOPLEFT[1] == b.bar and b.gap.points.TOPLEFT[1] == b.bar))
        end
        -- at its rank's top: the highest this expansion
        local prof = W.Current().prof
        local was = { prof.rank, prof.max }
        prof.rank, prof.max = 290, 300
        W.Current().Refresh()
        banner("prof.banner artisan")
        -- its rank learned to the cap: train the next now
        prof.rank, prof.max = 75, 75
        W.Current().Refresh()
        banner("prof.banner train")
        prof.rank, prof.max = was[1], was[2]
        W.Current().Refresh()
        b.scripts.OnSizeChanged(b, 240)
        print("prof.banner narrow", "bar w" .. b.bar:GetWidth())
        beside("prof.tip filter", W.Current().margin.byKey.filter)
        beside("prof.tip create", W.Current().create)
        local first
        for _, r in ipairs(W.Current().list.rows) do
            if r.shown and not r.data.header and not first then first = r end
        end
        beside("prof.tip recipe", first)
    end
    -- plated headings: a gap above each, the card's foot under its last
    -- entry; the list scrolls to its last row whatever the rows' heights.
    -- Each row's slice of its card: where it sits in the whole list, and the
    -- parchment's grain down it (v), running on from row to row
    do
        local list = W.Current().list
        local function geometry(tag)
            local o = {}
            for _, r in ipairs(list.rows) do
                if r.shown then
                    local _, _, _, _, y = r:GetPoint()
                    local c = r.card
                    local v = c.paper.coords or { 0, 0, 0, 0 }
                    table.insert(o, string.format("%s@%d h%d%s card%d+%d v%.3f-%.3f", r.label.text, -y, r.h,
                        r.plate.slices[1].shown and " plate" or "", c.top or -1, c.h or -1, v[3], v[4]))
                end
            end
            print(tag, "offset=" .. list.offset, "track=" .. tostring(list.track.shown), table.concat(o, " | "))
        end
        geometry("prof.ornate")
        local tall = list.body.h
        list.body.h = 100
        list:Draw()
        geometry("prof.ornate short")
        list:Scroll(99)
        geometry("prof.ornate end")
        list:Scroll(-99)
        list.body.h = tall
        list:Draw()
    end
    -- Mining's nodes: read one; the search finds them, Have materials hides them
    row("Tin Vein")
    foot("prof.node")
    -- a service at the trainer, read next, is the one row chosen
    MedalUICharDB.trainer = { class = {}, trade = {} }
    MedalUICharDB.trainer.trade.Mining = {
        ["Smelt Iron|"] = { name = "Smelt Iron", level = 1, skill = 125, cost = 500, icon = 17 } }
    fire("TRAINER_UPDATE")
    frame()
    row("Smelt Iron")
    rows("prof.node to trainer")
    MedalUICharDB.trainer = nil
    fire("TRAINER_UPDATE")
    frame()
    row("Tin Vein")
    local mine = W.Current()
    mine.search:SetText("silver")
    mine.search.scripts.OnTextChanged(mine.search)
    frame()
    rows("prof.node search")
    mine.search:SetText("")
    mine.search.scripts.OnTextChanged(mine.search)
    P.makeable = true
    fire("TRADE_SKILL_LIST_UPDATE")
    frame()
    rows("prof.node makeable")
    foot("prof.node makeable")
    P.makeable = false
    fire("TRADE_SKILL_LIST_UPDATE")
    frame()
    -- a node hidden is let go: back, it is not read again
    foot("prof.node back")
    -- a recipe read next is the one read
    row("Tin Vein")
    -- smelting says where it turns yellow, green and grey
    row("Smelt Copper")
    foot("prof.smelt copper")
    -- an open on its way: the game says no profession is open; the tab
    -- chosen again asks nothing (a second open would close it)
    local overviewTab, smeltTab = W.pages[1].tab, W.Current().tab
    P.changing, P.open = true, 0
    P.calls = {}
    click(overviewTab)
    click(smeltTab)
    print("prof.open on its way", "calls=" .. table.concat(P.calls, ","), "page=" .. W.Current().key)
    -- it came, another profession's: the tab chosen meanwhile opens now
    P.changing, P.open = false, 164
    fire("TRADE_SKILL_LIST_UPDATE")
    frame()
    print("prof.open came", "calls=" .. table.concat(P.calls, ","))
    P.Show(186)
    frame()
    -- six reagents share the tree's five rows
    local copper = P.recipes[186][1][5]
    for _, item in ipairs({ 2835, 2880, 2672, 2589, 2840 }) do table.insert(copper, { item, 1 }) end
    fire("BAG_UPDATE_DELAYED")
    frame()
    foot("prof.six reagents")
    for _ = 1, 5 do table.remove(copper) end
    fire("BAG_UPDATE_DELAYED")
    frame()

    -- 9. one window on the right strip: the book closes ours, ours the book
    bookWorld.Toggle("spellbook")
    frame()
    state("prof.book")
    P.Toggle()
    frame()
    state("prof.again")
    w.close.scripts.OnClick(w.close)
    frame()
    state("prof.closed")
    -- reopened on its book (its Overview tab) with Blacksmithing still open
    ProfessionsFrame.BookPage:Show()
    ProfessionsFrame.CraftingPage:Hide()
    P.Toggle()
    frame()
    state("prof.book again")
    -- Blizzard reopens on the profession last open, whatever tab ours was
    -- on: closed on Overview, its key (ToggleProfessionsBook) opens on
    -- Overview; closed on the profession, on it; a profession's spell, on it
    local function reopen(tag, how)
        ToggleProfessionsBook()
        frame()
        how()
        frame()
        print("prof.reopen " .. tag, "page=" .. W.Current().key, "shown=" .. tostring(W.window:IsShown()))
    end
    P.Show(186)
    frame()
    click(W.pages[1].tab)
    frame()
    reopen("left on overview, by its key", ToggleProfessionsBook)
    click(W.ByFrame("ProfessionsFrame") and W.pages[2].tab)
    frame()
    reopen("left on a profession, by its key", ToggleProfessionsBook)
    click(W.pages[1].tab)
    frame()
    reopen("left on overview, by its spell", function() P.Show(186) end)
end
return true
