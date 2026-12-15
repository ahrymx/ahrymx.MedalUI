-- tools/harness/unbound.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local events, isSecret, ns, secret = H.events, H.isSecret, H.ns, H.secret
function UnboundPass()
    UIParent.fixed = { -612, -916, 1308, 164 }
    local H = ns.unboundHolders
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local function at(f)
        if not f then return "none" end
        local r = resolve(f)
        return string.format("%.1f,%.1f %.1fx%.1f", r[1] + 612, r[2] + 916, r[3] - r[1], r[4] - r[2])
    end
    local function holders(tag)
        local o = {}
        for _, id in ipairs({ "player", "target", "xp", "cast", "power", "bar1", "bar2", "bar3", "bar4", "bar5",
            "bar6", "bar7", "bar8" }) do
            table.insert(o, id .. "=" .. at(H[id]))
        end
        print("unbound holders " .. tag, table.concat(o, " | "))
    end
    print("unbound built", "profile=" .. tostring(ns.db.consoleProfile), "built=" .. tostring(ns.consoleBuilt),
        "unbound=" .. tostring(ns.unbound), "art=" .. tostring(ns.consoleArtFrame.shown),
        "bar7=" .. tostring(ns.bar7Frame ~= nil), "minimal=" .. tostring(ns.ConsoleMinimal()))
    holders("at login")
    local bars = {}
    for n = 1, 8 do bars[#bars + 1] = n .. "=" .. tostring(ns.freeBars[n]) end
    print("unbound bars built", table.concat(bars, " "), "exists6=" .. tostring(ns.FreeBarExists(6)))
    -- the pieces on their holders: the unit windows, the halves, the lower row
    print("unbound player", "unit=" .. at(ns.units.player), "holder=" .. at(H.player),
        "scale=" .. tostring(H.player.scale))
    print("unbound target", "unit=" .. at(ns.units.target), "holder=" .. at(H.target))
    -- (2026-11-30, the user's) a face at each window's outer end and a cast
    -- strip under it, in the rim; the buffs on top, the debuffs outside at 38
    UnboundUnitsCases(at, fire)
    print("unbound xp", "xp=" .. at(ns.xpBar), "rep=" .. at(ns.repBar), "holder=" .. at(H.xp))
    print("unbound low row", "cast=" .. at(ns.barCast), "power=" .. at(ns.barPower),
        "castParent=" .. tostring(ns.barCast.parent == H.cast), "powerParent=" .. tostring(ns.barPower.parent == H.power))
    -- (2026-11-29, the user's) bar 1 in Blizzard's style: its gryphons,
    -- the game's art (the atlas where the client has it, else the classic
    -- end cap, the right mirrored), outside its ends; the lower row over its
    -- buttons and one experience bar under them, as wide as the buttons, on
    -- its holder (heights printed apart: "0x" is the run's address mask)
    UnboundStrips()
    -- bars/power.lua's segments split the row's width
    local function segs()
        local o = {}
        for i, sg in ipairs(ns.barPower.segments) do
            if sg.shown ~= false and sg.points and sg.points.TOPLEFT then
                o[#o + 1] = string.format("%d@%.1f w=%.1f", i, sg.points.TOPLEFT[4], sg.w or -1)
            end
        end
        return table.concat(o, " ")
    end
    ns.barPower.Relay()
    print("unbound strips power", segs())
    -- reshaped (8 slots, 2 rows): both strips as wide as the buttons, the
    -- gryphons at the new ends, the segments to the new width
    ns.SetOption("bar1Slots", 8)
    ns.SetOption("bar1Rows", 2)
    UnboundStrips(" 8 in 2 rows")
    print("unbound strips power 8 in 2 rows", segs())
    -- (2026-12-07, the user's pick D1) a shaman's Maelstrom Weapon as the
    -- class resource, and with barCastOver "both" its segments over the
    -- cast, tinted by it where its fill has reached
    ;(function()
        local real, uc, ua, gs = ns.barPower, UnitClass, C_UnitAuras, GetSpecialization
        local stacks = 3
        UnitClass = function() return "Shaman", "SHAMAN" end
        GetSpecialization = function() return 2 end
        C_UnitAuras = setmetatable({ GetPlayerAuraBySpellID = function(id)
            if id == 344179 and stacks > 0 then return { applications = stacks } end
        end }, { __index = ua })
        ns.BuildPower(real:GetParent())
        local t = ns.barPower
        t.BindCast(ns.barCast)
        local function col(c) return string.format("%.2f,%.2f,%.2f", c[1], c[2], c[3]) end
        local function rgb(sb) return col(sb.barColor or { 0, 0, 0 }) end
        local function state(tag)
            local n, vals = 0, {}
            for i, sg in ipairs(t.segments) do
                if sg:IsShown() then n = n + 1; vals[#vals + 1] = tostring(sg.value) end
            end
            local fill = ns.barCast:GetStatusBarTexture()
            print("power stacks " .. tag, "segments=" .. n, "value=" .. tostring(vals[1]),
                "tinted=" .. tostring(t.tinted[1].value), "over=" .. tostring(t.over:GetAlpha()),
                "cast fill=" .. tostring(fill:GetAlpha()), "ink=" .. tostring(ns.barCast.ink:IsShown()))
        end
        state("3 of 5")
        stacks = 7
        t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
        state("7: grown to 10")
        ns.SetOption("barCastOver", "both")
        ns.barCast:SetStatusBarColor(1, 0.66, 0.16)
        ns.barCast:SetAlpha(1)
        state("both, casting")
        local p = t.over.points or {}
        print("power stacks over the cast", "right on the fill=" .. tostring(p.RIGHT and (p.RIGHT[1] == ns.barCast:GetStatusBarTexture() or p.RIGHT[2] == ns.barCast:GetStatusBarTexture())),
            "clips=" .. tostring(t.over.clipsChildren), "over above segments=" .. tostring(t.over:GetFrameLevel() > t.segments[1]:GetFrameLevel()),
            "under the words=" .. tostring(t.over:GetFrameLevel() < ns.barCast.words:GetFrameLevel()),
            "words on them=" .. tostring(ns.barCast.name:GetParent() == ns.barCast.words))
        print("power stacks tint", "lit=" .. rgb(t.segments[1]) .. " -> " .. rgb(t.tinted[1]),
            "spent=" .. col(t.tinted[1].back.color or {0,0,0}))
        ns.barCast:SetAlpha(0)
        state("both, idle")
        ns.barCast:SetAlpha(1)
        ns.SetOption("barCastOver", "cover")
        state("cover, casting")
        ns.SetOption("barCastOver", "both")
        t:SetAlpha(0)
        state("both, the spare row over it")
        t:SetAlpha(1)
        stacks = 0
        t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
        state("none left")
        -- (2026-12-07, the user's) a sound as a point is gained, another as
        -- it is full: off until chosen; none on a fall, nor on a first look
        ;(function()
            local heard, play = {}, ns.PlaySound
            ns.PlaySound = function(which) heard[#heard + 1] = which end
            local function to(n) stacks = n; t:GetScript("OnEvent")(t, "UNIT_AURA", "player") end
            to(1)
            local off = #heard
            -- (the sounds' own logic, everywhere: the combat-or-instance
            -- gate has its own lines, "power sounds busy")
            ns.SetOption("resourceSoundBusy", false)
            ns.SetOption("resourceSound", true)
            for _, n in ipairs({ 2, 4, 3, 9, 10, 10, 6 }) do to(n) end
            local all = table.concat(heard, ",")
            heard = {}
            -- (2026-12-11, the user's: "a mute tickbox beside its enable
            -- tickbox") the buff on the row muted; heard again once unmuted;
            -- another buff's mute its own. (2026-12-12, the user's) the
            -- run-out sound alone: gained and full still heard
            ;(function()
                local id = t.entry and t.entry.id
                ns.SetStackMuted(id, true)
                to(8); to(10); to(0); to(3)
                local muted = table.concat(heard, ",")
                heard = {}
                ns.SetStackMuted(id, false)
                to(5); to(10); to(0)
                local back = table.concat(heard, ",")
                heard = {}
                ns.SetStackMuted(id, true)
                to(6)
                ns.SetStackMuted(id, false)
                heard = {}
                print("power sounds muted", "buff=" .. tostring(id), "muted=[" .. muted .. "]", "unmuted=[" .. back .. "]",
                    "others=" .. tostring(ns.StackMuted("waterShield")), "kept=" .. tostring(ns.db.barStackMuted))
            end)()
            ns.SetOption("resourceSoundGain", false)
            to(7); to(10)
            local onlyMax = table.concat(heard, ",")
            heard = {}
            to(0)
            -- (2026-12-07, the user's: "add a sound effect for resource
            -- deplete as well") empty heard as the last goes; not twice, nor
            -- with its own switch off
            to(0)
            local emptied = table.concat(heard, ",")
            heard = {}
            ns.SetOption("resourceSoundEmpty", false)
            to(3); to(0)
            local emptyOff = table.concat(heard, ",")
            ns.SetOption("resourceSoundEmpty", true)
            heard = {}
            t:Hide(); to(10); t:Show()
            print("power stacks sounds", "while off=" .. off, "2,4,3,9,10,10,6: " .. all,
                "gains off, 7,10: " .. onlyMax, "hidden=" .. #heard)
            print("power stacks sounds, empty", "10 to 0, 0: " .. emptied, "its switch off, 3, 0: " .. emptyOff)
            -- (2026-12-07, the user's: "full resource sound is playing at the
            -- end of combat") as a fight ends, the count only kept a moment;
            -- read another way than the last (the CDM's, then the buff's),
            -- heard afresh, silently
            heard = {}
            ns.SetOption("resourceSoundGain", true)
            to(2)
            t:GetScript("OnEvent")(t, "PLAYER_REGEN_ENABLED")
            to(10)
            local ended = table.concat(heard, ",")
            local nowWas = now
            now = now + 2
            to(3); to(4)
            local after = table.concat(heard, ",")
            heard = {}
            local sec, viewer = C_Secrets, _G.BuffIconCooldownViewer
            C_Secrets = { ShouldAurasBeSecret = function() return true end }
            local item = { auraDataCached = { applications = 2 } }
            function item:GetSpellID() return 344179 end
            function item:IsShown() return true end
            _G.BuffIconCooldownViewer = { GetItemFrames = function() return { item } end }
            to(2)
            C_Secrets = nil
            to(10)
            print("power stacks sounds, fights", "ended, 10 at once: " .. ended, "a moment on, 3,4: " .. after,
                "the cdm's 2, then the buff's 10: " .. table.concat(heard, ","))
            C_Secrets, _G.BuffIconCooldownViewer = sec, viewer
            ns.RESOURCE_STACKS[1].cdm = nil
            now = nowWas
            ns.SetOption("resourceSoundGain", true)
            ns.SetOption("resourceSound", false)
            ns.PlaySound = play
        end)()
        -- (2026-12-07, in game: Forever's buff none of the ids known, its 5
        -- stacks not read) found among the buffs by its talent's name
        ;(function()
            local byId, names = C_UnitAuras.GetPlayerAuraBySpellID, C_Spell and C_Spell.GetSpellName
            local cs = C_Spell
            C_UnitAuras.GetPlayerAuraBySpellID = function() return nil end
            C_Spell = setmetatable({ GetSpellName = function(id)
                if id == 51530 then return "Maelstrom Weapon" end
            end }, { __index = cs })
            local list = { { spellId = 25587, name = "Windfury Totem III", applications = 0 },
                { spellId = 999001, name = "Maelstrom Weapon", applications = 5 } }
            C_UnitAuras.GetAuraDataByIndex = function(_, i) return list[i] end
            t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
            state("by name, 5")
            list[2].applications = 0
            t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
            state("by name, one stack saying none")
            table.remove(list, 2)
            t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
            state("by name, gone")
            C_UnitAuras.GetPlayerAuraBySpellID, C_UnitAuras.GetAuraDataByIndex, C_Spell = byId, nil, cs
            stacks = 3
            t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
        end)()
        -- (2026-12-07, in game: "protected by combat") in combat the buff
        -- is hidden: the stacks from Lightning Bolt's cost and cast time, 20%
        -- off each a stack, their base read out of combat
        ;(function()
            local cs, sec, byId = C_Spell, C_Secrets, C_UnitAuras.GetPlayerAuraBySpellID
            local cost, cast, hidden = 100, 2500, false
            C_Spell = setmetatable({
                GetSpellPowerCost = function(id) if id == 403 then return { { type = 0, name = "MANA", cost = cost } } end end,
                GetSpellInfo = function(id) if id == 403 then return { castTime = cast } end end,
            }, { __index = cs })
            C_Secrets = { ShouldAurasBeSecret = function() return hidden end }
            C_UnitAuras.GetPlayerAuraBySpellID = function(id)
                if hidden then return nil end
                return byId(id)
            end
            local function look(tag, c, ct)
                cost, cast = c, ct
                t.poll:GetScript("OnUpdate")(t.poll, 0.2)
                state(tag)
            end
            stacks = 0
            t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
            state("out of combat, none: base read")
            hidden = true
            look("in combat, 2 stacks", 60, 1500)
            look("in combat, Clearcasting only", 60, 2500)
            look("in combat, haste only", 100, 1500)
            look("in combat, 5 stacks", 0, 0)
            look("in combat, spent", 100, 2500)
            hidden = false
            stacks = 3
            cost, cast = 40, 1000
            t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
            state("out of combat, 3 read, base again")
            hidden = true
            look("in combat, base from 3: 1 stack", 80, 2000)
            -- (2026-12-07, the user's: "the sound effects have stopped
            -- working entirely") tracked in the CDM, its count a secret: shown,
            -- and heard by the estimate beside it
            ;(function()
                local heard, play, isv, viewer = {}, ns.PlaySound, issecretvalue, _G.BuffIconCooldownViewer
                ns.PlaySound = function(which) heard[#heard + 1] = which end
                issecretvalue = isSecret
                local item = { auraDataCached = { applications = secret() } }
                function item:GetSpellID() return 344179 end
                function item:IsShown() return true end
                _G.BuffIconCooldownViewer = { GetItemFrames = function() return { item } end }
                ns.RESOURCE_STACKS[1].cdm = item
                ns.SetOption("resourceSound", true)
                now = now + 5
                look("in combat, the cdm's secret; 1 by the estimate", 80, 2000)
                look("in combat, the cdm's secret; 2 by the estimate", 60, 1500)
                look("in combat, the cdm's secret; 5 by the estimate", 0, 0)
                print("power stacks sounds, the cdm's secret", "segment 2=" .. tostring(t.segments[2].value),
                    "heard=" .. table.concat(heard, ","))
                -- (in game: full heard, no gains) a look with no estimate, the
                -- CDM's secret alone, between two: the next still a gain
                heard = {}
                look("in combat, the cdm's secret; 1 by the estimate, again", 80, 2000)
                look("in combat, the cdm's secret alone", nil, nil)
                look("in combat, the cdm's secret; 2 by the estimate, again", 60, 1500)
                print("power stacks sounds, the estimate gone a moment", "heard=" .. table.concat(heard, ","))
                ns.SetOption("resourceSound", false)
                ns.PlaySound, issecretvalue, _G.BuffIconCooldownViewer = play, isv, viewer
                ns.RESOURCE_STACKS[1].cdm = nil
            end)()
            hidden = false
            C_Spell, C_Secrets, C_UnitAuras.GetPlayerAuraBySpellID = cs, sec, byId
            stacks = 3
            t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
        end)()
        -- (2026-12-07, the user's) the swing timer under it: unseen, its
        -- fill's edge tinting the segments; a cast over them takes the row
        stacks = 3
        t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
        local sw = ns.barSwing
        local function swing(tag)
            local p = t.under.points or {}
            local fill = sw:GetStatusBarTexture()
            print("power swing under " .. tag, "available=" .. tostring(ns.SwingTimerAvailable()),
                "swing shown=" .. tostring(sw:IsShown()), "under=" .. tostring(t.under:GetAlpha()),
                "cast tint=" .. tostring(t.over:GetAlpha()), "swing fill=" .. tostring(fill:GetAlpha()),
                "ink=" .. tostring(sw.ink:IsShown()), "clock=" .. tostring(sw.clock:IsShown()),
                "on its edge=" .. tostring(p.RIGHT ~= nil and p.RIGHT[1] == fill),
                "tint=" .. rgb(t.swung[1]), "value=" .. tostring(t.swung[1].value))
        end
        ns.barCast:SetAlpha(0)
        ns.SetOption("barSwingUnder", true)
        swing("on")
        ns.barCast:SetAlpha(1)
        swing("casting")
        ns.barCast:SetAlpha(0)
        ns.SetOption("barLowRow", "mana")
        swing("row shows mana")
        ns.SetOption("barLowRow", "resource")
        ns.SetOption("barSwingUnder", false)
        swing("off")
        -- (2026-12-07, the user's) the list: each buff picked or not, and
        -- the player's own, by name or spell id, before the class's
        ;(function()
            local byId, byIndex = C_UnitAuras.GetPlayerAuraBySpellID, C_UnitAuras.GetAuraDataByIndex
            local own = {}
            C_UnitAuras.GetAuraDataByIndex = function(_, i, filter)
                if filter == "HELPFUL" then return own[i] end
            end
            local function picks(tag)
                local p = {}
                for _, e in ipairs(ns.RESOURCE_STACKS) do p[#p + 1] = e.id .. "=" .. tostring(ns.StackBuffOn(e.id)) end
                p[#p + 1] = "custom=" .. tostring(ns.StackBuffOn("custom"))
                local n = 0
                for _, sg in ipairs(t.segments) do if sg:IsShown() then n = n + 1 end end
                print("power list " .. tag, table.concat(p, " "), "segments=" .. n, "value=" .. tostring(t.segments[1].value),
                    "colour=" .. rgb(t.segments[1]))
            end
            stacks = 3
            picks("as it comes")
            local spec = ns.optionControls and ns.optionControls.barStackBuffs and ns.optionControls.barStackBuffs.spec
            if spec then spec.set("maelstrom") else ns.SetOption("barStackBuffs", { maelstrom = false }) end
            picks("maelstrom unpicked")
            if spec then spec.set("maelstrom") else ns.SetOption("barStackBuffs", { maelstrom = true }) end
            ns.SetOption("barStackCustom", "Lightning Shield")
            ns.SetOption("barStackCustomMax", 9)
            picks("named, not picked")
            if spec then spec.set("custom") else ns.SetOption("barStackBuffs", { custom = true }) end
            own[1] = { spellId = 324, name = "Lightning Shield", applications = 6 }
            t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
            picks("own picked: by name, 6 of 9")
            own[1] = nil
            C_UnitAuras.GetPlayerAuraBySpellID = function(id) if id == 324 then return { applications = 4 } end end
            ns.SetOption("barStackCustom", " 324 ")
            picks("own by spell id, 4")
            -- (2026-12-09) two of the player's own ticked: the one whose
            -- buff is on takes the row, its segments
            ns.SetOption("barStackCustom", { { id = "own:Water Breathing", name = "Water Breathing", max = 2 },
                { id = "own:324", name = "324", max = 7 } })
            for _, id in ipairs({ "own:Water Breathing", "own:324" }) do ns.SetStackBuffOn(id, 1, true) end
            picks("two own, the second's on: 4 of 7")
            for _, id in ipairs({ "own:Water Breathing", "own:324" }) do MedalUICharDB.stackBuffs[id] = nil end
            ns.SetOption("barStackCustom", "")
            picks("own unnamed: the class's again")
            -- (2026-12-07, the user's) Water Shield, the alternative to
            -- Maelstrom Weapon: by spec where there are specs; on Forever
            -- (one "spec") by the spells known, the one whose buff is on
            ;(function()
                local nspecs, ips = GetNumSpecializations, IsPlayerSpell
                local orbs = 3
                C_UnitAuras.GetPlayerAuraBySpellID = function(id)
                    if id == 52127 and orbs > 0 then return { applications = orbs } end
                    if id == 344179 and stacks > 0 then return { applications = stacks } end
                end
                stacks = 0
                GetSpecialization = function() return 3 end
                t.Refresh()
                picks("water shield, restoration")
                orbs = 2
                t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
                picks("water shield, an orb spent")
                -- (2026-12-10, the user's pick B) at 0 a light sweeps the
                -- empty row, in its colour; gone as a point comes back, and
                -- with barEmptySweep off
                local function swept(tag)
                    local run = t.sweepRun
                    print("power empty sweep " .. tag, "swept=" .. tostring(t.Swept()),
                        "box=" .. tostring(t.sweepBox:IsShown()),
                        "gauge=" .. tostring(t.sweepGauge.value) .. " box from its fill="
                            .. tostring(select(2, t.sweepBox:GetPoint(1)) == t.sweepGauge:GetStatusBarTexture()),
                        "playing=" .. tostring(run and run.playing), "loop=" .. tostring(run and run.looping),
                        "move=" .. tostring(run and run.anims[1] and table.concat(run.anims[1].offset or {}, ",")
                            .. "/" .. tostring(run.anims[1].duration)),
                        "colour=" .. string.format("%.2f,%.2f,%.2f", unpack(t.sweep.vertex or { 0, 0, 0 })),
                        "sound=" .. tostring(ns.SoundPath("resourceEmpty"):match("[^\\]+$")))
                end
                swept("two orbs")
                orbs = 0
                t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
                swept("all spent")
                ns.SetOption("barEmptySweep", false)
                swept("option off")
                ns.SetOption("barEmptySweep", true)
                swept("option on")
                orbs = 2
                t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
                swept("an orb back")
                -- (2026-12-10, the user's: it swept with half the row lit) a
                -- secret count runs it, the gauge (the count) closing its
                -- room while a point is lit
                t.Empty(nil)
                swept("count secret, two orbs")
                t.Empty(false)
                -- (2026-12-10, the user's: no sound) the last point spent in a
                -- fight: the estimate's 2, then the Cooldown Manager's plain 0
                do
                    local played, was = {}, ns.PlaySound
                    ns.PlaySound = function(which) played[#played + 1] = which end
                    local wasOn = ns.db.resourceSound
                    ns.db.resourceSound = true
                    t.Heard(2, "signal")
                    t.Heard(0, "cdm")
                    t.Heard(0, "cdm")
                    t.Heard(2, "aura")
                    t.Heard(3, "aura")
                    print("power empty sound in a fight", "played=" .. table.concat(played, ","))
                    -- (2026-12-10, the user's: none after the fight) Water
                    -- Shield read off the buff before the pull (3), the fight
                    -- hiding it (no estimate), the CDM's 0 as it goes: heard;
                    -- then out of the fight, recast (full) and its 0 again
                    for k = #played, 1, -1 do played[k] = nil end
                    t.Heard(3, "aura")
                    t.Heard(0, "cdm")
                    t.Heard(0, "aura")
                    t.Heard(3, "aura")
                    t.Heard(0, "aura")
                    print("power empty sound, shield", "played=" .. table.concat(played, ","))
                    -- (2026-12-10, the user's) with the sweep's passes, the
                    -- option on: two more, then none; none while the count
                    -- is secret, nor with the option off
                    -- (timed from running out: the timers it sets, run in
                    -- turn; their delays shown)
                    local timers, wasTimer = {}, C_Timer
                    C_Timer = { After = function(d, fn) timers[#timers + 1] = { d, fn } end }
                    -- (each repeat sets the next: five passes run, in turn)
                    local function passes(tag, between)
                        for k = #played, 1, -1 do played[k] = nil end
                        local due = {}
                        for pass = 1, 5 do
                            local list = timers
                            timers = {}
                            for _, x in ipairs(list) do due[#due + 1] = x[1]; x[2]() end
                            if between and pass == 2 then between() end
                        end
                        print("power empty repeat " .. tag, "played=" .. #played, "at=" .. table.concat(due, ","),
                            "waiting=" .. #timers)
                        timers = {}
                    end
                    ns.db.resourceSoundEmptyRepeat = false
                    t.Empty(false)
                    t.Empty(true)
                    passes("option off")
                    ns.db.resourceSoundEmptyRepeat = true
                    t.Empty(false)
                    t.Empty(true)
                    passes("emptied")
                    t.Empty(false)
                    t.Empty(nil)
                    passes("count secret")
                    -- (2026-12-10, the user's: "it just plays once, then
                    -- never repeats") a fight's secret count first; then the
                    -- buff's 0: two more
                    -- (/mdlui sweep: the trace in chat, then off again)
                    local said, wasPrint = {}, print
                    print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
                    SlashCmdList.MDLUI("sweep")
                    t.Empty(true)
                    print = wasPrint
                    passes("secret, then known 0")
                    print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
                    SlashCmdList.MDLUI("sweep")
                    print = wasPrint
                    for _, l in ipairs(said) do print("power empty trace", (l:gsub("%d+%.%d ", "T ", 1))) end
                    -- a point back before they are due: none
                    t.Empty(false)
                    t.Empty(true)
                    t.Empty(false)
                    passes("a point back first")
                    -- (2026-12-10, the user's: "until the resource gains at
                    -- least +1 segment") two passes heard, then a point: no more
                    t.Empty(true)
                    passes("a point after two", function() t.Empty(false) end)
                    -- (2026-12-11, the user's) only in combat or an instance
                    -- (on by default): out of both nothing is heard, the first
                    -- empty sound nor its repeats; in a dungeon or a fight, both
                    ns.SetOption("resourceSoundBusy", ns.OptionBase("resourceSoundBusy"))
                    local wasInstance = harnessInstance
                    local function busy(tag)
                        for k = #played, 1, -1 do played[k] = nil end
                        t.Empty(false)
                        t.Heard(2, "aura")
                        t.Heard(0, "aura")
                        t.Empty(true)
                        local first = table.concat(played, ",")
                        passes(tag)
                        print("power sounds busy " .. tag, "default=" .. tostring(ns.OptionBase("resourceSoundBusy")),
                            "heard=" .. first)
                    end
                    harnessInstance = "none"
                    busy("outside")
                    harnessInstance = "party"
                    busy("in a dungeon")
                    harnessInstance = "none"
                    inCombat = true
                    busy("in a fight")
                    inCombat = false
                    harnessInstance = wasInstance
                    ns.SetOption("resourceSoundBusy", false)
                    C_Timer = wasTimer
                    ns.db.resourceSoundEmptyRepeat = false
                    t.Empty(false)
                    ns.PlaySound, ns.db.resourceSound = was, wasOn
                end
                -- (2026-12-09, the user's) the Totem of Sustaining: four
                -- orbs; the row grows to four, not to all it can hold, and
                -- back to three with the gear changed
                orbs = 4
                t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
                picks("water shield, the totem's four")
                orbs = 3
                t:GetScript("OnEvent")(t, "PLAYER_EQUIPMENT_CHANGED", 18, false)
                picks("water shield, the totem taken off")
                -- (2026-12-10, the user's: three again with the totem on)
                -- the totem worn: four from the start, three charges seen,
                -- and through another slot's change; taken off, three
                do
                    local wasItem = GetInventoryItemID
                    local relic = 23200
                    GetInventoryItemID = function(u, slot)
                        if u == "player" and slot == 18 then return relic end
                        return wasItem and wasItem(u, slot)
                    end
                    t:GetScript("OnEvent")(t, "PLAYER_EQUIPMENT_CHANGED", 18, true)
                    picks("water shield, the totem put on, three seen")
                    t:GetScript("OnEvent")(t, "PLAYER_EQUIPMENT_CHANGED", 11, true)
                    picks("water shield, a ring changed")
                    relic = nil
                    t:GetScript("OnEvent")(t, "PLAYER_EQUIPMENT_CHANGED", 18, false)
                    picks("water shield, the totem off again")
                    GetInventoryItemID = wasItem
                end
                GetSpecialization = function() return 2 end
                t.Refresh()
                picks("water shield on, enhancement")
                GetSpecialization = function() return 1 end
                GetNumSpecializations = function() return 1 end
                IsPlayerSpell = function() return true end
                t.Refresh()
                picks("forever, both known, water shield on")
                stacks = 4
                t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
                picks("forever, maelstrom too: kept")
                orbs = 0
                t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
                picks("forever, water shield gone")
                ns.SetOption("barStackBuffs", { waterShield = false })
                orbs = 3
                t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
                picks("forever, water shield unpicked")
                ns.SetOption("barStackBuffs", false)
                GetNumSpecializations, IsPlayerSpell = nspecs, ips
                -- (2026-12-07, the user's: "use the CDM as the API") in
                -- combat Water Shield read off the Cooldown Manager's item
                -- for it: its icon shown, its count's text
                local sec, viewer = C_Secrets, _G.BuffIconCooldownViewer
                local hidden = false
                C_Secrets = { ShouldAurasBeSecret = function() return hidden end }
                local count = { text = "3" }
                function count:GetText() return self.text end
                local item = { up = true, Applications = { Applications = count } }
                function item:GetSpellID() return 52127 end
                function item:IsShown() return self.up end
                item.alpha = 1
                function item:SetAlpha(v) self.alpha = v end
                _G.BuffIconCooldownViewer = { GetItemFrames = function() return { item } end }
                stacks, orbs = 0, 3
                GetSpecialization = function() return 3 end
                t.Refresh()
                picks("cdm, out of combat: kept " .. tostring(ns.StackCdmItem(ns.RESOURCE_STACKS[4]) == item))
                -- (2026-12-11) its icon out of sight while the row shows it;
                -- whole with the option off, while the CDM's window is open,
                -- and once the row shows something else
                ;(function()
                    local d, seen = ns.cooldownDisplay, {}
                    local function at(what) seen[#seen + 1] = what .. "=" .. tostring(item.alpha) end
                    at("shown")
                    ns.SetOption("barStackHideCdm", false)
                    at("off")
                    ns.SetOption("barStackHideCdm", true)
                    at("on")
                    local was = _G.CooldownViewerSettings
                    _G.CooldownViewerSettings = { IsShown = function() return true end }
                    d.Hold()
                    at("editing")
                    _G.CooldownViewerSettings = was
                    d.Hold()
                    at("done")
                    print("power cdm claim", table.concat(seen, " "), "claimed " .. tostring(d.Claimed(item)))
                end)()
                hidden = true
                orbs = 0                        -- (the buff itself unread in combat)
                count.text = "2"
                t:GetScript("OnEvent")(t, "UNIT_AURA", "player")
                picks("cdm, in combat: 2")
                count.text = ""
                t.poll.scripts.OnUpdate(t.poll, 0.2)
                picks("cdm, in combat: 1 (no count under two)")
                item.up = false
                t.poll.scripts.OnUpdate(t.poll, 0.2)
                picks("cdm, in combat: gone")
                -- recast in combat, its count unseen: full heard (not for
                -- another spell, nor out of combat: the buff read then)
                ;(function()
                    local heard, play = {}, ns.PlaySound
                    ns.PlaySound = function(which) heard[#heard + 1] = which end
                    ns.SetOption("resourceSound", true)
                    now = now + 5
                    t:GetScript("OnEvent")(t, "UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 403)
                    t:GetScript("OnEvent")(t, "UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-2", 52127)
                    hidden = false
                    t:GetScript("OnEvent")(t, "UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-3", 52127)
                    hidden = true
                    print("power list cdm, water shield recast", "heard=" .. table.concat(heard, ","))
                    ns.SetOption("resourceSound", false)
                    ns.PlaySound = play
                end)()
                -- a secret count, where the client lets one through .. and
                -- tonumber: the first segment by the icon, the rest the secret
                item.up = true
                count.text = secret()
                local isv = issecretvalue
                issecretvalue = isSecret
                -- (in game: the text's secret not made a number) the item's
                -- own aura data first: its applications handed on, secret
                item.auraDataCached = { applications = secret() }
                t.poll.scripts.OnUpdate(t.poll, 0.2)
                local ad = {}
                for i = 1, 3 do ad[i] = tostring(t.segments[i].value) end
                print("power list cdm, its aura data's secret", "segments=" .. table.concat(ad, ","))
                item.auraDataCached = { applications = 2 }
                t.poll.scripts.OnUpdate(t.poll, 0.2)
                picks("cdm, its aura data's plain 2")
                item.auraDataCached = nil
                t.poll.scripts.OnUpdate(t.poll, 0.2)
                picks("cdm, a secret refused: falls back")
                local Sm, tn = getmetatable(count.text), tonumber
                local concat = Sm.__concat
                Sm.__concat = function() return secret() end
                tonumber = function(v, ...) if isSecret(v) then return secret() end return tn(v, ...) end
                t.poll.scripts.OnUpdate(t.poll, 0.2)
                local segs = {}
                for i = 1, 3 do segs[i] = tostring(t.segments[i].value) end
                print("power list cdm, a secret let through", "segments=" .. table.concat(segs, ","))
                Sm.__concat, tonumber = concat, tn
                issecretvalue = isv
                hidden = false
                C_Secrets, _G.BuffIconCooldownViewer = sec, viewer
                ns.RESOURCE_STACKS[4].cdm = nil
                GetSpecialization = function() return 2 end
                stacks = 3
            end)()
            ns.SetOption("barStackBuffs", false)
            ns.SetOption("barStackCustomMax", 5)
            C_UnitAuras.GetPlayerAuraBySpellID, C_UnitAuras.GetAuraDataByIndex = byId, byIndex
            print("power list spec", "multi=" .. tostring(spec and spec.multi), "choices=" .. (spec and #spec.list() or -1),
                "says=" .. tostring(spec and spec.get()))
        end)()
        ns.SetOption("barCastOver", "cover")
        ns.barCast:SetAlpha(0)
        t:Hide()
        ns.barPower = real
        if ns.barPower.BindSwing then ns.barPower.BindSwing(ns.barSwing) end
        -- (2026-12-07, the user's pick C) the glass's shine a third while the
        -- row shows the points; whole again when it does not
        do
            local g = ns.freePlate.low.glass
            local function sheen() return tostring(g.texture):match("([^\\]+)$") end
            local o = { "shown=" .. sheen() }
            real:Hide()
            o[#o + 1] = "hidden=" .. sheen()
            real:Show()
            real:SetAlpha(0)
            o[#o + 1] = "faded=" .. sheen()
            real:SetAlpha(1)
            o[#o + 1] = "back=" .. sheen()
            print("power sheen", table.concat(o, " "))
        end
        -- (2026-12-07, the user's) a mage's Arcane Blast: each stack raises
        -- its cost, how much learnt out of combat (here 100% a stack, not
        -- the first guess's 175%)
        ;(function()
            local uc2, cs, sec, ips = UnitClass, C_Spell, C_Secrets, IsPlayerSpell
            local blast, cost, hidden = 0, 100, false
            UnitClass = function() return "Mage", "MAGE" end
            IsPlayerSpell = function(id) return id == 400574 end
            C_Spell = setmetatable({
                GetSpellPowerCost = function(id) if id == 400574 then return { { type = 0, cost = cost } } end end,
                GetSpellName = function(id) if id == 400574 then return "Arcane Blast" end end,
            }, { __index = cs })
            C_Secrets = { ShouldAurasBeSecret = function() return hidden end }
            local byId, byIndex = C_UnitAuras.GetPlayerAuraBySpellID, C_UnitAuras.GetAuraDataByIndex
            C_UnitAuras.GetPlayerAuraBySpellID = function() return nil end
            C_UnitAuras.GetAuraDataByIndex = function(_, i, filter)
                if hidden or filter ~= "HARMFUL" or i > 1 or blast == 0 then return nil end
                return { spellId = 999002, name = "Arcane Blast", applications = blast }
            end
            ns.BuildPower(real:GetParent())
            local m = ns.barPower
            local function seen(tag)
                m:GetScript("OnEvent")(m, "UNIT_AURA", "player")
                if hidden then m.poll:GetScript("OnUpdate")(m.poll, 0.2) end
                local n = 0
                for _, sg in ipairs(m.segments) do if sg:IsShown() then n = n + 1 end end
                print("power arcane blast " .. tag, "segments=" .. n, "value=" .. tostring(m.segments[1].value))
            end
            seen("none, out of combat: the base")
            blast, cost = 1, 200
            seen("1 stack out of combat: 100% a stack learnt")
            hidden, blast = true, 0
            cost = 400
            seen("in combat, cost 400: 3")
            cost = 100
            seen("in combat, spent")
            m:Hide()
            ns.barPower = real
            UnitClass, C_Spell, C_Secrets, IsPlayerSpell = uc2, cs, sec, ips
            C_UnitAuras.GetPlayerAuraBySpellID, C_UnitAuras.GetAuraDataByIndex = byId, byIndex
        end)()
        UnitClass, C_UnitAuras, GetSpecialization = uc, ua, gs
    end)()
    ns.SetOption("bar1Slots", 12)
    ns.SetOption("bar1Rows", 1)
    UnboundStrips(" back")
    -- (2026-11-29, the user's) the gryphons an option: off, the plate the same
    ns.SetOption("bar1Gryphons", false)
    UnboundStrips(" no gryphons")
    ns.SetOption("bar1Gryphons", true)
    UnboundStrips(" gryphons again")
    -- one bar: experience while levelling, the reputation at the top level
    -- (filling from the left), each with its own tooltip
    local function single(tag)
        GameTooltip:Hide()
        local hit = ns.xpBar.shown ~= false and ns.xpBar.hit or ns.repBar.hit
        hit.scripts.OnEnter(hit)
        print("unbound single " .. tag, "xp=" .. tostring(ns.xpBar.shown ~= false),
            "hitXP=" .. tostring(ns.xpBar.hit.shown ~= false), "rep=" .. tostring(ns.repBar.shown ~= false),
            "hitRep=" .. tostring(ns.repBar.hit.shown ~= false), "reverse=" .. tostring(ns.repBar.reverse),
            "tip=" .. tostring(GameTooltip.text), tipSpec())
    end
    single("levelling")
    local maxWas = GetMaxPlayerLevel
    GetMaxPlayerLevel = function() return UnitLevel("player") end
    fire("PLAYER_LEVEL_UP")
    single("top level")
    GetMaxPlayerLevel = maxWas
    fire("PLAYER_LEVEL_UP")
    single("levelling again")
    -- the beam's cast bars stay off, the option on
    ns.SetOption("xpCast", true)
    print("unbound beam casts", "player=" .. tostring(ns.beamCast.player.shown ~= false),
        "target=" .. tostring(ns.beamCast.target.shown ~= false))
    -- bar 1: 12 across, its drawer left and its pager right
    print("unbound bar1", "b1=" .. at(ActionButton1), "b12=" .. at(ActionButton12),
        "drawer=" .. at(ns.drawerToggle), "pager=" .. at(ns.pager), "fade=" .. tostring(ns.actionBar == H.bar1))
    local function bar2(tag)
        local o = {}
        for _, i in ipairs({ 1, 4, 5, 8, 9, 12 }) do
            local b = _G["MultiBarBottomLeftButton" .. i]
            o[#o + 1] = i .. "=" .. (b.parent == ns.hidden and "parked" or at(b))
        end
        print("unbound bar2 " .. tag, "holder=" .. at(H.bar2), table.concat(o, " "))
    end
    bar2("8 in 2 rows")
    print("unbound bar5", "b1=" .. at(MultiBarLeftButton1), "b12=" .. at(MultiBarLeftButton12),
        "bar=" .. tostring(MultiBarLeft.parent == ns.hidden), "bar4 kept=" .. tostring(MultiBarRight.parent ~= ns.hidden))
    -- shapes changed: at once out of combat
    ns.SetOption("bar2Slots", 12)
    bar2("12 in 2 rows")
    ns.SetOption("bar2Rows", 5)
    bar2("12 in 5 rows (4)")
    ns.SetOption("bar2Size", 30)
    ns.SetOption("bar2Gap", 6)
    bar2("size 30 gap 6")
    -- in combat: waits for its end
    inCombat = true
    ns.SetOption("bar2Rows", 1)
    bar2("1 row, in combat")
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    bar2("1 row, combat over")
    for _, k in ipairs({ "bar2Slots", "bar2Rows", "bar2Size", "bar2Gap" }) do ns.SetOption(k, ns.OptionBase(k)) end
    bar2("defaults")
    -- the movers: the pieces', not the console's
    ns.ShowConsoleMovers(true)
    local o = {}
    for _, id in ipairs({ "console", "minimap", "player", "target", "xp", "cast", "power", "bar1", "bar2", "bar3",
        "bar4", "bar5", "bar6" }) do
        local m = ns.consoleMovers[id]
        o[#o + 1] = id .. "=" .. (m and tostring(m.shown) or "none")
    end
    print("unbound movers", table.concat(o, " "))
    -- (2026-12-07, the user's: "the /mui window should be above the edit
    -- mode windows") the movers under the settings window while it is open
    -- (HIGH, raised as it opens), over the frames again once it closes
    do
        local function strata(tag)
            local m = ns.consoleMovers.bar2
            print("unbound movers " .. tag, "mover=" .. m:GetFrameStrata() .. "/" .. tostring(m:GetFrameLevel()),
                "window=" .. (_G.MedalUIOptions and _G.MedalUIOptions:GetFrameStrata() or "-")
                .. " raised=" .. tostring(_G.MedalUIOptions and _G.MedalUIOptions.raised))
        end
        strata("as they come")
        ns.OpenOptions("console/cast")
        strata("settings open")
        ns.CloseOptions()
        strata("settings closed")
    end
    -- (2026-11-29) the cast bar, class resource and experience bar are bar
    -- 1's: their movers not offered (ns.CONSOLE_MOVERS' shown)
    do
        local offered = {}
        for _, c in ipairs(ns.CONSOLE_MOVERS) do
            if c.id == "cast" or c.id == "power" or c.id == "xp" then
                offered[#offered + 1] = c.id .. "=" .. tostring(c.shown())
            end
        end
        print("unbound movers offered", table.concat(offered, " "))
    end
    print("unbound mover bar2", "at=" .. at(ns.consoleMovers.bar2), "holder=" .. at(H.bar2))
    -- clicked: its popup, with the bar's shape beside its place
    local m = ns.consoleMovers.bar2
    m.scripts.OnMouseDown(m, "LeftButton")
    m.scripts.OnMouseUp(m, "LeftButton")
    local popup, keys = _G.MedalUIMoverPopup, {}
    for _, ctl in ipairs(popup.controls or {}) do
        if ctl.shown ~= false then keys[#keys + 1] = tostring(ctl.spec and ctl.spec.key) end
    end
    print("unbound mover popup", "title=" .. tostring(popup.title.text), "shown=" .. tostring(popup.shown),
        table.concat(keys, ","))
    ns.ShowConsoleMovers(false)
    ns.SetOption("bar1X", 30)
    ns.SetOption("bar1Y", 20)
    print("unbound bar1 moved", "holder=" .. at(H.bar1), "b1=" .. at(ActionButton1))
    ns.ResetConsolePlace("bar1")
    ns.ResetConsolePlace("player")
    print("unbound reset", "bar1=" .. at(H.bar1), "player=" .. at(H.player), "x=" .. tostring(ns.db.bar1X),
        "scale=" .. tostring(ns.db.playerScale))
    -- the minimap: in its corner
    hasTarget = false
    fire("PLAYER_TARGET_CHANGED")
    print("unbound minimap", "corner=" .. tostring(ns.MinimapInCorner()),
        "bezel=" .. tostring(Minimap.points.CENTER and Minimap.points.CENTER[1] == _G.MedalUIMinimapBezel))
    -- paging: each bar built has its header, on its own page
    local p = {}
    for _, key in ipairs({ "bar1Paging", "row2Paging", "row3Paging", "bar4Paging", "bar5Paging", "gridPaging" }) do
        local h = ns.pagingHeaders[key]
        p[#p + 1] = key .. "=" .. (h and tostring(h.conditional) or "none")
    end
    print("unbound paging", table.concat(p, " "))
    -- the console's fade asks the holders, not the console
    print("unbound over", "over=" .. tostring(ns.UnboundOver()))
    -- the pages: each bar's shape on Action Bars > Bars, the bars' paging,
    -- no Rows, no console place, no minimap moves
    for _, pg in ipairs(ns.OptionPages()) do
        if pg.id == "console" then
            for _, tab in ipairs(pg.tabs) do
                if tab.id == "bar" or tab.id == "paging" or tab.id == "minimap" or tab.id == "general"
                    or tab.id == "cast" then
                    local groups = {}
                    for _, g in ipairs(tab.groups) do
                        local items = {}
                        for _, it in ipairs(g.items or {}) do items[#items + 1] = it.key or it.label or "?" end
                        groups[#groups + 1] = tostring(g.sheet) .. ":" .. tostring(g.title) .. "["
                            .. table.concat(items, ",") .. "]"
                    end
                    print("unbound page " .. tab.id, table.concat(groups, " | "))
                end
            end
        end
    end
end
return true
