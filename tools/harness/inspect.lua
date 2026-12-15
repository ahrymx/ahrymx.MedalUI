-- tools/harness/inspect.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local args, events, ns = H.args, H.events, H.ns
if args.inspect then
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    print("inspect", "setting=" .. tostring(ns.db.inspect), "loaded=" .. charWorld.inspectLoads,
        "window=" .. tostring(_G.MedalUIInspect ~= nil))
    -- the first inspection loads Blizzard_InspectUI, and the window is built
    InspectUnit("target")
    local w = _G.MedalUIInspect
    local function where(f)
        return f.parent == ns.veil and "veil" or f.parent == ns.hidden and "hidden"
            or f.parent == UIParent and "UIParent" or "other"
    end
    print("inspect.load", "loaded=" .. charWorld.inspectLoads, "window=" .. tostring(w ~= nil),
        "blizzard=" .. where(InspectFrame) .. "/" .. tostring(InspectFrame.shown))
    if not w then return end
    local I = ns.inspect
    local page = I.W.pages[1]
    local function frame()
        if w.shown and w.scripts.OnUpdate then w.scripts.OnUpdate(w, 0) end
    end
    local function state(tag)
        print(tag, "shown=" .. tostring(w.shown), "blizzard=" .. tostring(InspectFrame.shown),
            "side=" .. tostring(I.W.side), "exclusive=" .. tostring(I.W.exclusive),
            string.format("size=%dx%d", w.w, w.h), "details=" .. tostring(page.foot and page.foot.shown))
    end
    state("inspect.open")
    frame()
    -- the doll: Blizzard's inspect slots on the page, the target's gear on them
    local d = page.doll
    local function slots(tag)
        local list = {}
        for _, b in ipairs(d.slots) do
            if I.W and b.parent == page.body then
                table.insert(list, b.slotName .. "=" .. (b.level.text ~= "" and b.level.text or "-"))
            end
        end
        local wl = {}
        for _, b in ipairs(d.weapons) do
            table.insert(wl, b.slotName .. "=" .. (b.level.text ~= "" and b.level.text or "-")
                .. (b.shown == false and "(hidden)" or ""))
        end
        print(tag, #d.slots .. "+" .. #d.weapons, table.concat(list, " "), "weapons " .. table.concat(wl, " "))
    end
    slots("inspect.slots")
    local head = _G.InspectHeadSlot
    print("inspect.head", "name=" .. tostring(head.parent == page.body and "page" or "?"),
        "edge=" .. string.format("%.2f %.2f %.2f", unpack(head.edge.color)),
        "player's head=" .. tostring(GetInventoryItemLink("player", 1)))
    print("inspect.name", d.name.text, "|", d.line.text)
    print("inspect.model", "unit=" .. tostring(d.model.unit))
    local f = page.fit
    print("inspect.fit", string.format("slot=%d pitch=%d top=%d cols=%d", f.size, f.pitch, f.top, f.cols))
    -- the details: each part's rows, left and right
    local sm = page.summary
    local function parts(tag)
        for _, part in ipairs(sm.parts) do
            local rows = {}
            for _, r in ipairs(part.rows) do
                table.insert(rows, r.label.text .. "=" .. tostring(r.value.text)
                    .. (r.hair.shown == false and "" or "_") .. "@" .. tostring(select(5, r:GetPoint(1)))
                    .. "/" .. tostring(r.w))
            end
            print(tag .. " " .. part.name, table.concat(rows, " "))
        end
    end
    parts("inspect.details")
    print("inspect.foot", page.footHeight)
    -- no guild: says so, the rows where they were
    local guild = GetGuildInfo
    GetGuildInfo = function() end
    fire("INSPECT_READY", "guid")
    frame()
    parts("inspect.details unguilded")
    GetGuildInfo = guild
    fire("INSPECT_READY", "guid")
    frame()
    -- a spec not chosen yet: the game names the starter one after the class
    if GetInspectSpecialization then
        local spec, info = GetInspectSpecialization, GetSpecializationInfoByID
        GetInspectSpecialization = function() return 999 end
        GetSpecializationInfoByID = function(id) if id == 999 then return 999, (UnitClass("target")) end end
        fire("INSPECT_READY", "guid")
        frame()
        print("inspect.starter spec", d.line.text, "talents=" .. sm.parts[1].rows[2].value.text)
        GetInspectSpecialization, GetSpecializationInfoByID = spec, info
    end
    -- the tabs: Character, Talents (Forever's trees)
    local tabs = {}
    for _, p in ipairs(I.W.pages) do
        table.insert(tabs, p.key .. (p.available and "" or "(none)") .. "/" .. tostring(p.glyph))
    end
    print("inspect.tabs", table.concat(tabs, " "))
    -- the margin: a button a page, the one in view held
    local function switch(tag, p)
        local seg = {}
        for _, b in ipairs(p.switch.buttons) do
            if b.shown ~= false and b.data then
                table.insert(seg, b.label.text .. (b.selected and "*" or ""))
            end
        end
        print(tag, table.concat(seg, " "), "shown=" .. tostring(p.switch:IsShown()),
            "ornament=" .. tostring(p.band.ornament ~= nil),
            "current=" .. tostring(I.W.Current() and I.W.Current().key))
    end
    switch("inspect.switch", page)
    local talents = I.talents
    if talents.available then
        -- its Talents button opens the page
        local tb = page.switch.buttons[2]
        tb.scripts.OnClick(tb, "LeftButton")
        frame()
        switch("inspect.switch talents pressed", talents)
        local function trees(tag)
            local nodes = {}
            for _, b in ipairs(talents.nodes) do
                if b.shown ~= false and b.node then
                    table.insert(nodes, b.talent.name .. "=" .. b.rank.text .. (b.readonly and "" or "(editable)"))
                end
            end
            local gems = {}
            for _, cell in ipairs(talents.console.cells) do
                if cell:IsShown() then
                    local v = cell.gem.stone.color or cell.gem.stone.vertex or {}
                    table.insert(gems, string.format("%.2f,%.2f,%.2f", v[1] or -1, v[2] or -1, v[3] or -1))
                end
            end
            moved()
            local pr, tr = resolve(talents.panel), resolve(talents.console.tabs)
            pr = pr and { pr[1], pr[2], pr[3], pr[2] + talents.panel:GetHeight() }
            tr = tr and { tr[1], tr[2], tr[3], tr[2] + talents.console.tabs:GetHeight() }
            local gv = talents.ground.clouds.vertex or {}
            print(tag, "points=" .. TalentConsole(talents.console), "waiting=" .. tostring(talents.waiting.shown),
                string.format("ground=%.2f,%.2f,%.2f", gv[1] or -1, gv[2] or -1, gv[3] or -1),
                table.concat(nodes, " "), "| gems " .. table.concat(gems, " "),
                string.format("| panel %s tabs %s", pr and string.format("%.0f by %.0f", pr[3] - pr[1], pr[4] - pr[2])
                    or "-", tr and string.format("%.0f by %.0f", tr[3] - tr[1], tr[4] - tr[2]) or "-"))
        end
        trees("inspect.talents")
        -- a click reads a talent, and buys nothing
        local calls = #talentWorld.calls
        local first = talents.nodes[1]
        first.scripts.OnClick(first, "LeftButton")
        frame()
        print("inspect.talents chosen", "title=" .. tostring(talents.details.title.text),
            "sub=" .. tostring(talents.details.sub.text), "calls=" .. (#talentWorld.calls - calls))
        first.scripts.OnClick(first, "RightButton")
        print("inspect.talents right-click", "calls=" .. (#talentWorld.calls - calls))
        -- the second tree's tab
        local tab = talents.console.cells[2]
        tab.scripts.OnClick(tab, "LeftButton")
        frame()
        trees("inspect.talents enhancement")
        local tip = {}
        local realTip = ns.Tip
        ns.Tip = function(_, _, t) tip[#tip + 1] = t.title end
        tab.scripts.OnEnter(tab)
        ns.Tip = realTip
        print("inspect.talents tab tip", tostring(tip[1]))
        -- (2026-12-05, a BugSack report: talents.lua:1216, "attempt to call
        -- a nil value") the tree tabs resized while the page is open: the
        -- inspect window has no Refresh of its own, the page's runs
        do
            local tabs = talents.console.tabs
            local ok, err = pcall(tabs.scripts.OnSizeChanged, tabs, 400, 30)
            print("inspect.talents tabs resized", "ok=" .. tostring(ok), err and tostring(err) or "")
        end
        -- a new inspection: back to its fullest tree; not come yet: waiting
        fire("INSPECT_READY", "guid")
        frame()
        trees("inspect.talents new inspection")
        talentWorld.inspectValid = false
        fire("INSPECT_READY", "guid")
        frame()
        trees("inspect.talents not come")
        print("inspect.talents row", "talents=" .. tostring(sm.parts[1].rows[2].value.text))
        talentWorld.inspectValid = true
        -- its Character button goes back
        local cb = talents.switch.buttons[1]
        cb.scripts.OnClick(cb, "LeftButton")
        frame()
        switch("inspect.switch character pressed", page)
    end
    I.W.Select(page)
    frame()
    -- the target changes: Blizzard closes its frame, and the window follows
    HideUIPanel(InspectFrame)
    state("inspect.closed")
    -- the cross closes Blizzard's
    InspectUnit("target")
    state("inspect.reopen")
    print("inspect.loads", charWorld.inspectLoads)
    w.close.scripts.OnClick(w.close, "LeftButton")
    state("inspect.cross")
end
return true
