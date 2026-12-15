-- tools/harness/profiles.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local args, events, ns, pass = H.args, H.events, H.ns, H.pass
if pass.profiles then
    local S = page.settings
    -- the group frames' keys renamed, the console's party gone: read before
    -- the resets below clear the profiles
    local function groupKeys(tag)
        local g, o = MedalUIDB.global, {}
        for _, k in ipairs({ "partyRange", "partyGlow", "bossMine", "partyPoint" }) do
            table.insert(o, k .. "=" .. (type(g[k]) == "table" and table.concat(g[k], ",") or tostring(g[k])))
        end
        table.insert(o, "editParty=" .. tostring(type(g.editParty) == "table" and g.editParty.cell.w))
        local old = {}
        local stores = { db = MedalUIDB, global = MedalUIDB.global }
        for name, t in pairs(MedalUIDB.profiles or {}) do stores[name] = t end
        for name, t in pairs(stores) do
            for k in pairs(t) do
                if k:match("Widget") and k ~= "widgetsShared" or k == "partyLayout" or k == "partyPets"
                    or name ~= "global" and name ~= "db" and (k == "partyRange" or k == "editParty") then
                    table.insert(old, name .. "." .. k)
                end
            end
        end
        table.sort(old)
        print("profiles group keys " .. tag, table.concat(o, " "), "once=" .. tostring(MedalUIDB.groupKeys),
            "old=" .. (#old == 0 and "none" or table.concat(old, ",")), "db.partyRange=" .. tostring(ns.db.partyRange))
    end
    if args[3] == "saved" then groupKeys("migrated") end
    -- (2026-12-01) the minimap in its corner, always; the switching's
    -- options gone from the profiles, once
    local kept = {}
    for name, prof in pairs(MedalUIDB.profiles or {}) do
        for _, k in ipairs({ "minimapAuto", "minimapStart" }) do
            if type(prof) == "table" and prof[k] ~= nil then kept[#kept + 1] = name .. "." .. k end
        end
    end
    print("profiles minimap", "profile=" .. ns.db.consoleProfile,
        "corner=" .. tostring(ns.MinimapInCorner and ns.MinimapInCorner()),
        "switching kept=" .. (#kept > 0 and table.concat(kept, ",") or "none"), "once=" .. tostring(MedalUIDB.minimapFixed))
    local heard = {}
    for _, key in ipairs({ "rows", "bareIcons", "drawer", "lootMoney", "sideTab", "bagsPoint", "bagsColumns" }) do
        ns.OnSetting(key, function(v) table.insert(heard, key .. "=" .. tostring(v)) end)
    end
    local function list(t)
        local o = {}
        for k, v in pairs(t) do
            table.insert(o, k .. "=" .. (type(v) == "table" and table.concat(v, ",") or tostring(v)))
        end
        table.sort(o)
        return table.concat(o, " ")
    end
    local function state(tag)
        print("profiles " .. tag, "profile=" .. ns.db.consoleProfile, "rows=" .. tostring(ns.db.rows),
            "bare=" .. tostring(ns.db.bareIcons), "drawer=" .. tostring(ns.db.drawer),
            "lootMoney=" .. tostring(ns.db.lootMoney), "sideTab=" .. tostring(ns.db.sideTab),
            "rowsDefault=" .. tostring(S.rows:Default()), "page.rows=" .. tostring(S.rows:Get()))
        print("  arena", list(MedalUIDB.profiles.arena))
        print("  reticule", list(MedalUIDB.profiles.reticule))
        print("  global", list(MedalUIDB.global))
        print("  top", "rows=" .. tostring(rawget(MedalUIDB, "rows")), "bareIcons=" .. tostring(rawget(MedalUIDB,
            "bareIcons")), "retired=" .. tostring(MedalUIDB.retired))
        -- (heard in the order pairs() meets the keys: sorted, as no order is promised)
        local sorted = { unpack(heard) }
        table.sort(sorted)
        print("  window stale", optionsStale(), "heard", table.concat(sorted, " "))
        heard = {}
    end
    state("migrated")
    S.rows:Set(2)
    S.lootMoney:Set(false)
    state("rows 2 and no loot money on the page")
    S.consoleProfile:Set("arena")
    state("switched to arena")
    -- the window still describes the console built, until the reload
    print("options after a switch", "profile=" .. ns.db.consoleProfile, "built=" .. tostring(ns.consoleBuilt))
    ns.SetOption("drawer", 2)
    ns.db.sideTab = "auras"
    -- the overhead's are shared: set on arena, kept through switches and resets
    ns.SetOption("topToT", false)
    state("own controls on arena")
    S.consoleProfile:Set("reticule")
    state("back to reticule")
    S.rows:Set(3)
    state("rows 3 = the profile's")
    StaticPopupDialogs.MEDALUI_RESET_PROFILE.OnAccept()
    state("reticule reset")
    S.consoleProfile:Set("arena")
    state("arena again")
    ns.ResetProfile()
    state("arena reset")
    print("profiles overhead after the resets", "topToT=" .. tostring(ns.db.topToT),
        "overheadAlpha=" .. tostring(ns.db.overheadAlpha), "detachPet=" .. tostring(ns.db.detachPet),
        "shared once=" .. tostring(MedalUIDB.overheadShared))
    -- the overhead's boss options, gone with its boss deck: from every store
    local left = {}
    local stores = { db = MedalUIDB, global = MedalUIDB.global }
    for name, t in pairs(MedalUIDB.profiles or {}) do stores[name] = t end
    for name, t in pairs(stores) do
        for _, k in ipairs({ "bossFrames", "bossMine", "topBoss" }) do
            -- (bossMine is the Boss frames' own now, kept in the global store)
            if t[k] ~= nil and not (name == "global" and k == "bossMine") then table.insert(left, name .. "." .. k .. "=" .. tostring(t[k])) end
        end
    end
    table.sort(left)
    print("profiles boss options left", #left == 0 and "none" or table.concat(left, " "))
    if args[3] == "saved" then
        -- the widgets' options came from the profile in use once (see
        -- "migrated"): with the raid's back to the default (so not saved),
        -- the raid's stays the default at the next login
        print("  widgets shared", "once=" .. tostring(rawget(MedalUIDB, "widgetsShared")),
            "profile=" .. MedalUIDB.consoleProfile)
        MedalUIDB.global.raidRange = nil
        for _, f in ipairs(events.ADDON_LOADED or {}) do f.scripts.OnEvent(f, "ADDON_LOADED", "MedalUI") end
        print("  widgets shared, next login", "raid=" .. tostring(MedalUIDB.global.raidRange))
        groupKeys("next login")
    end
    -- the profiles' names and ids: Reticule the default, first; Arena the
    -- medallion. Each login below is ADDON_LOADED again, on saved data of
    -- its own.
    local names = {}
    for _, p in ipairs(ns.PROFILE_NAMES) do table.insert(names, p[1] .. "=" .. p[2]) end
    print("profiles names", table.concat(names, "; "))
    local applied = 0
    local apply = ns.ApplyLightProfile
    ns.ApplyLightProfile = function(...)
        applied = applied + 1
        return apply(...)
    end
    local function login(db, char)
        MedalUIDB, MedalUICharDB, applied = db, char, 0
        for _, f in ipairs(events.ADDON_LOADED or {}) do f.scripts.OnEvent(f, "ADDON_LOADED", "MedalUI") end
    end
    local function ids(t)
        if type(t) ~= "table" then return "-" end
        local o = {}
        for k, v in pairs(t) do
            local n = 0
            if type(v) == "table" then for _ in pairs(v) do n = n + 1 end end
            table.insert(o, k .. ":" .. n)
        end
        table.sort(o)
        return table.concat(o, ",")
    end
    -- a new install: the Reticule, and its console built
    login(nil, nil)
    print("profiles fresh", "saved=" .. tostring(MedalUIDB.consoleProfile), "profile=" .. ns.db.consoleProfile,
        "rows=" .. tostring(ns.db.rows), "built=" .. applied)
    -- an install that never chose: the medallion it was on, now Arena
    login({ global = {}, profiles = { default = { rows = 2 } } }, {})
    print("profiles upgrade", "saved=" .. tostring(MedalUIDB.consoleProfile), "profile=" .. ns.db.consoleProfile,
        "rows=" .. tostring(ns.db.rows), "built=" .. applied)
    -- Arena set aside: an install on it moved to the Reticule, its choice
    -- dimmed and refused; each character's bars at its first login after
    -- (Arena's kept under Arena, the Reticule's back), said once
    MedalUI_ArenaOpen = false
    login({ consoleProfile = "arena", global = {}, profiles = { arena = { rows = 2 }, reticule = { rows = 1 } } },
        { layouts = { reticule = { ["1"] = { [1] = { "spell", 133 } } } } })
    -- (the option's choice is dimmed by wip, set at load from the same
    -- test: open here, so the passes may pick it)
    local wip = {}
    for _, p in ipairs(ns.PROFILE_NAMES) do
        if not ns.ProfileOpen(p[1]) then table.insert(wip, p[1] .. (p.wip and ":dim" or ":lit at load")) end
    end
    print("profiles arena set aside", "saved=" .. tostring(MedalUIDB.consoleProfile), "profile=" .. ns.db.consoleProfile,
        "rows=" .. tostring(ns.db.rows), "left=" .. tostring(MedalUIDB.arenaLeft), "built=" .. applied,
        "wip=" .. table.concat(wip, ","))
    ns.SetOption("consoleProfile", "arena")
    print("profiles arena refused", "profile=" .. ns.db.consoleProfile, "saved=" .. tostring(MedalUIDB.consoleProfile))
    local said, switched, switch = {}, {}, ns.SwitchSkills
    local print_ = print
    ns.SwitchSkills = function(from, to) table.insert(switched, from .. ">" .. to) end
    print = function(...)
        local line = table.concat({ ... }, " ")
        if line:find("set aside", 1, true) then table.insert(said, "said") else print_(...) end
    end
    for _ = 1, 2 do
        for _, f in ipairs(events.PLAYER_LOGIN or {}) do f.scripts.OnEvent(f, "PLAYER_LOGIN") end
    end
    print = print_
    ns.SwitchSkills = switch
    print("profiles arena bars", "switched=" .. table.concat(switched, ","), "said=" .. #said,
        "char left=" .. tostring(MedalUICharDB.arenaLeft))
    MedalUI_ArenaOpen = true
    -- the old ids, wherever they key something; one already under its new
    -- id wins; a second login changes nothing
    local function idState(tag)
        print("profiles ids " .. tag, "chosen=" .. tostring(MedalUIDB.consoleProfile),
            "profiles=" .. ids(MedalUIDB.profiles), "account keys=" .. ids(MedalUIDB.keys),
            "layouts=" .. ids(MedalUICharDB.layouts), "character keys=" .. ids(MedalUICharDB.keys),
            "rows=" .. tostring(ns.db.rows), "drawer=" .. tostring(MedalUIDB.profiles.arena.drawer),
            "A1=" .. tostring(MedalUICharDB.keys.reticule and MedalUICharDB.keys.reticule.ACTIONBUTTON1
                and MedalUICharDB.keys.reticule.ACTIONBUTTON1[1]),
            "slot1=" .. tostring(MedalUICharDB.layouts.arena["1"][1][2]), "built=" .. applied)
    end
    login({ consoleProfile = "light", global = {},
        profiles = { default = { drawer = 2 }, light = { rows = 1 }, reticule = { rows = 2 } },
        keys = { default = { ACTIONBUTTON1 = { "1" } }, light = { ACTIONBUTTON1 = { "Q" } } } },
        { layouts = { default = { ["1"] = { [1] = { "spell", 133 } } }, light = { ["1"] = {} } },
            keys = { light = { ACTIONBUTTON1 = { "Q" }, ACTIONBUTTON2 = { "E" } } } })
    idState("renamed")
    login(MedalUIDB, MedalUICharDB)
    idState("again")
    -- (2026-12-07, the user's: "Make the cast bars section of Console apply
    -- to all profiles, with a opt-in over-ride checkbox") the profile in
    -- use's Cast Bars choices become every profile's, once; another follows
    -- them, keeps its own when it opts in (its old ones back, or the shared
    -- ones where it has none), and the parts hear each move
    do
        local heard = {}
        ns.OnSetting("barLowRow", function(v) heard[#heard + 1] = tostring(v) end)
        local function cast(tag)
            print("profiles cast " .. tag, "profile=" .. ns.db.consoleProfile, "own=" .. tostring(ns.db.castOwn),
                "row=" .. tostring(ns.db.barLowRow), "xpCast=" .. tostring(ns.db.xpCast),
                "shared row=" .. tostring(MedalUIDB.global.barLowRow),
                "arena's=" .. tostring(MedalUIDB.profiles.arena.barLowRow), "heard=" .. table.concat(heard, ","))
            heard = {}
        end
        login({ consoleProfile = "reticule", global = {}, profiles = { reticule = { barLowRow = "mana", xpCast = true },
            arena = { barLowRow = "swing" } } }, {})
        cast("moved")
        ns.SetOption("consoleProfile", "arena")
        cast("arena, following")
        ns.SetOption("castOwn", true)
        cast("arena, its own: its old ones back")
        ns.SetOption("barLowRow", "resource")
        cast("arena, its own changed")
        ns.SetOption("consoleProfile", "reticule")
        cast("reticule, the shared kept")
        ns.SetOption("consoleProfile", "arena")
        ns.SetOption("castOwn", false)
        cast("arena, following again")
        ns.SetOption("castOwn", true)
        cast("arena, its own again")
        login({ consoleProfile = "reticule", global = {}, castShared = true,
            profiles = { reticule = {}, arena = {} } }, {})
        ns.SetOption("barLowRow", "mana")
        ns.SetOption("consoleProfile", "arena")
        ns.SetOption("castOwn", true)
        cast("arena with none: starts from the shared")
        ns.SetOption("barLowRow", "swing")
        ns.SetOption("castOwn", false)
        cast("arena off again: the shared")
        login(MedalUIDB, MedalUICharDB)
        cast("again: no second move")
    end
    -- the setup wizard (options/setup.lua): owed at the first login of a
    -- character new to MedalUI (no saved table of its own), not an old
    -- one's, nor at a zone change; walked as a player would, its cards and
    -- buttons clicked; Finish writes the console first, so what is kept per
    -- profile lands in the one chosen
    do
        local after, popup, slash = C_Timer and C_Timer.After, StaticPopup_Show, SlashCmdList.MEDALUI
        C_Timer = C_Timer or {}
        C_Timer.After = function(_, fn) fn() end
        local asked = 0
        StaticPopup_Show = function(which) if which == "MEDALUI_PROFILE_RELOAD" then asked = asked + 1 end end
        local function enter(...)
            for _, f in ipairs(events.PLAYER_ENTERING_WORLD or {}) do
                f.scripts.OnEvent(f, "PLAYER_ENTERING_WORLD", ...)
            end
        end
        local function click(b) b.scripts.OnClick(b) end
        local function newChar(profile)
            login({ consoleProfile = profile, global = {}, profiles = {} }, nil)
            asked = 0
        end
        local frame, views = nil, nil
        local function shown() return tostring(ns.SetupShown()) end
        local function close()
            frame = ns.SetupFrame()
            if frame and frame:IsShown() then frame:Hide() end
        end
        close()
        newChar("reticule")
        enter(false, false)
        print("setup zone change", "shown=" .. shown(), "owed=" .. tostring(ns.SetupOwed()))
        enter(true, false)
        frame, views = ns.SetupFrame()
        print("setup new character", "shown=" .. shown(), "owed=" .. tostring(ns.SetupOwed()),
            "escape=" .. tostring(table.concat(UISpecialFrames, ","):find("MedalUISetup") ~= nil))
        close()
        login(MedalUIDB, { layouts = {} })
        enter(true, false)
        print("setup old character", "shown=" .. shown(), "owed=" .. tostring(ns.SetupOwed()),
            "marked=" .. tostring(MedalUICharDB.setup))
        -- Arena: the reload asked once, every per-profile
        -- answer on Arena's, none on the Reticule's; no console Minimal
        newChar("reticule")
        enter(true, false)
        frame, views = ns.SetupFrame()
        local cards = {}
        for _, c in ipairs(views[1].cards) do table.insert(cards, c.id .. (c.on and "*" or "")) end
        click(views[1].cards[2])
        click(frame.next)
        local rows = {}
        for _, c in ipairs(views[2].checks) do
            if c:IsShown() then table.insert(rows, c.key .. (c.spec.get() and ":on" or ":off")) end
        end
        click(frame.next)
        local a, r = MedalUIDB.profiles.arena, MedalUIDB.profiles.reticule
        print("setup arena", "cards=" .. table.concat(cards, ","), "rows=" .. table.concat(rows, ","),
            "shown=" .. shown(), "profile=" .. ns.db.consoleProfile,
            "reloads=" .. asked, "arena consoleMinimal=" .. tostring(a.consoleMinimal),
            "arena group=" .. tostring(a.groupMinimal), "arena cdm=" .. tostring(a.cdmMinimal),
            "reticule group=" .. tostring(r.groupMinimal), "chat=" .. tostring(MedalUIDB.global.chatImmersion),
            "side=" .. tostring(MedalUIDB.global.sideImmersion), "done=" .. tostring(MedalUICharDB.setup))
        -- the Reticule kept, every box ticked but the chat's: no reload; its
        -- console's Minimal on; the chat's left off (its default, not saved)
        newChar("reticule")
        ns.OpenSetup()
        click(frame.next)
        local box
        for _, c in ipairs(views[2].checks) do if c.key == "chatImmersion" then box = c end end
        click(box)
        click(frame.back)
        click(frame.next)
        local chatAfterBack = tostring(box.spec.get())
        click(frame.next)
        r = MedalUIDB.profiles.reticule
        print("setup reticule kept", "reloads=" .. asked, "consoleMinimal=" .. tostring(r.consoleMinimal),
            "group=" .. tostring(r.groupMinimal), "cdm=" .. tostring(r.cdmMinimal),
            "chat=" .. tostring(MedalUIDB.global.chatImmersion), "chat after back=" .. chatAfterBack,
            "side=" .. tostring(MedalUIDB.global.sideImmersion))
        -- Skip, and the cross: nothing written but that it was gone through
        newChar("reticule")
        ns.OpenSetup()
        click(frame.next)
        click(frame.skip)
        print("setup skipped", "shown=" .. shown(), "done=" .. tostring(MedalUICharDB.setup),
            "owed=" .. tostring(ns.SetupOwed()), "consoleMinimal=" .. tostring(MedalUIDB.profiles.reticule.consoleMinimal),
            "chat=" .. tostring(MedalUIDB.global.chatImmersion))
        newChar("reticule")
        ns.OpenSetup()
        click(frame.closeX)
        print("setup crossed", "shown=" .. shown(), "done=" .. tostring(MedalUICharDB.setup),
            "group=" .. tostring(MedalUIDB.profiles.reticule.groupMinimal))
        -- again: /mdlui setup, and Console > General's button, on step 1
        slash("setup")
        print("setup slash", "shown=" .. shown())
        close()
        local button
        local function find(t, seen)
            if type(t) ~= "table" or seen[t] then return end
            seen[t] = true
            if t.kind == "button" and t.label == "Run setup again" then button = t end
            for _, v in pairs(t) do find(v, seen) end
        end
        find(ns.OptionPages(), {})
        if button then button.click() end
        print("setup button", "found=" .. tostring(button ~= nil), "shown=" .. shown())
        close()
        C_Timer.After, StaticPopup_Show = after, popup
    end
    ns.ApplyLightProfile = apply
end
return true
