-- tools/harness/fade.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local Region, events, isSecret, ns, secret, watchTick = H.Region, H.events, H.isSecret, H.ns, H.secret, H.watchTick
function FadePass()
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local function set(k, v) page.settings[k]:Set(v) end
    local con, cf, top, of = ns.console, ns.consoleFader, ns.overhead, ns.overheadFader
    -- time passing: the watch looks, the faders step, 0.05s at a time
    local function run(sec)
        for _ = 1, math.floor(sec / 0.05 + 0.5) do
            ns.consoleFadeWatch.scripts.OnUpdate(ns.consoleFadeWatch, 0.05)
            for _, d in ipairs({ cf.driver, of.driver, ns.unitsFader.driver }) do
                if d.shown then d.scripts.OnUpdate(d, 0.05) end
            end
        end
    end
    local function say(tag)
        print("fade console " .. tag, string.format("alpha=%.2f", con:GetAlpha()),
            "wanted=" .. tostring(ns.ConsoleWanted()))
    end
    local health = 100
    local realHealth, realMax = UnitHealth, UnitHealthMax
    UnitHealth, UnitHealthMax = function() return health end, function() return 100 end
    local wasGrouped = grouped
    inCombat, hasTarget, grouped, mouseOver, cursor = false, false, false, false, nil
    fire("PLAYER_REGEN_ENABLED")
    fire("PLAYER_TARGET_CHANGED")

    say("not fading")
    set("consoleAlpha", 0.5)
    say("opacity 50%")
    set("consoleFade", true)
    say("fading, idle")
    inCombat = true
    fire("PLAYER_REGEN_DISABLED")
    run(0.1)
    say("combat, 0.1s of a 0.2s fade in")
    run(0.1)
    say("combat, 0.2s")
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    run(0.3)
    say("out of combat, 0.3s of a 0.6s fade out")
    run(0.3)
    say("out of combat, 0.6s")
    set("consoleFadeOut", 0)
    set("consoleFadeIn", 0)
    -- a cast of yours wakes it (its cast bar is on it), heard at once; the
    -- target's does not
    casting = true
    fire("UNIT_SPELLCAST_START", "player")
    say("you cast")
    casting = false
    fire("UNIT_SPELLCAST_STOP", "player")
    say("your cast over")
    -- (2026-11-23, the user's) a flyout open from one of its buttons keeps
    -- it whole: the game's SpellFlyout, parented to the button, or on
    -- UIParent anchored to it; one from elsewhere does not
    do
        local button = CreateFrame("Button", nil, ns.actionBar)
        local away = CreateFrame("Button", nil, UIParent)
        local fly = CreateFrame("Frame", "SpellFlyout", UIParent)
        fly:Hide()
        run(0.1)
        say("flyout shut")
        fly:SetParent(button)
        fly:ClearAllPoints()
        fly:SetPoint("BOTTOM", button, "TOP")
        fly:Show()
        run(0.1)
        say("flyout open from bar 1")
        fly:SetParent(UIParent)
        run(0.1)
        say("flyout on UIParent, anchored to bar 1")
        fly:ClearAllPoints()
        fly:SetPoint("BOTTOM", away, "TOP")
        run(0.1)
        say("flyout from elsewhere")
        fly:SetParent(button)
        run(0.1)
        say("flyout parented to bar 1, anchored elsewhere")
        fly:ClearAllPoints()
        fly:SetPoint("BOTTOM", button, "TOP")
        fly:Hide()
        run(0.1)
        say("flyout closed on bar 1")
        SpellFlyout = nil
    end
    -- (2026-11-25, the user's) the minimap buttons' drawer open keeps it
    -- whole too, as a flyout does
    if ns.drawer then
        ns.drawer:Show()
        run(0.1)
        say("minimap drawer open")
        ns.drawer:Hide()
        run(0.1)
        say("minimap drawer shut")
    end
    casting, castUnit = true, "target"
    fire("UNIT_SPELLCAST_START", "target")
    say("the target casts")
    casting, castUnit = false, "player"
    fire("UNIT_SPELLCAST_STOP", "target")

    -- each tick, and with it unticked
    local function tick(tag, key, on, off)
        on()
        local yes = ns.ConsoleWanted()
        set(key, false)
        local no = ns.ConsoleWanted()
        set(key, ns.OptionBase(key))
        off()
        print("fade tick " .. tag, "shows=" .. tostring(yes), "unticked=" .. tostring(no),
            "after=" .. tostring(ns.ConsoleWanted()))
    end
    tick("combat", "consoleShowCombat", function() inCombat = true; fire("PLAYER_REGEN_DISABLED") end,
        function() inCombat = false; fire("PLAYER_REGEN_ENABLED") end)
    tick("target", "consoleShowTarget", function() hasTarget = true end, function() hasTarget = false end)
    tick("hurt", "consoleShowHurt", function() health = 82 end, function() health = 100 end)
    tick("mouse over the console", "consoleShowMouse", function() mouseOver = con end,
        function() mouseOver = false end)
    tick("mouse over the bar", "consoleShowMouse", function() mouseOver = ns.actionBar end,
        function() mouseOver = false end)
    grouped = true
    print("fade tick group, not ticked", "shows=" .. tostring(ns.ConsoleWanted()))
    set("consoleShowGroup", true)
    print("fade tick group, ticked", "shows=" .. tostring(ns.ConsoleWanted()))
    set("consoleShowGroup", false)
    grouped = false
    -- faded to nothing, the pointer not among what wakes it: out of the
    -- pointer's way (core.lua), the strips judged on their own; combat
    -- decides once, at its start, whether it could show in the fight
    ;(function()
        local probe = CreateFrame("Button", nil, con)
        local strip = CreateFrame("Button", nil, con)
        strip:SetIgnoreParentAlpha(true)
        local function m(tag)
            run(0.1)
            print("fade untouchable " .. tag, string.format("alpha=%.2f", con:GetAlpha()),
                "console=" .. tostring(probe:IsMouseEnabled()), "strip=" .. tostring(strip:IsMouseEnabled()),
                "set in combat=" .. tostring(probe.mouseInCombat == true))
        end
        m("mouse ticked, idle")
        set("consoleShowMouse", false)
        m("mouse unticked, idle")
        set("consoleFadedAlpha", 0.3)
        m("mouse unticked, faded 30%")
        set("consoleFadedAlpha", 0)
        hasTarget = true
        fire("PLAYER_TARGET_CHANGED")
        m("mouse unticked, a target")
        hasTarget = false
        fire("PLAYER_TARGET_CHANGED")
        -- a fade that takes time: back as it starts in, away once it is out
        set("consoleFadeIn", 0.2)
        set("consoleFadeOut", 0.2)
        m("fades of 0.2s, idle")
        hasTarget = true
        fire("PLAYER_TARGET_CHANGED")
        m("a target, 0.1s into its fade in")
        hasTarget = false
        fire("PLAYER_TARGET_CHANGED")
        m("the target gone, 0.1s into its fade out")
        m("the target gone, faded out")
        -- what took the pointer and not the clicks (an aura button's
        -- tooltip, over a whole unit frame) comes back as it was, the
        -- clicks still let through to the frame under it
        ;(function()
            local glow = CreateFrame("Button", nil, probe)
            glow:EnableMouse(true)
            glow:SetMouseClickEnabled(false)
            local function g(tag)
                print("fade untouchable hover only, " .. tag, "click=" .. tostring(glow:IsMouseClickEnabled()),
                    "pointer=" .. tostring(glow:IsMouseMotionEnabled()))
            end
            hasTarget = true
            fire("PLAYER_TARGET_CHANGED")
            run(0.5)
            g("shown")
            hasTarget = false
            fire("PLAYER_TARGET_CHANGED")
            run(1)
            g("faded out")
            hasTarget = true
            fire("PLAYER_TARGET_CHANGED")
            run(0.5)
            g("back")
            hasTarget = false
            fire("PLAYER_TARGET_CHANGED")
            run(1)
            glow:SetParent(UIParent)
        end)()
        -- Blizzard's aura container, the game's (refused to addons while
        -- auras are secret), and a frame that refuses: neither ends the
        -- walk; what comes after them comes back
        ;(function()
            local box = CreateFrame("Frame", nil, probe)
            box.GetObjectType = function() return "AuraContainer" end
            local inBox = CreateFrame("Button", nil, box)
            local refuses = CreateFrame("Button", nil, probe)
            refuses.EnableMouse = function() error("denied") end
            refuses.SetMouseClickEnabled = refuses.EnableMouse
            refuses.GetChildren = refuses.EnableMouse
            local after = {}
            for i = 1, 6 do after[i] = CreateFrame("Button", nil, probe) end
            local function g(tag)
                local n = 0
                for _, b in ipairs(after) do if b:IsMouseEnabled() then n = n + 1 end end
                print("fade untouchable refused, " .. tag, "container=" .. tostring(inBox:IsMouseEnabled()),
                    "others=" .. n .. "/" .. #after)
            end
            run(1)
            ns.consoleTouch:Refresh()
            g("faded out")
            hasTarget = true
            fire("PLAYER_TARGET_CHANGED")
            run(0.5)
            g("back")
            hasTarget = false
            fire("PLAYER_TARGET_CHANGED")
            run(1)
            for _, f in ipairs({ box, refuses, unpack(after) }) do f:SetParent(UIParent) end
        end)()
        -- a frame whose answer is secret (the live auras' container) fades
        -- with its parent: walked, its auras out of the pointer's way too
        ;(function()
            local s = modern and UnitHealthPercent and UnitHealthPercent("player")
            local box = CreateFrame("Frame", nil, probe)
            box.IsIgnoringParentAlpha = function() return s end
            local aura = CreateFrame("Button", nil, box)
            -- an aura button of Blizzard's: whether it takes clicks is a
            -- secret, and it will not be handed one back (the worst case)
            local secretClick = CreateFrame("Button", nil, box)
            local realSet = secretClick.SetMouseClickEnabled
            secretClick.IsMouseClickEnabled = function(self) return s or self.click_ end
            secretClick.SetMouseClickEnabled = function(self, on)
                if ns.IsSecret(on) then error("secret") end
                realSet(self, on)
                secretClick.IsMouseClickEnabled = nil
            end
            local function state(b)
                return tostring(Region.IsMouseClickEnabled(b)) .. "/" .. tostring(b:IsMouseMotionEnabled())
            end
            run(1)
            ns.consoleTouch:Refresh()
            print("fade untouchable secret answer, faded out", "secret=" .. tostring(ns.IsSecret(s)),
                "aura=" .. tostring(aura:IsMouseEnabled()), "secret click=" .. state(secretClick))
            hasTarget = true
            fire("PLAYER_TARGET_CHANGED")
            run(0.5)
            print("fade untouchable secret answer, back", "aura=" .. tostring(aura:IsMouseEnabled()),
                "secret click=" .. state(secretClick))
            hasTarget = false
            fire("PLAYER_TARGET_CHANGED")
            run(1)
            box:SetParent(UIParent)
        end)()
        -- a frame taking no mouse when the console went is not ours: its own
        -- code turning it on meanwhile (Bar 7's grid) stands after
        ;(function()
            local grid = CreateFrame("Button", nil, probe)
            grid:EnableMouse(false)
            run(1)
            ns.consoleTouch:Refresh()
            grid:EnableMouse(true)
            hasTarget = true
            fire("PLAYER_TARGET_CHANGED")
            run(0.5)
            print("fade untouchable not ours, turned on meanwhile", "mouse=" .. tostring(grid:IsMouseEnabled()))
            hasTarget = false
            fire("PLAYER_TARGET_CHANGED")
            run(1)
            grid:SetParent(UIParent)
        end)()
        -- a frame that leaves the console's alpha while it is out of the
        -- pointer's way (the strips following it while the game menu put
        -- the interface away, then their own again) is given back at the
        -- next look, not left without its clicks until the console shows
        ;(function()
            run(1)
            local function s(tag)
                print("fade untouchable strip back to its own, " .. tag, "strip=" .. tostring(strip:IsMouseEnabled()),
                    "console=" .. tostring(probe:IsMouseEnabled()))
            end
            -- (the clock moves with it: a look is once a second)
            local function later(sec) now = now + sec; run(sec) end
            later(1.1)
            strip:SetIgnoreParentAlpha(false)
            later(1.1)
            s("following the console, faded")
            strip:SetIgnoreParentAlpha(true)
            run(0.1)
            s("its own again, before the look")
            later(1.1)
            s("its own again, a look later")
            -- the console fading out at that moment: shown, then gone again
            -- while the strip follows it, then the strip its own again
            hasTarget = true
            fire("PLAYER_TARGET_CHANGED")
            later(0.5)
            strip:SetIgnoreParentAlpha(false)
            hasTarget = false
            fire("PLAYER_TARGET_CHANGED")
            later(0.5)
            s("faded out while it followed")
            strip:SetIgnoreParentAlpha(true)
            later(1.1)
            s("its own again after that, a look later")
        end)()
        set("consoleFadeIn", 0)
        set("consoleFadeOut", 0)
        -- Bar 1 on In combat holds its buttons too: the console back does
        -- not give them back while the bar is still at nothing
        local bf = ns.barFade
        if bf then
            local b1 = CreateFrame("Button", nil, ns.actionBar)
            set("consoleShowMouse", true)       -- the console takes it as it goes again
            set("consoleShowMouse", false)
            run(0.1)
            print("fade untouchable bar 1 button, the console's", tostring(b1:IsMouseEnabled()))
            local was = ns.db.visibility
            ns.db.visibility = ns.VISIBILITY.COMBAT
            for _ = 1, 20 do bf.scripts.OnUpdate(bf, 0.05) end
            hasTarget = true
            fire("PLAYER_TARGET_CHANGED")
            m("a target, Bar 1 at nothing")
            print("fade untouchable bar 1 button, held by both then the bar", tostring(b1:IsMouseEnabled()))
            ns.db.visibility = was
            for _ = 1, 20 do bf.scripts.OnUpdate(bf, 0.05) end
            print("fade untouchable bar 1 button, the bar back", tostring(b1:IsMouseEnabled()))
            hasTarget = false
            fire("PLAYER_TARGET_CHANGED")
            run(0.1)
            b1:SetParent(UIParent)
        end
        probe.IsProtected = function() return true end
        local function fight(tag)
            fire("PLAYER_REGEN_DISABLED")
            inCombat = true
            m(tag)
            inCombat = false
            fire("PLAYER_REGEN_ENABLED")
        end
        fight("combat ticked, the fight starts")
        m("combat over")
        local keys = { "consoleShowCombat", "consoleShowTarget", "consoleShowHurt", "consoleShowGroup" }
        local was = {}
        for _, k in ipairs(keys) do was[k] = ns.db[k]; set(k, false) end
        fight("nothing that wakes it, the fight starts")
        set("consoleShowTarget", true)
        fight("a target ticked, the fight starts")
        m("a target ticked, combat over")
        -- a change asked in the fight waits for its end
        set("consoleShowTarget", false)
        fire("PLAYER_REGEN_DISABLED")
        inCombat = true
        probe.mouseInCombat = nil
        set("consoleShowMouse", true)
        m("mouse ticked in the fight")
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        m("mouse ticked in the fight, over")
        for _, k in ipairs(keys) do set(k, was[k]) end
        probe.IsProtected = nil
        probe:SetParent(UIParent)
        strip:SetParent(UIParent)
    end)()
    -- a secret health says nothing (only a client with secrets has them)
    if issecretvalue then
        health = 82
        UnitHealth, UnitHealthMax = secret, secret
        print("fade tick hurt, secret", "shows=" .. tostring(ns.ConsoleWanted()))
        -- guessed instead: hurt while the player's health keeps changing
        -- (regeneration), full once it has been quiet 3 seconds
        set("consoleFade", true)
        fire("UNIT_HEALTH", "target")
        print("fade guess, a target's health changed", "shows=" .. tostring(ns.ConsoleWanted()))
        fire("UNIT_HEALTH", "player")
        print("fade guess, own health changed", "shows=" .. tostring(ns.ConsoleWanted()))
        now = now + 2.9
        print("fade guess, 2.9s on", "shows=" .. tostring(ns.ConsoleWanted()))
        set("consoleShowHurt", false)
        print("fade guess, 2.9s on, unticked", "shows=" .. tostring(ns.ConsoleWanted()))
        set("consoleShowHurt", true)
        now = now + 0.2
        print("fade guess, 3.1s on (quiet: full)", "shows=" .. tostring(ns.ConsoleWanted()))
        -- and the console's alpha stays plain: a secret one would mark every
        -- frame under it (2026-11-15: Bar 7, the bars and the console's art
        -- all broke comparing their own alpha)
        set("consoleFade", true)
        run(0.3)
        print("fade secret health, idle", "console alpha plain=" .. tostring(not isSecret(con:GetAlpha())),
            "bar 7 plain=" .. tostring(not (ns.bar7Frame and isSecret(ns.bar7Frame:GetAlpha()))))
        health = 100
    end
    UnitHealth, UnitHealthMax = function() return health end, function() return 100 end

    -- what always wants it whole
    for _, case in ipairs({
        { "binding keys", function() ns.keybinding = true end, function() ns.keybinding = nil end },
        { "a spell on the pointer", function() cursor = "spell" end, function() cursor = nil end },
        { "Edit Mode", function() EventRegistry:TriggerEvent("EditMode.Enter") end,
            function() EventRegistry:TriggerEvent("EditMode.Exit") end },
        { "simulate party", function() set("simParty", true) end, function() set("simParty", false) end },
    }) do
        case[2]()
        run(0.1)
        local a = con:GetAlpha()
        case[3]()
        run(0.1)
        print("fade forced " .. case[1], string.format("alpha=%.2f after=%.2f", a, con:GetAlpha()))
    end
    set("consoleFadedAlpha", 0.3)
    say("faded opacity 30%")

    -- what keeps its own alpha
    local strips = {}
    for side, strip in pairs(ns.strips or {}) do
        table.insert(strips, tostring(side) .. "=" .. tostring(strip.ignoreParentAlpha))
    end
    table.sort(strips)
    print("fade own alpha", "strips " .. table.concat(strips, " "),
        "bezel=" .. tostring(ns.minimapBezel and ns.minimapBezel.ignoreParentAlpha),
        "minimap=" .. tostring(Minimap.ignoreParentAlpha),
        "corner=" .. tostring(ns.MinimapInCorner and ns.MinimapInCorner()))
    if ns.MinimapInCorner then
        hasTarget = true
        fire("PLAYER_TARGET_CHANGED")
        print("fade own alpha, minimap in the corner", "minimap=" .. tostring(Minimap.ignoreParentAlpha),
            "corner=" .. tostring(ns.MinimapInCorner()))
        hasTarget = false
        fire("PLAYER_TARGET_CHANGED")
    end
    for _, key in ipairs({ "consoleFade", "consoleAlpha", "consoleFadedAlpha", "consoleFadeIn", "consoleFadeOut" }) do
        set(key, ns.OptionBase(key))
    end
    say("back to the profile's")

    -- the overhead: it shows while it holds something, fading in and out
    local function over(tag)
        local decks = 0
        for _, r in ipairs(top.children or {}) do if r.shown then decks = decks + 1 end end
        print("fade overhead " .. tag, "shown=" .. tostring(top.shown), string.format("alpha=%.2f", top:GetAlpha()),
            "row=" .. #(ns.overheadRow or {}))
    end
    settleFades()
    over("empty")
    shapeshiftForms = 2
    fire("UPDATE_SHAPESHIFT_FORMS")
    over("stances, at once")
    run(0.1)
    over("stances, 0.1s of a 0.2s fade in")
    run(0.1)
    over("stances, 0.2s")
    shapeshiftForms = 0
    fire("UPDATE_SHAPESHIFT_FORMS")
    over("emptied, at once")
    run(0.1)
    over("emptied, 0.1s of a 0.2s fade out")
    shapeshiftForms = 2
    fire("UPDATE_SHAPESHIFT_FORMS")
    run(0.05)
    over("back before it went")
    run(0.15)
    over("back, settled")
    shapeshiftForms = 0
    fire("UPDATE_SHAPESHIFT_FORMS")
    run(0.25)
    over("emptied, gone")
    set("overheadAlpha", 0.4)
    set("overheadFadeOut", 0)
    shapeshiftForms = 2
    fire("UPDATE_SHAPESHIFT_FORMS")
    run(0.25)
    over("opacity 40%")
    shapeshiftForms = 0
    fire("UPDATE_SHAPESHIFT_FORMS")
    over("emptied, no fade out")
    -- back: from nothing, not from where it was when it went
    shapeshiftForms = 2
    fire("UPDATE_SHAPESHIFT_FORMS")
    over("back after going at once")
    run(0.25)
    shapeshiftForms = 0
    fire("UPDATE_SHAPESHIFT_FORMS")
    for _, key in ipairs({ "overheadAlpha", "overheadFadeIn", "overheadFadeOut" }) do
        set(key, ns.OptionBase(key))
    end

    -- Minimal OoC Mode (2026-11-15, the Reticule only): out of combat the
    -- console at its rest (0%), the player and target lifted out of its
    -- alpha at their own (20%), the overhead at its own (not the console's,
    -- the user's call, 2026-11-15); combat, and what
    -- is ticked, bring it back; it takes over from fading when idle; the
    -- lift waits for combat to end. On the Arena: no card, no effect
    local pl, tg = ns.units.player, ns.units.target
    local function mini(tag)
        print("fade minimal " .. tag, string.format("console=%.2f player=%.2f target=%.2f overhead=%.2f",
            con:GetAlpha(), pl:GetAlpha(), tg:GetAlpha(), top:GetAlpha()),
            "lifted=" .. tostring(pl.ignoreParentAlpha) .. "," .. tostring(tg.ignoreParentAlpha),
            "wanted=" .. tostring(ns.ConsoleWanted()))
    end
    local card = page.settings.consoleMinimal ~= nil
    print("fade minimal card", "built=" .. tostring(ns.consoleBuilt), "card=" .. tostring(card))
    local function mset(k, v) if card then set(k, v) else ns.SetOption(k, v) end end
    settleFades()
    mini("off")
    mset("consoleMinimal", true)
    mini("on, idle")
    if card then
        inCombat = true
        fire("PLAYER_REGEN_DISABLED")
        run(0.1)
        mini("combat, 0.1s of a 0.2s fade in")
        run(0.1)
        mini("combat, 0.2s")
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        run(0.3)
        mini("out of combat, 0.3s of a 0.6s fade out")
        run(0.3)
        mini("out of combat, 0.6s")
        hasTarget = true
        fire("PLAYER_TARGET_CHANGED")
        run(0.7)
        mini("a target, not ticked")
        set("consoleMinimalTarget", true)
        mini("a target, ticked")
        set("consoleMinimalTarget", false)
        hasTarget = false
        fire("PLAYER_TARGET_CHANGED")
        mouseOver = ns.actionBar
        run(0.3)
        mini("mouse over the bar")
        set("consoleMinimalMouse", false)
        mini("mouse over the bar, unticked")
        set("consoleMinimalMouse", true)
        mouseOver = false
        run(0.7)
        health = 82
        set("consoleMinimalHurt", true)
        mini("hurt, ticked")
        set("consoleMinimalHurt", false)
        mini("hurt, unticked")
        health = 100
        set("consoleMinimalUnits", 0.35)
        set("consoleMinimalRest", 0.1)
        mini("35% and 10%")
        -- while regenerating (2026-11-16): the faded parts at least its
        -- opacity (the console 10% up to 50%, the units 35% up to 50%);
        -- nothing refilling, as faded; rage drains, so never counts
        set("consoleMinimalRegen", 0.5)
        mini("regenerating 50%, mana not full")
        local power, powerType = UnitPower, UnitPowerType
        UnitPower = function() return 100 end
        run(0.7)
        mini("regenerating 50%, mana full")
        health = 82
        run(0.7)
        mini("regenerating 50%, hurt")
        -- Back when health is not full ticked too: hurt out of combat is
        -- regenerating, so at that opacity, not whole (2026-11-21); at 0%,
        -- whole as before; combat still whole
        set("consoleMinimalHurt", true)
        run(0.7)
        mini("regenerating 50%, hurt, back when hurt ticked")
        inCombat = true
        fire("PLAYER_REGEN_DISABLED")
        run(0.7)
        mini("regenerating 50%, hurt, ticked, in combat")
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        run(0.7)
        mini("regenerating 50%, hurt, ticked, after combat")
        set("consoleMinimalRegen", 0)
        run(0.7)
        mini("regenerating 0%, hurt, ticked")
        set("consoleMinimalRegen", 0.5)
        set("consoleMinimalHurt", false)
        run(0.7)
        health = 100
        UnitPower = function() return 40 end
        UnitPowerType = function() return 1 end
        run(0.7)
        mini("regenerating 50%, rage not full")
        UnitPower, UnitPowerType = power, powerType
        set("consoleMinimalRegen", 0)
        run(0.7)
        mini("regenerating 0%")
        -- at nothing, the pointer unticked: out of its way; the lifted
        -- player and target at their own opacity, judged on their own
        ;(function()
            local probe = CreateFrame("Button", nil, con)
            local function m(tag)
                run(0.7)
                print("fade minimal untouchable " .. tag, string.format("console=%.2f player=%.2f", con:GetAlpha(),
                    pl:GetAlpha()), "mouse=" .. tostring(probe:IsMouseEnabled()) .. "," .. tostring(pl:IsMouseEnabled()))
            end
            set("consoleMinimalRest", 0)
            m("rest 0, mouse ticked")
            set("consoleMinimalMouse", false)
            m("rest 0, mouse unticked")
            -- turned on with the rest at nothing: the console out of the
            -- pointer's way before the lift, the player given back after it
            set("consoleMinimal", false)
            run(0.7)
            set("consoleMinimal", true)
            m("turned on again, mouse unticked")
            set("consoleMinimalUnits", 0)
            m("units 0 too")
            -- off yet still holding (as seen in game, 2026-11-15): the next
            -- look gives them back
            ns.unitsTouch.want = false
            ns.db.consoleMinimalUnits = 0.35
            print("fade minimal untouchable off yet holding", "held=" .. ns.unitsTouch.held,
                "mouse=" .. tostring(pl:IsMouseEnabled()))
            run(0.1)
            print("fade minimal untouchable the next look", "held=" .. ns.unitsTouch.held,
                "mouse=" .. tostring(pl:IsMouseEnabled()))
            set("consoleMinimalUnits", 0)
            run(0.7)
            set("consoleMinimalMouse", true)
            m("mouse ticked again")
            probe:SetParent(UIParent)
        end)()
        set("consoleMinimalUnits", ns.OptionBase("consoleMinimalUnits"))
        set("consoleMinimalRest", ns.OptionBase("consoleMinimalRest"))
        -- fading when idle ticked too: with a target it would show; minimal's rule stands
        set("consoleFade", true)
        set("consoleFadedAlpha", 0.6)
        hasTarget = true
        fire("PLAYER_TARGET_CHANGED")
        run(0.7)
        mini("Fade when idle on, a target")
        hasTarget = false
        fire("PLAYER_TARGET_CHANGED")
        set("consoleFadedAlpha", ns.OptionBase("consoleFadedAlpha"))
        set("consoleFade", ns.OptionBase("consoleFade"))
        -- the overhead: with the rest, whole in combat
        shapeshiftForms = 2
        fire("UPDATE_SHAPESHIFT_FORMS")
        run(0.3)
        mini("overhead shown")
        inCombat = true
        fire("PLAYER_REGEN_DISABLED")
        run(0.3)
        mini("overhead shown, combat")
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        run(0.7)
        mini("overhead shown, combat over")
        shapeshiftForms = 0
        fire("UPDATE_SHAPESHIFT_FORMS")
        run(0.3)
        -- turned off in combat: the lift stays till combat ends
        inCombat = true
        fire("PLAYER_REGEN_DISABLED")
        run(0.3)
        set("consoleMinimal", false)
        run(0.3)
        mini("off in combat")
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        run(0.7)
        mini("off, combat over")
        -- and on in combat: lifted once it ends
        inCombat = true
        fire("PLAYER_REGEN_DISABLED")
        set("consoleMinimal", true)
        run(0.3)
        mini("on in combat")
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        run(0.7)
        mini("on, combat over")
    end
    mset("consoleMinimal", false)
    settleFades()
    mini("off again")

    -- the overhead's bottom row: its own visibility, on its icons and its
    -- deck; the decks above keep theirs, an icon off the row stays whole
    ;(function()
        shapeshiftForms, petBar = 3, true
        for i = 1, 10 do _G["PetActionButton" .. i].shown = true end
        local realExists = UnitExists
        UnitExists = function(u) return u == "focus" or realExists(u) end
        -- a shaman's totem bar on the row too
        local totemBar, totemShown = MultiCastActionBarFrame, MultiCastActionBarFrame.shown
        totemBar.shown = true
        ns.UpdateOverhead()
        local w = ns.overheadRowWatch
        local function step(sec)
            for _ = 1, math.floor(sec / 0.05 + 0.5) do
                if w.shown then w.scripts.OnUpdate(w, 0.05) end
            end
        end
        local function row(tag)
            local r = ns.overheadRow or {}
            local tray, others = nil, {}
            for _, d in ipairs(ns.overheadDecks) do
                if d.shown and d.kind == "tray" then tray = d end
                if d.shown and d.kind ~= "tray" then
                    table.insert(others, d.kind .. string.format("=%.2f", d.mid:GetAlpha()))
                end
            end
            local onRow, off, totem = {}, nil, nil
            for _, b in ipairs(r) do
                onRow[b] = true
                if not totem and b:GetName():find("^MultiCast") then totem = b end
            end
            for i = 1, 10 do
                local b = _G["StanceButton" .. i]
                if b and not onRow[b] and b.medaluiFrame then off = b end
            end
            print("fade row " .. tag, string.format("alpha=%.2f", ns.OverheadRowAlpha()), "icons=" .. #r,
                r[1] and string.format("first=%.2f last=%.2f", r[1]:GetAlpha(), r[#r]:GetAlpha()) or "first=none",
                tray and string.format("tray=%.2f,%.2f,%.2f,%.2f", tray.left:GetAlpha(), tray.right:GetAlpha(),
                    tray.mid:GetAlpha(), tray.channel:GetAlpha()) or "tray=none",
                "others=" .. table.concat(others, ","),
                "offRow=" .. (off and string.format("%.2f", off:GetAlpha()) or "none"),
                "totem=" .. (totem and string.format("%.2f", totem:GetAlpha()) or "none"),
                "wanted=" .. tostring(ns.OverheadRowWanted()),
                -- the pointer's: off at nothing on In combat (core.lua); the off-row's never
                "mouse=" .. tostring(r[1] and r[1]:IsMouseEnabled()) .. "," .. tostring(totem and totem:IsMouseEnabled())
                    .. ",offRow:" .. tostring(off and off:IsMouseEnabled()))
        end
        local V = ns.VISIBILITY
        inCombat, mouseOver, cursor = false, false, nil
        fire("PLAYER_REGEN_ENABLED")
        -- (2026-11-21) by default in combat or on mouseover, faded to 45%:
        -- out of combat and away from the pointer, seen and still clickable
        step(0.3)
        row("default, idle")
        print("fade row defaults", "vis=" .. tostring(ns.OptionBase("overheadRowVis")),
            "faded=" .. tostring(ns.OptionBase("overheadRowFaded")))
        -- the cases below from Always and 0%, set as a player would
        set("overheadRowVis", V.ALWAYS)
        set("overheadRowFaded", 0)
        step(0.3)
        row("always")
        set("overheadRowVis", V.COMBAT)
        row("in combat, idle")
        inCombat = true
        fire("PLAYER_REGEN_DISABLED")
        step(0.1)
        row("combat, 0.1s of 0.25s")
        step(0.2)
        row("combat, 0.3s")
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        step(0.3)
        row("combat over, 0.3s")
        -- faded to a fifth: still seen, so still the pointer's
        set("overheadRowFaded", 0.2)
        row("in combat, faded 20%")
        set("overheadRowFaded", 0)
        set("overheadRowVis", V.MOUSEOVER)
        step(0.3)
        row("on mouseover, idle")
        set("overheadRowVis", V.COMBAT)
        step(0.3)
        -- a stance gone from the row while it is out of the pointer's way: its own again
        ;(function()
            local s3, forms = StanceButton3, GetNumShapeshiftForms
            GetNumShapeshiftForms = function() return 2 end
            ns.UpdateOverhead()
            step(0.3)
            print("fade row a stance gone, faded", "row=" .. #(ns.overheadRow or {}),
                "gone=" .. tostring(s3 and s3:IsMouseEnabled()))
            GetNumShapeshiftForms = forms
            ns.UpdateOverhead()
            step(0.3)
            print("fade row the stance back", "row=" .. #(ns.overheadRow or {}), "back=" .. tostring(s3 and s3:IsMouseEnabled()))
        end)()
        -- a spell on the cursor, the totem choices open: whole
        cursor = { "spell", 1 }
        step(0.3)
        row("spell on the cursor")
        cursor = nil
        step(0.3)
        local flyout = MultiCastFlyoutFrame
        if flyout then
            local was, wasParent = flyout.shown, flyout.parent
            flyout.shown, flyout.parent = true, MultiCastActionButton1
            print("fade row totem choices open", "wanted=" .. tostring(ns.OverheadRowWanted()))
            flyout.shown, flyout.parent = was, wasParent
        end
        -- on mouseover: the pointer over an icon, over the tray between them,
        -- elsewhere on the overhead
        set("overheadRowVis", V.MOUSEOVER)
        mouseOver = ns.overheadRow[2]
        print("fade row over an icon", "wanted=" .. tostring(ns.OverheadRowWanted()))
        mouseOver = ns.overheadRowArea
        print("fade row over the tray", "wanted=" .. tostring(ns.OverheadRowWanted()))
        mouseOver = ns.overheadDecks[1].mid.parent
        print("fade row over the plate", "wanted=" .. tostring(ns.OverheadRowWanted()))
        mouseOver = false
        inCombat = true
        fire("PLAYER_REGEN_DISABLED")
        print("fade row mouseover in combat", "wanted=" .. tostring(ns.OverheadRowWanted()))
        set("overheadRowVis", V.COMBAT_OR_MOUSEOVER)
        print("fade row combat or mouseover in combat", "wanted=" .. tostring(ns.OverheadRowWanted()))
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        mouseOver = ns.overheadRowArea
        print("fade row combat or mouseover over", "wanted=" .. tostring(ns.OverheadRowWanted()))
        mouseOver = false
        set("overheadRowFaded", 0.3)
        row("faded at 30%")
        set("overheadRowFadeTime", 0)
        mouseOver = ns.overheadRow[1]
        step(0.05)
        row("fade time 0, over")
        mouseOver = false
        -- a relayout keeps the faded alpha on the row
        step(0.05)
        ns.UpdateOverhead()
        row("relaid")
        -- in combat the focus goes: only the plates are placed again, the
        -- tray moves up a slot and keeps its alpha; the unit's slot is whole
        -- (the lockdown alone, not the event: the row stays not wanted)
        local unitSlot
        for i, d in ipairs(ns.overheadDecks) do if d.kind == "unit" and d.shown then unitSlot = i end end
        inCombat = true
        UnitExists = realExists
        watchTick()
        ns.UpdateOverhead()
        local d1 = ns.overheadDecks[unitSlot]
        print("fade row combat plates", "slot" .. unitSlot .. "=" .. tostring(d1.kind),
            string.format("alpha=%.2f", d1.mid:GetAlpha()), "shown=" .. tostring(d1.shown))
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        UnitExists = function(u) return u == "focus" or realExists(u) end
        watchTick()
        ns.UpdateOverhead()
        row("combat plates, after")
        for _, k in ipairs({ "overheadRowVis", "overheadRowFaded", "overheadRowFadeTime" }) do
            set(k, ns.OptionBase(k))
        end
        step(0.3)
        row("back to defaults")
        set("overheadRowVis", V.ALWAYS)
        step(0.3)
        row("back to always")
        -- on Always, at whole, the watch sleeps
        step(0.05)
        print("fade row asleep on always", "watch=" .. tostring(w.shown))
        UnitExists = realExists
        totemBar.shown = totemShown
        ns.UpdateOverhead()
    end)()

    UnitHealth, UnitHealthMax = realHealth, realMax
    grouped = wasGrouped
    print("fade window stale=" .. optionsStale())
end
return true
