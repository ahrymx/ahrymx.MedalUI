-- tools/harness/bags.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local events, isSecret, modsDown, ns, pass, secret = H.events, H.isSecret, H.modsDown, H.ns, H.pass, H.secret
if pass.bags then
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local w = _G.MedalUIBags
    -- the window's own parts, and its head's buttons (one joined row)
    -- a button's name: its word, or (an icon in the head) the word its tooltip heads
    local function name(r) return r.data and r.data.label or r.label and r.label.text end
    local function parts()
        local out = {}
        for _, r in ipairs(w.all_) do table.insert(out, r) end
        for _, r in ipairs(w.head and w.head.all_ or {}) do
            if r.kind == "Button" then table.insert(out, r) end
        end
        return out
    end
    print("bags", "window=" .. tostring(w ~= nil), "combined=" .. tostring(ContainerFrameCombinedBags ~= nil),
        "setting=" .. tostring(ns.db.bags))
    if not w then return end
    local W = bagWorld
    -- a slot's place in the body: column, and its top in pixels
    local function at(b)
        local p = b.points.TOPLEFT
        -- (2026-12-04) a slot and its gap, past the axis in the views with one
        local size = ns.slotSize
        local left = ns.db.bagsView == "grid" and 0 or size.axis
        return string.format("%d,%d", (p[3] - left) / (size.slot + size.gap), -p[4])
    end
    local function slot(bag, i) return _G["MedalUIBagsItem" .. bag .. "_" .. i] end
    local function grid(tag)
        print(tag, "shown=" .. tostring(w.shown), string.format("size=%dx%d", w.w, w.h),
            "body=" .. string.format("%dx%d", w.parent and _G.MedalUIBagsBag0.parent.w or 0, _G.MedalUIBagsBag0.parent.h))
        for _, bag in ipairs({ 0, 1, 2, 3, 4, 5 }) do
            local first, last, n, items = nil, nil, 0, {}
            for i = 1, 20 do
                local b = slot(bag, i)
                if b and b.shown then
                    n = n + 1
                    first, last = first or at(b), at(b)
                    if b.hasItem then
                        table.insert(items, string.format("%d@%s q=%s n=%s%s%s%s%s%s", i, at(b), tostring(b.quality),
                            tostring(b.count), b.newGlow and " new" or "", b.quest and " quest" or "",
                            b.junk and " junk" or "", b.desat and " locked" or "", b.matches == false and " dim" or "")
                            .. (b.lock.shown and " padlock" or ""))
                    end
                    if b.itemLevel.text and b.itemLevel.text ~= "" then
                        items[#items] = items[#items] .. " ilvl=" .. b.itemLevel.text
                            .. string.format("(%.2f)", b.itemLevel.textColor and b.itemLevel.textColor[1] or -1)
                    end
                    if b.spare.text and b.spare.text ~= "" then
                        table.insert(items, string.format("%d@%s free=%s", i, at(b), tostring(b.spare.text)))
                    end
                end
            end
            print("  bag" .. bag, "slots=" .. n, "first=" .. tostring(first), "last=" .. tostring(last),
                "id=" .. tostring(_G["MedalUIBagsBag" .. bag] and _G["MedalUIBagsBag" .. bag]:GetID()),
                table.concat(items, "; "))
        end
        -- (2026-12-04) each heading a plate: its name, where, its count
        local heads = {}
        for _, r in ipairs(_G.MedalUIBagsBag0.parent.all_) do
            if r.stripe and r.shown then
                -- (2026-12-04, round 4) its mark on the axis: its glyph (a bag's icon), its rows' height
                table.insert(heads, r.label.text .. "@" .. -r.points.TOPLEFT[4]
                    .. (r.box.shown and "(" .. tostring(r.count.text) .. ")" or "")
                    .. "[" .. tostring(r.glyph.texture):match("[^\\]+$") .. " h=" .. tostring(r.h) .. "]")
            end
        end
        if #heads > 0 then print("  headings", table.concat(heads, ", ")) end
    end
    local function chrome(tag)
        local labels = {}
        for _, r in ipairs(parts()) do
            if r.kind == "Button" and r.label then table.insert(labels, name(r) .. (r.data and r.data.icon and "(" .. r.data.icon .. ")" or "")) end
        end
        -- (2026-12-04) the foot plate's: the coins shown, each kind's free slots
        local texts = {}
        for _, c in ipairs(w.money) do if c.shown then table.insert(texts, c.text.text) end end
        for _, f in ipairs(w.free) do
            if f.shown then
                table.insert(texts, f.label.text .. " " .. f.count.text .. " bar=" .. tostring(f.bar.value) .. "/" .. tostring(f.bar.max))
            end
        end
        print(tag, "buttons=" .. table.concat(labels, "|"), "texts=" .. table.concat(texts, "|"))
    end
    -- (2026-12-04, polished) the foot plate laid to fit: its mode, where the
    -- coins end and the bars start along the plate, and that they stay apart
    local function foot(tag)
        local plate = w.w - 18
        local coins, bars = 0, plate
        for _, c in ipairs(w.money) do
            if c.shown then coins = math.max(coins, c.points.LEFT[3] + c.w) end
        end
        for _, f in ipairs(w.free) do
            if f.shown then bars = math.min(bars, plate + f.points.RIGHT[3] - f.w) end
        end
        local kinds = {}
        for _, f in ipairs(w.free) do
            if f.shown then
                table.insert(kinds, (f.glyph.shown and "glyph:" .. tostring(f.glyph.texture):match("[^\\]+$") or f.label.text)
                    .. " bar=" .. f.bar.w)
            end
        end
        print(tag, "mode=" .. tostring(w.money.mode), string.format("plate=%d coins end=%d bars start=%d", plate, coins, bars),
            "apart=" .. tostring(bars - coins >= 10), table.concat(kinds, " "))
    end
    local function blizz(tag)
        local parents, open = {}, {}
        for _, f in ipairs(ns.bags.blizzard) do
            if f.parent ~= ns.hidden then table.insert(parents, f.name) end
            if f.shown then table.insert(open, f.name) end
        end
        print(tag, "kept=" .. #ns.bags.blizzard, "not hidden=" .. (#parents > 0 and table.concat(parents, ",") or "none"),
            "open=" .. (#open > 0 and table.concat(open, ",") or "none"), "window=" .. tostring(w.shown))
    end

    -- 1. at login: Blizzard's frames out of sight, the window closed
    blizz("bags.login")
    print("bags.strata", w.strata, "parent=" .. tostring(w.parent == UIParent), "search=" .. tostring(_G.MedalUIBagsSearch ~= nil))
    -- not dragged: over the side panel, or over its tab row while it is
    -- closed to it (a click on the lit tab)
    ;(function()
        local side = ns.side
        if not (side and side.panel) then return print("bags.over the side", "no panel") end
        local saved = ns.db.bagsPoint
        ns.db.bagsPoint = nil
        local function over(tag)
            w.scripts.OnShow(w)
            local point, to, rel, x, y = w:GetPoint(1)
            print("bags.over the side " .. tag, point, to == side.panel and "panel" or to == side.well and "corner"
                or tostring(to and to:GetName()), rel, x, y)
        end
        local lit
        for _, v in ipairs(side.views) do if v.available and v.key == ns.db.sideTab then lit = v end end
        over("open")
        lit.tab.scripts.OnClick(lit.tab)
        over("closed")
        lit.tab.scripts.OnClick(lit.tab)
        over("opened again")
        ns.db.bagsPoint = saved
        w.scripts.OnShow(w)
    end)()

    -- the slots are made at login, before any open (one made in combat
    -- would use items tainted until /reload)
    local function made(tag)
        local n, fought = 0, 0
        for bag = 0, 5 do
            for i = 1, 20 do
                local b = slot(bag, i)
                if b then
                    n = n + 1
                    if b.bornInCombat then fought = fought + 1 end
                end
            end
        end
        print(tag, "made=" .. n, "in combat=" .. fought)
    end
    made("bags.made at login")

    -- 2. Blizzard opens the bags (the B key): the window follows
    W.reads = 0
    OpenAllBags()
    blizz("bags.open")
    print("bags.reads on open", W.reads)
    grid("bags.grid")
    chrome("bags.chrome")
    -- a click is Blizzard's: the template alone, and nothing its OnClick reads
    -- (GetBagID, bagID) written by us, or UseContainerItem is blocked as tainted
    do
        local b = slot(0, 1)
        local ours, hooked = {}, {}
        for _, key in ipairs({ "OnClick", "PreClick", "PostClick" }) do
            if b.scripts[key] and not (b.hooked and b.hooked[key]) then table.insert(ours, key) end
            if b.hooked and b.hooked[key] then table.insert(hooked, key) end
        end
        for _, key in ipairs({ "GetBagID", "bagID", "GetSlotAndBagID" }) do
            if rawget(b, key) ~= nil then table.insert(ours, key) end
        end
        print("bags.item click", "template=" .. tostring(b.template), "ours=" .. (#ours > 0 and table.concat(ours, ",") or "none"),
            "hooked after it=" .. (#hooked > 0 and table.concat(hooked, ",") or "none"))
    end
    print("bags.anchor", tostring(w.points.BOTTOMRIGHT and w.points.BOTTOMRIGHT[1].name),
        tostring(w.points.BOTTOMRIGHT and w.points.BOTTOMRIGHT[2]))

    -- 3. Blizzard moves its frame for a full-screen panel: it goes back
    ContainerFrameCombinedBags:SetParent(UIParent)
    blizz("bags.reparented")

    -- 4. events while open: one refresh, at the next frame
    W.reads = 0
    W.put(1, 2, 108, 3)
    fire("BAG_UPDATE_DELAYED")
    print("bags.reads before the frame", W.reads)
    w.scripts.OnUpdate(w, 0.02)
    print("bags.reads after the frame", W.reads)
    w.scripts.OnUpdate(w, 0.02)
    print("bags.reads next frame", W.reads)
    grid("bags.picked up")
    -- an item picked up is locked: the client says so with its own event
    W.items["3:2"].isLocked = true
    fire("ITEM_LOCK_CHANGED", 3, 2)
    w.scripts.OnUpdate(w, 0.02)
    print("bags.lock", "3:2 desaturated=" .. tostring(_G.MedalUIBagsItem3_2.desat))
    W.items["3:2"].isLocked = false

    -- 4b. Alt+click locks an item from the vendor and from destroying: a
    -- padlock in the slot's bottom left, on every one of that item
    do
        local stone, ore = slot(0, 1), slot(3, 2)
        local lock = stone.lock
        local p = lock.points.BOTTOMLEFT
        print("bags.padlock", string.format("size=%dx%d", lock.w, lock.h),
            string.format("at=%s %d,%d", tostring(p[2]), p[3] or 0, p[4] or 0),
            "above=" .. tostring((lock.level or 0) - (stone.level or 0)), "shown=" .. tostring(lock.shown))
        for _, blend in ipairs({ "BLEND", "ADD" }) do
            local t = lock[blend]
            print("  padlock " .. blend, "atlas=" .. tostring(t.atlas), "grey=" .. tostring(t.desaturated),
                string.format("tint=%.2f,%.2f,%.2f", unpack(t.vertex or { 1, 1, 1 })), "blend=" .. tostring(t.blend))
        end
        local function db() return MedalUICharDB and MedalUICharDB.lockedItems or {} end
        local function marks(tag)
            local on = {}
            for bag = 0, 5 do
                for i = 1, 20 do
                    local b = slot(bag, i)
                    if b and b.lock.shown then table.insert(on, bag .. ":" .. i) end
                end
            end
            local ids = {}
            for id in pairs(db()) do table.insert(ids, id) end
            table.sort(ids)
            print(tag, "padlocks=" .. (#on > 0 and table.concat(on, ",") or "none"),
                "stored=" .. (#ids > 0 and table.concat(ids, ",") or "none"))
        end
        stone.scripts.OnClick(stone, "LeftButton")
        marks("bags.lock plain click")
        -- (2026-12-06, the user's) Alt+right-click locks; Alt+click looks
        -- the item up in F1 Forever (its key's button), and locks nothing
        modsDown.ALT = true
        stone.scripts.OnClick(stone, "LeftButton")
        marks("bags.lock alt-left, no F1 Forever")
        do
            local was, looked = C_AddOns.IsAddOnLoaded, 0
            C_AddOns.IsAddOnLoaded = function(n) return n == "F1Forever" or (was and was(n)) end
            _G.ForeverDBHelpButton = { Click = function() looked = looked + 1 end }
            stone.scripts.OnClick(stone, "LeftButton")
            print("bags.f1 alt-left", "looked up=" .. looked)
            _G.ForeverDBHelpButton, C_AddOns.IsAddOnLoaded = nil, was
        end
        stone.scripts.OnClick(stone, "RightButton")
        marks("bags.lock alt")
        ore.scripts.OnClick(ore, "RightButton")
        marks("bags.lock alt right, ore")
        -- with Shift or Ctrl too, or an item held: not a lock
        modsDown.SHIFT = true
        ore.scripts.OnClick(ore, "RightButton")
        modsDown.SHIFT, modsDown.CTRL = nil, true
        ore.scripts.OnClick(ore, "RightButton")
        modsDown.CTRL = nil
        local held = CursorHasItem
        CursorHasItem = function() return true end
        ore.scripts.OnClick(ore, "RightButton")
        CursorHasItem = held
        marks("bags.lock alt with more, or held")
        -- an empty slot: nothing to lock
        slot(0, 4).scripts.OnClick(slot(0, 4), "RightButton")
        marks("bags.lock empty slot")
        modsDown.ALT = nil
        -- the lock follows the item: ore put in another bag wears it there
        W.put(4, 3, 105, 2)
        fire("BAG_UPDATE_DELAYED")
        w.scripts.OnUpdate(w, 0.02)
        marks("bags.lock follows the item")
        -- destroying a locked item: put back, and said why; an unlocked one is left to the game
        local info, clear = GetCursorInfo, ClearCursor
        local put = 0
        ClearCursor = function() put = put + 1 end
        GetCursorInfo = function() return "item", 107 end
        W.said = {}
        local errors = UIErrorsFrame
        UIErrorsFrame = { AddMessage = function(_, m) table.insert(W.said, m) end }
        fire("DELETE_ITEM_CONFIRM", "Hearthstone", 1, 0, 0)
        GetCursorInfo = function() return "item", 103 end
        fire("DELETE_ITEM_CONFIRM", "Healing Potion", 1, 0, 0)
        GetCursorInfo = function() return "spell", 107 end
        fire("DELETE_ITEM_CONFIRM", "x", 1, 0, 0)
        print("bags.destroy locked", "put back=" .. put, "said=" .. table.concat(W.said, " / "))
        UIErrorsFrame = errors
        GetCursorInfo, ClearCursor = info, clear
        -- Alt+right-click again: unlocked
        modsDown.ALT = true
        stone.scripts.OnClick(stone, "RightButton")
        slot(4, 3).scripts.OnClick(slot(4, 3), "RightButton")
        modsDown.ALT = nil
        marks("bags.unlocked")

        -- the tooltip: "Locked" under a locked item's, in the padlock's blue
        local function tip(tag, id)
            local lines = {}
            local t = { AddLine = function(_, text, r, g, b)
                table.insert(lines, string.format("%s(%.2f,%.2f,%.2f)", text, r, g, b))
            end }
            for _, post in ipairs(W.posts) do
                if post.kind == Enum.TooltipDataType.Item then post.fn(t, { id = id }) end
            end
            print(tag, "lines=" .. (#lines > 0 and table.concat(lines, " / ") or "none"),
                "shared=" .. tostring(MedalUI_LockedLine))
        end
        ns.locks.Toggle(107)
        tip("bags.tip locked", 107)
        tip("bags.tip not locked", 103)
        -- a secret id is never a key: the game refuses one
        setmetatable(MedalUICharDB.lockedItems, { __index = function(_, k)
            if isSecret(k) then error("a secret value as a table key") end
        end })
        tip("bags.tip secret", secret())
        setmetatable(MedalUICharDB.lockedItems, nil)
        tip("bags.tip no id", nil)

        -- at a vendor: a guard over each locked slot takes its clicks, so the
        -- template's right click (a sale) never runs
        local function guards(tag)
            local on = {}
            for bag = 0, 5 do
                for i = 1, 20 do
                    local b = slot(bag, i)
                    if b and b.guard.shown then table.insert(on, bag .. ":" .. i) end
                end
            end
            print(tag, "guards=" .. (#on > 0 and table.concat(on, ",") or "none"))
        end
        guards("bags.guard before a vendor")
        fire("MERCHANT_SHOW")
        guards("bags.guard at a vendor")
        harnessBeside("bags guard tips", MedalUIBags)
        local g = stone.guard
        print("bags.guard", "covers=" .. tostring(g.all == stone),
            "above padlock=" .. tostring((g.level or 0) > (stone.lock.level or 0)),
            "clicks=" .. tostring(g.clicks and table.concat(g.clicks, ",")),
            "drag=" .. tostring(g.drag and table.concat(g.drag, ",")))
        local errors = UIErrorsFrame
        W.said = {}
        UIErrorsFrame = { AddMessage = function(_, m) table.insert(W.said, m) end }
        local modified, inserted = IsModifiedClick, {}
        local chat, insert = ChatEdit_GetActiveWindow, ChatEdit_InsertLink
        ChatEdit_GetActiveWindow = function() return true end
        ChatEdit_InsertLink = function(l) table.insert(inserted, l) end
        W.picked = {}
        g.scripts.OnClick(g, "RightButton")
        g.scripts.OnClick(g, "LeftButton")
        g.scripts.OnDragStart(g, "LeftButton")
        g.scripts.OnReceiveDrag(g)
        IsModifiedClick = function(action) return action == "CHATLINK" end
        g.scripts.OnClick(g, "LeftButton")
        IsModifiedClick = modified
        g.scripts.OnEnter(g)
        print("bags.guard clicks", "said=" .. table.concat(W.said, " / "), "picked=" .. table.concat(W.picked, ","),
            "linked=" .. table.concat(inserted, ","), "tip=" .. tostring(GameTooltip.item))
        g.scripts.OnLeave(g)
        -- (2026-11-22) the guard's item: Shift links it, Ctrl tries it on,
        -- a plain click picks it up
        harnessItemClicks("bags guard", function(b) g.scripts.OnClick(g, b) end,
            function() return "picked " .. #W.picked end)
        -- no chat box open (2026-11-16): the guard's Shift-click opens the
        -- chat with its link; a slot's, for a single item, does too, and a
        -- stack's keeps the game's split (nothing opened)
        ;(function()
            local opened, open, util = {}, ChatFrame_OpenChat, ChatFrameUtil
            ChatEdit_GetActiveWindow = function() return nil end
            ChatEdit_InsertLink = function() return false end
            ChatFrameUtil = nil
            ChatFrame_OpenChat = function(l) table.insert(opened, tostring(l)) end
            IsModifiedClick = function(action) return action == "CHATLINK" end
            g.scripts.OnClick(g, "LeftButton")
            local one, stack = _G.MedalUIBagsItem0_1, _G.MedalUIBagsItem0_2
            one.scripts.OnClick(one, "LeftButton")
            stack.scripts.OnClick(stack, "LeftButton")
            one.scripts.OnClick(one, "RightButton")
            IsModifiedClick = modified
            print("bags.link no chat open", "opened=" .. table.concat(opened, ","),
                "single=" .. tostring(W.items["0:1"] and W.items["0:1"].hyperlink),
                "stack=" .. tostring(W.items["0:2"] and W.items["0:2"].stackCount))
            ChatFrame_OpenChat, ChatFrameUtil = open, util
        end)()
        ChatEdit_GetActiveWindow, ChatEdit_InsertLink = chat, insert
        UIErrorsFrame = errors
        -- a lock made at the vendor is guarded at once; Alt+right-click on the guard unlocks
        modsDown.ALT = true
        ore.scripts.OnClick(ore, "RightButton")
        guards("bags.guard locked at the vendor")
        W.picked = {}
        ore.guard.scripts.OnClick(ore.guard, "RightButton")
        modsDown.ALT = nil
        guards("bags.guard unlocked at the vendor")
        print("bags.guard alt picks up", #W.picked > 0 and table.concat(W.picked, ",") or "nothing")
        fire("MERCHANT_CLOSED")
        guards("bags.guard vendor gone")
        ns.locks.Toggle(107)
        W.items["4:3"] = nil
        fire("BAG_UPDATE_DELAYED")
        w.scripts.OnUpdate(w, 0.02)
    end

    -- 5. the groups
    page.settings.bagsView:Set("groups")
    grid("bags.groups")
    -- (2026-11-24, the user's) the pointer passes over the new glaive: the
    -- game's slot clears its mark (ContainerFrameItemButtonMixin:OnEnter),
    -- and it stays in New until the bags close
    W.new["0:3"] = nil
    fire("BAG_UPDATE_DELAYED")
    w.scripts.OnUpdate(w, 0.02)
    grid("bags.groups, new one hovered")
    -- a different item put in that slot is not held
    local glaive = W.items["0:3"]
    W.put(0, 3, 103, 2)
    fire("BAG_UPDATE_DELAYED")
    w.scripts.OnUpdate(w, 0.02)
    grid("bags.groups, slot refilled")
    W.items["0:3"] = glaive
    fire("BAG_UPDATE_DELAYED")
    w.scripts.OnUpdate(w, 0.02)
    chrome("bags.groups chrome")
    -- the window's own button goes back, through the page
    for _, r in ipairs(parts()) do
        if r.kind == "Button" and r.label and name(r) == "Grid" then r.scripts.OnClick(r) end
    end
    print("bags.view button", ns.db.bagsView, "window shows=" .. optionShows("bagsView"))
    for _, r in ipairs(parts()) do
        if r.kind == "Button" and r.label and name(r) == "Groups" then
            local lines, add = {}, GameTooltip.AddLine
            GameTooltip.AddLine = function(_, t) table.insert(lines, t) end
            r.scripts.OnEnter(r)
            GameTooltip.AddLine = add
            print("bags.view tip", tostring(GameTooltip.text) .. " / " .. table.concat(lines, " / "))
        end
    end

    -- the bags, each under its name; the empty bag slot (bag 2) left out.
    -- The choice is the saved table's, so a reload keeps it
    for _, r in ipairs(parts()) do
        if r.kind == "Button" and r.mark and name(r) == "Bags" then r.scripts.OnClick(r) end
    end
    print("bags.view bags", ns.db.bagsView, "saved=" .. tostring(MedalUIDB.global.bagsView),
        "window shows=" .. optionShows("bagsView"))
    grid("bags.by bag")
    do
        local lit = {}
        for _, r in ipairs(parts()) do
            if r.kind == "Button" and r.mark then
                local c = r.label.textColor or {}
                table.insert(lit, string.format("%s=%s/g%.2f/a%.1f", name(r), tostring(r.mark.shown), c[2] or -1,
                    r.icon and r.icon.shown and (r.icon.alpha or 1) or -1))
            end
        end
        print("bags.view lit", table.concat(lit, " "))
    end
    page.settings.bagsView:Set("grid")
    print("bags.view grid", "saved=" .. tostring(MedalUIDB.global.bagsView))

    -- 6. the search, the client's: what does not match is dimmed
    local box = _G.MedalUIBagsSearch
    box.text = "potion"
    box.scripts.OnTextChanged(box)
    fire("INVENTORY_SEARCH_UPDATE")
    w.scripts.OnUpdate(w, 0.02)
    print("bags.search", tostring(W.search))
    grid("bags.searched")
    box.text = ""
    box.scripts.OnTextChanged(box)
    fire("INVENTORY_SEARCH_UPDATE")
    w.scripts.OnUpdate(w, 0.02)
    -- (2026-12-04) the bags closed with a search in the box: it is cleared
    -- with the client's, so they open unfiltered
    box.text = "potion"
    box.scripts.OnTextChanged(box)
    CloseAllBags()
    print("bags.search cleared on close", "box=" .. string.format("%q", tostring(box:GetText())),
        "client=" .. string.format("%q", tostring(W.search)))
    OpenAllBags()
    w.scripts.OnUpdate(w, 0.02)

    -- 7. sort
    for _, r in ipairs(parts()) do
        if r.kind == "Button" and r.label and name(r) == "Sort" then r.scripts.OnClick(r) end
    end
    print("bags.sort", W.sorted)

    -- (2026-12-04, the user's) fading: off the window, it fades to its
    -- faded opacity; over it, whole; 100% never fades; it opens whole
    do
        local was = mouseOver
        mouseOver = false
        ns.SetOption("bagsFadedAlpha", 0.4)
        local off = w:GetAlpha()
        mouseOver = w
        w.Fade(true)
        local over = w:GetAlpha()
        mouseOver = false
        w.scripts.OnUpdate(w, 0.15)
        local goal = w.fader.goal
        CloseAllBags()
        OpenAllBags()
        local opened = w:GetAlpha()
        ns.SetOption("bagsFadedAlpha", 1)
        print("bags.fade", string.format("off=%.2f over=%.2f leaving goal=%.2f opened=%.2f at 100%%=%.2f", off, over,
            goal, opened, w:GetAlpha()))
        mouseOver = was
    end

    -- 8. options: eight across, no item levels
    foot("bags.foot ten across")
    ns.SetOption("bagsColumns", 8)
    page.settings.bagsItemLevel:Set(false)
    grid("bags.eight across")
    foot("bags.foot eight across")
    do  -- a fortune: six figures of gold at eight across
        local get = GetMoney
        GetMoney = function() return 123456 * 10000 + 45 * 100 + 67 end
        w.scripts.OnShow(w)
        foot("bags.foot eight across, rich")
        GetMoney = get
        w.scripts.OnShow(w)
    end
    ns.SetOption("bagsColumns", 10)
    page.settings.bagsItemLevel:Set(true)

    -- 9. bag 1 swapped for a bag of 6: its other slots go
    W.sizes[1] = 6
    W.items["1:2"] = nil
    fire("BAG_CONTAINER_UPDATE")
    w.scripts.OnUpdate(w, 0.02)
    grid("bags.smaller bag")

    -- 9b. a bigger bag in a fight: its new slots wait for the fight's end
    -- rather than be made in it
    W.sizes[1] = 20
    inCombat = true
    fire("BAG_CONTAINER_UPDATE")
    w.scripts.OnUpdate(w, 0.02)
    grid("bags.bigger bag in combat")
    made("bags.bigger bag in combat")
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    w.scripts.OnUpdate(w, 0.02)
    grid("bags.bigger bag after combat")
    made("bags.bigger bag after combat")
    -- and with the bags closed when the fight ends: made then, ready for
    -- an open in the next fight
    W.sizes[3] = 20
    inCombat = true
    fire("BAG_CONTAINER_UPDATE")
    CloseAllBags()
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    made("bags.bigger bag, closed, after combat")
    OpenAllBags()
    W.sizes[3] = 10
    W.sizes[1] = 6
    fire("BAG_CONTAINER_UPDATE")
    w.scripts.OnUpdate(w, 0.02)

    -- 10. closed with the window's button: Blizzard's close, the new items seen
    for _, r in ipairs(parts()) do
        if r.kind == "Button" and r.label and name(r) == "Close" then r.scripts.OnClick(r) end
    end
    blizz("bags.closed")
    print("bags.seen", table.concat(W.removed, ","), "still new=" .. tostring(W.new["0:3"]))

    -- 11. events while closed: no reads until it opens again
    W.reads = 0
    fire("BAG_UPDATE_DELAYED")
    w.scripts.OnUpdate(w, 0.02)
    print("bags.reads while closed", W.reads)

    -- the groups again: nothing is new now, so New has no heading
    page.settings.bagsView:Set("groups")
    OpenAllBags()
    grid("bags.groups, nothing new")
    CloseAllBags()
    page.settings.bagsView:Set("grid")

    -- 12. one bag of Blizzard's opened alone (the bag button), then Esc
    ContainerFrame3:Show()
    blizz("bags.one bag")
    CloseAllBags()
    blizz("bags.esc")

    -- 13. dragged: where it was left, after a reload too
    w.points = { TOPLEFT = { UIParent, "TOPLEFT", 300, -200 } }
    function w:GetPoint() return "TOPLEFT", UIParent, "TOPLEFT", 300, -200 end
    function w:StopMovingOrSizing() self.moving = false end
    w.scripts.OnDragStop(w)
    print("bags.dragged", ns.db.bagsPoint and table.concat(ns.db.bagsPoint, ","))
    ToggleAllBags()
    print("bags.reopened", tostring(w.points.TOPLEFT and w.points.TOPLEFT[3]), tostring(w.points.TOPLEFT and w.points.TOPLEFT[4]),
        "bottomright=" .. tostring(w.points.BOTTOMRIGHT ~= nil))
    ToggleAllBags()

    -- 14. the page and the slash command
    ns.BuildOptions()
    for _, c in ipairs(ns.optionPages.windows.controls) do
      -- the bags' card: its switch, then its rows
      local sec = c:GetParent()
      if sec and sec.group and sec.group.id == "bags" then
        local spec, choices = c.spec, {}
        for _, o in ipairs(spec.choices or {}) do table.insert(choices, tostring(o[1]) .. "=" .. o[2]) end
        local hit = spec.kind == "choice" and c.button or c.less or c.box or c
        print("bags.page", spec.kind, spec.label, "default=" .. tostring(ns.OptionBase(spec.key)),
            hit:IsEnabled() and "live" or "grey", table.concat(choices, "; "))
      end
    end
    SlashCmdList.MDLUI("bags")
    print("/mdlui bags opens", tostring(page.opened))
    -- (2026-12-04, the user's: the opacity slider stuck to the pointer) a
    -- press and release on its track, with the bags open: not dragging after
    do
        local slider
        for _, c in ipairs(ns.optionPages.windows.controls) do
            if c.spec and c.spec.key == "bagsFadedAlpha" then slider = c end
        end
        OpenAllBags()
        local t = slider.track
        local enabledBefore = t.mouse
        t.scripts.OnMouseDown(t, "LeftButton")
        local mid = { dragging = t.dragging, shown = t:IsVisible(), mouse = t.mouse, alpha = slider:GetAlpha() }
        t.scripts.OnUpdate(t, 0.02)
        t.scripts.OnMouseUp(t, "LeftButton")
        local released = t.dragging
        -- held, it drags frame after frame (2026-12-04: a check of the
        -- button ended it at once); a release the track never hears, the
        -- game's GLOBAL_MOUSE_UP, ends it
        t.scripts.OnMouseDown(t, "LeftButton")
        for _ = 1, 5 do t.scripts.OnUpdate(t, 0.02) end
        local held = t.dragging
        t.scripts.OnEvent(t, "GLOBAL_MOUSE_UP")
        local up = t.dragging
        t.scripts.OnMouseDown(t, "LeftButton")
        t:Hide()
        local hidden = t.dragging
        t:Show()
        -- (2026-12-04, the user's: dragged among a search's finds, it would
        -- not move) a value set there lays the finds again, the sections
        -- left lent: the section held is never sent home and lent again
        -- (hidden and shown: the game dropped the press)
        do
            ns.SearchOptions("Faded opacity")
            local sec = slider:GetParent()
            local lentTo, moves = sec:GetParent(), 0
            local real = sec.SetParent
            sec.SetParent = function(...) moves = moves + 1 return real(...) end
            ns.SetOption("bagsFadedAlpha", 1)
            t.scripts.OnMouseDown(t, "LeftButton")
            ns.SetOption("bagsFadedAlpha", 0.5)
            t.scripts.OnUpdate(t, 0.02)
            local dragging = t.dragging
            t.scripts.OnMouseUp(t, "LeftButton")
            sec.SetParent = real
            print("bags.slider in a search", "moved home and back=" .. moves, "still lent=" .. tostring(sec:GetParent() == lentTo),
                "dragging=" .. tostring(dragging), "shown=" .. tostring(t:IsVisible()))
            ns.SearchOptions("")
            ns.SetOption("bagsFadedAlpha", 1)
        end
        print("bags.slider press", "before mouse=" .. tostring(enabledBefore), "mid dragging=" .. tostring(mid.dragging)
            .. " visible=" .. tostring(mid.shown) .. " mouse=" .. tostring(mid.mouse),
            "after release=" .. tostring(released), "held 5 frames=" .. tostring(held),
            "unheard release=" .. tostring(up), "hidden=" .. tostring(hidden))
        ns.SetOption("bagsFadedAlpha", 1)
        CloseAllBags()
    end

    -- 15. the head's rule: under the buttons, over the slots
    OpenAllBags()
    local rule, closeTop = w.rule, nil
    print("bags.rule", "y=" .. -rule.points.TOPLEFT[4], "inset=" .. rule.points.TOPLEFT[3] .. "," .. rule.points.TOPRIGHT[3],
        "h=" .. rule.h, "slots from=" .. -_G.MedalUIBagsBag0.parent.points.TOPLEFT[4])
    -- the head's row: in the corner, from the top border to the rule; its
    -- buttons joined (left+width), dividers between the groups
    do
        local h, t = w.head, {}
        -- (2026-12-04) each in its socket, KEY + 7 apart
        for _, b in ipairs(h.buttons) do
            if b.shown then table.insert(t, b.data.label .. "@" .. b.points.LEFT[3] .. "+" .. b.w) end
        end
        print("bags.head", "at=" .. tostring(h.points.TOPRIGHT and h.points.TOPRIGHT[3] .. "," .. h.points.TOPRIGHT[4]),
            "size=" .. h.w .. "x" .. h.h, table.concat(t, " "),
            "search right=" .. tostring(_G.MedalUIBagsSearch.points.RIGHT[1] == h and "head" or "?"))
    end

    -- (2026-12-04, the user's) a step at the right too, under the head's
    -- keys: the step's art mirrored, its run stretched, its slant's end as
    -- drawn; the gold line from slant to slant; its ledge the Characters
    -- shortcut, opening the alts window on its Characters tab
    do
        local band, ch = w.band, w.characters
        local r = band.stepR
        local function p(t, i)
            local a1, rel, a2, x, y = t:GetPoint(i or 1)
            return tostring(a1) .. ">" .. (rel == w and "window" or rel == r.run and "run" or tostring(rel)) .. ":"
                .. tostring(a2) .. " " .. tostring(x) .. "," .. tostring(y)
        end
        print("bags.right step", "width=" .. tostring(band.right), "run=" .. p(r.run) .. " " .. r.run.w .. "x" .. r.run.h
            .. " coords=" .. table.concat(r.run.coords or {}, ","), "tail=" .. p(r.tail) .. " " .. r.tail.w .. "x" .. r.tail.h
            .. " coords=" .. table.concat(r.tail.coords or {}, ","),
            "hair=" .. p(band.hair, 1) .. " / " .. p(band.hair, 2))
        ch.scripts.OnEnter(ch)
        local tip = tostring(GameTooltip.text)
        ch.scripts.OnLeave(ch)
        ch.scripts.OnClick(ch, "LeftButton")
        local alt = _G.MedalUIAlt
        print("bags.characters", "at=" .. p(ch) .. " " .. string.format("%.1fx%d", ch.w, ch.h),
            "label=" .. tostring(ch.label.text), "tip=" .. tip,
            "opens=" .. tostring(alt and alt:IsShown()) .. " on " .. tostring(ns.professions.altWindow
                and ns.professions.altWindow.Current() and ns.professions.altWindow.Current().key))
        if alt then alt:Hide() end
    end

    -- 16. the drawer: Bags opens it above the window, growing to the right
    local title = w.title
    local function glyph() return string.format("%.2f,%.2f,%.2f", unpack(title.medal.glyph.vertex or { 0, 0, 0 })) end
    local glyphRest = glyph()
    title.scripts.OnEnter(title)
    print("bags.title tip", tostring(GameTooltip.text))
    -- the medallion's glyph brightens on mouseover (its glow is gone: a
    -- border highlight everywhere instead), and dims again after
    do
        local lit = glyph()
        title.scripts.OnLeave(title)
        print("bags.medal hover", "rest=" .. glyphRest, "hover=" .. lit, "left=" .. glyph(),
            "glow=" .. tostring(title.glow ~= nil))
        title.scripts.OnEnter(title)
    end
    title.scripts.OnClick(title)
    local d = _G.MedalUIBagsDrawer
    local function drawerState(tag)
        local order = {}
        for _, n in ipairs({ "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot",
            "CharacterReagentBag0Slot", "KeyRingButton" }) do
            local b = _G[n]
            local p = b.points.TOPLEFT
            table.insert(order, string.format("%s@%s,%dx%d%s", n:gsub("Character", ""):gsub("Slot", ""),
                p and p[3] or "-", b.w, b.h, b.parent == d.inner and "" or " NOT IN DRAWER"))
        end
        print(tag, "shown=" .. tostring(d.shown), "width=" .. string.format("%.0f", d.w), "full=" .. tostring(d.full),
            "anchor=" .. tostring(d.points.BOTTOMLEFT and d.points.BOTTOMLEFT[2]), table.concat(order, " "))
    end
    drawerState("bags.drawer opened")
    d.scripts.OnUpdate(d, 0.05)
    drawerState("bags.drawer growing")
    d.scripts.OnUpdate(d, 0.5)
    drawerState("bags.drawer grown")
    print("bags.drawer styled", "edge=" .. tostring(CharacterBag0Slot.medalui ~= nil),
        "ring styled=" .. tostring(KeyRingButton.medalui ~= nil))
    -- Blizzard re-sets the ring's art for its own button: fitted again
    KeyRingButton:GetNormalTexture():ClearAllPoints()
    KeyRingButton:UpdateTextures()
    print("bags.ring art", "fitted=" .. tostring(KeyRingButton:GetNormalTexture().all == KeyRingButton))
    -- and a bag slot's: its frame hidden again
    CharacterBag0Slot:GetNormalTexture():SetAlpha(1)
    CharacterBag0Slot:UpdateTextures()
    print("bags.slot art", "normal alpha=" .. tostring(CharacterBag0Slot:GetNormalTexture():GetAlpha()))
    -- Blizzard's bag bar collapsing would hide them
    CharacterBag2Slot:SetBarExpanded(false)
    print("bags.collapsed", "bag 2 shown=" .. tostring(CharacterBag2Slot.shown))
    -- Blizzard's bag bar places its buttons again: they come back
    BagsBar.layoutAtLoad()
    drawerState("bags.drawer after BagsBar")
    title.scripts.OnEnter(title)
    print("bags.title tip open", tostring(GameTooltip.text))
    title.scripts.OnClick(title)
    drawerState("bags.drawer closed")
    title.scripts.OnEnter(title)
    print("bags.title tip closed", tostring(GameTooltip.text))
    title.scripts.OnClick(title)
    CloseAllBags()
    drawerState("bags.drawer with the window closed")

    -- 16b. the key ring (Forever's): pressed, its keys shown on rows of their
    -- own, as many slots as Blizzard's ring shows; pressed again, hidden. Its
    -- slots made ahead, shown or not; a key on the cursor goes in instead.
    ;(function()
        KEYRING_CONTAINER = -2
        W.sizes[-2] = 32
        W.ITEMS[112] = { "Skeleton Key", 13, 1 }
        W.put(-2, 1, 112); W.put(-2, 2, 112)
        function GetKeyRingSize()           -- Blizzard's: rows of four past the last key
            local last, n = 0, 0
            for i = 1, W.sizes[-2] do
                if W.items["-2:" .. i] then last, n = i, n + 1 end
            end
            local size = (last % 4 == 0 and n < last) and last or last + (4 - last % 4)
            return math.min(size, W.sizes[-2])
        end
        local cursor, put = false, 0
        CursorHasItem = function() return cursor end
        PutKeyInKeyRing = function() put = put + 1 end
        fire("BAG_UPDATE_DELAYED")
        local ring = KeyRingButton
        local function freeText() return tostring(w.free.text) end
        -- Blizzard's own tooltip (KeyRingMixin:BagSlotOnEnter), with ours hooked after it
        local lines = {}
        local addLine, show = GameTooltip.AddLine, GameTooltip.Show
        function GameTooltip:AddLine(t) table.insert(lines, tostring(t)) end
        function GameTooltip:Show() end
        local function keys(tag)
            local made, shown, first = 0, {}, nil
            for i = 1, 32 do
                local b = _G["MedalUIBagsItem-2_" .. i]
                if b then
                    made = made + 1
                    if b.shown then
                        table.insert(shown, i .. (b.hasItem and "*" or ""))
                        first = first or at(b)
                    end
                end
            end
            print(tag, "made=" .. made, "shown=" .. (#shown > 0 and table.concat(shown, ",") or "none"),
                "first=" .. tostring(first), "lit=" .. tostring(ring.medaluiLit and ring.medaluiLit.shown),
                "free=" .. freeText())
        end
        ns.SetOption("bagsView", "grid")
        OpenAllBags()
        w.scripts.OnUpdate(w, 0.02)
        keys("bags.keys hidden")
        lines = {}
        ring.scripts.OnEnter(ring)
        print("bags.keys tip", "lines=" .. table.concat(lines, " / "))
        lines = {}
        ring.scripts.OnClick(ring, "LeftButton")
        w.scripts.OnUpdate(w, 0.02)
        keys("bags.keys shown")
        print("bags.keys Blizzard's toggle", "ran=" .. W.ringToggles, "window shown=" .. tostring(w.shown))
        print("bags.keys tip shown", "lines=" .. table.concat(lines, " / "))
        local last0 = 0
        for i = 1, 16 do if slot(5, i) and slot(5, i).shown then last0 = i end end
        print("bags.keys under the reagents", "reagent last=" .. at(slot(5, last0)), "keys first=" .. at(_G["MedalUIBagsItem-2_1"]))
        ns.SetOption("bagsView", "bags")
        w.scripts.OnUpdate(w, 0.02)
        local heads = {}
        for _, r in ipairs(_G.MedalUIBagsBag0.parent.all_) do
            if r.stripe and r.shown then table.insert(heads, r.label.text) end
        end
        print("bags.keys by bag", table.concat(heads, ", "))
        ns.SetOption("bagsView", "groups")
        w.scripts.OnUpdate(w, 0.02)
        local spares = {}
        for bag, n in pairs({ [0] = 16, [5] = 8, [-2] = 32 }) do
            for i = 1, n do
                local b = slot(bag, i)
                if b and b.shown and b.spare.text and b.spare.text ~= "" then
                    table.insert(spares, bag .. ":" .. b.spare.text)
                end
            end
        end
        table.sort(spares)
        print("bags.keys groups", "free=" .. table.concat(spares, " "))
        ns.SetOption("bagsView", "grid")
        -- a key on the cursor goes in, and the keys stay as they were
        cursor = true
        ring.scripts.OnClick(ring, "LeftButton")
        cursor = false
        w.scripts.OnUpdate(w, 0.02)
        keys("bags.keys key put in (put=" .. put .. ")")
        ring.scripts.OnClick(ring, "RightButton")
        w.scripts.OnUpdate(w, 0.02)
        keys("bags.keys hidden again")
        CloseAllBags()
        GameTooltip.AddLine, GameTooltip.Show = addLine, show
        GameTooltip.owner = nil
        KEYRING_CONTAINER, GetKeyRingSize, W.sizes[-2] = nil, nil, nil
        for i = 1, 32 do W.items["-2:" .. i] = nil end
    end)()

    -- 17. the corner: six dots; held, the window keeps its top-left and the
    -- columns follow the pointer
    OpenAllBags()
    local g = _G.MedalUIBagsGrip
    local dots = {}
    for _, t in ipairs(g.dots) do table.insert(dots, t.points.BOTTOMRIGHT[3] .. "," .. t.points.BOTTOMRIGHT[4]) end
    -- (2026-12-04) the foot plate across the foot, inside the rim
    do
        local pl = w.money.plate
        print("bags.foot plate", "h=" .. tostring(pl.h), "left=" .. pl.points.BOTTOMLEFT[3] .. "," .. pl.points.BOTTOMLEFT[4],
            "right=" .. pl.points.BOTTOMRIGHT[3] .. "," .. pl.points.BOTTOMRIGHT[4])
    end
    print("bags.grip", "at=" .. g.points.BOTTOMRIGHT[3] .. "," .. g.points.BOTTOMRIGHT[4], "dots=" .. table.concat(dots, " "),
        "colour=" .. string.format("%.2f", g.dots[1].color[1]))
    g.scripts.OnEnter(g)
    print("bags.grip hover", string.format("%.2f", g.dots[1].color[1]))
    function w:GetLeft() return 500 end
    function w:GetTop() return 700 end
    local cursorX = 500 + 422
    function GetCursorPosition() return cursorX, 0 end
    g.scripts.OnMouseDown(g)
    print("bags.grip held", "anchor=" .. tostring(w.points.TOPLEFT and w.points.TOPLEFT[2] .. "@" .. w.points.TOPLEFT[3]
        .. "," .. w.points.TOPLEFT[4]))
    g.scripts.OnUpdate(g, 0.02)
    print("bags.grip still", "columns=" .. ns.db.bagsColumns, "viaPage=" .. tostring(page.settings.bagsColumns))
    cursorX = 500 + 422 + 90           -- two slots and a bit wider
    g.scripts.OnUpdate(g, 0.02)
    print("bags.grip wider", "columns=" .. ns.db.bagsColumns, "size=" .. w.w .. "x" .. w.h)
    cursorX = 500 + 422 + 15            -- under half a slot past ten: rounds back
    g.scripts.OnUpdate(g, 0.02)
    print("bags.grip back", "columns=" .. ns.db.bagsColumns)
    cursorX = 500 + 447                 -- over half a slot past ten: rounds up
    g.scripts.OnUpdate(g, 0.02)
    print("bags.grip over half", "columns=" .. ns.db.bagsColumns)
    cursorX = 500 + 30
    g.scripts.OnUpdate(g, 0.02)
    print("bags.grip narrowest", "columns=" .. ns.db.bagsColumns)
    cursorX = 500 + 5000
    g.scripts.OnUpdate(g, 0.02)
    print("bags.grip widest", "columns=" .. ns.db.bagsColumns)
    function w:GetPoint() return "TOPLEFT", UIParent, "BOTTOMLEFT", 500, 700 end
    g.scripts.OnMouseUp(g)
    print("bags.grip let go", "point=" .. table.concat(ns.db.bagsPoint, ","), "colour=" .. string.format("%.2f", g.dots[1].color[1]))
    g.scripts.OnUpdate(g, 0.02)
    cursorX = 500 + 422
    g.scripts.OnUpdate(g, 0.02)
    print("bags.grip not held", "columns=" .. ns.db.bagsColumns)
    -- a place saved before the corner, { point, x, y }, still reads
    ns.db.bagsPoint = { "TOPLEFT", 300, -200 }
    CloseAllBags()
    OpenAllBags()
    local p = w.points.TOPLEFT
    harnessBeside("bags tips", MedalUIBags)
    do
        local items = {}
        for i = 1, 4 do local b = _G["MedalUIBagsItem0_" .. i]; if b then items[b] = "default" end end
        harnessBeside("bags item default tips", MedalUIBags, nil, nil, items)
        for b in pairs(items) do items[b] = "button" end
        harnessBeside("bags item button tips", MedalUIBags, nil, nil, items)
        -- the pointer gone (a tooltip fading, or parked off the screen): left where it is put
        GameTooltip:SetOwner(MedalUIBagsItem0_1, "ANCHOR_NONE")
        GameTooltip:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", -10000, -10000)
        local park = GameTooltip.points.TOPRIGHT
        print("bags item parked", "kept=" .. tostring(park and park[1] == UIParent and park[3] == -10000))
        print("bags item beside", "told=" .. tostring(MedalUI_TooltipBeside(MedalUIBagsItem0_1)),
            "elsewhere=" .. tostring(MedalUI_TooltipBeside(UIParent)))
        -- another tooltip in the default place leaves GameTooltip where it is
        local other = new("Frame", UIParent)
        function other:SetOwner() end
        GameTooltip.points = {}
        GameTooltip_SetDefaultAnchor(other, MedalUIBagsItem0_1)
        print("bags item other tooltip", "GameTooltip moved=" .. tostring(next(GameTooltip.points) ~= nil))
    end
    print("bags.old point", p and (p[2] .. "," .. p[3] .. "," .. p[4]))
    CloseAllBags()
end
return true
