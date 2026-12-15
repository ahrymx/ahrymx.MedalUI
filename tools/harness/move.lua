-- tools/harness/move.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local fire, modsDown, ns, pass = H.fire, H.modsDown, H.ns, H.pass
if pass.move then
    local console, overhead = ns.console, ns.overhead
    local function where(f)
        local p = f.points[f.order[#f.order]] or f.points.BOTTOM or f.points.TOP
        local _, _, rp, x, y = f:GetPoint()
        return string.format("%s %.1f,%.1f scale=%.3f", tostring(rp), x or 0, y or 0, f:GetScale())
    end
    local function state(tag)
        print("move " .. tag, "console " .. where(console), "overhead " .. where(overhead),
            string.format("strip=%.3f stripOnScreen=%.3f", ns.strips[-1]:GetScale(), ns.strips[-1]:GetEffectiveScale()),
            "movers=" .. tostring(ns.consoleMovers.console and ns.consoleMovers.console:IsShown()) .. ","
                .. tostring(ns.consoleMovers.overhead and ns.consoleMovers.overhead:IsShown()),
            "popup=" .. tostring(MedalUIMoverPopup and MedalUIMoverPopup:IsShown() and MedalUIMoverPopup.title.text))
    end
    state("drawn")
    page.settings.consoleScale:Set(1.2)
    page.settings.consoleX:Set(120)
    page.settings.consoleY:Set(40)
    page.settings.overheadScale:Set(0.8)
    page.settings.overheadY:Set(-30)
    state("page")
    -- the console's place is the profile's, the overhead's shared by every
    -- profile (2026-11-15): switching moves the console only
    local other = ns.db.consoleProfile == "reticule" and "arena" or "reticule"
    local here = ns.db.consoleProfile
    page.settings.consoleProfile:Set(other)
    state("other profile")
    page.settings.consoleProfile:Set(here)
    state("back")
    print("move saved", "here=" .. tostring(MedalUIDB.profiles[here].consoleScale) .. ","
        .. tostring(MedalUIDB.profiles[here].consoleX), other .. "=" .. tostring(MedalUIDB.profiles[other].consoleScale))

    EventRegistry:TriggerEvent("EditMode.Enter")
    state("edit mode")
    -- a drag: 60 design units right and 20 down, in screen pixels (UIParent's
    -- 768 high against the design's 1080)
    local px = 768 / 1080
    local realCursor = GetCursorPosition
    local cx, cy = 500, 300
    function GetCursorPosition() return cx, cy end
    local m = ns.consoleMovers.console
    m.scripts.OnMouseDown(m, "LeftButton")
    cx, cy = 500 + 60 * px, 300 - 20 * px
    m.scripts.OnUpdate(m)
    state("dragging")
    m.scripts.OnMouseUp(m, "LeftButton")
    state("dropped")
    print("move dropped saved", "x=" .. tostring(ns.db.consoleX), "y=" .. tostring(ns.db.consoleY))
    -- a click: no move, so the popup, with this console's sliders
    local o = ns.consoleMovers.overhead
    o.scripts.OnMouseDown(o, "LeftButton")
    o.scripts.OnUpdate(o)
    o.scripts.OnMouseUp(o, "LeftButton")
    state("clicked overhead")
    GetCursorPosition = realCursor
    local shown = {}
    for _, ctl in ipairs(MedalUIMoverPopup.controls) do
        table.insert(shown, ctl.spec.key .. "=" .. ctl.value.text)
    end
    print("move popup", table.concat(shown, " "))
    -- (2026-11-29, the user's: "group frame movers") each group box its
    -- mover, over the box though it is hidden (no group); a drag moves the
    -- box and keeps its point; in combat none; a click its popup, Reset alone,
    -- which puts it back
    ;(function()
        local out = {}
        for _, id in ipairs({ "partyGroup", "raidGroup", "bossGroup", "arenaGroup" }) do
            local gm = ns.consoleMovers[id]
            out[#out + 1] = id .. "=" .. tostring(gm and gm:IsShown()) .. "/" .. tostring(gm and gm.all ~= nil
                and gm.all == ns[gm.console.group]) .. "/" .. tostring(gm and gm.label.text)
        end
        print("move group movers", table.concat(out, " "))
        local gm, box = ns.consoleMovers.partyGroup, ns.partyBox
        local function pt() local at = ns.db.partyPoint return at and table.concat(at, ",") or "default" end
        local cx2, cy2 = 400, 300
        local cursorWas, combatWas = GetCursorPosition, InCombatLockdown
        GetCursorPosition = function() return cx2, cy2 end
        harnessDropAt = { "LEFT", "LEFT", 90, 60 }
        InCombatLockdown = function() return true end
        gm.scripts.OnMouseDown(gm, "LeftButton")
        cx2 = 460
        gm.scripts.OnUpdate(gm)
        gm.scripts.OnMouseUp(gm, "LeftButton")
        print("move group in combat", "moving=" .. tostring(box.isMoving), "point=" .. pt())
        InCombatLockdown = combatWas
        cx2 = 400
        gm.scripts.OnMouseDown(gm, "LeftButton")
        cx2 = 460
        gm.scripts.OnUpdate(gm)
        local moving = box.isMoving
        gm.scripts.OnMouseUp(gm, "LeftButton")
        print("move group dragged", "moving=" .. tostring(moving), "point=" .. pt(),
            "popup=" .. tostring(MedalUIMoverPopup:IsShown() and MedalUIMoverPopup.console.id))
        harnessDropAt = nil
        gm.scripts.OnMouseDown(gm, "LeftButton")
        gm.scripts.OnUpdate(gm)
        gm.scripts.OnMouseUp(gm, "LeftButton")
        local n = 0
        for _, ctl in ipairs(MedalUIMoverPopup.controls) do if ctl:IsShown() then n = n + 1 end end
        print("move group popup", "title=" .. tostring(MedalUIMoverPopup.title.text), "sliders=" .. n,
            "note=" .. tostring(MedalUIMoverPopup.note:IsShown() and MedalUIMoverPopup.note.text),
            "h=" .. tostring(MedalUIMoverPopup.h))
        MedalUIMoverPopup.reset.scripts.OnClick(MedalUIMoverPopup.reset, "LeftButton")
        local _, _, rp, x, y = box:GetPoint()
        print("move group reset", "point=" .. pt(), "at=" .. tostring(rp) .. " " .. tostring(x) .. "," .. tostring(y))
        -- back to the overhead's popup, as the steps below expect
        o.scripts.OnMouseDown(o, "LeftButton")
        o.scripts.OnUpdate(o)
        o.scripts.OnMouseUp(o, "LeftButton")
        GetCursorPosition = cursorWas
    end)()
    -- its - and +: Shift five steps, Ctrl ten; held, repeating after a pause
    local across, size = MedalUIMoverPopup.controls[2], MedalUIMoverPopup.controls[1]
    local function press(b, mods)
        modsDown.SHIFT, modsDown.CTRL = mods == "shift", mods == "ctrl"
        if b.scripts.OnMouseDown then b.scripts.OnMouseDown(b, "LeftButton") end
        if b.scripts.OnMouseUp then b.scripts.OnMouseUp(b, "LeftButton") end
        b.scripts.OnClick(b, "LeftButton")
        modsDown.SHIFT, modsDown.CTRL = nil, nil
        return tostring(ns.db.overheadX)
    end
    local steps = { press(across.more), press(across.more, "shift"), press(across.more, "ctrl"),
        press(across.less, "shift") }
    modsDown.SHIFT = true
    size.more.scripts.OnClick(size.more, "LeftButton")
    modsDown.SHIFT = nil
    print("move popup steps", "across " .. table.concat(steps, ","), "scale shift=" .. tostring(ns.db.overheadScale))
    -- held: nothing before the pause, then a step a repeat (Ctrl's ten while
    -- it is down); off the button it waits; the release's click adds none
    local b = across.more
    local was = mouseOver
    mouseOver = b
    local held = {}
    -- (its timer there only while held)
    local function tick(dt)
        if b.scripts.OnUpdate then b.scripts.OnUpdate(b, dt) end
        table.insert(held, tostring(ns.db.overheadX))
    end
    table.insert(held, "at rest " .. tostring(b.scripts.OnUpdate ~= nil))
    b.scripts.OnMouseDown(b, "LeftButton")
    tick(0.3)
    tick(0.15)
    tick(0.05)
    modsDown.CTRL = true
    tick(0.05)
    modsDown.CTRL = nil
    mouseOver = false
    tick(0.05)
    mouseOver = b
    tick(0.05)
    b.scripts.OnMouseUp(b, "LeftButton")
    table.insert(held, "after " .. tostring(b.scripts.OnUpdate ~= nil))
    b.scripts.OnClick(b, "LeftButton")
    tick(0.5)
    table.insert(held, "released " .. tostring(ns.db.overheadX))
    -- a plain press after it steps again
    table.insert(held, "next " .. press(b))
    mouseOver = was
    print("move popup held", table.concat(held, " "))
    -- any other slider: a step a press, Shift or not, and no repeat
    local plain = ns.OptionsUI.Slider(UIParent, { kind = "slider", key = "overheadX", min = -500, max = 500, step = 1 },
        200)
    local before = ns.db.overheadX
    local p1 = press(plain.more, "shift")
    print("move plain slider", "from " .. tostring(before), "shift=" .. p1,
        "hold=" .. tostring(plain.more.scripts.OnUpdate ~= nil))
    MedalUIMoverPopup.reset.scripts.OnClick(MedalUIMoverPopup.reset)
    state("popup reset")

    inCombat = true
    page.settings.consoleScale:Set(0.9)
    state("set in combat")
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    state("combat over")
    EventRegistry:TriggerEvent("EditMode.Exit")
    state("edit mode closed")
    print("move window stale=" .. optionsStale())
end
return true
