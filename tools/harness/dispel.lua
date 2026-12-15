-- tools/harness/dispel.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local classOf, fire, isSecret, ns, pass, secret = H.classOf, H.fire, H.isSecret, H.ns, H.pass, H.secret
if pass.dispel then
    local known = { [526] = true, [2870] = true }
    local NAMES = { [526] = "Cure Poison", [2870] = "Cure Disease", [527] = "Purify", [4987] = "Cleanse" }
    local hadAuras = C_UnitAuras
    C_UnitAuras = C_UnitAuras or {}
    local wasClass, wasName, wasAuras = classOf.player, C_Spell and C_Spell.GetSpellName, C_UnitAuras.GetAuraDataByIndex
    IsPlayerSpell = function(id) return known[id] or false end
    C_Spell = C_Spell or {}
    C_Spell.GetSpellName = function(id) return NAMES[id] end
    classOf.player = "SHAMAN"
    fire("SPELLS_CHANGED")
    local types, spells = ns.PlayerDispels()
    print("dispel known", table.concat(types, ","), "by " .. table.concat(spells, ","))
    print("dispel style", "default=" .. tostring(ns.OptionBase("dispelStyle")), "now=" .. tostring(ns.db.dispelStyle))
    -- an id known under another name is not that spell (527: Purify on
    -- retail, Dispel Magic on Forever)
    classOf.player = "PRIEST"
    known = { [527] = true }
    NAMES[527] = "Dispel Magic"
    fire("SPELLS_CHANGED")
    types, spells = ns.PlayerDispels()
    print("dispel priest 527 as Dispel Magic", table.concat(types, ","), "by " .. table.concat(spells, ","))
    classOf.player = "SHAMAN"
    known = { [526] = true, [2870] = true }
    fire("SPELLS_CHANGED")
    -- the page: Unit Frames > General > Highlights
    local glows
    local function find(t)
        if type(t) ~= "table" or glows then return end
        if t.title == ns.L["Highlights"] and t.items then glows = t; return end
        for _, v in pairs(t) do find(v) end
    end
    find(ns.OptionPages())
    local o = {}
    for _, spec in ipairs(glows.items) do
        if spec.kind == "note" then
            print("dispel note", spec.text())
        elseif spec.kind == "check" then
            o[#o + 1] = spec.label .. (spec.can() and "" or "(grey)") .. "/" .. tostring(spec.beside.key)
        else
            o[#o + 1] = tostring(spec.key or spec.label)
        end
    end
    print("dispel group", table.concat(o, " "))
    -- a debuff on the player: glows in its type's colour, if the player dispels it
    local b, debuff = ns.units.player, nil
    C_UnitAuras.GetAuraDataByIndex = function(unit, i, filter)
        if unit == "player" and filter == "HARMFUL" and i == 1 and debuff then
            return { auraInstanceID = 700, icon = 136000, dispelName = debuff, isHarmful = true, duration = 0,
                expirationTime = 0, name = debuff .. " debuff" }
        end
    end
    local function colour(g)
        for _, r in ipairs(g.all_ or {}) do
            if r.vertex then return string.format("%d,%d,%d", r.vertex[1] * 255 + 0.5, r.vertex[2] * 255 + 0.5,
                r.vertex[3] * 255 + 0.5) end
        end
        return "-"
    end
    local function glow(tag, kind, threat)
        debuff, threatOf = kind, threat
        ns.UpdateUnitAuras(b)
        print("dispel " .. tag, "glow=" .. tostring(b.dispelGlow.shown) .. (b.dispelGlow.shown and (" "
            .. colour(b.dispelGlow)) or ""), "aggro=" .. tostring(b.threatGlow.shown) .. (b.threatGlow.shown
            and (" " .. colour(b.threatGlow)) or ""))
    end
    glow("poison", "Poison")
    glow("curse (not yours)", "Curse")
    ns.SetOption("dispelColorPoison", "ff102030")
    glow("poison recoloured", "Poison")
    ns.SetOption("dispelPoison", false)
    glow("poison off", "Poison")
    ns.SetOption("dispelPoison", true)
    ns.SetOption("dispelColorPoison", ns.OptionBase("dispelColorPoison"))
    glow("disease", "Disease")
    glow("tanking", nil, 3)
    glow("above the tank", nil, 1)
    glow("tanking with poison", "Poison", 3)
    if modern then glow("secret threat", nil, secret()) end
    ns.SetOption("auraThreat", false)
    glow("tanking, aggro off", nil, 3)
    ns.SetOption("auraThreat", true)
    ns.SetOption("threatColor", "ff00ff00")
    glow("tanking recoloured", nil, 3)
    ns.SetOption("threatColor", ns.OptionBase("threatColor"))
    -- shown as the health's colour: a tint over the bar's fill, no glow, the
    -- aggro glow free to show beside it
    do
        local function tint(tag, kind, threat)
            debuff, threatOf = kind, threat
            ns.UpdateUnitAuras(b)
            local t = b.dispelTint
            local on = t and t.shown ~= false
            local anchored = t and t.all == b.health:GetStatusBarTexture() or false
            print("dispel health " .. tag, "glow=" .. tostring(b.dispelGlow.shown), "tint=" .. tostring(on)
                .. (on and (" " .. string.format("%d,%d,%d,%.2f", t.vertex[1] * 255 + 0.5, t.vertex[2] * 255 + 0.5,
                    t.vertex[3] * 255 + 0.5, t.vertex[4] or 1) .. " onFill=" .. tostring(anchored)) or ""),
                "aggro=" .. tostring(b.threatGlow.shown))
            -- (2026-12-09, the user's pick D2) held whole, a swell and a
            -- sweep over it: clipped to the fill, laid over the whole bar,
            -- each looping (the swell up a tile, the sweep across)
            local w = b.dispelWaves
            if not w then return print("dispel waves " .. tag, "none") end
            local sw, sp = w.swell, w.sweep
            local function loop(r)
                local g = r.loop
                if not g then return "none" end
                local a = g.anims[1]
                return string.format("%s,%s %gs %g,%g", tostring(g.looping), tostring(g.playing), a.duration,
                    a.offset[1], a.offset[2])
            end
            print("dispel waves " .. tag, "shown=" .. tostring(w.shown ~= false), "alpha=" .. string.format("%.2f", t and t.alpha or 1),
                "clip=" .. tostring(w.clipsChildren) .. " onFill=" .. tostring(w.all == b.health:GetStatusBarTexture()),
                "under text=" .. tostring(w:GetFrameLevel() < b.text:GetFrameLevel()),
                string.format("swell=%gx%g foot%+g onBar=%s tex=%g..%g", sw.w or -1, sw.h or -1,
                    sw.points.BOTTOMLEFT and sw.points.BOTTOMLEFT[4] or 0,
                    tostring(sw.points.BOTTOMLEFT and sw.points.BOTTOMLEFT[1] == b.health),
                    sw.coords and sw.coords[2] or -1, sw.coords and sw.coords[4] or -1),
                "roll=" .. loop(sw), string.format("sweep=%gx%g", sp.w or -1, sp.h or -1), "cross=" .. loop(sp))
        end
        ns.SetOption("dispelStyle", "health")
        for _, kind in ipairs({ "Magic", "Curse", "Disease" }) do tint(kind:lower(), kind) end
        tint("poison", "Poison")
        tint("poison, tanking", "Poison", 3)
        tint("none", nil)
        ns.SetOption("dispelStyle", "glow")
        tint("poison, back to glow", "Poison")
        debuff = nil
        ns.UpdateUnitAuras(b)
    end
    -- the threat event alone
    threatOf = 2
    fire("UNIT_THREAT_SITUATION_UPDATE", "player")
    print("dispel threat event", "aggro=" .. tostring(b.threatGlow.shown))
    threatOf = nil
    fire("UNIT_THREAT_SITUATION_UPDATE", "player")
    print("dispel threat gone", "aggro=" .. tostring(b.threatGlow.shown))
    -- (2026-12-10, the user's pick from PugUnitFrames) in a fight the level
    -- is secret: the glow shown, its clip the gauge's fill, the gauge the
    -- client's to fill (handed the secret)
    -- (2026-12-11, the user's "same for group frames?") a group cell's aggro
    -- is the band over the health's top, under its words, not a border
    -- a raid cell, built as a header's are (groups/raid.lua's Style)
    local rc = ns.GroupCell(CreateFrame("Frame", nil, UIParent), 80, 40)
    ns.AttachAuras(rc, "raid")
    rc.unit = "raid1"
    -- (2026-12-11, the user's "it's not showing all the time") the raid cell
    -- tanking, its dispel glow up, and the event naming the member by
    -- another token: the band still shows, solid and breathing
    do
        local oldT, oldE, oldTimer = UnitThreatSituation, UnitExists, C_Timer
        UnitThreatSituation = function(u) if u == "raid1" then return 3 end return oldT(u) end
        UnitExists = function(u) return u == "raid1" or oldE(u) end
        C_Timer = { After = function(_, fn) fn() end }
        rc.dispelGlow:Show()
        fire("UNIT_THREAT_SITUATION_UPDATE", "nameplate1")
        local g = rc.threatGlow
        local before = g.alpha
        if g.scripts and g.scripts.OnUpdate then g.scripts.OnUpdate(g, 0.4) end
        print("threat band raid", "shown=" .. tostring(g.shown), "with dispel=" .. tostring(rc.dispelGlow.shown),
            "cap=" .. tostring(g.head:GetHeight()) .. "+" .. tostring(g.light:GetHeight()), "edge=" .. tostring(g.edge:GetHeight()),
            string.format("breath=%.2f", g.alpha or -1))
        UnitThreatSituation = function(u) if u == "raid1" then return 0 end return oldT(u) end
        fire("UNIT_THREAT_SITUATION_UPDATE", "nameplate1")
        print("threat band raid gone", "shown=" .. tostring(g.shown))
        -- in a fight the level secret: shown, the gauge the client's to fill
        -- (the player's frame, which had this check, shows its crest instead)
        if modern then
            local sv = secret()
            UnitThreatSituation = function(u) if u == "raid1" then return sv end return oldT(u) end
            fire("UNIT_THREAT_SITUATION_UPDATE", "nameplate1")
            print("threat band raid secret", "shown=" .. tostring(g.shown),
                "gauge=" .. (isSecret(g.gauge.value) and "secret" or tostring(g.gauge.value)),
                "clip to fill=" .. tostring(select(2, g.clip:GetPoint(2)) == g.gauge:GetStatusBarTexture()))
        end
        UnitThreatSituation, UnitExists, C_Timer = oldT, oldE, oldTimer
        rc.dispelGlow:Hide()
    end
    for _, c in ipairs({ ns.units.party1 or false, ns.partyPlayer or false, rc, ns.units.player }) do
        local g = c and c.threatGlow
        if g then
            local top = g.head or g.light
            local lp = top and select(2, top:GetPoint(1))
            print("threat band", tostring(c.unit), "band=" .. tostring(g.band),
                "on health=" .. tostring(lp == c.health),
                "under words=" .. tostring(g.level ~= nil and c.text.level ~= nil and g.level < c.text.level),
                "over fill=" .. tostring(g.level ~= nil and c.health.level ~= nil and g.level > c.health.level),
                -- what a clip holds is drawn at the clip's level: it too over the fill
                "clip over fill=" .. tostring(g.clip.level ~= nil and c.health.level ~= nil
                    and g.clip.level > c.health.level and g.clip.level < c.text.level),
                "in clip=" .. tostring(g:GetParent() == g.clip))
        end
    end
    do
        local g = b.threatGlow
        local function aggro(tag)
            print("threat gate " .. tag, "aggro=" .. tostring(g.shown),
                "gauge=" .. (isSecret(g.gauge.value) and "secret" or tostring(g.gauge.value)),
                "range=" .. tostring(g.gauge.min) .. "-" .. tostring(g.gauge.max),
                "clip to fill=" .. tostring(select(2, g.clip:GetPoint(2)) == g.gauge:GetStatusBarTexture()),
                "clips=" .. tostring(g.clip.clipsChildren), "glow in clip=" .. tostring(g:GetParent() == g.clip))
        end
        threatOf = 3
        fire("UNIT_THREAT_SITUATION_UPDATE", "player")
        aggro("tanking, read")
        if modern then
            threatOf = secret()
            fire("UNIT_THREAT_SITUATION_UPDATE", "player")
            aggro("secret")
        end
        threatOf = 1
        fire("UNIT_THREAT_SITUATION_UPDATE", "player")
        aggro("not tanking, read")
        threatOf = nil
        fire("UNIT_THREAT_SITUATION_UPDATE", "player")
    end
    -- (2026-12-10, the user's pick from CoTankAuras) a debuff of 3 or more
    -- stacks outlined on a party cell (your own cell in the party): the
    -- client's container (modern; the classic harness's addon has no aura
    -- reader, so no row to outline)
    if modern then
        local me, stacks = ns.partyPlayer, 2
        local wasGet = C_UnitAuras.GetAuraDataByIndex
        C_UnitAuras.GetAuraDataByIndex = function(unit, i, filter)
            if unit == "player" and filter and filter:find("HARMFUL") and i == 1 then
                return { auraInstanceID = 701, icon = 136001, isHarmful = true, duration = 0, expirationTime = 0,
                    name = "Sunder", applications = stacks }
            end
        end
        local function outline(tag)
            ns.UpdateUnitAuras(me)
            local w = me.mineWidgets[1]
            -- (modern: the row is the client's container; its first icon)
            local live = me.mineWidgets.live and me.mineWidgets.live.groups
            if live then
                for _, g in pairs(live) do if g.frames and g.frames[1] then w = g.frames[1] end end
            end
            print("stack outline " .. tag, "live=" .. tostring(live ~= nil), "shown=" .. tostring(w.shown),
                "outline=" .. tostring(w.stackEdge ~= nil and w.stackEdge.shown),
                "handed=" .. tostring(w.appBar ~= nil and w.appBar == w.stackEdge)
                    .. (w.appOpts and ("@" .. w.appOpts.minApplications) or ""),
                "at=" .. ns.AuraStackAt(w), "a buff's at=" .. ns.AuraStackAt(me.buffWidgets[1]))
        end
        outline("two stacks")
        stacks = 3
        outline("three stacks")
        stacks = 5
        ns.SetOption("partyStackAt", 0)
        outline("five, option 0")
        ns.SetOption("partyStackAt", ns.OptionBase("partyStackAt"))
        C_UnitAuras.GetAuraDataByIndex = wasGet
        ns.UpdateUnitAuras(me)
    end
    -- in combat the client refuses this addon every aura read (2026-11-13):
    -- the glow is the client's container's, holding the first debuff the
    -- player dispels, its edges painted from the glow's colours
    if modern then
        ;(function()
            local CUA = C_UnitAuras
            local wasIdx, wasList = CUA.GetAuraDataByIndex, CUA.GetUnitAuras
            local yours = { Poison = true, Disease = true }     -- as the client knows the shaman's
            local hidden = false
            CUA.GetUnitAuras = nil
            CUA.GetAuraDataByIndex = function(unit, i, filter)
                if inCombat and not harnessAuraSecure then
                    error("Auras cannot be accessed when secret while tainted by 'MedalUI'")
                end
                if unit ~= "player" or i ~= 1 or not debuff or not filter:find("HARMFUL") then return end
                if filter:find("RAID_PLAYER_DISPELLABLE") and not yours[debuff] then return end
                -- (to this addon a type the client keeps secret: retail's)
                local kind = (hidden and not harnessAuraSecure) and secret() or debuff
                return { auraInstanceID = 710, icon = 136001, dispelName = kind, isHarmful = true, duration = 0,
                    expirationTime = 0, name = debuff .. " debuff" }
            end
            local function live(tag)
                local lg = b.liveGlow
                local c = lg and lg.container
                local lit, col = 0, "-"
                -- (an edge handed to the client lights on the aura frame it
                -- shows, only while it holds an aura, whether this addon hid
                -- it or not: showWhenHarmful)
                local held = lg and lg.btn and lg.btn.shown
                for _, el in ipairs(lg and lg.btn and lg.btn.dispelEls or {}) do
                    local e = el[1]
                    if held and e.vertex and (e.vertex[4] or 1) > 0 then
                        lit = lit + 1
                        col = string.format("%d,%d,%d,%.2f", e.vertex[1] * 255 + 0.5, e.vertex[2] * 255 + 0.5,
                            e.vertex[3] * 255 + 0.5, e.vertex[4] or 1)
                    end
                end
                local over = c and c.level and c.level > b.threatGlow.level
                print("dispel live " .. tag, "own=" .. tostring(b.dispelGlow.shown),
                    "live=" .. tostring(c and c.shown or false), "unit=" .. tostring(c and c.unit),
                    "edges=" .. lit .. "/" .. #(lg and lg.edges or {}), "colour=" .. col,
                    "pulse=" .. tostring(lg and lg.pulse.shown or false), "overAggro=" .. tostring(over))
            end
            local function aura(kind)
                debuff = kind
                fire("UNIT_AURA", "player")
            end
            aura("Poison")
            live("poison, out of combat")
            inCombat = true
            fire("PLAYER_REGEN_DISABLED")
            live("poison, combat")
            -- (what this addon made on the client's aura frame is refused to
            -- it in combat, as in the game: a Hide raised there, 2026-11-21,
            -- while its IsForbidden said false; harnessRefused, a reload in
            -- combat: refused before this addon has heard of the combat)
            local lgMade = b.liveGlow
            local made = {}
            for _, e in ipairs(lgMade and lgMade.edges or {}) do made[#made + 1] = e end
            if lgMade and lgMade.tint then made[#made + 1] = lgMade.tint end
            if lgMade and lgMade.waves then
                for _, r in ipairs({ lgMade.waves, lgMade.waves.swell, lgMade.waves.sweep }) do made[#made + 1] = r end
            end
            for _, r in ipairs(made) do
                r.IsForbidden = function() return false end
                -- (2026-12-09, the user's: a reload in combat) whether it
                -- shows: a secret then
                local isShown = r.IsShown
                r.IsShown = function(self)
                    if inCombat or harnessRefused then
                        -- (compared to a boolean, the stub's secret raises
                        -- nothing, unlike the game's: counted instead)
                        harnessAskedSecret = (harnessAskedSecret or 0) + 1
                        return secret()
                    end
                    return isShown(self)
                end
                for _, m in ipairs({ "Hide", "Show", "SetShown" }) do
                    local f = r[m]
                    r[m] = function(self, ...)
                        if inCombat or harnessRefused then
                            error("calling '" .. m .. "' on bad self (Attempt to access forbidden object from "
                                .. "code tainted by an AddOn)")
                        end
                        return f(self, ...)
                    end
                end
            end
            -- a rectangle (the Reticule's windows, the party widget's) has
            -- no cut: the client is not handed it, so it cannot light it
            do
                local cuts = ns.layout.cuts
                ns.layout.cuts = {}
                ns.ShapeDispelGlows()
                fire("UNIT_AURA", "player")
                live("poison, combat, a rectangle")
                ns.layout.cuts = cuts
                ns.ShapeDispelGlows()
                fire("UNIT_AURA", "player")
                live("poison, combat, cut again")
            end
            aura("Curse")
            live("curse (not yours), combat")
            aura("Disease")
            live("disease, combat")
            aura(nil)
            live("none, combat")
            aura("Poison")
            ns.SetOption("dispelColorPoison", "ff102030")
            live("poison recoloured, combat")
            ns.SetOption("dispelPoison", false)
            live("poison off, combat")
            ns.SetOption("dispelPoison", true)
            ns.SetOption("dispelColorPoison", ns.OptionBase("dispelColorPoison"))
            ns.SetOption("auraGlow", false)
            live("glow option off, combat")
            ns.SetOption("auraGlow", true)
            live("glow option on, combat")
            -- the health's tint chosen mid-fight, then a spell learned: the
            -- tint handed to the client at once; its pieces shown or hidden
            -- only once combat ends
            local function pieces(tag)
                local lg = b.liveGlow
                local tinted, edges, waves = false, 0, {}
                for _, el in ipairs(lg.btn.dispelEls) do
                    if el[1] == lg.tint then tinted = true
                    elseif el[1] == lg.waves.swell or el[1] == lg.waves.sweep then
                        -- white where the type glows, gone where it does not
                        local m = el[2].customDispelColorMap
                        waves[#waves + 1] = (el[1] == lg.waves.swell and "swell" or "sweep") .. ":"
                            .. string.format("%g,%g", m.Poison[4], m.Poison[1])
                    else edges = edges + 1 end
                end
                local hidden = 0
                for _, e in ipairs(lg.edges) do if e.shown == false then hidden = hidden + 1 end end
                print("dispel live " .. tag, "asked in combat=" .. (harnessAskedSecret or 0), "tint handed=" .. tostring(tinted), "edges handed=" .. edges,
                    "tint shown=" .. tostring(lg.tint.shown), "edges hidden=" .. hidden .. "/" .. #lg.edges,
                    "waves frame=" .. tostring(lg.waves.shown ~= false) .. " handed=" .. table.concat(waves, " "))
            end
            -- (2026-11-30, the user's) in combat the tint breathes by its
            -- container's alpha (ours: the client's pieces are untouchable),
            -- on the clock the frames' own tints keep; a glow still pulses
            local function breath(tag)
                ns.UpdateUnitAuras(b)
                local lg = b.liveGlow
                local out, q = {}, 0.6
                for _ = 1, 3 do
                    lg.pulse.scripts.OnUpdate(lg.pulse, q)
                    out[#out + 1] = string.format("%.2f", lg.container.alpha or 1)
                    now = now + q
                end
                print("dispel live breath " .. tag, "pulse=" .. tostring(lg.pulse.shown), "alpha=" .. table.concat(out, ","))
            end
            ns.SetOption("dispelStyle", "health")
            fire("SPELLS_CHANGED")
            pieces("tint, combat")
            breath("tint, combat")
            -- (2026-12-09) the live glow first made in combat, the tint the
            -- style: its swell shown from the start (shown later, refused)
            do
                local was = b.liveGlow
                b.liveGlow = nil
                ns.UpdateUnitAuras(b)
                pieces("tint, made in combat")
                if b.liveGlow and b.liveGlow.container then b.liveGlow.container:Hide() end
                b.liveGlow = was
            end
            inCombat = false
            fire("PLAYER_REGEN_ENABLED")
            pieces("tint, combat over")
            inCombat = true
            fire("PLAYER_REGEN_DISABLED")
            ns.SetOption("dispelStyle", "glow")
            pieces("glow again, combat")
            breath("glow again, combat")
            -- a reload in combat: the client refuses the pieces before
            -- InCombatLockdown says so; the spells read at the reload change
            -- nothing on them then, and the glow is dressed at combat's end
            inCombat = false
            fire("PLAYER_REGEN_ENABLED")
            harnessRefused = true
            ns.SetOption("dispelStyle", "health")
            fire("SPELLS_CHANGED")
            pieces("tint, a reload in combat")
            harnessRefused = nil
            fire("PLAYER_REGEN_ENABLED")
            pieces("tint, that combat over")
            ns.SetOption("dispelStyle", "glow")
            inCombat = true
            fire("PLAYER_REGEN_DISABLED")
            -- a ready check hides the frame's auras, the client's glow too
            b.isChecking = true
            ns.UpdateUnitAuras(b)
            live("ready check, combat")
            b.isChecking = nil
            ns.UpdateUnitAuras(b)
            inCombat = false
            fire("PLAYER_REGEN_ENABLED")
            live("poison, combat over")
            hidden = true
            aura("Poison")
            live("poison's type secret, out of combat")
            hidden = false
            aura("Poison")
            live("poison's type plain again")
            aura(nil)
            CUA.GetAuraDataByIndex, CUA.GetUnitAuras = wasIdx, wasList
        end)()
    end
    -- the rows' From: buffs yours by default, debuffs every one; the
    -- editor's From turns either (yours: the PLAYER filter)
    C_UnitAuras.GetAuraDataByIndex = function(unit, i, filter)
        if unit ~= "player" then return end
        local harm = filter:find("HARMFUL") and true or false
        local n = filter:find("PLAYER") and (harm and 2 or 1) or 3
        if i > n then return end
        return { auraInstanceID = (harm and 800 or 900) + i, icon = (harm and 1360 or 1350) * 100 + i,
            isHarmful = harm, duration = 10, expirationTime = 20, applications = i == 2 and 4 or 1,
            name = (harm and "debuff " or "buff ") .. i }
    end
    local E = ns.editor
    local function rows(tag)
        ns.UpdateUnitAuras(b)
        local function row(list)
            local o = {}
            for _, btn in ipairs(list) do
                if btn.shown then o[#o + 1] = tostring(btn.icon.texture) .. (btn.count.text ~= "" and ("x"
                    .. tostring(btn.count.text)) or "") end
            end
            return table.concat(o, ",")
        end
        print("rows " .. tag, "from=" .. ns.RowFrom(b, "buffs") .. "/" .. ns.RowFrom(b, "mine"),
            "buffs=" .. row(b.buffWidgets), "debuffs=" .. row(b.mineWidgets))
    end
    rows("own")
    E.Set(E.byId.unit, "buffs", { from = "all" })
    E.Set(E.byId.unit, "mine", { from = "mine" })
    rows("buffs all, debuffs mine")
    ns.SetOption("auraDebuffs", false)
    rows("debuffs off")
    ns.SetOption("auraDebuffs", true)
    E.ResetFrame(E.byId.unit)
    rows("reset")
    -- hovered: the aura's tooltip, by the first way the client has, with the
    -- filter the row found it by (2026-11-12: some showed none)
    local lines, said = 0, nil
    local was = { GameTooltip.SetUnitBuffByAuraInstanceID, GameTooltip.SetUnitDebuffByAuraInstanceID,
        GameTooltip.SetUnitAuraByAuraInstanceID, GameTooltip.SetUnitAura, GameTooltip.NumLines }
    function GameTooltip:NumLines() return lines end
    local function way(name, refuse)
        return function(_, unit, which, filter)
            if refuse then error("refused") end
            said, lines = name .. "(" .. unit .. "," .. tostring(which) .. "," .. tostring(filter) .. ")", 1
        end
    end
    local function hover(tag, btn)
        lines, said = 0, nil
        GameTooltip.shown = nil
        btn.scripts.OnEnter(btn)
        print("tip " .. tag, tostring(said), "shown=" .. tostring(GameTooltip.shown))
    end
    GameTooltip.SetUnitBuffByAuraInstanceID = way("buff")
    GameTooltip.SetUnitDebuffByAuraInstanceID = way("debuff")
    GameTooltip.SetUnitAuraByAuraInstanceID = way("aura")
    GameTooltip.SetUnitAura = way("index")
    ns.UpdateUnitAuras(b)
    hover("buff", b.buffWidgets[1])
    hover("debuff", b.mineWidgets[2])
    GameTooltip.SetUnitDebuffByAuraInstanceID = way("debuff", true)
    hover("debuff, typed refused", b.mineWidgets[2])
    GameTooltip.SetUnitBuffByAuraInstanceID, GameTooltip.SetUnitDebuffByAuraInstanceID = nil, nil
    GameTooltip.SetUnitAuraByAuraInstanceID = nil
    hover("older client", b.mineWidgets[3])
    GameTooltip.SetUnitAura = nil
    hover("no way", b.buffWidgets[1])
    GameTooltip.SetUnitBuffByAuraInstanceID, GameTooltip.SetUnitDebuffByAuraInstanceID,
        GameTooltip.SetUnitAuraByAuraInstanceID, GameTooltip.SetUnitAura, GameTooltip.NumLines = unpack(was, 1, 5)
    debuff = nil
    C_UnitAuras.GetAuraDataByIndex, C_Spell.GetSpellName, classOf.player = wasAuras, wasName, wasClass
    C_UnitAuras, IsPlayerSpell = hadAuras, nil
    fire("SPELLS_CHANGED")
end
return true
