-- tools/harness/unitrow.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local args, events, ns, scaleOf = H.args, H.events, H.ns, H.scaleOf
if args[2] == "unitrow" or args[3] == "unitrow" then
    local function fireAll(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    -- a pass before may leave a layout waiting on combat's end
    inCombat = false
    fireAll("PLAYER_REGEN_ENABLED")
    page.settings.simParty:Set(false)
    page.settings.topFocus:Set(false)
    local exists = { pet = true }
    local realExists = UnitExists
    function UnitExists(u) return exists[u] or realExists(u) end
    petBar = true
    for i = 1, 10 do _G["PetActionButton" .. i].shown = true end
    local pet, tot, focus = ns.overheadUnits.pet, ns.overheadUnits.targettarget, ns.overheadUnits.focus
    -- in design pixels from the overhead's top centre, wherever the cell is
    -- anchored (the overhead out of combat, the row's header in it)
    local function span(b)
        if not b.points.TOPLEFT then return nil end
        local r, o = resolve(b), resolve(ns.overhead)
        local k = scaleOf(ns.overhead)
        local cx = (o[1] + o[3]) / 2
        local l, t = (r[1] - cx) / k, (r[2] - o[2]) / k
        return math.floor(l + 0.5), math.floor(l + 0.5) + b.w, math.floor(t + 0.5)
    end
    -- each shown cell's span; overlap: two at one height share pixels;
    -- fits: each row stays inside the floor of its own deck, as drawn, and
    -- hangs at that deck's top
    local A = ns.overheadArt
    local function state(tag)
        -- the unit decks' floors and tops, from the plates drawn
        local floor, top, dk = {}, {}, {}
        for _, d in ipairs(ns.overheadDecks) do
            if d.shown and d.kind == "unit" then
                floor[d.id] = 2 * d.half - 2 * A.side - 2 * A.margin
                top[d.id] = d.y + A.cellTop
                table.insert(dk, d.id .. "@" .. d.y .. ":" .. floor[d.id])
            end
        end
        local out, cells = {}, {}
        for _, b in ipairs({ focus, tot, pet }) do
            if b.shown then
                local l, r, y = span(b)
                if l then table.insert(cells, { l, r, y, b.deck }) end
                table.insert(out, l and string.format("%s=%d..%d(w%d,y%d)", b.unit, l, r, b.w, y)
                    or b.unit .. "=unplaced")
            end
        end
        local overlap = #cells < #out
        for i = 1, #cells do
            for j = i + 1, #cells do
                local a, c = cells[i], cells[j]
                if a[3] == c[3] and a[2] > c[1] and c[2] > a[1] then overlap = true end
            end
        end
        -- fills: each row spans its floor, short of it by no more than
        -- the pixel kept for an even total (2026-11-23: the target of
        -- target, turned up in combat, a bare cell on a widened deck)
        local fits, fills = true, true
        -- (2026-12-12, pick B) one unit deck
        for _, id in ipairs({ "units" }) do
            local lo, hi, any, count = math.huge, -math.huge, false, 0
            for _, c in ipairs(cells) do
                if c[4] == id then
                    any, count = true, count + 1
                    lo, hi = math.min(lo, c[1]), math.max(hi, c[2])
                    if c[3] ~= top[id] then fits = false end
                end
            end
            if any and not (floor[id] and hi - lo <= floor[id]) then fits = false end
            -- short by the rounding: under a pixel a cell, and one a cell
            -- for an even total (three on a row since pick B)
            if any and floor[id] and floor[id] - (hi - lo) > 2 * count then fills = false end
        end
        print("unitrow " .. tag, table.concat(out, " "), "decks=" .. table.concat(dk, ","),
            "overlap=" .. tostring(overlap), "fits=" .. tostring(fits), "fills=" .. tostring(fills))
    end
    -- (2026-12-12, the user's) standing at the screen's foot (the default):
    -- the combat snippet places each cell by its foot, on its deck's band
    -- counted from the overhead's foot; the rest of this pass hanging, as written
    do
        local function foot(tag)
            local out = {}
            for _, b in ipairs({ tot, pet }) do
                if b.shown then
                    local p = b.points.BOTTOMLEFT
                    local want
                    for _, d in ipairs(ns.overheadDecks) do
                        if d.shown and d.id == b.deck then want = d.y + A.cellTop end
                    end
                    table.insert(out, string.format("%s=%s>%s,%s want %s", b.unit, p and "BOTTOMLEFT" or "-",
                        p and tostring(p[2]) or "-", p and tostring(math.floor(p[4] + 0.5)) or "-", tostring(want)))
                end
            end
            print("unitrow foot " .. tag, table.concat(out, " "))
        end
        ns.UpdateOverhead()
        foot("pet alone")
        inCombat = true
        fireAll("PLAYER_REGEN_DISABLED")
        exists.targettarget = true
        harnessNextFrame()
        foot("ToT in combat")
        exists.targettarget = nil
        harnessNextFrame()
        inCombat = false
        fireAll("PLAYER_REGEN_ENABLED")
        ns.SetOption("overheadEdge", "top")
    end
    ns.UpdateOverhead()
    state("pet alone")
    inCombat = true
    fireAll("PLAYER_REGEN_DISABLED")
    exists.targettarget = true
    harnessNextFrame()
    state("ToT in combat")
    exists.targettarget = nil
    harnessNextFrame()
    state("ToT gone in combat")
    exists.targettarget = true
    harnessNextFrame()
    inCombat = false
    fireAll("PLAYER_REGEN_ENABLED")
    state("combat over")
    -- out of combat the watch's show lays the whole overhead out at once
    exists.targettarget = nil
    harnessNextFrame()
    state("ToT gone")
    exists.targettarget = true
    harnessNextFrame()
    state("ToT back")
    -- in a vehicle (the Darkmoon Faire's, 2026-11-11) the pet is drawn but
    -- does not exist: the watch shows its cell every tick, and the layout
    -- hid it again each time, so it flashed. It stays.
    local flips = 0
    pet:HookScript("OnShow", function() flips = flips + 1 end)
    pet:HookScript("OnHide", function() flips = flips + 1 end)
    exists.pet, harnessVisible.pet = nil, true
    fireAll("UNIT_PET", "player")
    local seen = { tostring(pet.shown) }
    for _ = 1, 4 do
        harnessNextFrame()
        table.insert(seen, tostring(pet.shown))
    end
    state("pet drawn, not there")
    print("unitrow pet drawn, frames", table.concat(seen, " "), "shows and hides=" .. flips)
    exists.pet, harnessVisible.pet = true, nil
    harnessNextFrame()
    state("pet there again")
    -- focus over the pet; the target's target joins it mid-fight, the two
    -- sharing the upper deck's floor; then both go, and the pet steps up
    exists.targettarget, exists.focus = nil, true
    page.settings.topFocus:Set(true)
    harnessNextFrame()
    state("focus over the pet")
    inCombat = true
    fireAll("PLAYER_REGEN_DISABLED")
    exists.targettarget = true
    harnessNextFrame()
    state("focus over the pet, ToT in combat")
    exists.targettarget, exists.focus = nil, nil
    harnessNextFrame()
    state("the upper deck emptied in combat")
    exists.focus = true
    harnessNextFrame()
    state("focus back in combat")
    inCombat = false
    fireAll("PLAYER_REGEN_ENABLED")
    state("focus over the pet, combat over")
    exists.focus = nil
    page.settings.topFocus:Set(false)

    -- the command row alone, then the target's target turns up mid-fight
    -- (2026-11-05: it stood over the totems). The icons step down a deck
    -- under it and the plates follow; back up when it goes.
    exists.targettarget, exists.pet = nil, nil
    petBar, shapeshiftForms = false, 2
    harnessNextFrame()
    ns.UpdateOverhead()
    local function rowAt(tag)
        local decks = {}
        for _, d in ipairs(ns.overheadDecks) do
            if d.shown then table.insert(decks, tostring(d.id) .. "@" .. d.y .. "w" .. 2 * d.half) end
        end
        local icons = {}
        for _, b in ipairs({ StanceButton1, StanceButton2 }) do
            local l, _, y = span(b)
            table.insert(icons, l and (l .. "," .. y) or "unplaced")
        end
        local tot = tot.shown and select(3, span(tot))
        local petY = pet.shown and select(3, span(pet))
        print("unitrow " .. tag, "decks=" .. table.concat(decks, " "), "icons=" .. table.concat(icons, " "),
            "tot=" .. tostring(tot), "pet=" .. tostring(petY))
    end
    local function rowAlone(tag)
        rowAt(tag)
        inCombat = true
        fireAll("PLAYER_REGEN_DISABLED")
        exists.targettarget = true
        harnessNextFrame()
        rowAt(tag .. ", ToT in combat")
        state(tag .. ", ToT in combat")
        exists.targettarget = nil
        harnessNextFrame()
        rowAt(tag .. ", ToT gone in combat")
        exists.targettarget = true
        harnessNextFrame()
        inCombat = false
        fireAll("PLAYER_REGEN_ENABLED")
        rowAt(tag .. ", combat over")
        -- laid out with the deck: the last cell going takes it away again
        inCombat = true
        fireAll("PLAYER_REGEN_DISABLED")
        exists.targettarget = nil
        harnessNextFrame()
        rowAt(tag .. ", ToT gone in a new fight")
        inCombat = false
        fireAll("PLAYER_REGEN_ENABLED")
        rowAt(tag .. ", that fight over")
    end
    rowAlone("row alone")
    -- the pet called mid-fight over the row, no pet deck drawn before the
    -- fight; then the target's target over it: each row fills the deck its
    -- plate is drawn at, widened over the one under it
    inCombat = true
    fireAll("PLAYER_REGEN_DISABLED")
    exists.pet = true
    fireAll("UNIT_PET", "player")
    harnessNextFrame()
    state("row alone, pet called in combat")
    exists.targettarget = true
    harnessNextFrame()
    state("row alone, pet called, ToT in combat")
    exists.targettarget, exists.pet = nil, nil
    fireAll("UNIT_PET", "player")
    harnessNextFrame()
    inCombat = false
    fireAll("PLAYER_REGEN_ENABLED")
    harnessNextFrame()
    rowAt("row alone, after the pet's fight")
    -- a row wider than the cell's deck: the deck over it is widened to
    -- stand a ledge out from the tray, as the layout draws it
    page.settings.topPet:Set(false)
    petBar, shapeshiftForms = true, 6
    for i = 1, 10 do _G["PetActionButton" .. i].shown = true end
    harnessNextFrame()
    ns.UpdateOverhead()
    rowAlone("wide row")
    -- and over the pet: the target's target turning up mid-fight goes on a
    -- deck over the pet's, which steps down with the icons under it
    page.settings.topPet:Set(true)
    exists.pet = true
    harnessNextFrame()
    ns.UpdateOverhead()
    rowAlone("pet over the row")
    exists.targettarget, exists.pet = nil, true
    petBar, shapeshiftForms = true, 0

    -- Test 3 of the 2026-11-03 disconnect: the pet frame and the pet bar both
    -- on, the pet dismissed on mounting and back on landing. The watch shows
    -- the pet from inside its walk; nothing may touch its list there.
    exists.targettarget = nil
    harnessNextFrame()
    -- layouts run inside the watch's walk, and watches touched by a layout
    -- that changes nothing: both none
    local ovh, inWalk = ns.overhead, 0
    local realSize = ovh.SetSize
    ovh.SetSize = function(self, ...)
        if harnessWatchWalking() then inWalk = inWalk + 1 end
        return realSize(self, ...)
    end
    harnessWatchCalls = 0
    ns.UpdateOverhead()
    print("unitrow churn", "watch calls on a layout that changes nothing=" .. harnessWatchCalls)
    exists.pet = nil
    petBar = false
    for i = 1, 10 do _G["PetActionButton" .. i]:Hide() end
    fireAll("UNIT_PET", "player")
    harnessNextFrame()
    settleFades()
    state("mounted")
    exists.pet = true
    petBar = true
    harnessNextFrame()          -- the watch sees the pet before any event
    for i = 1, 10 do _G["PetActionButton" .. i]:Show() end
    fireAll("UNIT_PET", "player")
    fireAll("PET_BAR_UPDATE")
    harnessNextFrame()
    state("landed")
    harnessNextFrame()
    print("unitrow landed, frames", "layouts inside the walk=" .. inWalk,
        "layout still asked=" .. tostring(ns.overheadSoon.shown))
    ovh.SetSize = realSize

    -- A layout that asks for itself from inside (the 2026-11-03 disconnect's
    -- shape: a loop on the stack froze the client). Here the fade in asks
    -- again; the guard stops the second level, reports once, and the
    -- overhead is still laid out.
    local fadeIn = ns.OverheadFadeIn
    local asked = 0
    ns.OverheadFadeIn = function(...)
        asked = asked + 1
        if asked > 500 then error("runaway: the guard did not stop it") end
        ns.UpdateOverhead()
        return fadeIn(...)
    end
    local ok, err = pcall(ns.UpdateOverhead)
    print("unitrow runaway", "raised=" .. tostring(not ok) .. (ok and "" or " " .. tostring(err)), "asked=" .. asked)
    asked = 0
    pcall(ns.UpdateOverhead)
    print("unitrow runaway again", "asked=" .. asked .. " (reported once)")
    ns.OverheadFadeIn = fadeIn
    ns.UpdateOverhead()
    state("after the runaway")
end
return true
