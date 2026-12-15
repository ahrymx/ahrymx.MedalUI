-- tools/harness/skills.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local args, events, ns = H.args, H.events, H.ns
if args[2] == "skills" then
    C_Spell.PickupSpell = function(id) if known[id] then cursor = { "spell", id } end end
    local S = page.settings
    local function bars()
        local o = {}
        for slot = 1, 180 do
            local a = actionSlots[slot]
            if a then table.insert(o, slot .. "=" .. a[1]:sub(1, 1) .. ":" .. tostring(a[2])) end
        end
        return table.concat(o, " ")
    end
    local function saved(profile, spec)
        local t = MedalUICharDB.layouts[profile] and MedalUICharDB.layouts[profile][spec or "1"]
        if not t then return "none" end
        local o = {}
        for slot = 1, 180 do
            if t[slot] then table.insert(o, slot .. "=" .. t[slot][1]:sub(1, 1) .. ":" .. tostring(t[slot][2])) end
        end
        return table.concat(o, " ")
    end
    -- the switch asks for its reload (in combat, once combat ends)
    local reloads, asked = 0, {}
    function ReloadUI() reloads = reloads + 1 end
    function StaticPopup_Show(which) table.insert(asked, which) end
    local function state(tag)
        print("skills " .. tag, "profile=" .. ns.db.consoleProfile, "cursor=" .. tostring(cursor),
            "reloads=" .. reloads, "asked=" .. #asked .. (asked[1] and " " .. asked[#asked] or ""))
        print("  bars", bars())
        print("  saved arena", saved("arena"), "reticule", saved("reticule"))
        local keys = {}
        for k, c in pairs(bindings) do
            table.insert(keys, k .. "=" .. c:gsub("ACTIONBUTTON", "A"):gsub("MULTIACTIONBAR(%d)BUTTON", "M%1-"))
        end
        table.sort(keys)
        print("  keys", table.concat(keys, " "), "saves=" .. #bindingSaves)
    end
    local function keySets(db)
        local o = {}
        for profile, set in pairs(db.keys or {}) do
            local n = 0
            for _ in pairs(set) do n = n + 1 end
            table.insert(o, profile .. ":" .. n .. (set.ACTIONBUTTON1 and ("(A1=" .. table.concat(set.ACTIONBUTTON1, ",")
                .. ")") or ""))
        end
        table.sort(o)
        return table.concat(o, " ")
    end
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    -- the medallion's bars: two spells, a macro, an item, and a skyriding slot
    actionSlots = { [1] = { "spell", 133 }, [2] = { "spell", 116 }, [3] = { "macro", "Heal" },
        [4] = { "item", 6948 }, [121] = { "spell", 372608 }, [181] = { "spell", 999 } }
    state("login")
    S.consoleProfile:Set("reticule")
    state("first switch: the bars as they are")
    -- reticule's own keys: Q too on button 1, 2 off, 3 to bar 2, 4 to the map
    -- (no action button: shared by both profiles)
    SetBinding("Q", "ACTIONBUTTON1")
    SetBinding("2")
    SetBinding("3", "MULTIACTIONBAR1BUTTON1")
    SetBinding("4", "TOGGLEWORLDMAP")
    actionSlots[1], actionSlots[3], actionSlots[4] = { "spell", 2136 }, nil, { "spell", 116 }
    actionSlots[12] = { "macro", "Focus" }
    actionSlots[100] = { "item", 6948 }
    state("reticule's own bars")
    S.consoleProfile:Set("arena")
    state("back to arena")
    S.consoleProfile:Set("reticule")
    state("reticule again")
    inCombat = true
    S.consoleProfile:Set("arena")
    state("arena in combat: waits")
    S.consoleProfile:Set("reticule")
    S.consoleProfile:Set("arena")
    fire("PLAYER_LOGOUT")
    state("logout with two more waiting")
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    state("combat over")
    StaticPopupDialogs.MEDALUI_PROFILE_RELOAD.OnAccept()
    print("  reload asked, accepted", "reloads=" .. reloads)
    -- a later switch in combat asks again
    inCombat = true
    S.consoleProfile:Set("reticule")
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    S.consoleProfile:Set("arena")
    print("  combat again", "asked=" .. #asked, "reloads=" .. reloads)
    inBags[6948], macros[1] = nil, "Renamed"
    S.consoleProfile:Set("reticule")
    S.consoleProfile:Set("arena")
    state("hearthstone gone, Heal renamed: kept for arena")
    actionSlots[4] = { "spell", 122 }
    S.consoleProfile:Set("reticule")
    state("slot 4 used on arena: the hearthstone gone from it")
    StaticPopupDialogs.MEDALUI_RESET_PROFILE.OnAccept()
    state("reticule reset: the bars stay")
    fire("PLAYER_LOGOUT")
    state("logout")
    GetSpecialization = function() return 2 end
    S.consoleProfile:Set("arena")
    state("other spec: its first switch")
    print("  saved on spec 2", "reticule", saved("reticule", "2"), "arena", saved("arena", "2"))
    print("  key sets", "character", keySets(MedalUICharDB), "account", keySets(MedalUIDB))
    -- account bindings: kept account-wide, and put back at login, where
    -- another character left the other profile's
    bindingSet = 1
    S.consoleProfile:Set("reticule")
    state("account bindings: the first switch keeps the keys")
    SetBinding("E", "ACTIONBUTTON1")
    S.consoleProfile:Set("arena")
    print("  key sets", "character", keySets(MedalUICharDB), "account", keySets(MedalUIDB))
    MedalUIDB.keys.arena.ACTIONBUTTON2 = { "Z" }   -- another character's arena
    fire("PLAYER_LOGIN")
    state("login: the account's arena keys")
end
return true
