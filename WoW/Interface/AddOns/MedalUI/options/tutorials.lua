-- Overview > Tutorials (2026-12-02, the user's mockups 1 and 2): a guide to
-- each part of MedalUI. The page opens on the guides' cards, two to a row
-- as Modules' (a medallion, a name, a line; Tour where it has one); a card
-- opens its guide in their place: "< Tutorials", its medallion and title,
-- headed sections, then Show me (its tour, options/tour.lua) and Open its
-- settings. window.lua's Tutorials gives it a section to fill (Build).
--
-- A guide: { id, glyph, name, blurb, settings = an options path,
--   sections = { { head, text } | { head, keys = { key parts } }
--              | { head, rows = { { left, right } } } | { head, pages = true } },
--   tour = { { title, text, target = function, wait = "click", open = function,
--              show = function: readies the part; gives back its put-back, and a sample flag } } }
local _, ns = ...
local Tr = ns.L

local UI = ns.OptionsUI
local C = UI.colors

local CARD_H, CARD_GAP = 44, 8
local SEC_GAP, LINE_GAP = 14, 4

-- ------------------------------------------------------------ the tours' targets
-- each a function: the frame, or nil where it is not there now (its part
-- off, the panel closed): the tour passes that step by
local function Named(name) return function() return _G[name] end end
local function SideView(key, field)
    return function()
        for _, v in ipairs(ns.side and ns.side.views or {}) do
            if v.key == key then return v[field or "tab"] end
        end
    end
end
local function Route(field)
    return function()
        local R = ns.zoneRoute
        local row = R and R.row
        if field == "row" then return row end
        if field == "next" then return row and row.next end
        return R and R[field]
    end
end
-- a slash command run as typed (the game menu's handlers), or the game's own
local function Slash(cmd, game)
    return function()
        local menu = ns.gameMenu
        local fn = menu and menu.Handler and menu.Handler(cmd)
        if fn then return fn("") end
        local g = game and _G[game]
        if type(g) == "function" then g() end
    end
end

-- ------------------------------------------------------------ readying a step's part
-- (2026-12-06, the user's: "Ensure elements are either simulated or visible
-- when the try it mode is active") A step's show readies its part before
-- the tour points at it, and gives back what puts it as it was (run when
-- the tour ends), and whether it is a sample (options/tour.lua).

-- several readied together: their put-backs as one, a sample if any is
local function All(...)
    local list = { ... }
    return function()
        local backs, sample = {}, false
        for _, show in ipairs(list) do
            local back, s = show()
            if back then table.insert(backs, back) end
            sample = sample or s or false
        end
        local function back()
            for i = #backs, 1, -1 do pcall(backs[i]) end
        end
        return #backs > 0 and back or nil, sample
    end
end

-- the side panel open on a tab (nil: the one it has)
local function Panel(key)
    return function()
        local was = ns.side and ns.side.Show and ns.side.Show(key)
        if was then return function() ns.side.Put(was) end end
    end
end

-- a setting changed for the tour, back after it
local function Setting(key, value)
    return function()
        if not ns.db or ns.db[key] == value then return end
        local was = ns.db[key]
        ns.SetOption(key, value)
        return function() ns.SetOption(key, was) end
    end
end

-- a window opened (by open), closed after where the tour opened it
local function Window(name, open, close)
    local function Shown() local f = _G[name]; return f ~= nil and f.IsShown ~= nil and f:IsShown() end
    return function()
        if Shown() then return end
        pcall(open)
        return function()
            if not Shown() then return end
            if close then return close() end
            local f = _G[name]
            if HideUIPanel then HideUIPanel(f) end
            if f:IsShown() then f:Hide() end
        end
    end
end

-- a sample target, while you have none
local function Target()
    return function()
        if ns.PreviewTarget and ns.PreviewTarget(true) then
            return function() ns.PreviewTarget(false) end, true
        end
    end
end
-- the overhead's samples: the units of these that have no real one
local function Overhead(...)
    local units = { ... }
    return function()
        if ns.PreviewOverhead and ns.PreviewOverhead(units, true) then
            return function() ns.PreviewOverhead(units, false) end, true
        end
    end
end
-- the Cooldown Manager's rows as a sample, while a row has nothing to show
local VIEWERS = { "EssentialCooldownViewer", "UtilityCooldownViewer", "BuffIconCooldownViewer",
    "BuffBarCooldownViewer" }
local function Holds(f)
    if not (f and f:IsVisible()) then return false end
    local ok, items = pcall(function() return f.GetItemFrames and f:GetItemFrames() end)
    if not (ok and type(items) == "table") then return (f:GetWidth() or 0) > 0 end
    for _, item in ipairs(items) do
        if item.IsShown and item:IsShown() then return true end
    end
    return false
end
local function Rows()
    return function()
        local sim = ns.cdmSim
        -- (none on a client without the Cooldown Manager: nothing to show a sample of)
        if not sim or not sim.Preview or not _G[VIEWERS[1]] then return end
        if sim.Previewing() then return nil, true end      -- (an earlier step's)
        if sim.Running() then return end
        local empty = false
        for _, name in ipairs(VIEWERS) do
            if not Holds(_G[name]) then empty = true end
        end
        if empty and sim.Preview(true) then return function() sim.Preview(false) end, true end
    end
end
-- a row: the game's viewer, or under a simulation our holder its icons stand on
local function Row(viewer, key)
    return function()
        local sim = ns.cdmSim
        if sim and sim.Running() then return _G["MedalUICooldowns_" .. key] end
        return _G[viewer]
    end
end
-- the Edge Draw held out
local function Rail()
    return function()
        if ns.tray and ns.tray.Hold and ns.tray.Hold(true) then
            return function() ns.tray.Hold(false) end
        end
    end
end

-- ------------------------------------------------------------ the guides
-- The settings window's categories, by their first item: what each holds
local CATEGORY = {
    dashboard = Tr["Your shortcuts (Dashboard), each part turned on or off (Modules), the preview and the "
        .. "profiles (General), and these guides."],
    ["shared/visibility"] = Tr["What several parts share, gathered: when each fades or hides, the auras' look, "
        .. "the minimap, the sounds, the colours."],
    ["console/general"] = Tr["The console at the foot of the screen: its look, action bar 1 on it, and its "
        .. "paging (a page per stance or form)."],
    ["console/overhead"] = Tr["The frames and bars at the top of the screen: pet, focus, target of target, and "
        .. "the pet, stance and totem bars."],
    ["cooldowns/essential"] = Tr["The Cooldown Manager's four rows: essential, utility, buffs and bars, each "
        .. "placed and sized."],
    ["units/general"] = Tr["Your frame and your target's, then the group frames: party, raid, battleground, "
        .. "boss and arena."],
    chat = Tr["Chat, the side panel, the quest tracker, the Edge Draw, the windows and the tooltips."],
    questiedb = Tr["Other addons MedalUI works with, each with its own page."],
}

local GUIDES = {
    {
        id = "settings", glyph = "menu", name = Tr["The settings window"],
        blurb = Tr["Every page in the sidebar, and what it holds."],
        sections = {
            { Tr["Finding an option"], Tr["The sidebar's headings each open on their first page. The search at "
                .. "its top finds any option, section or page by the letters in its name. A page's tabs run "
                .. "along its top; the (?) beside them says more about the page."] },
            { Tr["Kept where"], Tr["Some options are shared by every profile, others kept per profile (or per "
                .. "class): a page says which in its (?). Forever marks an option that is only on Forever "
                .. "realms. When a change needs a reload, the footer says so, with the button."] },
            { Tr["The sidebar"], pages = true },
        },
    },
    {
        id = "side", glyph = "side-meter", name = Tr["Side panel"], blurb = Tr["The strip's tabs, and its fading."],
        settings = "side",
        sections = {
            { Tr["The tabs"], Tr["The right strip holds the side panel. Its tabs at the top: Zone (the map and "
                .. "this zone's quests), Auras (your buffs and debuffs), Meter (damage, healing and more) and "
                .. "Loot (what your group looted). A tab's own option turns it off."] },
            { Tr["Opening and closing"], Tr["Click a tab to show it; click the shown tab again to close the panel, "
                .. "and any tab to open it. The buttons down its right edge belong to the tab that is shown."] },
            { Tr["Fading"], Tr["With Fade when idle on (Side panel), the panel fades when left alone a while. "
                .. "What keeps it whole is yours to choose: a fight, a target, your health not full, a group, "
                .. "the pointer over it. Clicking a tab brings it back."] },
        },
        tour = {
            { title = Tr["The side panel"], text = Tr["The right strip's panel: a tab shows one view at a time."],
                target = Named("MedalUISide"), show = Panel() },
            { title = Tr["Zone"], text = Tr["The zone's map beside its quests, and the Guide."],
                target = SideView("zone") },
            { title = Tr["Auras"], text = Tr["Your buffs and debuffs, the time each has left."],
                target = SideView("auras") },
            { title = Tr["Meter"], text = Tr["Damage, healing and more, for each member of the group."],
                target = SideView("meter") },
            { title = Tr["Loot"], text = Tr["What your group looted, boss by boss, and who won each roll."],
                target = SideView("loot") },
            { title = Tr["Try it"], text = Tr["Click the Zone tab."], target = SideView("zone"), wait = "click" },
        },
    },
    {
        id = "zone", glyph = "side-zone", name = Tr["Zone tab & the guide"],
        blurb = Tr["The map, the route, the plate, the quests."], settings = "side",
        sections = {
            { Tr["The map"], Tr["The zone's map, with your quests' stops on it and you. Its corner button "
                .. "widens it over the list; with Route on the map, the wide map draws the Guide's route: "
                .. "its stops in order, the line from you to the next."] },
            { Tr["The foot plate"], Tr["Under the wide map: the arrows step through the route, a step at a "
                .. "time; the icons are the steps, the lit one is where you are, those done are faded; the "
                .. "time at the right is how long the rest should take."] },
            { Tr["The quest list"], Tr["This zone's quests beside the map, sorted as the tab's sort button says "
                .. "(quest log, distance, or the Guide). A thin bar under a quest fills as it goes; a finished "
                .. "objective is struck through; the gold edge marks the Guide's step."] },
            { Tr["A quest's clicks"], keys = {
                { "key", "left", nil, Tr["Page"] }, { "key", "left", "Shift", Tr["Link"] },
                { "key", "left", "Ctrl", Tr["Waypoint"] }, { "key", "left", "Alt", Tr["Tip"] },
                { "key", "right", "Ctrl", Tr["Track"] }, { "key", "middle", nil, Tr["Map"] } } },
            { Tr["The Guide's pickups"], Tr["With Guide lists quests to take, quests you can pick up here are "
                .. "listed too: click one for a waypoint to its giver, Ctrl+right-click to ignore it. It leaves "
                .. "out what you cannot take yet: a quest from a faction that is hostile to you, or a giver in "
                .. "the other side's capital."] },
        },
        tour = {
            { title = Tr["The Zone tab"], text = Tr["Click it to show the zone."], target = SideView("zone"),
                wait = "click" },
            { title = Tr["The map"], text = Tr["Your quests' stops, and you."], target = SideView("zone", "map"),
                show = Panel("zone") },
            { title = Tr["The quest list"], text = Tr["This zone's quests. Hover one for its clicks."],
                target = SideView("zone", "list"), show = Panel("zone") },
            { title = Tr["Widen the map"], text = Tr["This button widens the map over the list. Click it."],
                target = Route("widen"), wait = "click", show = Panel("zone") },
            { title = Tr["The foot plate"], text = Tr["The route's steps: the lit icon is where you are, the "
                .. "time at the right how long the rest should take."], target = Route("row"),
                show = All(Panel("zone"), Setting("zoneRoute", "wide"), Setting("zoneSort", "guide")) },
            { title = Tr["Step on"], text = Tr["Click the arrow to go to the next step."], target = Route("next"),
                wait = "click" },
        },
    },
    {
        id = "meter", glyph = "side-rate", name = Tr["Damage meter"],
        blurb = Tr["Damage, healing and more, from the game's meter."], settings = "side",
        sections = {
            { Tr["The lists"], Tr["The Meter tab shows the game's own meter: a row per member, their share of "
                .. "the whole out of combat. One list across the panel, or two side by side: the column "
                .. "button switches."] },
            { Tr["What it shows"], Tr["Click a list's heading to step through what it shows (damage, healing, "
                .. "and the rest); right-click steps back. The clock button switches the fight you are in "
                .. "with every fight since the meter was reset."] },
            { Tr["Details"], Tr["The book button, or a click on a member, opens the meter's window: every fight "
                .. "the game keeps on the left, the fight's members under them, and on the right the chosen "
                .. "member's spells. Click a fight or a member to choose them. In combat the game hides the "
                .. "spells' names, so only their icons show until it ends."] },
        },
        tour = {
            { title = Tr["The Meter tab"], text = Tr["Click it to show the meter."], target = SideView("meter"),
                wait = "click" },
            { title = Tr["The lists"], text = Tr["Click a list's heading to change what it shows."],
                target = SideView("meter", "body"), show = Panel("meter") },
            { title = Tr["Details"], text = Tr["Every fight, and each member's spells. Click a fight, then a member."],
                show = Window("MedalUIMeterDetail", function() if ns.meterWindow then ns.meterWindow.Open() end end,
                    function() if ns.meterWindow then ns.meterWindow.Close() end end),
                target = Named("MedalUIMeterDetail") },
        },
    },
    {
        id = "cdm", glyph = "side-timeless", name = Tr["Cooldown Manager"],
        blurb = Tr["Your cooldowns as medallions."], settings = "cooldowns",
        sections = {
            { Tr["The rows"], Tr["The game's Cooldown Manager, drawn as MedalUI's medallions: essential "
                .. "cooldowns, utility, the buffs you track as icons and the bars. Cooldowns' pages place and "
                .. "size each, and can show a sample to set them by."] },
            { Tr["Choosing the spells"], Tr["/cdm opens the game's own window for it, in MedalUI's look: drag a "
                .. "spell into a row, or out of them all."] },
        },
        tour = {
            { title = Tr["Cooldown Manager"], text = Tr["Its window: drag spells between the rows."],
                show = Window("CooldownViewerSettings", Slash("/cdm")), target = Named("CooldownViewerSettings") },
            { title = Tr["Essential"], text = Tr["Your main cooldowns."], show = Rows(),
                target = Row("EssentialCooldownViewer", "essential") },
            { title = Tr["Utility"], text = Tr["The rest of your cooldowns."], show = Rows(),
                target = Row("UtilityCooldownViewer", "utility") },
            { title = Tr["Buffs"], text = Tr["The buffs you track, as icons."], show = Rows(),
                target = Row("BuffIconCooldownViewer", "buffs") },
            { title = Tr["Bars"], text = Tr["The buffs you track, as bars."], show = Rows(),
                target = Row("BuffBarCooldownViewer", "bars") },
        },
    },
    {
        id = "cc", glyph = "mouse", name = Tr["Click Casting"], blurb = Tr["Each binding with its keycaps."],
        settings = "windows#cc",
        sections = {
            { Tr["Binding"], Tr["/cc opens the game's Click Casting window, in MedalUI's look: each binding with "
                .. "its keycaps. While it is open, clicking a spell in the spellbook binds it; the spellbook marks "
                .. "the spells that have a binding."] },
        },
        tour = {
            { title = Tr["Click Casting"], text = Tr["Each binding, with its keys."],
                show = Window("ClickBindingFrame", Slash("/cc", "ToggleClickBindingFrame")),
                target = Named("ClickBindingFrame") },
        },
    },
    {
        id = "console", glyph = "skills", name = Tr["The console"],
        blurb = Tr["Bar 1's plate, paging, the lower row, keys."], settings = "console/general",
        sections = {
            { Tr["The console"], Tr["The plate at the foot of the screen: action bar 1 on top, the other bars "
                .. "round it, your frame and your target's at its ends."] },
            { Tr["Paging"], Tr["Bar 1 changes page with your stance, form or stealth, as Paging sets; its "
                .. "arrows step the page by hand."] },
            { Tr["The lower row"], Tr["Under bar 1: your class resource, a swing timer, or your mana."] },
            { Tr["Keys"], Tr["/mdlui kb: point at an action button and press a key to bind it; Esc over a "
                .. "button removes its keys. Done ends it."] },
        },
        tour = {
            { title = Tr["The console"], text = Tr["Bar 1 and the frames, at the foot of the screen."],
                target = Named("MedalUIConsole") },
            { title = Tr["Action bar 1"], text = Tr["Its page follows your stance or form."],
                target = Named("ActionButton1") },
            { title = Tr["Your frame"], text = Tr["Right-click it for its menu."],
                target = Named("MedalUIUnit_player") },
            { title = Tr["Your target's"], text = Tr["Right-click it for its menu."],
                target = Named("MedalUIUnit_target"),
                show = Target() },
        },
    },
    {
        id = "overhead", glyph = "chevron-up", name = Tr["Overhead"],
        blurb = Tr["Pet, focus and target of target; Alt+drag."], settings = "console/overhead",
        sections = {
            { Tr["The tiers"], Tr["At the top of the screen: focus and target of target on the top tier, your "
                .. "pet under them, then the pet, stance and totem bars."] },
            { Tr["Detaching"], Tr["Alt+drag a frame off the overhead to stand it on its own, where you leave it; "
                .. "Alt+drag it back onto the overhead to put it back. Not in combat."] },
        },
        tour = {
            { title = Tr["Overhead"], text = Tr["Pet, focus and target of target, and bars."],
                target = Named("MedalUIOverhead"), show = Overhead("focus", "targettarget", "pet") },
            { title = Tr["Focus"], text = Tr["Alt+drag it off to detach it."], target = Named("MedalUIUnit_focus"),
                show = Overhead("focus") },
            { title = Tr["Target of target"], text = Tr["Alt+drag it off to detach it."],
                target = Named("MedalUIUnit_targettarget"), show = Overhead("targettarget") },
            { title = Tr["Pet"], text = Tr["Alt+drag it off: its bar goes with it."],
                target = Named("MedalUIUnit_pet"), show = Overhead("pet") },
        },
    },
    {
        id = "units", glyph = "character", name = Tr["Unit frames"],
        blurb = Tr["Party, raid, boss, arena, and the editor."], settings = "units/general",
        sections = {
            { Tr["The frames"], Tr["Your frame and your target's stand on the console; the group's (party, raid, "
                .. "battleground), the bosses' and the arena's each have a page. General > Preview shows a "
                .. "sample party to set them by."] },
            { Tr["The editor"], Tr["/mdlui edit (or Edit on a frame's page): move, size, show or hide each frame's "
                .. "pieces, on a canvas of its own."] },
        },
        tour = {
            { title = Tr["Your frame"], text = Tr["Click: target. Right-click: its menu."],
                target = Named("MedalUIUnit_player") },
            { title = Tr["Your target's"], text = Tr["Its health, power and casts."],
                target = Named("MedalUIUnit_target"),
                show = Target() },
        },
    },
    {
        id = "interface", glyph = "view-full", name = Tr["Chat, Edge Draw & windows"],
        blurb = Tr["Bags, character, spellbook and the rest."], settings = "windows",
        sections = {
            { Tr["Chat"], Tr["The game's chat in a box over the micro menu, its tabs along its top."] },
            { Tr["The Edge Draw"], Tr["A rail on the left edge: a tab to open and close each window standing "
                .. "there."] },
            { Tr["The windows"], Tr["MedalUI's own windows: bags and bank, character, inspect, spellbook, talents, "
                .. "professions, the quest log, the group finder, and NPCs (gossip, quests, vendors, trainers, "
                .. "flights, mail). Each can be turned off on Windows, for the game's own."] },
            { Tr["Tooltips"], Tr["Reskinned, with a live sample of each kind on their page."] },
        },
        tour = {
            { title = Tr["Chat"], text = Tr["The game's chat, in a box."], target = Named("MedalUIChat") },
            { title = Tr["The Edge Draw"], text = Tr["A tab for each window standing on the left edge."],
                target = Named("MedalUITray"), show = Rail() },
        },
    },
    {
        id = "slash", glyph = "help", name = Tr["Slash commands"], blurb = Tr["/mui and the words after it."],
        sections = {
            { Tr["Commands"], rows = true },
        },
    },
}

-- ------------------------------------------------------------ the view
local T = { guides = GUIDES, category = CATEGORY }
ns.Tutorials = T

function T.Find(id)
    for _, g in ipairs(GUIDES) do if g.id == id then return g end end
end

-- the sidebar's categories as a guide's sections: each heading, what it
-- holds, its pages by their names
local function Pages()
    local out = {}
    for _, cat in ipairs(ns.OptionCategories and ns.OptionCategories() or {}) do
        local names = {}
        for _, item in ipairs(cat.items) do
            local f = ns.optionPages and ns.optionPages[item]
            table.insert(names, f and f.head and f.head.name or item)
        end
        local note = CATEGORY[cat.items[1]]
        table.insert(out, { cat.name, (note and (note .. "\n") or "") .. table.concat(names, "  ·  "),
            glyph = cat.glyph })
    end
    return out
end

local function Text(parent, size, color, width)
    local fs = UI.Plain(parent, size, color)
    fs:SetJustifyH("LEFT")
    if width then fs:SetWidth(width) end
    return fs
end
local function Tall(fs) return math.ceil(fs:GetStringHeight() or 0) end

-- a guide's card: its medallion, name, line; Tour at its right where it has one
local function Card(parent, g, width, open)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, CARD_H)
    b.guide = g
    UI.Fill(b, "BACKGROUND", C.raised, 1):SetAllPoints()
    b.lift = UI.Fill(b, "BACKGROUND", C.lift, 2)
    b.lift:SetAllPoints()
    b.lift:Hide()
    b.edge = UI.Outline(b, "BORDER", C.line, 0)
    local ring, _, glyph = UI.Medallion(b, g.glyph, 24, 0)
    ring:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 1)
    glyph:SetVertexColor(C.goldBright[1], C.goldBright[2], C.goldBright[3], 1)
    b.name = UI.Serif(b, 13, C.gold)
    b.name:SetPoint("TOPLEFT", 50, -7)
    b.name:SetText(g.name)
    b.blurb = UI.Plain(b, 11, C.dim)
    b.blurb:SetPoint("BOTTOMLEFT", 50, 7)
    b.blurb:SetPoint("RIGHT", b, "RIGHT", -56, 0)
    b.blurb:SetJustifyH("LEFT")
    b.blurb:SetWordWrap(false)
    b.blurb:SetText(g.blurb)
    if g.tour then
        local tag = CreateFrame("Frame", nil, b)
        tag:SetHeight(14)
        tag:SetPoint("RIGHT", -10, 0)
        UI.Outline(tag, "BORDER", C.lineStrong, 0)
        tag.text = UI.Plain(tag, 10, C.gold)
        tag.text:SetPoint("CENTER", 0, 0)
        tag.text:SetText(Tr["Tour"])
        tag:SetWidth(math.ceil(tag.text:GetStringWidth() or 0) + 10)
        b.tag = tag
    end
    b:SetScript("OnClick", function() open(g) end)
    b:SetScript("OnEnter", function(self) self.lift:Show() end)
    b:SetScript("OnLeave", function(self) self.lift:Hide() end)
    return b
end

-- a guide in full: back, its head, its sections, its buttons
local function Guide(parent, g, width, back)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(width)
    f.guide = g
    local y = 0
    local link = CreateFrame("Button", nil, f)
    link:SetPoint("TOPLEFT", 0, y)
    link.text = UI.Plain(link, 12, C.gold)
    link.text:SetPoint("LEFT", 0, 0)
    link.text:SetText("‹ " .. Tr["Tutorials"])
    link:SetSize(math.ceil(link.text:GetStringWidth() or 60) + 4, 18)
    link:SetScript("OnClick", back)
    link:SetScript("OnEnter", function(self) self.text:SetTextColor(C.goldBright[1], C.goldBright[2],
        C.goldBright[3]) end)
    link:SetScript("OnLeave", function(self) self.text:SetTextColor(C.gold[1], C.gold[2], C.gold[3]) end)
    f.back = link
    y = y - 28
    local head = CreateFrame("Frame", nil, f)
    head:SetPoint("TOPLEFT", 0, y)
    head:SetSize(width, 36)
    local ring, _, glyph = UI.Medallion(head, g.glyph, 16, 0)
    ring:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 1)
    glyph:SetVertexColor(C.goldBright[1], C.goldBright[2], C.goldBright[3], 1)
    local title = UI.Serif(head, 18, ns.gold.light)
    title:SetPoint("TOPLEFT", 42, -1)
    title:SetText(g.name)
    f.title = title
    local blurb = UI.Plain(head, 12, C.dim)
    blurb:SetPoint("TOPLEFT", 42, -22)
    blurb:SetText(g.blurb)
    y = y - 46
    local rule = UI.Fill(f, "ARTWORK", C.goldDark)
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", 0, y)
    rule:SetPoint("TOPRIGHT", 0, y)
    y = y - 14
    f.heads = {}
    local function Head(text)
        local h = UI.Serif(f, 12, C.gold)
        h:SetPoint("TOPLEFT", 0, y)
        h:SetText(text)
        table.insert(f.heads, text)
        y = y - 18
    end
    local function Body(text, color)
        local fs = Text(f, 12, color or C.text, width - 8)
        fs:SetPoint("TOPLEFT", 8, y)
        fs:SetText(text)
        y = y - Tall(fs) - LINE_GAP
        return fs
    end
    local sections = {}
    for _, sec in ipairs(g.sections) do
        if sec.pages then
            for _, p in ipairs(Pages()) do table.insert(sections, p) end
        else
            table.insert(sections, sec)
        end
    end
    for _, sec in ipairs(sections) do
        Head(sec[1])
        if sec.keys then
            for _, k in ipairs(sec.keys) do Body(ns.KeyCell(k), C.dim) end
        elseif sec.rows then
            for _, r in ipairs(ns.SLASH_COMMANDS or {}) do
                local c = Text(f, 12, C.gold)
                c:SetPoint("TOPLEFT", 8, y)
                c:SetText(r[1])
                local d = Text(f, 12, C.text, width - 8 - 300)
                d:SetPoint("TOPLEFT", 308, y)
                d:SetText(r[2])
                y = y - math.max(Tall(c), Tall(d)) - LINE_GAP
            end
        else
            Body(sec[2])
        end
        y = y - SEC_GAP + LINE_GAP
    end
    -- its buttons: Show me, Open its settings
    y = y - 6
    local x = 0
    if g.tour then
        f.show = UI.Button(f, Tr["Show me"], 140, 30, function() ns.Tour.Start(g) end,
            Tr["Points at each part on the screen, one at a time. Next, or a click on what it points at, goes on; "
            .. "Esc or a fight ends it."], "primary")
        f.show:SetPoint("TOPLEFT", x, y)
        x = x + 152
    end
    if g.settings then
        f.settings = UI.Button(f, Tr["Open its settings"], 178, 30, function() ns.OpenOptions(g.settings) end)
        f.settings:SetPoint("TOPLEFT", x, y)
    end
    if g.tour or g.settings then y = y - 30 end
    f.tall = -y + 8
    f:SetHeight(f.tall)
    return f
end

-- The page's section (window.lua): the cards, or a guide in their place.
-- relayout: the page laid out again at its top.
function T.Build(s, width, relayout)
    local grid = CreateFrame("Frame", nil, s)
    grid:SetPoint("TOPLEFT", 0, 0)
    grid:SetWidth(width)
    local intro = Text(grid, 12, C.dim, width)
    intro:SetPoint("TOPLEFT", 0, 0)
    intro:SetText(Tr["How each part of MedalUI works, a guide each. Show me walks you through it on the "
        .. "screen itself: it points at each part and waits for your click."])
    local y = -Tall(intro) - 14
    local cardW = math.floor((width - CARD_GAP) / 2)
    s.cards = {}
    local guides = {}
    local function Open(g)
        s.open = g
        grid:Hide()
        for _, gf in pairs(guides) do gf:Hide() end
        local gf = guides[g.id]
        if not gf then
            gf = Guide(s, g, width, function() T.Back(s) end)
            gf:SetPoint("TOPLEFT", 0, 0)
            guides[g.id] = gf
        end
        gf:Show()
        s.view, s.tall = gf, gf.tall
        relayout()
    end
    for i, g in ipairs(GUIDES) do
        local card = Card(grid, g, cardW, Open)
        local col = (i - 1) % 2
        card:SetPoint("TOPLEFT", col * (cardW + CARD_GAP), y)
        if col == 1 or i == #GUIDES then y = y - CARD_H - CARD_GAP end
        table.insert(s.cards, card)
    end
    grid.tall = -y
    grid:SetHeight(grid.tall)
    s.grid, s.guides, s.Open = grid, guides, Open
    s.view, s.tall = grid, grid.tall
    function T.Back(sec)
        sec = sec or s
        sec.open = nil
        for _, gf in pairs(sec.guides) do gf:Hide() end
        sec.grid:Show()
        sec.view, sec.tall = sec.grid, sec.grid.tall
        relayout()
    end
    T.section = s
end

-- Opened on a guide (the tour's end brings the window back on it)
function T.Show(id)
    local g = T.Find(id)
    if ns.OpenOptions then ns.OpenOptions("tutorials") end
    if g and T.section then T.section.Open(g) end
end
