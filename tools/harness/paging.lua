-- tools/harness/paging.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local events, ns = H.events, H.ns
function PagingPass()
    local S = page.settings
    local shown = {}
    function StaticPopup_Show(which, a, _, data) table.insert(shown, which .. ":" .. tostring(a)); return data end
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local function driver(h) return tostring(h and h.stateDrivers and h.stateDrivers.page) end
    local H = ns.pagingHeaders
    local function bars(tag)
        local line = {}
        for _, key in ipairs({ "bar1Paging", "row2Paging", "row3Paging" }) do
            local h = H[key]
            table.insert(line, key .. "=" .. (h and driver(h) or "no header"))
        end
        if ns.bar7Frame then table.insert(line, "grid=" .. driver(ns.bar7Frame)) end
        print("paging " .. tag, table.concat(line, " | "))
    end
    -- the game's state driver: the snippet with the conditional's result, in
    -- an environment of the restricted API, run securely
    local world = harnessWorld
    local function run(h, newstate)
        harnessSecure = true
        setfenv(assert(loadstring(h.attrs["_onstate-page"])), harnessSnippetEnv(h, newstate))()
        harnessSecure = false
        local b1, b12 = h.buttons[1], h.buttons[#h.buttons]
        return string.format("page=%s b1=%s b12=%s", tostring(h.attrs.page), tostring(b1.attrs.actionpage),
            tostring(b12.attrs.actionpage))
    end
    -- which buttons MedalUI's own code set an attribute on (each a blocked
    -- click), by row
    local function taint(tag)
        local line = {}
        local rows = { { "bar1", H.bar1Paging and H.bar1Paging.buttons }, { "row2", H.row2Paging and H.row2Paging.buttons },
            { "row3", H.row3Paging and H.row3Paging.buttons }, { "grid", ns.bar7Buttons } }
        for _, row in ipairs(rows) do
            local n, by = 0, nil
            for _, b in ipairs(row[2] or {}) do
                if b.taintedBy then n, by = n + 1, b.taintedBy end
            end
            if row[2] then table.insert(line, row[1] .. "=" .. n .. (by and " (" .. by .. ")" or "")) end
        end
        print("paging tainted " .. tag, table.concat(line, " | "))
    end
    local function pages(tag)
        local line = {}
        for _, key in ipairs({ "bar1Paging", "row2Paging", "row3Paging" }) do
            local h = H[key]
            if h then table.insert(line, key .. " b1=" .. tostring(h.buttons[1].attrs.actionpage)) end
        end
        if ns.bar7Buttons then table.insert(line, "grid slot1=" .. tostring(ns.bar7Buttons[1].action)) end
        print("paging pages " .. tag, table.concat(line, " | "))
    end
    -- after login: paged by the game's first update, none by MedalUI
    pages("after login")
    taint("at login")
    print("paging headers", "bar1 buttons=" .. (H.bar1Paging and #H.bar1Paging.buttons or 0),
        "row2 first=" .. (H.row2Paging and H.row2Paging.buttons[1]:GetName() or "-"),
        "row3 first=" .. (H.row3Paging and H.row3Paging.buttons[1]:GetName() or "-"))
    bars("at login")
    if H.row2Paging then
        print("paging run row2 6", run(H.row2Paging, "6"))
        print("paging run bar1 possess, vehicle", (function() world.vehicle = true
            local r = run(H.bar1Paging, "possess"); world.vehicle = false; return r end)())
        print("paging run bar1 possess, override", (function() world.override = true
            local r = run(H.bar1Paging, "possess"); world.override = false; return r end)())
        print("paging run bar1 possess, nothing up", run(H.bar1Paging, "possess"))
        -- bar 1 on a page, then back to Blizzard's: its pages taken off again
        S.bar1Paging:Set("page3")
        bars("bar1 page3")
        print("paging run bar1 3", run(H.bar1Paging, "3"))
        S.bar1Paging:Set("stances")
        bars("bar1 stances")
        S.row2Paging:Set("stances")
        bars("row2 stances")
        S.bar1Paging:Set("default")
        bars("bar1 default")
        pages("bar1 default, before the update")
        stateTick()
        print("paging bar1 cleared", "page=" .. tostring(H.bar1Paging.attrs.page),
            "b1=" .. tostring(H.bar1Paging.buttons[1].attrs.actionpage))
        S.row2Paging:Set("default")
    end
    -- Custom with nothing yet opens the editor; its first text is the
    -- conditional in use
    S.row3Paging:Set("custom")
    print("paging custom, empty", "popups=" .. table.concat(shown, ","),
        "editor starts=" .. ns.PagingStart("row3Paging"))
    bars("custom, empty")
    local dialog = StaticPopupDialogs.MEDALUI_PAGING
    local box = { text = "" }
    function box:SetText(t) self.text = t end
    function box:GetText() return self.text end
    function box:HighlightText() end
    local fake = { editBox = box }
    function fake:Hide() self.hidden = true end
    box.GetParent = function() return fake end
    local bar3 = ns.PAGING_BARS[3]
    dialog.OnShow(fake, bar3)
    print("paging editor shows", box.text)
    -- cancelling a Custom with no conditional goes back to the default
    dialog.OnCancel(fake, bar3)
    print("paging cancelled", "row3=" .. ns.db.row3Paging)
    box.text = "  [mod:shift] 2; [stealth] 7; 5  "
    dialog.OnAccept(fake, bar3)
    print("paging saved", "row3=" .. ns.db.row3Paging, "custom=" .. ns.db.row3PagingCustom,
        "page shows=" .. tostring(S.row3Paging:Get()))
    bars("custom saved")
    dialog.OnShow(fake, bar3)
    print("paging editor reopens", box.text)
    box.text = ""
    dialog.EditBoxOnEnterPressed(box, bar3)
    print("paging saved empty", "row3=" .. ns.db.row3Paging, "hidden=" .. tostring(fake.hidden))
    bars("custom emptied")
    -- in combat a change waits for combat to end
    inCombat = true
    fire("PLAYER_REGEN_DISABLED")
    S.row3Paging:Set("page9")
    bars("combat, row3 page9 asked")
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    bars("combat over")
    -- the grid, where there is one
    if ns.bar7Frame then
        S.gridPaging:Set("page9")
        bars("grid page9")
        S.gridPaging:Set("default")
        bars("grid default")
        -- the default a condition at a time: one off leaves the grid on page 7 there
        ns.SetOption("gridPageStealth", false)
        bars("grid stealth off")
        ns.SetOption("gridPageFlying", false)
        ns.SetOption("gridPageForm1", false)
        bars("grid flying, first form off too")
        for _, k in ipairs({ "gridPageStealth", "gridPageFlying", "gridPageForm1" }) do ns.SetOption(k, true) end
        bars("grid all on again")
        local pick = harnessPick
        local grid = ns.bar7Frame
        local function gridRun(newstate)
            harnessSecure = true
            setfenv(assert(loadstring(grid.attrs["_onstate-page"])), harnessSnippetEnv(grid, newstate))()
            harnessSecure = false
            local b1, b10 = grid:GetFrameRef("btn1"), grid:GetFrameRef("btn10")
            return string.format("slots %s-%s", tostring(b1.action), tostring(b10.action))
        end
        local driver = grid.stateDrivers.page
        local bar1 = H.bar1Paging and H.bar1Paging.stateDrivers and H.bar1Paging.stateDrivers.page
        print("paging bar1 with a grid", "driver=" .. tostring(bar1),
            "skyriding=" .. tostring(bar1 and pick(bar1, { ["bonusbar:5"] = true })),
            "cat=" .. tostring(bar1 and pick(bar1, { ["bonusbar:1"] = true })))
        for _, case in ipairs({ { "standing", {} }, { "cat form", { ["bonusbar:1"] = true, ["form:1"] = true } },
            { "stealth", { stealth = true } }, { "skyriding", { ["bonusbar:5"] = true } },
            { "skyriding in a form", { ["bonusbar:5"] = true, ["form:3"] = true } } }) do
            local page = pick(driver, case[2])
            print("paging grid " .. case[1], "page=" .. tostring(page), gridRun(page))
        end
        -- the game's update pages the grid in combat too: stealth
        stateTick()
        inCombat = true
        harnessHolds.stealth = true
        stateTick()
        pages("grid, stealth in combat")
        harnessHolds.stealth = nil
        stateTick()
        inCombat = false
    end
    taint("after every change")
    -- /mdlui taint: WoW's own answer for every field and global the click
    -- reads; here a stub that knows two tainted values and one of ours
    do
        -- a machinery table with one field MedalUI wrote, and a global it did
        local spareGlobal = NUM_ACTIONBAR_BUTTONS
        NUM_ACTIONBAR_BUTTONS = 12
        HarnessCVarRegistry = { cache = 1, clean = 2 }
        local tainted = { [ActionButton1] = { isExtra = "MedalUI", medaluiIcon = "MedalUI" },
            [HarnessCVarRegistry] = { cache = "MedalUI" } }
        ActionButton1.isExtra, ActionButton1.medaluiIcon = false, true
        function issecurevariable(t, k)
            if k == nil then
                if t == "NUM_ACTIONBAR_BUTTONS" then return false, "SomeAddon" end
                return true
            end
            local by = tainted[t] and tainted[t][k]
            return not by, by
        end
        SlashCmdList.MDLUI("taint")
        -- a blocked click prints it by itself, with the button under the mouse
        function GetMouseFoci() return { MultiBarBottomLeftButton1 } end
        for _, f in ipairs(events.ADDON_ACTION_FORBIDDEN or {}) do
            f.scripts.OnEvent(f, "ADDON_ACTION_FORBIDDEN", "OtherAddon", "UseAction()")
            f.scripts.OnEvent(f, "ADDON_ACTION_FORBIDDEN", "MedalUI", "UseAction()")
            f.scripts.OnEvent(f, "ADDON_ACTION_FORBIDDEN", "MedalUI", "UseAction()")
        end
        GetMouseFoci = nil
        issecurevariable = nil
        HarnessCVarRegistry, NUM_ACTIONBAR_BUTTONS = nil, spareGlobal
        ActionButton1.isExtra, ActionButton1.medaluiIcon = nil, nil
        SlashCmdList.MDLUI("debug")
    end
    -- per profile: the other profile has its own, and coming back brings these
    -- back; row 2 is Custom on both, so only its conditional moves
    ns.SetOption("row2PagingCustom", "[mod:alt] 3; 6")
    ns.SetOption("row2Paging", "custom")
    S.consoleProfile:Set(ns.db.consoleProfile == "reticule" and "arena" or "reticule")
    print("paging other profile", "row3=" .. ns.db.row3Paging)
    bars("other profile")
    ns.SetOption("row2PagingCustom", "[mod:ctrl] 4; 6")
    ns.SetOption("row2Paging", "custom")
    bars("other profile, row2 custom")
    S.consoleProfile:Set(ns.db.consoleProfile == "reticule" and "arena" or "reticule")
    print("paging back", "row3=" .. ns.db.row3Paging)
    bars("back")
    SlashCmdList.MDLUI("paging")
    print("/mdlui paging opens", tostring(page.opened))

    -- extra bar empty buttons hide properly, while Bar 1 empty buttons stay visible
    local bExtra = _G.MultiBarBottomLeftButton1
    local bMain = _G.ActionButton1
    local actionSlot = bExtra.action
    local oldHasAction = HasAction
    bExtra.HotKey:SetText("s-1")
    bExtra.HotKey:Show()
    print("extraButton.withAction", "extraAlpha=" .. tostring(bExtra:GetAlpha()),
        "extraHotkey=" .. tostring(bExtra.HotKey and bExtra.HotKey.shown),
        "mainAlpha=" .. tostring(bMain:GetAlpha()))
    HasAction = function(a) return a ~= actionSlot end
    ns.HasAction = HasAction
    ns.UpdateAllExtraButtons()
    print("extraButton.empty", "extraAlpha=" .. tostring(bExtra:GetAlpha()),
        "extraHotkey=" .. tostring(bExtra.HotKey and bExtra.HotKey.shown),
        "mainAlpha=" .. tostring(bMain:GetAlpha()))
    -- simulate Blizzard trying to reset alpha to 1 or show hotkey while empty
    bExtra:SetAlpha(1)
    bExtra.HotKey:Show()
    print("extraButton.blizzOverridePrevented", "extraAlpha=" .. tostring(bExtra:GetAlpha()),
        "extraHotkey=" .. tostring(bExtra.HotKey and bExtra.HotKey.shown))
    fire("ACTIONBAR_SHOWGRID")
    print("extraButton.showgrid", "extraAlpha=" .. tostring(bExtra:GetAlpha()))
    fire("ACTIONBAR_HIDEGRID")
    print("extraButton.hidegrid", "extraAlpha=" .. tostring(bExtra:GetAlpha()),
        "extraHotkey=" .. tostring(bExtra.HotKey and bExtra.HotKey.shown))
    -- toggle hideEmpty setting
    ns.SetOption("hideEmpty", false)
    print("extraButton.hideEmpty=false", "extraAlpha=" .. tostring(bExtra:GetAlpha()),
        "extraHotkey=" .. tostring(bExtra.HotKey and bExtra.HotKey.shown))
    ns.SetOption("hideEmpty", true)
    print("extraButton.hideEmpty=true", "extraAlpha=" .. tostring(bExtra:GetAlpha()),
        "extraHotkey=" .. tostring(bExtra.HotKey and bExtra.HotKey.shown))
    HasAction = oldHasAction
    ns.HasAction = oldHasAction
    ns.UpdateAllExtraButtons()
    print("extraButton.restored", "extraAlpha=" .. tostring(bExtra:GetAlpha()))
end
return true
