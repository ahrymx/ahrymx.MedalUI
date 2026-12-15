-- tools/harness/simparty.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local events, manaShort, ns, savedSimParty, scaleOf, secret, watchTick = H.events, H.manaShort, H.ns, H.savedSimParty, H.scaleOf, H.secret, H.watchTick
if savedSimParty then
    local p1 = ns.units.party1
    print("party1.glow", tostring(p1.dispelGlow and p1.dispelGlow.shown),
        "behindArt=" .. tostring(p1.dispelGlow.level < ns.levels.art))
    -- the medallion's party1 and unit windows are cut at 45 degrees; party2's is not
    print("glow cuts", "party1=" .. tostring(p1.dispelGlow.cut and p1.dispelGlow.cut.shown),
        "party3=" .. tostring(ns.units.party3.dispelGlow.cut and ns.units.party3.dispelGlow.cut.shown),
        "player=" .. tostring(ns.units.player.dispelGlow.cut and ns.units.player.dispelGlow.cut.shown))
    local p2 = ns.units.party2
    print("party2.cc", tostring(p2.ccWidget and p2.ccWidget.shown),
        tostring(p2.ccWidget and p2.ccWidget.timer and p2.ccWidget.timer.text))
    local p3 = ns.units.party3
    local bCount = 0
    bCount = bCount + #harnessRowShows(p3.buffWidgets)
    print("party3.buffs", bCount)
    -- the editor's Most icons caps the row; the boss cells' row the same way
    ns.SetOption("editParty", { buffs = { max = 1 } })
    bCount = 0
    bCount = bCount + #harnessRowShows(p3.buffWidgets)
    print("party3.buffs most 1", bCount, "pool=" .. #p3.buffWidgets)
    ns.SetOption("editParty", false)
    bCount = 0
    bCount = bCount + #harnessRowShows(p3.buffWidgets)
    print("party3.buffs back", bCount)
    local p4 = ns.units.party4
    print("party4.boss", tostring(p4.bossDebuff and p4.bossDebuff.shown),
        tostring(p4.bossDebuff and p4.bossDebuff.timer and p4.bossDebuff.timer.text))

    -- 1. Role icons at bottom outer edges
    print("party1.role", tostring(p1.roleFrame and p1.roleFrame.shown),
        "overArt=" .. tostring(p1.roleFrame.level > ns.levels.art),
        "point=" .. tostring(p1.roleFrame.points.CENTER and p1.roleFrame.points.CENTER[2]))
    print("party3.role", tostring(p3.roleFrame and p3.roleFrame.shown), "TANK")

    -- 2. Dead: the look over the whole button, the wings, the time, the
    -- name; the button's own texts give way. The target has no look.
    local d = p1.dead
    local function dead(tag)
        local c = d.fill.color
        print(tag, "shown=" .. tostring(d.shown), "texts=" .. tostring(p1.text.alpha or 1),
            "name=" .. tostring(d.name.text), "timer=" .. tostring(d.timer.text),
            "wings=" .. tostring(d.wings.texture) .. "@" .. tostring(d.wings.w),
            "fill=" .. string.format("%.2f,%.2f,%.2f", c[1], c[2], c[3]),
            "over bars=" .. tostring((d.level or 0) > math.max(p1.health.level or 0, p1.power.level or 0)),
            "whole=" .. tostring(d.all == p1))
    end
    dead("party1.dead alive")
    p1.stub.dead = true
    p1.scripts.OnEvent(p1, "UNIT_HEALTH")
    dead("party1.dead dead")
    now = now + 75
    ns.deadClock.scripts.OnUpdate(ns.deadClock, 1)
    dead("party1.dead 75s")
    now = now + 3600
    ns.deadClock.scripts.OnUpdate(ns.deadClock, 1)
    dead("party1.dead 1h")
    ns.SetOption("deadColor", "ff804020")
    dead("party1.dead recoloured")
    p1.stub.dead = false
    p1.scripts.OnEvent(p1, "UNIT_HEALTH")
    dead("party1.dead revived")
    p1.stub.dead = true
    p1.scripts.OnEvent(p1, "UNIT_HEALTH")
    dead("party1.dead again")
    -- (2026-12-12, the user's pick B) a rez cast on the dead: the light
    -- rising from the foot, breathing, the line gold; gone as it stops
    local function dawn(tag)
        local d = p1.dead
        local l = d.lines[1].color or {}
        print(tag, "dawn=" .. tostring(d.dawn.shown), "breath=" .. tostring(d.breath and d.breath.playing),
            "h=" .. tostring(d.dawn.h) .. "/" .. tostring(p1.h),
            "line=" .. string.format("%.2f,%.2f,%.2f", l[1] or -1, l[2] or -1, l[3] or -1))
    end
    dawn("party1.dead rez none")
    p1.stub.rez = true
    ns.eventFrame.scripts.OnEvent(ns.eventFrame, "INCOMING_RESURRECT_CHANGED", "party1")
    dawn("party1.dead rez cast")
    p1.stub.rez = nil
    ns.eventFrame.scripts.OnEvent(ns.eventFrame, "INCOMING_RESURRECT_CHANGED", "party1")
    dawn("party1.dead rez stopped")
    p1.stub.rez = true
    ns.eventFrame.scripts.OnEvent(ns.eventFrame, "INCOMING_RESURRECT_CHANGED", "party1")
    p1.stub.dead = false
    p1.scripts.OnEvent(p1, "UNIT_HEALTH")
    dawn("party1.dead rez landed")
    p1.stub.rez = nil
    p1.stub.dead = true
    p1.scripts.OnEvent(p1, "UNIT_HEALTH")
    p1.stub.name = "Party 1b"
    p1.scripts.OnEvent(p1, "UNIT_NAME_UPDATE")
    dead("party1.dead renamed")
    p1.stub.name = "Party 1"
    p1.scripts.OnEvent(p1, "UNIT_NAME_UPDATE")
    p1.stub.dead = false
    p1.scripts.OnEvent(p1, "UNIT_HEALTH")
    p1.stub.offline = true
    p1.scripts.OnEvent(p1, "UNIT_HEALTH")
    dead("party1.dead offline")
    p1.stub.offline = false
    p1.scripts.OnEvent(p1, "UNIT_HEALTH")
    now = now - 3675
    ns.SetOption("deadColor", "ff40424a")
    -- a real unit: dead by the game, or offline; a button handed to
    -- another (alive) unit leaves the first one's time running
    local pb, rDead, rOn, rGuid = ns.units.player, UnitIsDeadOrGhost, UnitIsConnected, UnitGUID
    local guid, gone, off = "Player-A", true, false
    UnitIsDeadOrGhost = function(u) return u == "player" and gone end
    UnitIsConnected = function() return not off end
    UnitGUID = function() return guid end
    local function real(tag)
        pb.scripts.OnEvent(pb, "UNIT_HEALTH")
        print(tag, "shown=" .. tostring(pb.dead.shown), "state=" .. tostring(pb.dead.state),
            "timer=" .. tostring(pb.dead.timer.shown and pb.dead.timer.text or "-"))
    end
    real("player.dead real")
    now = now + 30
    guid, gone = "Player-B", false
    real("player.dead handed on")
    guid, gone = "Player-A", true
    real("player.dead handed back")
    off = true
    real("player.dead offline")
    now = now - 30
    UnitIsDeadOrGhost, UnitIsConnected, UnitGUID = rDead, rOn, rGuid
    pb.scripts.OnEvent(pb, "UNIT_HEALTH")
    print("target.dead", tostring(ns.units.target.dead), "player.dead", tostring(ns.units.player.dead ~= nil),
        "clock idle", tostring((function()
            ns.deadClock.scripts.OnUpdate(ns.deadClock, 1)
            return not ns.deadClock.shown
        end)()))

    -- 3. Range fade
    print("party3.range in", tostring(p3.alpha or 1))
    p3.stub.inRange = false
    ns.UpdatePartyRange()
    print("party3.range out", string.format("%.2f", p3.alpha))
    p3.stub.inRange = true
    ns.UpdatePartyRange()
    print("party3.range restored", tostring(p3.alpha or 1))
    -- a real member, the modern client's answer a secret: applied by the client
    ;(function()
    if not issecretvalue then return end
    local stub, exists, on, wasShown = p3.stub, UnitExists, UnitIsConnected, p3.shown
    p3.stub, p3.shown = nil, true
    UnitExists = function(u) return u == "party3" or exists(u) end
    UnitIsConnected = function() return true end
    UnitInRange = function() return setmetatable({ v = false }, getmetatable(secret())), secret() end
    ns.UpdatePartyRange()
    print("party3.range secret out", string.format("%.2f", p3.alpha), "by the client=" .. tostring(p3.alphaSecret))
    UnitInRange = function() return setmetatable({ v = true }, getmetatable(secret())), secret() end
    ns.UpdatePartyRange()
    print("party3.range secret in", string.format("%.2f", p3.alpha), "by the client=" .. tostring(p3.alphaSecret))
    UnitInRange, UnitExists, UnitIsConnected = nil, exists, on
    p3.stub, p3.shown = stub, wasShown
    ns.UpdatePartyRange()
    end)()

    -- 4. Ready check: hides buffs/debuffs, shows middle status
    for _, f in ipairs(events.READY_CHECK or {}) do f.scripts.OnEvent(f, "READY_CHECK") end
    local p3BuffsInCheck = 0
    p3BuffsInCheck = p3BuffsInCheck + #harnessRowShows(p3.buffWidgets)
    print("readyCheck.active", "party1.status=" .. tostring(p1.statusWidget and p1.statusWidget.shown),
        "p3Buffs=" .. p3BuffsInCheck, "p2CC=" .. tostring(p2.ccWidget.shown))
    for _, f in ipairs(events.READY_CHECK_CONFIRM or {}) do f.scripts.OnEvent(f, "READY_CHECK_CONFIRM", "party1", true) end
    for _, f in ipairs(events.READY_CHECK_CONFIRM or {}) do f.scripts.OnEvent(f, "READY_CHECK_CONFIRM", "party2", false) end
    for _, f in ipairs(events.READY_CHECK_FINISHED or {}) do f.scripts.OnEvent(f, "READY_CHECK_FINISHED") end
    for _, f in ipairs(events.PLAYER_REGEN_DISABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_DISABLED") end
    for _, f in ipairs(events.PLAYER_REGEN_ENABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_ENABLED") end
    local p3BuffsRestored = 0
    p3BuffsRestored = p3BuffsRestored + #harnessRowShows(p3.buffWidgets)
    print("readyCheck.cleared", "party1.status=" .. tostring(p1.statusWidget.shown),
        "p3Buffs=" .. p3BuffsRestored, "p2CC=" .. tostring(p2.ccWidget.shown))

    -- a ready check's answers, and a role check's: Forever has no
    -- ROLE_POLL_UPDATE, so each answer is ROLE_CHANGED_INFORM, by name
    -- (2026-11-15: the marks stayed waiting); it has no end of its own
    ;(function()
        local function fire(e, ...) for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end end
        local function marks(tag)
            local o = {}
            for _, u in ipairs({ "party1", "party2" }) do
                local b = ns.units[u]
                o[#o + 1] = u .. "=" .. (b.statusWidget.shown and tostring(b.checkStatus) or "none")
            end
            print("roleCheck " .. tag, table.concat(o, " "))
        end
        -- (real members here, not the preview's: an answer comes by name)
        local exists = UnitExists
        UnitExists = function(u) return u == "party1" or u == "party2" or exists(u) end
        local timer = ns.checkTimerFrame
        local function wait(sec)
            for _ = 1, math.floor(sec / 0.5 + 0.5) do timer.scripts.OnUpdate(timer, 0.5) end
        end
        fire("READY_CHECK")
        fire("READY_CHECK_CONFIRM", "party1", true)
        fire("READY_CHECK_CONFIRM", "party2", false)
        marks("ready check answered")
        fire("PLAYER_REGEN_DISABLED")
        fire("PLAYER_REGEN_ENABLED")
        fire("ROLE_CHANGED_INFORM", "Thalric", "Okun", "NONE", "TANK")
        marks("a role chosen, no check")
        fire("ROLE_POLL_BEGIN")
        marks("role check begun")
        fire("ROLE_CHANGED_INFORM", "Thalric-Nordanaar", "Thalric", "DAMAGER", "TANK")
        marks("party1 answered, with a realm")
        wait(5)
        marks("5s on, party2 still to answer")
        fire("ROLE_CHANGED_INFORM", "Okun", "Okun", "HEALER", "HEALER")
        marks("party2 answered")
        -- the player's own cell, first in the party's box, waits for the
        -- player's answer too
        wait(5)
        marks("5s on, the player still to answer")
        fire("ROLE_CHANGED_INFORM", UnitName("player"), UnitName("player"), "HEALER", "HEALER")
        wait(2.5)
        marks("2.5s after the player's")
        wait(1)
        marks("3.5s after the player's")
        -- one who never answers: the marks go after a minute
        fire("ROLE_POLL_BEGIN")
        fire("ROLE_CHANGED_INFORM", "Okun", "Okun", "HEALER", "HEALER")
        wait(59)
        marks("59s, party1 silent")
        wait(1.5)
        marks("60.5s")
        -- a ready check over a role check: a role chosen now is not its answer
        fire("ROLE_POLL_BEGIN")
        fire("READY_CHECK")
        fire("READY_CHECK_CONFIRM", "party2", false)
        fire("ROLE_CHANGED_INFORM", "Okun", "Okun", "HEALER", "HEALER")
        marks("a role chosen in a ready check")
        fire("PLAYER_REGEN_DISABLED")
        fire("PLAYER_REGEN_ENABLED")
        UnitExists = exists
    end)()

    -- 5. The overhead: decks hung from the screen's top, cells, the command row
    -- (a druid-like player with three forms and a pet: the row is real buttons)
    shapeshiftForms, petBar = 3, true
    for i = 1, 10 do _G["PetActionButton" .. i].shown = true end
    ns.UpdateOverhead()
    local ovh = ns.overhead
    local A = ns.overheadArt
    local decks = ns.overheadDecks
    watchTick()
    -- in design pixels, from the overhead's top centre
    local function rel(f)
        local r, o = resolve(f), resolve(ovh)
        local k = scaleOf(ovh)
        local cx = (o[1] + o[3]) / 2
        return (r[1] - cx) / k, (r[2] - o[2]) / k, (r[3] - cx) / k, (r[4] - o[2]) / k
    end
    local function round(v) return math.floor(v + 0.5) end
    -- one anchor and no size is no rectangle in the game: nothing hung off it shows
    print("overhead.box", "w=" .. tostring(ovh.w), "h=" .. tostring(ovh.h), "shown=" .. tostring(ovh.shown))
    local heard = {}
    for _, u in ipairs({ "pet", "focus", "targettarget" }) do
        local b = ns.overheadUnits[u]
        table.insert(heard, u .. "=" .. tostring(b.unitOf and b.unitOf.UNIT_HEALTH))
    end
    print("overhead.units", (function()
        local o = {}
        for u, b in pairs(ns.overheadUnits) do table.insert(o, u .. ">" .. tostring(b.deck)) end
        table.sort(o)
        return table.concat(o, " ")
    end)())
    print("overhead.hears", table.concat(heard, " "))
    local function deckState(tag)
        local out = {}
        for slot, d in ipairs(decks) do
            if d.shown then
                local l, t = rel(d.left)
                local r = select(3, rel(d.right))
                table.insert(out, string.format("%d:%s half=%s y=%s wings=%d..%d top=%d piece=%s", slot,
                    d.kind .. (d.id and d.id ~= d.kind and "/" .. d.id or ""),
                    tostring(d.half), tostring(d.y), round(l), round(r), round(t),
                    tostring(d.left.texture):match("[^\\]+$") .. "|" .. tostring(d.right.texture):match("[^\\]+$")
                    .. (d.kind == "tray" and (" lane=" .. tostring(d.channel.shown)) or "")))
            else
                table.insert(out, slot .. ":none")
            end
        end
        print(tag, table.concat(out, "  "))
    end
    deckState("overhead.decks")
    -- a lower deck repaints where it meets the one above, so it draws over it
    print("overhead.pieces", "lowerOver=" .. tostring(decks[3].left.sub > decks[2].left.sub
            and decks[2].left.sub > decks[1].left.sub),
        "rightMirrored=" .. tostring(decks[1].right.coords[1] > decks[1].right.coords[2]),
        "plateUnderCells=" .. tostring(decks[1].left.parent.level < ns.overheadUnits.focus.level))
    -- every shown cell inside its deck's floor; the row centred on the line,
    -- the cells filling the floor however wide the deck (2026-11-10, the
    -- user's call; the 2026-11-02 overlap of a stretched pet and the ToT is
    -- the unitrow pass's: each layout shares the floor among the cells shown)
    local function cellState(tag)
        for slot, d in ipairs(decks) do
            if d.shown and d.kind ~= "tray" then
                local h = A.deck[d.kind]
                local inside, lo, hi, n = true, 1e9, -1e9, 0
                -- (2026-12-12) standing at the screen's foot the decks are mirrored:
                -- a deck's band counted from the overhead's foot
                local y0 = ns.OverheadUp() and ovh.h - d.y - h or d.y
                for _, b in pairs(ns.overheadUnits) do
                    if b.shown and b.deck == d.id then
                        local l, t, r, bt = rel(b)
                        n = n + 1
                        lo, hi = math.min(lo, l), math.max(hi, r)
                        -- (2026-12-12, the metal pick A) a deck's ends are its framed sides (A.side)
                        if l < -d.half + A.side or r > d.half - A.side or t < y0 or bt > y0 + h then
                            inside = false
                        end
                    end
                end
                local w
                for _, b in pairs(ns.overheadUnits) do if b.shown and b.deck == d.id then w = b.w end end
                -- (2026-12-12, the user's) a divider in each gap between cells,
                -- the tier's height
                local shownDiv, between = 0, true
                local spans = {}
                for _, b in pairs(ns.overheadUnits) do
                    if b.shown and b.deck == d.id then
                        local l, _, r = rel(b)
                        table.insert(spans, { l, r })
                    end
                end
                table.sort(spans, function(a, c) return a[1] < c[1] end)
                for i, dv in ipairs(ns.overheadDividers or {}) do
                    if dv.pill.shown then
                        shownDiv = shownDiv + 1
                        local a, c = spans[i], spans[i + 1]
                        local P = ns.overheadDivider
                        -- (2026-12-12) a pill: clear of both cells, inside the row's height
                        if not (a and c and a[2] <= dv.x - P.w / 2 and dv.x + P.w / 2 <= c[1]) then between = false end
                        if dv.pill.h ~= h - 2 * P.inset or dv.pill.w ~= P.w then between = false end
                    end
                end
                print(tag .. " dividers", "shown=" .. shownDiv .. "/" .. math.max(n - 1, 0),
                    "between=" .. tostring(between))
                -- (2026-12-12, the diagonal pick A) each cell a tile, its four
                -- corners cut: shown, at its corners, the plate's colour there
                -- (its near rows on the art at the visual top, hanging; turned
                -- over at the foot)
                local tiles, K, up = true, ns.overheadCorner, ns.OverheadUp()
                for _, b in pairs(ns.overheadUnits) do
                    if b.shown and b.deck == d.id then
                        local bl, bt2, br, bb = rel(b)
                        for _, t in ipairs(b.corners or {}) do
                            local tl, tt, tr, tb = rel(t)
                            local want = (t.top ~= up) and K.near or K.far
                            local c = t.vertex or {}
                            local atCorner = (math.abs(tl - bl) < 0.5 or math.abs(tr - br) < 0.5)
                                and (math.abs(tt - bt2) < 0.5 or math.abs(tb - bb) < 0.5)
                            if not (t.shown and atCorner and c[1] == want[1]) then tiles = false end
                        end
                        if #(b.corners or {}) ~= 4 then tiles = false end
                    end
                end
                print(tag .. " tiles", "cut=" .. tostring(tiles))
                print(tag, slot .. ":" .. tostring(d.id), "cells=" .. n, "insideFloor=" .. tostring(inside),
                    "centred=" .. tostring(round(lo + hi) == 0), string.format("span=%d..%d", round(lo), round(hi)),
                    "fills=" .. tostring(hi - lo > 2 * (d.half - A.side - A.margin) - 2 * n), "w=" .. tostring(w))
            end
        end
    end
    cellState("overhead.cells")
    local chips = {}
    for _, u in ipairs({ "pet", "focus", "targettarget" }) do
        local b = ns.overheadUnits[u]
        local cl = rel(b.chip)
        local bl = rel(b)
        table.insert(chips, u .. "=" .. tostring(b.chip.texture):match("[^\\]+$") .. "@" .. round(cl - bl))
    end
    print("overhead.chips", table.concat(chips, " "))
    print("overhead.names", tostring(ns.overheadUnits.focus.name.text), tostring(ns.overheadUnits.pet.name.text))
    -- the command row: stances, a gap, the pet bar; centred inside the tray,
    -- the bottom deck, with every icon inside the tray's floor
    local function rowState(tag)
        local row = ns.overheadRow or {}
        if #row == 0 then print(tag, "none"); return end
        local first, last = rel(row[1]), select(3, rel(row[#row]))
        local _, top = rel(row[1])
        local gaps = {}
        for i = 2, #row do
            local g = rel(row[i]) - select(3, rel(row[i - 1]))
            gaps[round(g)] = (gaps[round(g)] or 0) + 1
        end
        local g = {}
        for k2, v in pairs(gaps) do table.insert(g, k2 .. "x" .. v) end
        table.sort(g)
        local tray, bottom
        for slot, d in ipairs(decks) do
            if d.shown then bottom = slot end
            if d.shown and d.kind == "tray" then tray = d end
        end
        local inTray = tray ~= nil and decks[bottom] == tray
        -- (2026-12-12, pick B) the bar's tier stands over the pet while it
        -- holds the pet's bar: centred on the tier, the tier on the pet
        local cx, over = tray and tray.cx or 0, "-"
        if tray then
            local h = A.deck.tray
            local y0 = ns.OverheadUp() and ovh.h - tray.y - h or tray.y
            for _, btn in ipairs(row) do
                local l, t, r, bt = rel(btn)
                if l < cx - tray.half + A.side or r > cx + tray.half - A.side or t < y0 or bt > y0 + h then
                    inTray = false
                end
            end
            -- (2026-12-12, the user's) the pet's bar stands on the pet's
            -- partition: flush with the row's right end, its left at the
            -- divider before the pet, or past it toward the centre when long
            local pet = ns.overheadCells and ns.overheadCells[1]       -- { pet, focus, tot }
            local unitDeck
            for _, d in ipairs(decks) do if d.shown and d.kind == "unit" then unitDeck = d end end
            if pet and pet.shown and unitDeck then
                local pl = rel(pet)
                local others = false
                for _, b in ipairs(ns.overheadCells) do
                    if b ~= pet and b.shown and b.deck == "units" then others = true end
                end
                local edge = others and pl - A.gap / 2 or -unitDeck.half
                local tl, tr = cx - tray.half, cx + tray.half
                local flush = math.abs(tr - unitDeck.half) <= 0.5
                local need = (ns.overheadRow and #ns.overheadRow or 0) > 0
                over = tostring(flush) .. (math.abs(tl - edge) <= 0.5 and ",fits" or tl < edge and ",spills" or ",short")
                if not need then over = "-" end
            end
        end
        print(tag, "n=" .. #row, "stances=" .. tostring(ns.overheadRowStances),
            "centred=" .. tostring(round(first + last - 2 * cx) == 0), "at=" .. round(cx), "overPet=" .. over,
            "top=" .. round(top),
            "tray=" .. (tray and (tray.y .. "+" .. A.deck.tray) or "none"), "inTray=" .. tostring(inTray),
            "gaps=" .. table.concat(g, ","),
            "size=" .. tostring(row[1].w), "bare=" .. tostring(row[1].icon.coords and row[1].icon.coords[1]),
            -- (2026-12-12) the tab's lane less the icons' span: its dead space;
            -- a stretched icon's picture cropped top and foot to its shape
            "spare=" .. (tray and round(2 * tray.half - 2 * A.side - 2 * A.margin - (last - first)) or "-"),
            "shape=" .. (function()
                local ic = row[1].medaluiIcon or row[1].icon
                local c = ic and ic.coords
                if not c then return "-" end
                return string.format("%.2f", ((c[2] - c[1]) * row[1].h) / ((c[4] - c[3]) * row[1].w))
            end)())
    end
    rowState("overhead.row")
    -- (2026-12-12, the user's) the edge: standing at the foot by default,
    -- mirrored (the widest deck at the foot, the art turned over, the combat
    -- snippet placing by the foot, tips above); hanging from the top again
    -- as asked, and back
    do
        local function edge(tag)
            local p, at = ovh.points.BOTTOM, "BOTTOM"
            if not p then p, at = ovh.points.TOP, "TOP" end
            local row = ns.overheadUnitRow
            local c = decks[1].left.coords or {}
            print(tag, "anchor=" .. tostring(p and (at .. ">" .. tostring(p[2]) .. "(" .. tostring(p[4]) .. ")"))
                .. " " .. tostring(p and p[1] == UIParent),
                "art up=" .. tostring((c[3] or 0) > (c[4] or 0)),
                "snippet=" .. tostring(row.attrs.pt) .. ">" .. tostring(row.attrs.rel) .. "*" .. tostring(row.attrs.sgn))
            deckState(tag .. " decks")
            cellState(tag .. " cells")
            rowState(tag .. " row")
            -- (2026-12-12, the user's) the console at least 20 over the
            -- standing overhead's top tier, however many tiers show
            -- (the passes pin the console's rectangle: read from its anchor,
            -- in design units, both at scale 1 here)
            local cp = ns.console.points.BOTTOM
            local foot = cp and cp[4] * (tonumber(ns.db.consoleScale) or 1) or -1
            local up = ovh.points.BOTTOM
            local top = up and (up[4] + ovh.h * (tonumber(ns.db.overheadScale) or 1)) or nil
            print(tag .. " console", string.format("room=%d consoleFoot=%d overheadTop=%s gap=%s",
                ns.OverheadRoom(), math.floor(foot + 0.5), tostring(top),
                top and tostring(math.floor(foot - top + 0.5)) or "hangs"))
        end
        edge("overhead.edge bottom")
        ns.SetOption("overheadEdge", "top")
        edge("overhead.edge top")
        ns.SetOption("overheadEdge", "bottom")
        edge("overhead.edge bottom again")
    end
    -- each icon edged in gold outside, black inside, both behind the icon
    do
        local btn = ns.overheadRow[1]
        local gold, black
        for _, r in ipairs(btn.all_) do
            if r.kind == "Texture" and r.layer == "BACKGROUND" and r.sub == -8 then gold = r end
            if r.kind == "Texture" and r.layer == "BACKGROUND" and r.sub == -7 then black = r end
        end
        local g = gold.gradient
        print("overhead.iconFrame", "gold=" .. gold.points.TOPLEFT[3] .. "," .. gold.points.TOPLEFT[4] .. "/"
            .. gold.points.BOTTOMRIGHT[3] .. "," .. gold.points.BOTTOMRIGHT[4],
            g and string.format("gradient=%s foot=%.3f,%.3f,%.3f top=%.3f,%.3f,%.3f", g[1], g[2][1], g[2][2], g[2][3],
                g[3][1], g[3][2], g[3][3])
                or string.format("solid=%.3f,%.3f,%.3f", gold.color[1], gold.color[2], gold.color[3]),
            "black=" .. tostring(black and black.all == btn and black.color[1] == 0 and black.color[4] == 1),
            "every icon=" .. tostring((function()
                for _, b in ipairs(ns.overheadRow) do if not b.medaluiFrame then return false end end
                return true
            end)()))
    end
    -- Blizzard's yellow autocast corners are faded, by key or by atlas; the shine stays
    local faded, shine = 0, 0
    for i = 1, 10 do
        local o = _G["PetActionButton" .. i].AutoCastOverlay
        if o.cornersTex:GetAlpha() == 0 then faded = faded + 1 end
        if o.Shine:GetAlpha() == 1 and o:GetAlpha() == 1 and o.shown ~= false then shine = shine + 1 end
    end
    print("overhead.autocast", "cornersFaded=" .. faded .. "/10", "shineKept=" .. shine .. "/10")
    print("overhead.parked", "stance=" .. tostring(StanceBar.parent == ns.hidden),
        "stanceEvents=" .. tostring(not StanceBar.unregistered),
        "pet=" .. tostring(PetActionBar.parent == ns.hidden),
        "petEvents=" .. tostring(not PetActionBar.unregistered),
        "totems=" .. tostring(MultiCastActionBarFrame.parent == ns.hidden),
        "totemEvents=" .. tostring(not MultiCastActionBarFrame.unregistered))

    -- focus alone: the upper deck, the tray under it; then the pet joins, on
    -- a deck of its own between them (2026-11-23: focus and target of target
    -- moved up off the pet's deck)
    page.settings.topToT:Set(false)
    page.settings.topPet:Set(false)
    deckState("overhead.focusOnly")
    cellState("overhead.focusOnly.cells")
    rowState("overhead.focusOnly.row")
    page.settings.topPet:Set(true)
    deckState("overhead.focusPet")
    cellState("overhead.focusPet.cells")
    rowState("overhead.focusPet.row")
    page.settings.topToT:Set(true)
    -- the pet alone over the full row (the 2026-11-01 screenshot): the row's
    -- tray is wider than one cell's deck, so the deck grows; the cell keeps its
    -- width, centred (2026-11-02: a stretched pet ran under the ToT)
    page.settings.topFocus:Set(false)
    page.settings.topToT:Set(false)
    deckState("overhead.petOnly")
    cellState("overhead.petOnly.cells")
    -- and focus over it: the grown pet deck must grow the upper deck in
    -- turn, so the growth runs bottom up
    page.settings.topFocus:Set(true)
    deckState("overhead.focusOverPet")
    cellState("overhead.focusOverPet.cells")
    page.settings.topToT:Set(true)
    -- every deck width a stack can reach keeps the row's total even (centred
    -- on whole pixels) and the cells inside the floor, filling it but for
    -- the rounding (under two pixels a cell: the share's fraction, and a
    -- pixel off each cell to keep the total even)
    local odd, over = 0, 0
    for _, kind in ipairs({ "unit" }) do
        for n = 1, 5 do
            local least = n * A.cell[kind] + (n - 1) * A.gap + 2 * A.side + 2 * A.margin
            for w = least, least + 400, 2 do
                local cw = ns.OverheadCellWidth(kind, n, w)
                local total = n * cw + (n - 1) * A.gap
                if total % 2 == 1 then odd = odd + 1 end
                local floor = w - 2 * A.side - 2 * A.margin
                if total > floor or floor - total >= 2 * n then over = over + 1 end
            end
        end
    end
    print("overhead.cellWidth", "oddTotals=" .. odd, "outOfFloor=" .. over)
    -- a switched-off frame stays off when its unit is there (target exists here)
    local tot = ns.overheadUnits.targettarget
    tot.unit = "target"
    ns.UpdateOverhead()     -- a real unit now: the watch has it
    page.settings.topToT:Set(false)
    watchTick()
    print("overhead.totOff", "shown=" .. tostring(tot.shown))
    tot.unit = "targettarget"
    page.settings.topToT:Set(true)
    -- in combat the cells' secure buttons are not moved; the layout waits
    local b1 = ns.overheadUnits.focus
    local before = b1.points
    inCombat = true
    ns.UpdateOverhead()
    ns.UpdateOverhead()
    local held = b1.points == before
    inCombat = false
    for _, f in ipairs(events.PLAYER_REGEN_ENABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_ENABLED") end
    print("overhead.combat", "held=" .. tostring(held), "after=" .. tostring(b1.points ~= before and b1.shown))

    -- tooltips: under the overhead, below the hovered cell (window/shell.lua's
    -- "down" mark); the game's default anchor (UnitFrame_OnEnter's) put back
    -- under it while the mouse is on its owner
    local function tip(tag, owner, how)
        GameTooltip.owner, GameTooltip.points = nil, {}
        mouseOver = owner
        if how == "enter" then owner.scripts.OnEnter(owner)
        else GameTooltip_SetDefaultAnchor(GameTooltip, owner) end
        local t, out = GameTooltip.points, {}
        for point, q in pairs(t) do
            local rel = q[1] == ovh and "overhead" or q[1] and (q[1].GetName and q[1]:GetName()) or tostring(q[1])
            table.insert(out, string.format("%s>%s.%s(%.1f,%.1f)", point, tostring(rel), tostring(q[2]), q[3] or 0, q[4] or 0))
        end
        table.sort(out)
        -- where the owner's centre is across from the overhead's, in the tooltip's scale
        local want = "-"
        if owner.parent == ovh or owner.parent and owner.parent.parent == ovh then
            local o, r = resolve(ovh), resolve(owner)
            want = string.format("%.1f", ((r[1] + r[3]) - (o[1] + o[3])) / 2 / scaleOf(GameTooltip))
        end
        print(tag, table.concat(out, " "), "cellAt=" .. want,
            "owner=" .. tostring(GameTooltip.owner == owner), "stub=" .. tostring(owner.stub ~= nil),
            "beside=" .. tostring(MedalUI_TooltipBeside(owner)))
        mouseOver = false
    end
    local units = ns.overheadUnits
    -- the screen's width, as the game has it: the marks' side is read from where a frame is
    local wide = UIParent.w
    do
        local u = resolve(UIParent)
        UIParent.w = u[3] - u[1]
    end
    tip("overhead.tip.focus", units.focus)
    tip("overhead.tip.tot", units.targettarget)
    tip("overhead.tip.tray", PetActionButton1)
    tip("overhead.tip.enter", units.pet, "enter")
    local said = MedalUI_TooltipSpec(GameTooltip)
    print("overhead.tip.enter words", tostring(said and said.title), tostring(said and said[1] and said[1][2]))
    -- (2026-12-02) its key row: Alt + left drag, greyed in combat
    local drag = said and said[2]
    print("overhead.tip.enter key", drag and table.concat({ tostring(drag[1]), tostring(drag[2]), tostring(drag[3]),
        tostring(drag[4]) }, " ") .. " off=" .. tostring(drag.off))
    -- a real unit: the game's UnitFrame_OnEnter (its default anchor, then the unit)
    -- (2026-12-02) and its redraw, as the game's: SetUnit again, the lines
    -- added after it gone, UpdateTooltip set back to the game's own
    local was, wasUp, stub = UnitFrame_OnEnter, UnitFrame_UpdateTooltip, units.focus.stub
    function UnitFrame_UpdateTooltip(self)
        GameTooltip_SetDefaultAnchor(GameTooltip, self)
        GameTooltip.unit = self.unit
        self.UpdateTooltip = UnitFrame_UpdateTooltip
    end
    UnitFrame_OnEnter = UnitFrame_UpdateTooltip
    units.focus.stub, GameTooltip.unit = nil, nil
    local keyLines, double = {}, GameTooltip.AddDoubleLine
    GameTooltip.AddDoubleLine = function(self, a, ...)
        keyLines[#keyLines + 1] = (tostring(a):gsub("|T.-mouse%-(%a+).-|t", "(%1)"))
        return double(self, a, ...)
    end
    -- (2026-12-12) the entry and the redraws never take the default anchor
    -- (in game refused: "anchor family connection")
    local anchors, setDefault, setUnit = 0, GameTooltip_SetDefaultAnchor, rawget(GameTooltip, "SetUnit")
    GameTooltip_SetDefaultAnchor = function(...) anchors = anchors + 1; return setDefault(...) end
    GameTooltip.SetUnit = function(self, u) self.unit = u; return true end    -- as the game's: true, a unit shown
    tip("overhead.tip.unit", units.focus, "enter")
    local entered = #keyLines
    for _ = 1, 3 do if units.focus.UpdateTooltip then units.focus:UpdateTooltip() end end
    GameTooltip_SetDefaultAnchor, GameTooltip.SetUnit = setDefault, setUnit
    print("overhead.tip.unit default anchors", anchors)
    GameTooltip.AddDoubleLine = double
    print("overhead.tip.unit redrawn", "keys at entry=" .. entered, "after 3 redraws=" .. #keyLines,
        "still ours=" .. tostring(units.focus.UpdateTooltip ~= UnitFrame_UpdateTooltip))
    print("overhead.tip.unit words", tostring(GameTooltip.unit), "keys=" .. table.concat(keyLines, " / "))
    UnitFrame_OnEnter, UnitFrame_UpdateTooltip, units.focus.stub = was, wasUp, stub
    -- someone else's SetPoint while the mouse is on it: back under the overhead
    GameTooltip.points = {}
    mouseOver = units.focus
    GameTooltip:SetOwner(units.focus, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    GameTooltip:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -13, 64)
    -- (2026-12-12) under it hanging, over it standing (overheadEdge)
    local held = GameTooltip.points.TOP or GameTooltip.points.BOTTOM
    print("overhead.tip.again", "under=" .. tostring(held ~= nil and held[1] == ovh),
        "corner=" .. tostring(GameTooltip.points.BOTTOMRIGHT ~= nil))
    mouseOver = false
    -- a detached cell: beside its own holder, towards the middle, not under the overhead
    page.settings.detachFocus:Set(true)
    ns.UpdateOverhead()
    tip("overhead.tip.detached", units.focus)
    page.settings.detachFocus:Set(false)
    ns.UpdateOverhead()
    UIParent.w = wide

    -- simulating a class with no stances (the 2026-11-01 hunter): no invented
    -- stance slots, so the pet bar alone is centred in the tray
    shapeshiftForms = 0
    ns.UpdateOverhead()
    rowState("overhead.simHunter.row")
    -- (2026-12-12, the user's screenshot) seven pet slots fit the pet's
    -- partition: the bar as wide as it, flush both sides
    for i = 8, 10 do _G["PetActionButton" .. i].shown = false end
    ns.UpdateOverhead()
    rowState("overhead.pet7.row")
    for i = 8, 10 do _G["PetActionButton" .. i].shown = true end
    ns.UpdateOverhead()
    -- no totem bar (a hunter, a warlock): its summon and recall, adopted at
    -- login, stay hidden; Blizzard updates them only while the bar shows
    print("overhead.noTotems", "summon=" .. tostring(MultiCastSummonSpellButton.shown),
        "recall=" .. tostring(MultiCastRecallSpellButton.shown))
    petBar = false
    ns.UpdateOverhead()
    rowState("overhead.simNoPet.row")
    -- a shaman: summon, four elements, recall, as the totem bar has them;
    -- then Ghost Wolf before them, a separator between; then page two
    do
        local bar = MultiCastActionBarFrame
        bar.shown = true
        for _, e in ipairs({ "UPDATE_MULTI_CAST_ACTIONBAR" }) do
            for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e) end
        end
        rowState("overhead.shaman.row")
        local names = {}
        for _, b in ipairs(ns.overheadRow or {}) do table.insert(names, (b:GetName():gsub("MultiCast", ""))) end
        print("overhead.shaman.order", table.concat(names, " "),
            "overlay=" .. tostring(MultiCastActionButton1.overlayTex.alpha),
            "pageParent=" .. tostring(MultiCastActionPage1.parent == ns.overhead),
            -- a button stays in its page, so a hidden page hides its four
            "inPage=" .. tostring(MultiCastActionButton5.parent == MultiCastActionPage2),
            "rings=" .. tostring(MultiCastSummonSpellButtonHighlight.alpha) .. ","
                .. tostring(MultiCastRecallSpellButtonHighlight.alpha))
        -- an element greyed by Blizzard and never coloured back (its OnShow
        -- does not re-register the usable event): the poll colours it from
        -- the action as it is now; short of mana, blue; unusable, grey
        do
            local el, watch = MultiCastActionButton2, ns.overheadTotemWatch
            local function col() local v = el.icon.vertex or {} return table.concat(v, ",", 1, 3) end
            el.icon:SetVertexColor(0.4, 0.4, 0.4)
            watch.scripts.OnUpdate(watch, 0.1)
            local early = col()
            watch.scripts.OnUpdate(watch, 0.1)
            local fixed = col()
            manaShort[el.action] = true
            watch.scripts.OnUpdate(watch, 1)
            local mana = col()
            manaShort[el.action] = nil
            local was = ns.IsUsableAction
            ns.IsUsableAction = function() return false, false end
            watch.scripts.OnUpdate(watch, 1)
            local grey = col()
            ns.IsUsableAction = was
            watch.scripts.OnUpdate(watch, 1)
            print("overhead.shaman.usable", "stuck=" .. early, "polled=" .. fixed, "mana=" .. mana,
                "unusable=" .. grey, "back=" .. col())
        end
        -- an element not learned yet, and no summon spell: the row closes up
        MultiCastActionButton4:Hide()
        MultiCastSummonSpellButton:Hide()
        rowState("overhead.shamanThree.row")
        MultiCastActionButton4:Show()
        MultiCastSummonSpellButton:Show()
        shapeshiftForms = 1
        ns.UpdateOverhead()
        rowState("overhead.shamanWolf.row")
        ChangeMultiCastActionPage(2)
        print("overhead.shaman.page2", tostring(ns.overheadRow[3] and ns.overheadRow[3]:GetName()))
        MultiCastRecallSpellButton_Update(MultiCastRecallSpellButton)
        print("overhead.shaman.recall", "relaid=" .. tostring(MultiCastRecallSpellButton.points.LEFT == nil))
        ChangeMultiCastActionPage(1)
        -- an element's flyout and its arrow open below the button
        local fly, el = MultiCastFlyoutFrame, MultiCastActionButton2
        -- before it opens: Blizzard's own field for the button it opens from
        -- is "parent", which in this mock is also the frame's parent
        local under = fly:GetParent() == ns.overhead
        local function tc(t) return t.coords[3] .. "," .. t.coords[4] end
        MultiCastFlyoutFrameOpenButton_Show(MultiCastFlyoutFrameOpenButton, "slot", el)
        local arrow = MultiCastFlyoutFrameOpenButton.points
        MultiCastFlyoutFrame_ToggleFlyout(fly, "slot", el)
        local function at(f, p)
            local pt = f.points[p]
            return pt and (p .. ">" .. (pt[1] == el and "el" or pt[1] == fly and "fly"
                or tostring(pt[1] and pt[1]:GetName())) .. "." .. pt[2] .. "," .. pt[4]) or "-"
        end
        local c = MultiCastFlyoutFrameCloseButton
        print("overhead.shaman.flyout", at(fly, "TOP"), "bottom=" .. at(fly, "BOTTOM"),
            "first=" .. at(fly.buttons[1], "TOP"), "close=" .. at(c, "BOTTOM"), "cap=" .. at(fly.top, "BOTTOM"),
            "top=" .. tc(fly.top), "middle=" .. tc(fly.middle), "closeTc=" .. tc(c.normalTexture),
            "under=" .. tostring(under))
        local icons = {}
        for _, b in ipairs(fly.buttons) do table.insert(icons, b.icon.coords[1] .. "-" .. b.icon.coords[2]) end
        print("overhead.shaman.flyout icons", table.concat(icons, " "))
        print("overhead.shaman.arrow", arrow.TOP and "below" or "above", "bottom=" .. tostring(arrow.BOTTOM ~= nil),
            "tc=" .. tc(MultiCastFlyoutFrameOpenButton.normalTexture))
        -- a flyout's tooltips: beside the totem hovered (under the overhead
        -- they covered the flyout), right, or left as its option says
        tip("overhead.tip.flyout", fly.buttons[2])
        -- (2026-12-07, the user's) the calls' list: beside each call, in a
        -- row to its right, its page's totems; an element's list has none
        ;(function()
            MultiCastFlyoutFrame_ToggleFlyout(fly, "slot", el)
            local oldTex = GetActionTexture
            GetActionTexture = function(a) return "tex" .. a end
            local hidden = MultiCastActionButton8
            hidden:Hide()
            MultiCastFlyoutFrame_ToggleFlyout(fly, "page", MultiCastSummonSpellButton)
            local said = {}
            for _, b in ipairs(fly.buttons) do
                local row, cells = nil, {}
                for _, kid in ipairs({ b:GetChildren() }) do if kid.cells then row = kid end end
                if row then
                    for _, c in ipairs(row.cells) do
                        if c.shown then cells[#cells + 1] = tostring(c.icon.texture):gsub("^tex", "") end
                    end
                end
                local pt = row and row.points.LEFT
                said[#said + 1] = b.page .. ":" .. table.concat(cells, ",")
                    .. (pt and (" " .. (pt[1] == b and "beside" or "?") .. "." .. pt[2]) or " none")
                    .. (row and (" shown=" .. tostring(row.shown) .. " mouse=" .. tostring(row.mouse)) or "")
            end
            print("overhead.shaman.calls", table.concat(said, " | "))
            local shown = {}
            for _, b in ipairs(fly.buttons) do if b.shown then shown[#shown + 1] = b.page end end
            print("overhead.shaman.calls list", "shown=" .. table.concat(shown, ",") .. " h=" .. tostring(fly.h)
                .. " first=" .. tostring(fly.buttons[2].points.TOP and fly.buttons[2].points.TOP[2]))
            tip("overhead.tip.calls", fly.buttons[2])
            MultiCastFlyoutFrame_ToggleFlyout(fly, "page", MultiCastSummonSpellButton)
            MultiCastFlyoutFrame_ToggleFlyout(fly, "slot", el)
            local left = 0
            for _, b in ipairs(fly.buttons) do
                for _, kid in ipairs({ b:GetChildren() }) do if kid.cells and kid.shown then left = left + 1 end end
            end
            print("overhead.shaman.calls slot", "rows=" .. left)
            MultiCastFlyoutFrame_ToggleFlyout(fly, "slot", el)
            hidden:Show()
            GetActionTexture = oldTex
        end)()
        page.settings.overheadFlyoutTips:Set("left")
        tip("overhead.tip.flyout left", fly.buttons[2])
        page.settings.overheadFlyoutTips:Set("right")
        MultiCastFlyoutFrame_ToggleFlyout(fly, "slot", el)
        MultiCastFlyoutFrameOpenButton:Hide()
        bar.shown, shapeshiftForms = false, 0
        ns.UpdateOverhead()
        rowState("overhead.shamanGone.row")
        print("overhead.shamanGone", "summon=" .. tostring(MultiCastSummonSpellButton.shown),
            "recall=" .. tostring(MultiCastRecallSpellButton.shown))
    end
    -- not simulating: nothing to show; then a pet arrives (UNIT_PET for the
    -- player) with its bar, and the row stands alone at the top
    page.settings.simParty:Set(false)
    settleFades()       -- the emptied overhead fades out before it hides
    print("overhead.solo", "shown=" .. tostring(ovh.shown))
    rowState("overhead.solo.row")
    petBar = true
    -- shown without firing OnShow: the adopted-button hook would relayout on
    -- its own and hide whether UNIT_PET reaches the layout at all
    for i = 1, 10 do _G["PetActionButton" .. i].shown = true end
    for _, f in ipairs(events.UNIT_PET or {}) do f.scripts.OnEvent(f, "UNIT_PET", "player") end
    print("overhead.petArrives", "shown=" .. tostring(ovh.shown))
    rowState("overhead.petArrives.row")
    -- gone, then back with nothing showing its buttons (2026-11-11: a shaman
    -- possessing the Steam Tonk, its controls missing from the tray)
    petBar = false
    for _, f in ipairs(events.UNIT_PET or {}) do f.scripts.OnEvent(f, "UNIT_PET", "player") end
    rowState("overhead.petGone.row")
    petBar = true
    for _, f in ipairs(events.UNIT_PET or {}) do f.scripts.OnEvent(f, "UNIT_PET", "player") end
    rowState("overhead.petBack.row")
    petBar = false
    page.settings.simParty:Set(true)

    -- 6. The simulation panel: shown while simulating, a tab per set of
    -- frames; its buttons by id (ns.simButtons)
    local sp = _G.MedalUISimPanel
    local spb = ns.simButtons
    local function press(id)
        assert(spb[id], "no sim button " .. id)
        spb[id].scripts.OnClick(spb[id], "LeftButton")
    end
    -- the tabs, then the buttons the panel shows: those of the tab shown
    local function panelState(tag)
        local out = {}
        for _, b in ipairs(spb) do
            local page = b.parent ~= sp and b.parent
            if not page or page.shown then
                table.insert(out, string.format("%s=%s%s%s", b.id, b.label.text, b.on.shown and "*" or "",
                    b.alpha == 0.4 and "(off)" or ""))
            end
        end
        print(tag, "shown=" .. tostring(sp.shown), "h=" .. tostring(sp.h), table.concat(out, " "))
    end
    local function overhead(tag)
        local out = {}
        for _, u in ipairs({ "pet", "focus", "targettarget" }) do
            local b = ns.overheadUnits[u]
            if b and b.shown then
                table.insert(out, string.format("%s:%s,hp=%s", u, tostring(b.name.text), tostring(b.health.value)))
            end
        end
        print(tag, #out .. " " .. table.concat(out, " "))
    end
    local function members(tag)
        local out = {}
        for i = 1, 4 do
            local b = ns.units["party" .. i]
            local st = b.statusWidget
            local s = st.shown and st.icon.coords and string.format("%.2f", st.icon.coords[1]) or "-"
            table.insert(out, string.format("p%d:%s,hp=%s,value=%s,dead=%s,a=%.2f,check=%s", i,
                tostring(b.shown), tostring(b.health.value), tostring(b.value.text), tostring(b.dead.shown),
                b.alpha or 1, s))
        end
        print(tag, table.concat(out, " "))
    end
    local function raid(tag)
        local out = {}
        for _, f in ipairs(ns.raidBox.all_ or {}) do
            if f.stub and f.shown then
                table.insert(out, string.format("%s:hp=%s,%s%s%s%s%s%sa=%.2f", f.stub.name, tostring(f.health.value),
                    f.stub.dead and "dead," or "", f.stub.offline and "offline," or "",
                    f.stub.inRange == false and "away," or "",
                    f.dispelGlow and f.dispelGlow.shown and "glow," or "",
                    f.ccWidget and f.ccWidget.shown and "cc," or "",
                    f.bossDebuff and f.bossDebuff.shown and "boss," or "", f.alpha or 1))
            end
        end
        print(tag, #out .. " " .. table.concat(out, " "))
    end
    local function enemies(tag)
        local out = {}
        for _, kind in ipairs({ "Boss", "Arena" }) do
            for i = 1, 5 do
                local b = _G["MedalUI" .. kind .. "GroupUnit" .. i]
                if b and b.shown and b.stub then
                    table.insert(out, string.format("%s%d:hp=%s%s", kind, i, tostring(b.health.value),
                        b.stub.dead and ",dead" or ""))
                end
            end
        end
        print(tag, #out .. " " .. table.concat(out, " "))
    end
    local function wait(seconds)
        for _ = 1, math.floor(seconds / 0.1 + 0.5) do sp.scripts.OnUpdate(sp, 0.1) end
    end
    print("simPanel.box", string.format("w=%s h=%s", tostring(sp.w), tostring(sp.h)),
        "strata=" .. tostring(sp.strata), "point=" .. tostring(sp.points.LEFT and sp.points.LEFT[2]))
    panelState("simPanel")
    -- every button inside its page (or the panel's margin), every tab
    local function fit()
        local out = {}
        for _, b in ipairs(spb) do
            local pt = b.points.TOPLEFT
            local x = pt and pt[3] or 0
            local inner = b.parent == sp and sp.w - 12 or b.parent.w
            local left = b.parent == sp and 12 or 0
            if x < left or x + b.w > inner + 0.01 then
                table.insert(out, string.format("%s(%s..%s of %s)", b.id, x, x + b.w, inner))
            end
        end
        return #out == 0 and "all inside" or table.concat(out, " ")
    end
    print("simPanel.fit", fit())
    members("simPanel.members")
    -- the party: one member at a time
    press("party.dead.1")
    press("party.away.2")
    press("party.offline.3")
    panelState("simPanel.dead1 away2 offline3")
    members("simPanel.members set")
    press("party.dead.1")
    press("party.away.2")
    press("party.offline.3")
    members("simPanel.members restored")
    -- health, click by click: 85 is not in the cycle, so 100, then 60, 25, 100
    for k = 1, 4 do
        press("party.health.1")
        members("simPanel.health " .. k)
    end
    page.settings.partyRange:Set(0)
    panelState("simPanel.range fade off")
    page.settings.partyRange:Set(40)
    -- two members: the others go, and their columns switch off
    press("party.count.less")
    press("party.count.less")
    panelState("simPanel.two members")
    members("simPanel.two members")
    press("party.count")
    print("simPanel.count none-or-all", spb["party.count"].label.text)
    press("party.count")
    press("party.count.more")
    press("party.count.more")
    press("party.count.more")
    members("simPanel.four again")
    -- the party's auras
    local function partyAuras(tag)
        local out = {}
        for i = 1, 4 do
            local b = ns.units["party" .. i]
            local o = {}
            if b.dispelGlow and b.dispelGlow.shown then table.insert(o, "glow") end
            if b.ccWidget and b.ccWidget.shown then table.insert(o, "cc") end
            if b.bossDebuff and b.bossDebuff.shown then table.insert(o, "boss") end
            local n = 0
            n = n + #harnessRowShows(b.buffWidgets)
            if n > 0 then table.insert(o, "buffs=" .. n) end
            table.insert(out, "p" .. i .. ":" .. (#o > 0 and table.concat(o, ",") or "-"))
        end
        print(tag, table.concat(out, " "))
    end
    partyAuras("simPanel.party auras")
    press("party.aura.cc")
    press("party.aura.buffs")
    panelState("simPanel.party auras cc,buffs off")
    partyAuras("simPanel.party auras cc,buffs off")
    press("party.count.less")
    press("party.count.less")
    press("party.aura.cc")
    partyAuras("simPanel.party auras two members")
    press("party.aura.cc")
    press("party.count.more")
    press("party.count.more")
    press("party.aura.cc")
    press("party.aura.buffs")

    -- the raid: whole sets, each toggle on at least one cell
    press("tab.raid")
    panelState("simPanel.raid")
    raid("simPanel.raid cells")
    press("raid.dead")
    press("raid.offline")
    press("raid.away")
    press("raid.hurt")
    raid("simPanel.raid dead offline away whole")
    press("raid.groups.less")
    raid("simPanel.raid one group")
    press("raid.groups")
    raid("simPanel.raid eight groups")
    press("raid.groups")
    press("raid.groups.more")
    page.settings.raidRange:Set(0)
    page.settings.bgRange:Set(0)
    panelState("simPanel.raid range fade off")
    raid("simPanel.raid range fade off")
    page.settings.raidRange:Set(40)
    page.settings.bgRange:Set(40)
    press("raid.dead")
    press("raid.offline")
    press("raid.away")
    press("raid.hurt")
    raid("simPanel.raid back")

    -- the enemies
    press("tab.enemies")
    panelState("simPanel.enemies")
    enemies("simPanel.enemies")
    overhead("simPanel.enemies overhead")
    press("enemies.bosses.more")
    press("enemies.bosses.more")
    press("enemies.bosses.more")
    press("enemies.arena.less")
    press("enemies.dead")
    panelState("simPanel.enemies five bosses, two arena, dead")
    enemies("simPanel.enemies five bosses, two arena, dead")
    -- bosses are the Boss widget's: the overhead keeps its own
    overhead("simPanel.enemies five bosses overhead")
    press("enemies.bosses")
    press("enemies.bosses")
    for _ = 1, 3 do press("enemies.bosses.less") end
    press("enemies.arena.more")
    press("enemies.dead")
    enemies("simPanel.enemies back")

    -- the overhead
    press("tab.overhead")
    panelState("simPanel.overhead")
    overhead("simPanel.overhead")
    press("overhead.focus")
    press("overhead.hurt")
    overhead("simPanel.overhead no focus, whole")
    press("overhead.focus")
    press("overhead.hurt")
    press("tab.party")

    -- a ready check: all waiting, then one answer each STEP, then cleared
    press("party.ready")
    panelState("simPanel.ready")
    members("ready.start")
    wait(1.2)
    members("ready.two answered")
    wait(1.2)
    members("ready.all answered")
    wait(2.0)
    members("ready.held")
    wait(1.6)
    members("ready.cleared")
    panelState("simPanel.after ready")
    -- a role check, cut short by a fight; party4 is a real member here
    -- (no stub), who answers for themselves and is left alone
    local p4stub = ns.units.party4.stub
    ns.units.party4.stub = nil
    press("party.role")
    ns.units.party4.stub = p4stub
    panelState("simPanel.role")
    wait(0.6)
    members("role.one answered")
    for _, f in ipairs(events.PLAYER_REGEN_DISABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_DISABLED") end
    for _, f in ipairs(events.PLAYER_REGEN_ENABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_ENABLED") end
    members("role.fight")
    panelState("simPanel.after fight")
    -- a check under way when the simulation ends is cleared with it
    press("party.ready")
    press("end")
    print("simPanel.ended", "simParty=" .. tostring(ns.db.simParty), "shown=" .. tostring(sp.shown))
    members("ended")
    page.settings.simParty:Set(true)
    panelState("simPanel.again")
end
return true
