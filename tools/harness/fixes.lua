-- tools/harness/fixes.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local events, ns, pass = H.events, H.ns, H.pass
if pass.fixes then (function()
    local F = fixesWorld
    StaticPopup_Show = function(which, a, b)
        table.insert(F.shown, which .. " [" .. tostring(a) .. "] " .. tostring(b):gsub("\n", " / "))
    end
    ReloadUI = function() F.reloads = F.reloads + 1 end
    local function anchor(a)
        if not a then return "-" end
        return a.point .. ">" .. a.relativeTo .. ":" .. a.relativePoint .. " " .. a.offsetX .. "," .. a.offsetY
    end
    local function state(tag)
        print("fixes " .. tag, "timers=" .. #F.timers, "shown=" .. #F.shown, "saves=" .. F.saves,
            "reloads=" .. F.reloads)
        for _, line in ipairs(F.shown) do print("  dialog", line) end
        F.shown = {}
    end
    local function layouts()
        for _, l in ipairs(F.store.layouts) do
            for _, sys in ipairs(l.systems) do
                print("  layout " .. l.layoutName, sys.system .. "/" .. sys.systemIndex, anchor(sys.anchorInfo),
                    "2=" .. anchor(sys.anchorInfo2), "default=" .. tostring(sys.isInDefaultPosition))
            end
        end
    end
    local function regen()
        for _, f in ipairs(events.PLAYER_REGEN_ENABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_ENABLED") end
    end
    -- the login: the check waits for the game to finish loading
    local waiting = 0
    for _, t in ipairs(F.timers) do if t[2] == ns.CheckIssues then waiting = waiting + 1; print("fixes wait", t[1]) end end
    print("fixes login", "checks waiting=" .. waiting, "shown=" .. #F.shown)
    -- a second entering (a portal, a reload of the zone) queues nothing more
    for _, f in ipairs(events.PLAYER_ENTERING_WORLD or {}) do f.scripts.OnEvent(f, "PLAYER_ENTERING_WORLD") end
    local again = 0
    for _, t in ipairs(F.timers) do if t[2] == ns.CheckIssues then again = again + 1 end end
    print("fixes entering again", "checks waiting=" .. again)
    ns.CheckIssues()
    state("first login")
    print("  offered", tostring(MedalUIDB.issuesOffered and MedalUIDB.issuesOffered.editModeConsoleAnchor))
    ns.CheckIssues()
    state("later login, still there")
    SlashCmdList.MEDALUI("fix-issues")
    state("/mui fix-issues")
    SlashCmdList.MEDALUI("  FIX  ")
    state("/mui fix")
    inCombat = true
    SlashCmdList.MEDALUI("fix-issues")
    state("/mui fix-issues in combat")
    inCombat = false
    regen()
    state("combat over")
    -- the dialog's buttons
    local d = StaticPopupDialogs.MEDALUI_FIX_ISSUES
    print("fixes dialog", d.button1, d.button2, "timeout=" .. d.timeout, "dead=" .. tostring(d.whileDead))
    F.failSave = true
    d.OnAccept()
    state("fix, the save refused")
    layouts()
    F.failSave = nil
    d.OnAccept()
    state("fix")
    layouts()
    SlashCmdList.MEDALUI("fix-issues")
    state("/mui fix-issues, fixed")
    ns.CheckIssues()
    state("login, fixed")
    -- a client with no Edit Mode
    C_EditMode = nil
    SlashCmdList.MEDALUI("fix-issues")
    ns.CheckIssues()
    state("no Edit Mode")

    -- (2026-11-21) Medalluin, the old name, installed beside it: told while
    -- it is on, its dialog offered once; the fix turns it off and reloads
    local A, me = C_AddOns, UnitName("player")
    local old = { exists = false, state = 0, loaded = false }
    local disables = {}
    local function addons(legacy)
        C_AddOns = legacy and {} or setmetatable({
            DoesAddOnExist = function(n) return n == "Medalluin" and old.exists end,
            GetAddOnEnableState = function(n, who)
                return n == "Medalluin" and who == me and old.state or 0
            end,
            IsAddOnLoaded = function(n) return n == "Medalluin" and old.loaded end,
            DisableAddOn = function(n, who)
                table.insert(disables, n .. "@" .. tostring(who))
                if n == "Medalluin" then old.state, old.loaded = 0, old.loaded end
            end,
        }, { __index = A })
    end
    local function medalluin(tag)
        print("fixes medalluin " .. tag, "offered=" .. tostring(MedalUIDB.issuesOffered
            and MedalUIDB.issuesOffered.medalluinBeside), "disabled=" .. table.concat(disables, ","))
        state(tag)
        disables = {}
    end
    addons()
    -- (an enable state left for a folder that is gone)
    old.state = 2
    ns.CheckIssues()
    medalluin("not installed")
    old.exists, old.state, old.loaded = true, 2, true
    ns.CheckIssues()
    medalluin("installed and running")
    ns.CheckIssues()
    medalluin("a later login")
    d.OnAccept()
    -- the reload: it is off and no longer loads
    old.loaded = false
    medalluin("fixed")
    ns.CheckIssues()
    medalluin("after the reload")
    -- on, though not loaded this session (ticked in the addon list)
    old.state = 1
    ns.CheckIssues()
    medalluin("ticked on again")
    -- turned off in the addon list, still running until the reload
    old.state, old.loaded = 0, true
    ns.CheckIssues()
    medalluin("off, still running")
    old.loaded = false
    ns.CheckIssues()
    medalluin("off, after the reload")
    -- a client with only the older globals: GetAddOnEnableState takes the
    -- character first
    old.state = 2
    addons(true)
    local g = { GetAddOnInfo, GetAddOnEnableState, IsAddOnLoaded, DisableAddOn }
    GetAddOnInfo = function(n)
        if n == "Medalluin" and old.exists then return n, n, "", false, "DISABLED" end
        return n, nil, nil, false, "MISSING"     -- (a name the client does not know: given back)
    end
    GetAddOnEnableState = function(who, n) return n == "Medalluin" and who == me and old.state or 0 end
    IsAddOnLoaded = function() return false end
    DisableAddOn = function(n, who) table.insert(disables, n .. "@" .. tostring(who)); old.state = 0 end
    ns.CheckIssues()
    medalluin("older client, on")
    d.OnAccept()
    medalluin("older client, fixed")
    old.exists, old.state = false, 2
    ns.CheckIssues()
    medalluin("older client, not installed")
    GetAddOnInfo, GetAddOnEnableState, IsAddOnLoaded, DisableAddOn = g[1], g[2], g[3], g[4]
    C_AddOns = A

    -- (2026-11-25) Questie beside QuestieDB: advised against once, offered
    -- to turn off; "Keep Questie" ends it, closing another way does not
    local running = { Questie = true, QuestieDB = true }
    C_AddOns = setmetatable({
        IsAddOnLoaded = function(n) return running[n] == true end,
        DisableAddOn = function(n, who) table.insert(disables, n .. "@" .. tostring(who)) end,
    }, { __index = A })
    local q = StaticPopupDialogs.MEDALUI_QUESTIE
    local function questie(tag)
        print("fixes questie " .. tag, "advised=" .. tostring(MedalUIDB.questieAdvised),
            "disabled=" .. table.concat(disables, ","), "escape=" .. tostring(q.hideOnEscape))
        state(tag)
        disables = {}
    end
    running.Questie = false
    ns.CheckQuestie()
    questie("QuestieDB alone")
    running.Questie = true
    ns.CheckQuestie()
    questie("both")
    q.OnCancel(nil, nil, "override")
    ns.CheckQuestie()
    questie("closed by another, next login")
    q.OnAccept()
    questie("turned off")
    q.OnCancel(nil, nil, "clicked")
    ns.CheckQuestie()
    questie("kept, next login")
    MedalUIDB.questieAdvised = nil
    inCombat = true
    ns.CheckQuestie()
    questie("in combat")
    inCombat = false
    regen()
    questie("after combat")
    MedalUIDB.questieAdvised = nil
    C_AddOns = A
end)() end
return true
