-- tools/harness/widgets.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local args, classOf, events, isSecret, ns, secret, watchTick = H.args, H.classOf, H.events, H.isSecret, H.ns, H.secret, H.watchTick
if args[2] == "widgets" or args[3] == "widgets" then
    local S = page.settings
    -- the client's auras on the units here, where the client has them ("modern")
    local held = {}
    if C_UnitAuras then
        local saved = C_UnitAuras.GetAuraDataByIndex
        local function data(a)
            return a and { auraInstanceID = a.id, icon = a.icon, spellId = a.spellId, isHarmful = a.isHarmful,
                applications = 0, duration = a.duration or 0, expirationTime = a.expirationTime or 0 }
        end
        -- in combat the client may refuse a filter's read (held[unit].refuse)
        -- or hand back a secret for the aura (held[unit].secret); its whole
        -- list may be refused too (held[unit].noList)
        C_UnitAuras.GetAuraDataByIndex = function(unit, i, filter)
            if not held[unit] then return saved(unit, i, filter) end
            local open = harnessAuraSecure
            if not open and held[unit].refuse and held[unit].refuse[filter] then error("refused") end
            local a = held[unit][filter] and held[unit][filter][i]
            if a and not open and held[unit].secret and held[unit].secret[filter] then return secret() end
            return data(a)
        end
        local savedList = C_UnitAuras.GetUnitAuras
        C_UnitAuras.GetUnitAuras = function(unit, filter, ...)
            if not held[unit] then return savedList and savedList(unit, filter, ...) end
            if held[unit].noList and not harnessAuraSecure then error("refused") end
            local out = {}
            for i, a in ipairs(held[unit][filter] or {}) do out[i] = data(a) end
            return out
        end
        local savedIds, savedById = C_UnitAuras.GetUnitAuraInstanceIDs, C_UnitAuras.GetAuraDataByAuraInstanceID
        C_UnitAuras.GetUnitAuraInstanceIDs = function(unit, filter)
            if not held[unit] then return savedIds and savedIds(unit, filter) end
            local out = {}
            for i, a in ipairs(held[unit][filter] or {}) do out[i] = a.id end
            return out
        end
        C_UnitAuras.GetAuraDataByAuraInstanceID = function(unit, id)
            if not held[unit] then return savedById and savedById(unit, id) end
            for _, list in pairs(held[unit]) do
                for _, a in ipairs(type(list) == "table" and list or {}) do
                    if a.id == id then return data(a) end
                end
            end
        end
    end
    local exists = {}
    local realExists = UnitExists
    function UnitExists(u) return exists[u] or realExists(u) end
    local realName = UnitName
    function UnitName(u) return realName(u) or (u:match("^raid%d") and "Raider" .. u:match("%d+")) or u end
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local function n(v) return string.format("%.0f", v) end
    local function at(f, box)
        local r, b = resolve(f), resolve(box)
        return n(r[1] - b[1]) .. "," .. n(b[2] - r[2]) .. " " .. n(r[3] - r[1]) .. "x" .. n(r[4] - r[2])
    end
    -- a header: its title (~ when bare, no grip) where it is
    local function tabs(box)
        local o = {}
        for _, t in ipairs(box.tabs) do
            if t.shown then
                table.insert(o, (t.title and "" or "~") .. t.label.text .. "@" .. at(t, box))
            end
        end
        return table.concat(o, " | ")
    end
    local function widget(tag, box)
        local p = box:GetPoint()
        local _, _, rp, x, y = box:GetPoint()
        print("  " .. tag, "shown=" .. tostring(box.shown), "by=" .. tostring(box.shownBy),
            "at=" .. tostring(p) .. ">" .. tostring(rp) .. "," .. tostring(x) .. "," .. tostring(y),
            "holder=" .. n(box.w) .. "x" .. n(box.h), "skin=" .. n(box.skin.w) .. "x" .. n(box.skin.h),
            "tabs " .. tabs(box))
    end
    local function party(tag)
        local o = {}
        local pb = ns.partyPlayer
        if pb and pb.inBox then
            table.insert(o, "player:box " .. at(pb, ns.partyBox))
        end
        for i = 1, 4 do
            local b = ns.units["party" .. i]
            local where = b.parent == ns.partyBox and "box " .. at(b, ns.partyBox)
                or "console " .. at(b, ns.console)
            table.insert(o, i .. ":" .. where)
        end
        print("  party " .. tag, table.concat(o, " | "), "role1=" .. tostring(ns.units.party1.roleFrame.points.CENTER
            and ns.units.party1.roleFrame.points.CENTER[2]), "reverse2=" .. tostring(ns.units.party2.health.reverse))
    end
    local function art()
        for _, r in ipairs(all) do
            local t = type(r.texture) == "string" and r.texture:match("(console%-%a+)$")
            if t == "console-solo" or t == "console-group" then return t end
        end
        return "none"
    end
    local function state(tag)
        stateTick()
        watchTick()
        print("widgets " .. tag,
            "sim=" .. tostring(ns.db.simParty), "art=" .. art())
        widget("party", ns.partyBox)
        party("buttons")
        widget("raid", ns.raidBox)
        widget("boss", ns.bossBox)
        widget("arena", ns.arenaBox)
        -- the level: party1's where its layout put it, the first boss's
        local function level(b)
            local r = b and b.levelText
            if not r then return "none" end
            local p, to, rp, x, y = r:GetPoint(1)
            local on = to == b.health and "health" or to == b.power and "power" or to == b.text and "text" or "other"
            local c = r.textColor or {}
            return string.format("%s>%s.%s,%s,%s text=%s colour=%.2f,%.2f,%.2f shown=%s", tostring(p), on,
                tostring(rp), tostring(x), tostring(y), tostring(r.text), c[1] or 0, c[2] or 0, c[3] or 0,
                tostring(b.shown))
        end
        print("  level " .. tag, "party1 " .. level(ns.units.party1), "| boss1 " .. level(MedalUIBossUnit1))
    end
    -- the game's header: a button per member of its group, configured by
    -- its initialConfigFunction, then given its unit
    local made = {}
    local function fillHeaders()
        for g, h in ipairs(ns.raidHeaders) do
            local k = 0
            for i, m in ipairs(raidRoster) do
                if m[2] == g then
                    k = k + 1
                    local name = h.name .. "UnitButton" .. k
                    local b = _G[name] or CreateFrame("Button", name, h, "SecureUnitButtonTemplate")
                    if not made[b] then
                        made[b] = true
                        setfenv(assert(loadstring(h.attrs.initialConfigFunction)), { self = b })()
                    end
                    b:ClearAllPoints()
                    b:SetPoint("TOPLEFT", h, "TOPLEFT", 0, -(k - 1) * (b.h + 3))
                    b:SetAttribute("unit", "raid" .. i)
                    b.scripts.OnAttributeChanged(b, "unit", "raid" .. i)
                    b:Show()
                end
            end
        end
    end
    local function raid(tag)
        local o = {}
        for g, h in ipairs(ns.raidHeaders) do
            for _, b in ipairs(h.all_ or {}) do
                if made[b] and b.shown then
                    table.insert(o, g .. ":" .. tostring(b.unit) .. "@" .. at(b, ns.raidBox) .. " "
                        .. tostring(b.name.text))
                end
            end
        end
        print("  raid " .. tag, table.concat(o, " | "))
    end

    harnessHolds["group:party"] = grouped
    state("login")
    -- the cells' look (groups/box.lua, 2026-11-27): shades, light and band
    -- on every group cell, none on the console's own; the texts outlined on
    -- the band; a group cell's power muted further; the band under the
    -- texts, so the dead look takes it with them
    do
        local function grad(t)
            local g = t and t.gradient
            if not g then return t and ("flat" .. string.format("%.2f", (t.color or {})[4] or 0)) or "none" end
            return g[1] .. string.format(" %.2f>%.2f", (g[2] or {})[4] or 0, (g[3] or {})[4] or 0)
        end
        local function font(r)
            local f = r and r.font
            return f and (tostring(f[2]) .. "/" .. tostring(f[3])) or "none"
        end
        local function pt(r)
            local p, to, rp, x, y = r:GetPoint(1)
            local b = r.parent and r.parent.parent
            local on = b and (to == b.health and "health" or to == b.value and "value" or to == b and "frame")
                or "other"
            return tostring(p) .. ">" .. tostring(on) .. "." .. tostring(rp) .. "," .. tostring(x) .. "," .. tostring(y)
        end
        local function look(tag, b)
            if not b then print("  look " .. tag, "none") return end
            local band = b.band
            local pc = b.power and b.power.barColor or {}
            print("  look " .. tag, "on=" .. tostring(b.cellLook), "shade=" .. grad(b.healthShade),
                "power shade=" .. grad(b.powerShade),
                "light=" .. tostring(b.healthLight and b.healthLight.h),
                "band=" .. (band and (tostring(band.body.parent == b.text) .. " "
                    .. tostring(band.body.h) .. "+" .. grad(band.top)) or "none"),
                "name=" .. font(b.name) .. " " .. pt(b.name), "value=" .. font(b.value) .. " " .. pt(b.value),
                "power=" .. string.format("%.2f,%.2f,%.2f", pc[1] or 0, pc[2] or 0, pc[3] or 0))
        end
        -- the box's header strip (gen_frames.py B): the grip's dots and mouse
        -- by its title, the underline fading rightward, the shadow
        local head = ns.partyBox.tabs[1]
        local g = head and head.rule.gradient
        print("  look header", "title=" .. tostring(head and head.title),
            "font=" .. font(head and head.label), "dots=" .. tostring(head and head.dots[1].shown),
            "mouse=" .. tostring(head and head.mouse), "on surface=" .. tostring(head and
                head.rule:GetParent() == head.surface and head.dots[1]:GetParent() == head.surface),
            "rule=" .. (g and (g[1] .. string.format(" %.2f>%.2f",
                g[2][4], g[3][4])) or grad(head and head.rule)),
            "shadow=" .. tostring(ns.partyBox.shadow))
        look("party1", ns.units.party1)
        look("player", ns.units.player)
        look("target", ns.units.target)
        -- (2026-11-27) the level's badge in the power bar's outer bottom
        -- corner: round the level's words, gone with them, faded with them
        local function badge(tag, b)
            local bg = b.levelBadge and b.levelBadge[1]
            if not bg then print("  look badge " .. tag, "none") return end
            print("  look badge " .. tag, "level=" .. pt(b.levelText) .. " " .. font(b.levelText),
                "power value=" .. pt(b.powerValue) .. " " .. font(b.powerValue),
                "box=" .. tostring(#b.levelBadge) .. " on level=" .. tostring(select(2, bg:GetPoint(1)) == b.levelText),
                "shown=" .. tostring(bg:IsShown()), "alpha=" .. tostring(bg.alpha))
        end
        local pb = ns.units.player
        badge("player", pb)
        badge("target", ns.units.target)
        local realLevel = UnitLevel
        UnitLevel = function() return 0 end     -- (the game's answer when it has none)
        ns.units.player.scripts.OnEvent(pb, "UNIT_LEVEL", "player")
        badge("player, no level", pb)
        pb.levelText:SetAlpha(0)
        badge("player, level hidden", pb)
        pb.levelText:SetAlpha(1)
        UnitLevel = realLevel
        ns.units.player.scripts.OnEvent(pb, "UNIT_LEVEL", "player")
        badge("player, back", pb)
        look("boss1", MedalUIBossUnit1)
        look("arena1", MedalUIArenaUnit1)
        local b = ns.units.party1
        ns.ShowDead(b, "dead")
        print("  look dead", "text alpha=" .. tostring(b.text.alpha), "band under text="
            .. tostring(b.band and b.band.body.parent == b.text))
        ns.ShowDead(b, false)
        print("  look alive", "text alpha=" .. tostring(b.text.alpha))
        -- a member's mana, drawn: the group cell's deeper than the console's
        local was = b.stub
        b.stub = { name = "Isolde", class = "PRIEST", powerType = 0, health = 60, maxHealth = 100,
            power = 50, maxPower = 100 }
        ns.UpdateUnitButton(b)
        local pc = b.power.barColor or {}
        print("  look power drawn", string.format("party1=%.2f,%.2f,%.2f", pc[1] or 0, pc[2] or 0, pc[3] or 0))
        b.stub = was
        if was then ns.UpdateUnitButton(b) end
    end
    -- solo, then in combat one joins (GROUP_ROSTER_UPDATE) and leaves:
    -- the console's party button follows them, its name and the group art
    if not grouped then
        local function member(tag)
            local b = ns.units.party1
            print("widgets " .. tag, "shown=" .. tostring(b.shown), "visible=" .. tostring(b:IsVisible()),
                "name=" .. tostring(b.name.text), "alpha=" .. tostring(b.alpha), "art=" .. art(),
                "at=" .. at(b, ns.console))
        end
        inCombat = true
        fire("PLAYER_REGEN_DISABLED")
        grouped, exists.party1 = true, true
        harnessHolds["group:party"] = true
        fire("GROUP_ROSTER_UPDATE")
        stateTick()
        watchTick()
        member("joined in combat")
        grouped, exists.party1 = false, nil
        harnessHolds["group:party"] = false
        fire("GROUP_ROSTER_UPDATE")
        stateTick()
        watchTick()
        member("left in combat")
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        stateTick()
        watchTick()
        member("after combat")
    end
    HarnessCrowns("  crowns")
    -- the skin to the last member shown, in combat too: one joins, then
    -- goes; then the editor's taller cell
    inCombat = true
    exists.party3 = true
    fire("GROUP_ROSTER_UPDATE")
    watchTick()
    stateTick()
    widget("party joined in combat", ns.partyBox)
    do
        local b = ns.units.party3
        local lo, hi = b.health:GetMinMaxValues()
        print("  party3 joined in combat", "shown=" .. tostring(b.shown), "visible=" .. tostring(b:IsVisible()),
            "alpha=" .. tostring(b.alpha), "name=" .. tostring(b.name.text), "level=" .. tostring(b.levelText.text),
            "health=" .. tostring(b.health.value) .. "/" .. tostring(lo) .. "-" .. tostring(hi),
            "colour=" .. table.concat(b.health.statusColor or b.health.color or {}, ","),
            "inBox=" .. tostring(b.inBox), "parent=" .. tostring(b.parent == ns.partyBox and "box" or "other"))
    end
    exists.party3 = nil
    watchTick()
    widget("party left in combat", ns.partyBox)
    -- the whole party gone (the player left a party of four, 2026-11-11,
    -- [group:party] held on): the box hides, the skin down to the player
    local function four(on)
        for i = 1, 4 do exists["party" .. i] = on end
        fire("GROUP_ROSTER_UPDATE")
        watchTick()
        stateTick()
    end
    harnessHolds["group:party"] = true
    four(true)
    widget("party of four in combat", ns.partyBox)
    grouped = false
    four(nil)
    widget("party gone in combat", ns.partyBox)
    print("  party gone in combat", "player=" .. tostring(ns.partyPlayer.shown),
        "visible=" .. tostring(ns.partyPlayer:IsVisible()))
    harnessHolds["group:party"] = nil
    grouped = true
    watchTick()
    stateTick()
    inCombat = false
    local wasCell = ns.db.editParty
    ns.SetOption("editParty", { cell = { w = 160, h = 50 } })
    widget("party taller cell", ns.partyBox)
    ns.SetOption("editParty", wasCell)
    -- the group frames' Minimal OoC Mode (Shared > Immersion Mode): out of
    -- combat the party box fades, back in combat, while someone is hurt
    -- (not the dead), on mouseover; at nothing without mouseover, out of
    -- the pointer's way. Health secret (modern always): hurt while it
    -- changed in the last 3s. Each step 4s after the last, so none is recent
    do
        local GM, box = ns.groupMinimal, ns.partyBox
        local was = { UnitHealth, UnitIsDeadOrGhost, issecretvalue, box.skin.IsMouseOver, now }
        local hp = {}
        if not modern then UnitHealth = function(u) return hp[u] or 100 end end
        -- someone's health changed: a number, or (modern) only its event
        local function hurt(unit, value)
            hp[unit] = value
            fire("UNIT_HEALTH", unit)
        end
        local function settle()
            GM.watch.scripts.OnUpdate(GM.watch, 0.1)
            for _, list in ipairs({ GM.faders, GM.titles.faders }) do
                for _, f in pairs(list) do
                    for _ = 1, 20 do if f.driver.shown then f.driver.scripts.OnUpdate(f.driver, 0.1) end end
                end
            end
        end
        local function show(tag)
            settle()
            local t = GM.touches[box]
            -- (2026-11-27) the party's title strip: its surface by the
            -- pointer alone, its words whole (no alpha from the box)
            local head = box.tabs[1]
            print("group minimal " .. tag, string.format("party=%.2f raid=%.2f", box:GetAlpha(), ns.raidBox:GetAlpha()),
                "untouchable=" .. tostring(t and t.want), "watch=" .. tostring(GM.watch.shown),
                string.format("title surface=%.2f", head.surface:GetAlpha()) .. " text="
                .. tostring(head.label.ignoreParentAlpha) .. " words=" .. tostring(head.label:GetParent() == head.words))
            now = now + 4
        end
        show("off")
        ns.SetOption("groupMinimal", true)
        show("on, all whole")
        inCombat = true
        fire("PLAYER_REGEN_DISABLED")
        watchTick()
        stateTick()
        show("combat")
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        watchTick()
        stateTick()
        -- in combat the cells are whole; the strip waits for the pointer
        inCombat = true
        fire("PLAYER_REGEN_DISABLED")
        show("combat, title")
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        hurt("party1", 50)
        show("party1 hurt")
        UnitIsDeadOrGhost = function(u) return u == "party1" end
        hurt("party1", 0)
        show("party1 dead")
        UnitIsDeadOrGhost = was[2]
        hp.party1 = nil
        show("party1 whole")
        hurt("player", 60)
        ns.SetOption("groupMinimalHurt", false)
        show("you hurt, hurt off")
        ns.SetOption("groupMinimalHurt", true)
        hurt("player", 60)
        show("you hurt")
        hp.player = nil
        box.skin.IsMouseOver = function() return true end
        show("mouseover")
        box.skin.IsMouseOver = was[4]
        show("mouse gone")
        ns.SetOption("groupMinimalTitleAlpha", 0.4)
        show("title strip at 40%")
        ns.SetOption("groupMinimalTitleAlpha", 0)
        ns.SetOption("groupMinimalMouse", false)
        show("no mouseover, at nothing")
        ns.SetOption("groupMinimalAlpha", 0.3)
        show("no mouseover, at 30%")
        ns.SetOption("groupMinimalAlpha", 0)
        ns.SetOption("groupMinimalMouse", true)
        -- (classic) health made secret: guessed by its change, as modern's
        if not modern then
            issecretvalue = function(v) return v == 77777 end
            UnitHealth = function() return 77777 end
            hurt("party2", 77777)
            print("group minimal secret, party2 just changed", "hurt=" .. tostring(GM.Hurt()))
            now = now + 4
            print("group minimal secret, party2 quiet 4s", "hurt=" .. tostring(GM.Hurt()))
            issecretvalue, UnitHealth = was[3], function(u) return hp[u] or 100 end
        end
        ns.SetOption("groupMinimal", false)
        show("off again")
        -- (the clock back, and every cell drawn again from the real health)
        UnitHealth, now = was[1], was[5]
        for _, u in ipairs({ "player", "target", "party1", "party2" }) do fire("UNIT_HEALTH", u) end
    end
    S.partyPlayer:Set(false)
    widget("party without player", ns.partyBox)
    party("without player")
    S.partyPlayer:Set(true)
    widget("party with player back", ns.partyBox)
    party("with player back")
    -- the lead passes to the first member: no roster change comes with it
    harnessLeader = "party1"
    fire("PARTY_LEADER_CHANGED")
    HarnessCrowns("  crowns, lead passed")
    -- a secret answer wears no crown
    harnessLeader, harnessSecretLeader = nil, "party1"
    fire("PARTY_LEADER_CHANGED")
    HarnessCrowns("  crowns, secret")
    harnessLeader, harnessSecretLeader = "party2", nil
    fire("PARTY_LEADER_CHANGED")
    -- the tab is the grip
    harnessDropAt = { "TOPLEFT", "TOPLEFT", 300.4, -200.6 }
    local tab = ns.partyBox.tabs[1]
    tab.scripts.OnDragStart(tab)
    tab.scripts.OnDragStop(tab)
    print("  dragged", "saved=" .. table.concat(MedalUIDB.global.partyPoint or {}, ","),
        "in a profile=" .. tostring(MedalUIDB.profiles[ns.db.consoleProfile].partyPoint))
    inCombat = true
    harnessDropAt = { "TOPLEFT", "TOPLEFT", 10, -10 }
    tab.scripts.OnDragStart(tab)
    tab.scripts.OnDragStop(tab)
    inCombat = false
    state("dragged in combat: stays")
    -- back to front: the tab, the skin over its foot, the cells
    local pb = ns.partyBox
    print("  levels", "box=" .. pb.level, "tab=" .. tab.level, "skin=" .. pb.skin.level,
        "cell=" .. ns.units.party1.level)
    -- movers only on mouseover: clear until the pointer is over the box or
    -- a tab, or the box is being dragged; each box by its own option
    local function movers(tag)
        ns.UpdateGroupMovers()
        local o = {}
        for _, w in ipairs({ { "party", pb }, { "raid", ns.raidBox }, { "boss", ns.bossBox },
            { "arena", ns.arenaBox } }) do
            table.insert(o, w[1] .. "=" .. tostring(w[2].tabs[1] and w[2].tabs[1].alpha))
        end
        print("  movers " .. tag, table.concat(o, " "))
    end
    movers("default")
    S.partyMoverHover:Set(true)
    movers("party on mouseover")
    mouseOver = pb.skin
    movers("pointer on the box")
    mouseOver = tab
    movers("pointer on the tab")
    mouseOver = false
    pb.moving = true
    movers("dragging")
    pb.moving = nil
    S.partyMoverHover:Set(false)
    movers("party off")
    -- the raid's: the Raid tab's, and in a battleground the Battleground tab's
    S.raidMoverHover:Set(true)
    movers("raid on mouseover")
    local wasInstance = harnessInstance
    harnessInstance = "pvp"
    movers("raid's in a battleground")
    S.bgMoverHover:Set(true)
    movers("battleground's on mouseover")
    harnessInstance = wasInstance
    S.raidMoverHover:Set(false)
    S.bgMoverHover:Set(false)
    S.bossMoverHover:Set(true)
    movers("boss on mouseover")
    S.bossMoverHover:Set(false)
    S.arenaMoverHover:Set(true)
    movers("arena on mouseover")
    S.arenaMoverHover:Set(false)
    -- the range the party fades at
    local wasSim = ns.db.simParty
    S.simParty:Set(true)
    stateTick()
    -- (a real group's members answer for themselves: only the preview's)
    if ns.units.party2.stub then
        local function faded()
            local o = {}
            for i = 1, 4 do
                local b = ns.units["party" .. i]
                if b.alpha and b.alpha < 1 then table.insert(o, b.unit) end
            end
            return table.concat(o, ",")
        end
        -- and the preview's "In range" row dims with the range that counts
        local function rangeRow()
            local r = ns.simButtons and ns.simButtons["party.away.2"]
            if not r then return "row missing" end
            r.scripts.OnClick(r)
            r.scripts.OnClick(r)
            return "row alpha=" .. tostring(r.alpha)
        end
        ns.units.party2.stub.inRange = false
        print("  party faded, in range at 40", faded(), rangeRow())
        S.partyRange:Set(0)
        print("  party faded, range off", faded(), rangeRow())
        S.partyRange:Set(40)
        ns.units.party2.stub.inRange = nil
        ns.UpdatePartyRange()
    end
    S.simParty:Set(wasSim)
    stateTick()

    -- a raid of seven: groups 1 and 3
    raidRoster = { { "A", 1 }, { "B", 1 }, { "C", 1 }, { "D", 3 }, { "E", 3 }, { "F", 3 }, { "G", 3 } }
    for i = 1, 7 do exists["raid" .. i] = true end
    harnessHolds["group:raid"] = true
    fillHeaders()
    fire("GROUP_ROSTER_UPDATE")
    state("raid in groups 1 and 3")
    raid("cells")
    -- the raid's leader in group 3: its cell's crown
    harnessLeader = "raid5"
    fire("PARTY_LEADER_CHANGED")
    local crowned = {}
    for _, h in ipairs(ns.raidHeaders) do
        for _, b in ipairs(h.all_ or {}) do
            if made[b] and b.shown and b.leaderFrame.shown then
                local p, _, rp, x, y = b.leaderFrame:GetPoint(1)
                table.insert(crowned, b.unit .. "@" .. p .. ":" .. rp .. ":" .. x .. "," .. y)
            end
        end
    end
    print("  raid crowns", table.concat(crowned, " "))
    harnessLeader = "party2"
    fire("PARTY_LEADER_CHANGED")
    -- group 5 fills in combat: its column waits
    inCombat = true
    raidRoster[8] = { "H", 5 }
    exists.raid8 = true
    fillHeaders()
    fire("GROUP_ROSTER_UPDATE")
    state("group 5 in combat")
    raid("cells")
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    state("combat over")
    raid("cells")
    -- out of range: the Raid tab's distance, the Battleground tab's in one
    local function faded()
        local o = {}
        for _, h in ipairs(ns.raidHeaders) do
            for _, b in ipairs(h.all_ or {}) do
                if made[b] and b.shown and b.alpha < 1 then table.insert(o, b.unit) end
            end
        end
        return table.concat(o, ",")
    end
    UnitInRange = function(u) return u ~= "raid2", true end
    S.raidRange:Set(0)
    ns.groupFade.scripts.OnUpdate(ns.groupFade, 1)
    print("raid faded, raid's range off", faded())
    harnessInstance = "pvp"
    ns.groupFade.scripts.OnUpdate(ns.groupFade, 1)
    print("raid faded, in a battleground at 40", faded())
    harnessInstance = "none"
    S.raidRange:Set(40)
    ns.groupFade.scripts.OnUpdate(ns.groupFade, 1)
    -- the modern client's answer, a secret: applied untested, by the client
    if issecretvalue then
        UnitInRange = function(u) return setmetatable({ v = u ~= "raid2" }, getmetatable(secret())), secret() end
        ns.groupFade.scripts.OnUpdate(ns.groupFade, 1)
        local bySecret = 0
        for _, h in ipairs(ns.raidHeaders) do
            for _, b in ipairs(h.all_ or {}) do
                if made[b] and b.shown and b.alphaSecret then bySecret = bySecret + 1 end
            end
        end
        print("raid faded, a secret range", faded(), "applied by the client=" .. bySecret)
    end
    UnitInRange = nil
    -- a member sheeped: the client's word on its cell
    if C_UnitAuras then
        held.raid1 = { HARMFUL = { { id = 905, icon = "sheep", spellId = 118, isHarmful = true } } }
        fire("UNIT_AURA", "raid1")
        local b = _G.MedalUIRaidGroup1UnitButton1
        print("raid1 sheeped", "cc=" .. tostring(b.ccWidget.shown and b.ccWidget.icon.texture))
        held.raid1 = nil
        fire("UNIT_AURA", "raid1")
        -- (2026-12-09, the user's: "give raid groups role icons and player
        -- own buffs by default, similar/the same as party") a role given:
        -- its icon on the band's left end, the name after it; none, gone.
        -- Your renew on a member: the buffs row, top left; off by the Raid
        -- tab's Buffs, and in a battleground by its own
        local ugra = UnitGroupRolesAssigned
        local roles = { raid1 = "HEALER", raid5 = "TANK" }
        UnitGroupRolesAssigned = function(u) return roles[u] or "NONE" end
        local function roled(tag)
            local o = {}
            for _, h in ipairs(ns.raidHeaders) do
                for _, c in ipairs(h.all_ or {}) do
                    if made[c] and c.shown and c.roleFrame and c.roleFrame.shown then
                        local tc = c.roleIcon.texCoord or c.roleIcon.coords
                        o[#o + 1] = c.unit .. "=" .. tostring(tc and tc[1])
                    end
                end
            end
            local p, _, rp, x, y = b.roleFrame:GetPoint(1)
            local np = b.name.points and b.name.points.LEFT
            print("raid roles " .. tag, table.concat(o, " "), "raid1 icon " .. p .. ">" .. rp .. " " .. x .. ","
                .. string.format("%.1f", y), "name at " .. tostring(np and np[3]))
        end
        fire("PLAYER_ROLES_ASSIGNED")
        roled("assigned")
        roles.raid1 = nil
        fire("ROLE_CHANGED_INFORM", "A")
        roled("raid1's dropped")
        -- (2026-12-10, the user's: no boss aura on the tanks in a fight)
        -- where this addon's reads are refused, the boss icon is the
        -- client's container, one icon, the boss's or role's debuffs
        -- (isBossOrRoleAura); with none to be had, what showed is held
        do
            local cell = ns.units.party1
            local wasExists, wasRead, wasBoss = UnitExists, C_UnitAuras.GetAuraDataByIndex, ns.db.partyBoss
            ns.db.partyBoss = true
            UnitExists = function(u) return u == "party1" or wasExists(u) end
            local blind, auras = false, {}
            C_UnitAuras.GetAuraDataByIndex = function(u, i, filter)
                if u ~= "party1" then return wasRead(u, i, filter) end
                -- (the client's container reads; this addon is refused)
                if blind and not harnessAuraSecure then error("Auras cannot be accessed when secret") end
                return filter == "HARMFUL" and auras[i] or nil
            end
            local bd = cell.bossDebuff
            local function boss(tag)
                ns.UpdateUnitAuras(cell, true)
                local c, shown = nil, "-"
                for _, x in pairs(bd.liveBossAt or {}) do if x then c = x end end
                if c then
                    local g = c.groups.boss
                    local f = g and g.frames[1]
                    shown = tostring(c.shown ~= false and c:IsShown()) .. " cand=" .. tostring(g and g.cand
                        and g.cand.isBossOrRoleAura) .. " max=" .. tostring(g and g.max) .. " aura="
                        .. tostring(f and f.shown and f.aura and f.aura.name)
                end
                print("boss aura " .. tag, "own=" .. tostring(bd.shown ~= false and bd:IsShown()),
                    "held=" .. tostring(bd.held), "icon=" .. tostring(bd.icon.texture), "client's=" .. shown)
            end
            auras[1] = { auraInstanceID = 91, name = "Sated", icon = "sated", duration = 600,
                expirationTime = GetTime() + 500 }
            auras[2] = { auraInstanceID = 90, name = "Mangle", icon = "mangle", isBossAura = true, applications = 2,
                duration = 30, expirationTime = GetTime() + 20 }
            boss("seen")
            blind = true
            boss("in the fight")
            auras[2] = nil
            boss("fight, gone")
            auras[2] = { auraInstanceID = 92, name = "Overpower", icon = "overpower", isRoleAura = true,
                duration = 10, expirationTime = GetTime() + 8 }
            boss("fight, a role's")
            -- where the client's container is refused: the last seen held
            auras[2] = { auraInstanceID = 90, name = "Mangle", icon = "mangle", isBossAura = true, applications = 2,
                duration = 30, expirationTime = GetTime() + 20 }
            blind = false
            local had = bd.liveBossAt
            bd.liveBossAt = { [math.floor(bd:GetWidth() + 0.5)] = false }
            boss("no container, seen")
            blind = true
            boss("no container, fight")
            bd.expires = GetTime() - 1
            boss("no container, its time up")
            bd.liveBossAt = had
            UnitExists, C_UnitAuras.GetAuraDataByIndex, ns.db.partyBoss = wasExists, wasRead, wasBoss
            blind = false
            ns.UpdateUnitAuras(cell, true)
        end
        -- (2026-12-10, the user's) the group frames by role, in the player's
        -- order: each raid header groups by assigned role (those with none
        -- last); the party's rows sorted out of combat, the player's first
        do
            local function sorted(tag)
                local h = ns.raidHeaders[1]
                local rows = ns.PartyRows and ns.PartyRows() or {}
                local o = {}
                for i = 1, 4 do
                    local u = ns.units["party" .. i]
                    local _, _, _, _, y = u:GetPoint(1)
                    o[#o + 1] = "party" .. i .. "(" .. tostring(UnitGroupRolesAssigned("party" .. i)) .. ")=row "
                        .. tostring(rows[i]) .. "@" .. tostring(y)
                end
                print("group order " .. tag, "option=" .. tostring(ns.db.groupRoleOrder),
                    "raid by=" .. tostring(h:GetAttribute("groupBy")) .. " " .. tostring(h:GetAttribute("groupingOrder")),
                    "header8=" .. tostring(ns.raidHeaders[8]:GetAttribute("groupingOrder")), table.concat(o, " "))
            end
            local inBox = ns.units.party1.inBox
            ns.units.party1.inBox = true
            local ue = UnitExists
            UnitExists = function(u) if u:match("^party%d$") then return u ~= "party4" end return ue(u) end
            roles.party1, roles.party2, roles.party3 = "DAMAGER", "HEALER", "TANK"
            fire("GROUP_ROSTER_UPDATE")
            sorted("as it comes")
            ns.SetOption("groupRoleOrder", "HEALER,TANK,DAMAGER")
            sorted("healers first")
            roles.party1 = nil
            fire("PLAYER_ROLES_ASSIGNED")
            sorted("party1's role dropped")
            ns.SetOption("groupRoleOrder", "TANK,HEALER,DAMAGER")
            roles.party1, roles.party2, roles.party3 = nil, nil, nil
            fire("GROUP_ROSTER_UPDATE")
            -- (2026-12-10, the user's pick from DandersFrames; off by
            -- default) the healthy veiled: party1 read at full and at 60%,
            -- then secret (the client's colour off a curve)
            do
                local c = ns.units.party1
                local uh, uhm, uhp = UnitHealth, UnitHealthMax, UnitHealthPercent
                local hp = 100
                UnitHealth, UnitHealthMax = function() return hp end, function() return 100 end
                local function veil(tag)
                    ns.UpdateGroupCells()
                    local v = c.healthVeil
                    local a = v and v.tex.vertex and v.tex.vertex[4]
                    print("health veil " .. tag, "cell=" .. tostring(c.groupCell),
                        "shown=" .. tostring(v ~= nil and v.shown),
                        "alpha=" .. (isSecret(a) and "secret" or tostring(a)),
                        "over the cell=" .. tostring(v ~= nil and v:GetFrameLevel() > c:GetFrameLevel()))
                end
                veil("off, by default")
                ns.SetOption("groupHealthFade", true)
                veil("full")
                hp = 60
                veil("60%")
                ns.SetOption("groupHealthFadeAt", 50)
                veil("60%, from 50%")
                if modern then
                    UnitHealth, UnitHealthMax = secret, secret
                    UnitHealthPercent = function(_, _, curve)
                        if curve and curve.points then
                            return { GetRGBA = function() return secret(), secret(), secret(), secret() end }
                        end
                        return secret()
                    end
                    veil("secret")
                end
                ns.SetOption("groupHealthFade", false)
                ns.SetOption("groupHealthFadeAt", 100)
                veil("off again")
                UnitHealth, UnitHealthMax, UnitHealthPercent = uh, uhm, uhp
            end
            -- (2026-12-11, the user's: mana standing out) party1's power
            -- strip: on for mana, off for rage (its health takes the room);
            -- healers only by role; full blue; red under 25%, read or the
            -- client's (a colour curve through UnitPowerPercent)
            do
                local c = ns.units.party1
                local upt, up, upm, upp, ugr = UnitPowerType, UnitPower, UnitPowerMax, UnitPowerPercent,
                    UnitGroupRolesAssigned
                local kind, mana, role = 0, 80, "DAMAGER"
                UnitPowerType = function() return kind end
                UnitPower, UnitPowerMax = function() return mana end, function() return 100 end
                UnitGroupRolesAssigned = function(u) if u == "party1" then return role end return "NONE" end
                local function strip(tag)
                    ns.UpdateGroupCells()
                    local col = c.power.barColor
                    print("mana strip " .. tag, "mode=" .. tostring(ns.db.groupPowerShow),
                        "off=" .. tostring(c.powerOff), "power h=" .. tostring(c.power:GetHeight()),
                        "health h=" .. tostring(c.health:GetHeight()),
                        "shade=" .. tostring(c.powerShade and c.powerShade.shown),
                        "colour=" .. (col and (isSecret(col[1]) and "secret" or string.format("%.2f,%.2f,%.2f",
                            col[1], col[2], col[3])) or "-"))
                end
                strip("mana, by default")
                kind = 1
                strip("rage")
                kind = 0
                ns.SetOption("groupPowerShow", "healers")
                strip("healers: a damage dealer's mana")
                role = "HEALER"
                strip("healers: a healer")
                role = "NONE"
                strip("healers: no role, mana")
                ns.SetOption("groupPowerShow", "mana")
                mana = 10
                strip("10% mana")
                ns.SetOption("groupManaLow", 0)
                strip("10%, red never")
                ns.SetOption("groupManaLow", 25)
                ns.SetOption("groupManaBright", false)
                mana = 80
                strip("dimmed")
                ns.SetOption("groupManaBright", true)
                if modern then
                    UnitPower, UnitPowerMax = secret, secret
                    UnitPowerPercent = function(_, _, _, curve)
                        if type(curve) == "table" and curve.AddPoint then
                            return { GetRGB = function() return secret(), secret(), secret() end }
                        end
                        return secret()
                    end
                    strip("secret")
                end
                UnitPowerType, UnitPower, UnitPowerMax, UnitPowerPercent, UnitGroupRolesAssigned = upt, up, upm,
                    upp, ugr
                ns.UpdateGroupCells()
            end
            -- (2026-12-10, the user's pick from PugUnitFrames) a hunter's
            -- pet's mood on its overhead cell
            do
                local pet = ns.overheadCells[1]
                local gph, cls, ue2 = GetPetHappiness, classOf.player, UnitExists
                local happy = 1
                GetPetHappiness = function() return happy end
                classOf.player = "HUNTER"
                UnitExists = function(u) return u == "pet" or ue2(u) end
                local function mood(tag)
                    pet.Mood()
                    print("pet mood " .. tag, "shown=" .. tostring(pet.mood.shown),
                        "coords=" .. table.concat(pet.moodFace.coords or {}, ","),
                        "art=" .. tostring(pet.moodFace.texture):match("[^\\]+$"))
                end
                mood("unhappy")
                happy = 3
                mood("happy")
                ns.SetOption("topPetMood", false)
                mood("option off")
                ns.SetOption("topPetMood", true)
                classOf.player = "MAGE"
                mood("not a hunter")
                GetPetHappiness, classOf.player, UnitExists = gph, cls, ue2
                pet.Mood()
            end
            UnitExists = ue
            ns.units.party1.inBox = inBox
        end
        UnitGroupRolesAssigned = ugra
        held.raid1 = { ["HELPFUL|PLAYER"] = { { id = 909, icon = "renew", spellId = 139 } },
            HELPFUL = { { id = 909, icon = "renew", spellId = 139 } } }
        local function buffed(tag)
            fire("UNIT_AURA", "raid1")
            local p, _, rp = b.buffWidgets[1]:GetPoint(1)
            print("raid buffs " .. tag, "raid1=" .. table.concat(harnessRowShows(b.buffWidgets), ","),
                "at " .. tostring(p) .. ">" .. tostring(rp), "default=" .. tostring(b.buffWidgets.default))
        end
        buffed("your renew")
        ns.SetOption("raidBuffs", false)
        buffed("raid's buffs off")
        harnessInstance = "pvp"
        buffed("in a battleground")
        ns.SetOption("bgBuffs", false)
        buffed("battleground's off")
        harnessInstance = "none"
        ns.SetOption("bgBuffs", true)
        ns.SetOption("raidBuffs", true)
        held.raid1 = nil
        fire("UNIT_AURA", "raid1")
        -- the console's frames hear their own units' auras: an event goes
        -- to the frames registered for its unit only, as the game sends it
        -- (one frame registered unit by unit heard the last only, party4:
        -- the player's and target's rows went stale, 2026-11-13)
        local function unitFire(e, unit)
            for _, f in ipairs(events[e] or {}) do
                if not (f.unitOf and f.unitOf[e]) or f.unitOf[e] == unit then f.scripts.OnEvent(f, e, unit) end
            end
        end
        -- (a friend, your blessing on it: its buffs are From's, Cast by you)
        exists.target, targetHostile = true, false
        held.target = { ["HELPFUL|PLAYER"] = { { id = 906, icon = "blessing", spellId = 19740 } } }
        local sacrifice = { { id = 907, icon = "sacrifice", spellId = 27273, isHarmful = true } }
        held.player = { HARMFUL = sacrifice, ["HARMFUL|PLAYER"] = sacrifice }
        unitFire("UNIT_AURA", "target")
        unitFire("UNIT_AURA", "player")
        local T, P = ns.units.target, ns.units.player
        local function first(row) return harnessRowShows(row)[1] or "none" end
        print("console auras heard", "target buffs=" .. first(T.buffWidgets), "player debuffs=" .. first(P.mineWidgets))
        held.target, held.player = {}, {}
        unitFire("UNIT_AURA", "target")
        unitFire("UNIT_AURA", "player")
        print("console auras gone", "target buffs=" .. first(T.buffWidgets), "player debuffs=" .. first(P.mineWidgets))
        -- in combat (2026-11-13: the player's and target's rows emptied
        -- there): the target's buffs refused by index come from the whole
        -- list; the player's debuffs, a secret by index and the list
        -- refused, are the player's own of them; the tooltip goes by the
        -- instance where there is no index
        local blessing = { { id = 908, icon = "might", spellId = 19740 } }
        held.target = { ["HELPFUL|PLAYER"] = blessing, refuse = { ["HELPFUL|PLAYER"] = true } }
        held.player = { HARMFUL = sacrifice, ["HARMFUL|PLAYER"] = sacrifice, secret = { HARMFUL = true },
            noList = true }
        unitFire("UNIT_AURA", "target")
        unitFire("UNIT_AURA", "player")
        -- (a container's row holds nothing of this addon's: the client's)
        local function holds(row)
            if row.live then return "live " .. tostring(row.live.groups.row.filter) end
            local btn = row[1]
            return tostring(btn.auraInstanceID) .. "/" .. tostring(btn.auraIndex) .. "/" .. tostring(btn.filter)
        end
        print("console auras in combat", "target buffs=" .. first(T.buffWidgets) .. " " .. holds(T.buffWidgets),
            "player debuffs=" .. first(P.mineWidgets) .. " " .. holds(P.mineWidgets))
        -- a row hidden whole hides its container too: a ready check, and
        -- the preview's stub where the unit has gone (its icons, not the
        -- client's)
        T.isChecking = true
        ns.UpdateAllAuras()
        local inCheck = first(T.buffWidgets)
        T.isChecking = nil
        ns.UpdateAllAuras()
        local after = first(T.buffWidgets)
        local wasStub = T.stub
        T.stub, exists.target, hasTarget = T.stub or { name = "Stub" }, nil, false
        ns.UpdateAllAuras()
        local _, liveInStub = harnessRowShows(T.buffWidgets)
        T.stub, exists.target, hasTarget = wasStub, true, true
        ns.UpdateAllAuras()
        print("console auras hidden whole", "check=" .. inCheck, "after=" .. after,
            "stub live=" .. tostring(liveInStub), "back=" .. first(T.buffWidgets))
        inCombat = true
        ns.AuraProbe()
        inCombat = false
        -- nothing readable at all: the rows keep what they show
        held.target.noList = true
        held.player.refuse = { HARMFUL = true, ["HARMFUL|PLAYER"] = true }
        unitFire("UNIT_AURA", "target")
        unitFire("UNIT_AURA", "player")
        print("console auras refused", "target buffs=" .. first(T.buffWidgets), "player debuffs=" .. first(P.mineWidgets))
        -- /mdlui probe, as it reads then: each line as the chat shows it
        inCombat = true
        ns.AuraProbe()
        inCombat = false
        -- readable again, and gone: cleared
        held.target, held.player = {}, {}
        unitFire("UNIT_AURA", "target")
        unitFire("UNIT_AURA", "player")
        print("console auras cleared after", "target buffs=" .. first(T.buffWidgets),
            "player debuffs=" .. first(P.mineWidgets))
        -- an enemy's buffs all show, From Cast by you as it is: you cast
        -- none on it; a friend's, yours only
        local from = ns.RowFrom(T, "buffs")
        held.target = { HELPFUL = { { id = 909, icon = "shield", spellId = 17 } }, ["HELPFUL|PLAYER"] = {} }
        targetHostile = true
        unitFire("UNIT_AURA", "target")
        local enemy = first(T.buffWidgets)
        targetHostile = false
        unitFire("UNIT_AURA", "target")
        print("console auras an enemy's", "from=" .. from, "enemy buffs=" .. enemy,
            "friend buffs=" .. first(T.buffWidgets))
        -- (2026-11-22) a right click on one of the player's buffs takes it
        -- off: the client's row, told to (the player's only, not the
        -- target's); the older client's icons, out of combat
        ;(function()
            local mark = { id = 910, icon = "mark", spellId = 1126, duration = 60, expirationTime = 100 }
            held.player = { HELPFUL = { mark }, ["HELPFUL|PLAYER"] = { mark } }
            held.target = { HELPFUL = { mark }, ["HELPFUL|PLAYER"] = { mark } }
            targetHostile = false
            unitFire("UNIT_AURA", "player")
            unitFire("UNIT_AURA", "target")
            local took = {}
            local cancelWas = C_UnitAuras.CancelAuraByInstanceID
            C_UnitAuras.CancelAuraByInstanceID = function(unit, id) took[#took + 1] = tostring(unit) .. ":" .. tostring(id) end
            local function live(tag, b)
                local c = b.buffWidgets.live
                local g = c and c.groups.row
                local btn = g and g.frames[1]
                if btn then c:Click(btn, "RightButton") end
                print("console auras cancel live " .. tag, "cancel=" .. tostring(btn and btn.cancel),
                    "took=" .. table.concat(took, ","))
                took = {}
            end
            live("player", P)
            live("target", T)
            -- (2026-11-22) turned off on the Player · Target buffs (the
            -- editor's Right-click to cancel): the made buttons let go, out
            -- of combat; in combat they wait for it
            local keepEdit = ns.db.editUnit
            ns.SetOption("editUnit", { buffs = { cancel = false } })
            live("player, turned off", P)
            inCombat = true
            ns.SetOption("editUnit", keepEdit)
            live("player, turned on in combat", P)
            inCombat = false
            ns.UpdateAllAuras()
            live("player, after combat", P)
            local mineC = P.mineWidgets.live
            print("console auras cancel live player debuffs", "cancel=" .. tostring(mineC and mineC.groups.row.frames[1]
                and mineC.groups.row.frames[1].cancel))
            -- the icons: what each one holds, as the row's own read leaves it
            local icon = P.buffWidgets[1]
            local function click(tag, unit, id, filter, button, combat)
                icon.unit, icon.auraInstanceID, icon.filter = unit, id, filter
                inCombat = combat or false
                icon.scripts.OnClick(icon, button or "RightButton")
                inCombat = false
                print("console auras cancel icon " .. tag, "took=" .. table.concat(took, ","))
                took = {}
            end
            print("console auras cancel icon clicks", tostring(icon.clicks and table.concat(icon.clicks, ",")))
            click("player buff", "player", 910, "HELPFUL|PLAYER")
            click("left button", "player", 910, "HELPFUL|PLAYER", "LeftButton")
            click("in combat", "player", 910, "HELPFUL|PLAYER", nil, true)
            click("target's", "target", 910, "HELPFUL")
            click("a debuff", "player", 910, "HARMFUL")
            click("no aura", "player", nil, "HELPFUL")
            click("secret aura", "player", secret(), "HELPFUL")
            ns.SetOption("editUnit", { buffs = { cancel = false } })
            click("turned off", "player", 910, "HELPFUL|PLAYER")
            ns.SetOption("editUnit", keepEdit)
            icon.unit, icon.auraInstanceID, icon.filter = nil, nil, nil
            C_UnitAuras.CancelAuraByInstanceID = cancelWas
            held.player, held.target = {}, {}
            unitFire("UNIT_AURA", "player")
            unitFire("UNIT_AURA", "target")
        end)()
        targetHostile = true
        held.target, held.player, exists.target = nil, nil, nil
    end
    raidRoster = {}
    harnessHolds["group:raid"] = nil
    for i = 1, 8 do exists["raid" .. i] = nil end

    -- the preview: every box, the raid's two groups
    S.simParty:Set(true)
    fire("GROUP_ROSTER_UPDATE")
    state("preview")
    local p = {}
    for _, f in ipairs(ns.raidBox.all_ or {}) do
        if f.stub and f.shown then table.insert(p, f.stub.name .. "@" .. at(f, ns.raidBox)) end
    end
    print("  raid preview", table.concat(p, " | "))
    -- a dead raid member wears the dead look; an enemy's cell has none
    for _, f in ipairs(ns.raidBox.all_ or {}) do
        if f.stub and f.shown then
            f.stub.dead = true
            ns.UpdateGroupCell(f)
            print("  raid dead", f.stub.name, "shown=" .. tostring(f.dead and f.dead.shown),
                "name=" .. tostring(f.dead and f.dead.name.text), "texts=" .. tostring(f.text.alpha or 1),
                "wings=" .. tostring(f.dead and f.dead.wings.w), "boss cell=" .. tostring(_G.MedalUIBossUnit1.dead))
            f.stub.dead = nil
            ns.UpdateGroupCell(f)
            print("  raid alive", f.stub.name, "shown=" .. tostring(f.dead and f.dead.shown))
            break
        end
    end
    state("bosses (two simulated)")
    print("widgets game's boss frames", (function()
        local o = {}
        for i = 1, 5 do
            local f = _G["Boss" .. i .. "TargetFrame"]
            table.insert(o, i .. ":" .. (f.parent == ns.hidden and "parked" or "kept")
                .. (f.unregistered and ",silent" or ""))
        end
        return table.concat(o, " ")
    end)())
    ns.sim.enemies.bosses = 1
    ns.UpdateGroups()
    state("one boss")
    S.simParty:Set(false)
    fire("GROUP_ROSTER_UPDATE")
    state("preview off")
    -- a real boss, then a second mid-fight
    exists.boss1 = true
    harnessHolds["@boss1,exists"] = true
    fire("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
    state("boss1 engaged")
    inCombat = true
    exists.boss2 = true
    harnessHolds["@boss2,exists"] = true
    fire("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
    state("boss2 mid-fight")
    inCombat = false
    -- the old choice, left in a save the migration missed, hides it no more
    ns.db.bossFrames = "overhead"
    ns.UpdateGroups()
    state("bosses with a stale bossFrames=overhead")
    ns.db.bossFrames = nil
    exists.boss1, exists.boss2 = nil, nil
    harnessHolds["@boss1,exists"], harnessHolds["@boss2,exists"] = nil, nil
    -- an arena of two
    exists.arena1, exists.arena2 = true, true
    harnessHolds["@arena1,exists"] = true
    fire("ARENA_OPPONENT_UPDATE")
    state("arena")
    exists.arena1, exists.arena2 = nil, nil
    harnessHolds["@arena1,exists"] = nil

    -- auras on the cells, each by its own tab (Unit Frames; console/auras.lua):
    -- what a cell shows
    local function auras(b)
        local o = {}
        if b.dispelGlow and b.dispelGlow.shown then table.insert(o, "glow") end
        if b.ccWidget and b.ccWidget.shown then table.insert(o, "cc=" .. tostring(b.ccWidget.icon.texture)) end
        if b.bossDebuff and b.bossDebuff.shown then
            table.insert(o, "boss=" .. tostring(b.bossDebuff.icon.texture))
        end
        -- (a row's container's where it has one: harnessRowShows)
        local buffs = #harnessRowShows(b.buffWidgets)
        if buffs > 0 then table.insert(o, "buffs=" .. buffs) end
        local m = {}
        for _, t in ipairs((harnessRowShows(b.mineWidgets))) do table.insert(m, t:match("[^\\]+$")) end
        if #m > 0 then table.insert(o, "mine=" .. table.concat(m, ",")) end
        return #o > 0 and table.concat(o, " ") or "-"
    end
    local function cells(tag)
        local o = {}
        for i, f in ipairs(ns.raidBox.all_ or {}) do
            if f.stub and f.shown then table.insert(o, f.stub.name .. ":" .. auras(f)) end
        end
        print("auras " .. tag, "raid", table.concat(o, " | "), "range=" .. tostring(ns.RaidRange()))
        o = {}
        for i = 1, 3 do table.insert(o, i .. ":" .. auras(_G["MedalUIBossUnit" .. i])) end
        print("auras " .. tag, "boss widget", table.concat(o, " | "))
        o = {}
        for i = 1, 3 do table.insert(o, i .. ":" .. auras(_G["MedalUIArenaUnit" .. i])) end
        print("auras " .. tag, "arena", table.concat(o, " | "))
    end
    -- the party's frames answer to their own options (Unit Frames > Party),
    -- never the player's and target's
    local function party(tag)
        local o = {}
        for i = 1, 4 do table.insert(o, i .. ":" .. auras(ns.units["party" .. i])) end
        print("auras " .. tag, "party", table.concat(o, " | "))
    end
    -- the fight above ended without the game's word: the overhead's layout
    -- held back for it runs now
    fire("PLAYER_REGEN_ENABLED")
    S.simParty:Set(true)
    ns.sim.enemies.bosses = 3
    fire("GROUP_ROSTER_UPDATE")
    stateTick()
    watchTick()
    cells("preview")
    for _, f in ipairs(ns.raidBox.all_ or {}) do
        if f.stub and f.shown then
            print("  raid preview cell over the skin", "cell=" .. f.level, "skin=" .. ns.raidBox.skin.level)
            break
        end
    end
    local m = _G.MedalUIBossUnit1.mineWidgets
    print("auras mine row", "size=" .. n(m[1].w) .. "x" .. n(m[1].h), "at=" .. at(m[1], _G.MedalUIBossUnit1)
        .. " " .. at(m[3], _G.MedalUIBossUnit1))
    for _, key in ipairs({ "bossMine", "arenaCC", "arenaMine", "raidGlow", "raidCC", "raidBoss" }) do
        S[key]:Set(false)
        cells(key .. " off")
        S[key]:Set(true)
    end
    party("preview")
    for _, pair in ipairs({ { "auraGlow", "partyGlow" }, { "auraCC", "partyCC" },
        { "auraBuffs", "partyBuffs" }, { "auraBoss", "partyBoss" } }) do
        local console, own = pair[1], pair[2]
        ns.SetOption(console, false)
        party(console .. " off")
        S[own]:Set(false)
        party(own .. " off")
        ns.SetOption(console, true)
        party(own .. " off, " .. console .. " on")
        S[own]:Set(true)
    end
    -- in a battleground the raid answers to the Battleground tab
    S.raidRange:Set(20)
    S.bgRange:Set(10)
    cells("raid range 20, battleground 10")
    harnessInstance = "pvp"
    fire("PLAYER_ENTERING_WORLD")
    cells("in a battleground")
    for _, key in ipairs({ "bgGlow", "bgCC" }) do
        S[key]:Set(false)
        cells(key .. " off")
        S[key]:Set(true)
    end
    harnessInstance = "none"
    fire("PLAYER_ENTERING_WORLD")
    cells("out again")
    S.simParty:Set(false)
    fire("GROUP_ROSTER_UPDATE")
    -- the client's auras, where it has them: your debuffs on a real boss,
    -- an arena enemy sheeped
    if C_UnitAuras then
        held.boss1 = { ["HARMFUL|PLAYER"] = { { id = 901, icon = "dot-a" }, { id = 902, icon = "dot-b" } } }
        held.arena1 = { HARMFUL = { { id = 903, icon = "sheep", spellId = 118, isHarmful = true } },
            ["HARMFUL|PLAYER"] = { { id = 904, icon = "dot-c" } } }
        exists.boss1, exists.arena1 = true, true
        harnessHolds["@boss1,exists"], harnessHolds["@arena1,exists"] = true, true
        fire("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
        fire("ARENA_OPPONENT_UPDATE")
        fire("UNIT_AURA", "boss1")
        fire("UNIT_AURA", "arena1")
        stateTick()
        watchTick()
        cells("the client's")
        -- a third debuff: the client says so, and the cells hear it
        table.insert(held.boss1["HARMFUL|PLAYER"], { id = 906, icon = "dot-d" })
        fire("UNIT_AURA", "boss1")
        cells("boss1's third")
        -- a boss in combat: the game's unit watch shows its cell, the layout waits
        inCombat = true
        held.boss2 = { ["HARMFUL|PLAYER"] = { { id = 907, icon = "dot-e" } } }
        exists.boss2 = true
        harnessHolds["@boss2,exists"] = true
        fire("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
        watchTick()
        cells("boss2 in combat")
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
    end
end
return true
