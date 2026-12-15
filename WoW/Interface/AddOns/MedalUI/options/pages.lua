-- What the settings window shows: its pages, some with tabs, each page's
-- options in groups, and the sidebar's categories they are listed under.
-- Data only; the window (window.lua) draws it and controls.lua makes the
-- controls.
--
-- A page's master, when it has one, is the switch in its header and its
-- card on Modules: while it is off, everything else on the page is drawn
-- but cannot be changed. A section's switch (Switched) does the same for
-- its rows; a part's (Part) has a card on Modules too. An intro is one
-- line; more of it (more) is the header's (?) tip. An option marked
-- reload takes effect after a reload; the window's footer says so once
-- one has changed.
--
-- A group sits on a sheet (On): a tab under its page's header, one of
-- OPTION_SHEETS, in their order. A page whose groups are on two sheets or
-- more shows the tabs, one column of cards each; others show every group,
-- in two columns. A page with variants has a switch beside its tabs, each
-- group of one variant (its .variant) shown only with it; none has now.
local _, ns = ...
local Tr = ns.L

ns.OPTION_SHEETS = {
    { "general", Tr["General"] },
    -- (2026-12-14, the user's) Overview > General's second: tweaks.lua
    { "tweaks", Tr["Blizzard tweaks"] },
    -- (2026-12-13, the user's) the Quests page's: a sheet for each part
    { "tracker", Tr["Tracker"] },
    { "log", Tr["Log"] },
    { "zone", Tr["Zone tab"] },
    { "position", Tr["Position"] },
    { "look", Tr["Look"] },
    { "elements", Tr["Elements"] },
    { "visibility", Tr["Visibility"] },
    { "auras", Tr["Auras"] },
    { "behaviour", Tr["Behaviour"] },
    { "immersion", Tr["Immersion Mode"] },
    { "advanced", Tr["Advanced"] },
}

local RELOAD = Tr[" Takes effect after a reload."]

local function Check(key, label, tip, reload)
    return { kind = "check", key = key, label = label, tip = reload and tip .. RELOAD or tip, reload = reload }
end
-- An option greyed while another is off: for a master, whose page has no
-- other way to say so.
local function Needs(key, spec)
    spec.needs = key
    return spec
end
local function Choice(key, label, choices, tip, reload)
    return { kind = "choice", key = key, label = label, choices = choices,
        tip = reload and tip .. RELOAD or tip, reload = reload }
end
-- (2026-12-02, the user's) the side panel's tabs the global fade leaves
-- alone: a list of several picks, the panel never fading while one shows
local function SideExclude()
    local function Kept() return type(ns.db.sideHideExclude) == "table" and ns.db.sideHideExclude or {} end
    local function Tabs()
        -- as the panel shows them, left to right (it lays them out from its right)
        local out, views = {}, ns.side and ns.side.views or {}
        for i = #views, 1, -1 do
            local v = views[i]
            if v.key and v.label then table.insert(out, { v.key, v.label }) end
        end
        return out
    end
    return { kind = "choice", key = "sideHideExclude", label = Tr["Exclude"], multi = true,
        tip = Tr["The tabs it never fades on: while one of these shows, the panel stays."],
        choices = Tabs(), list = Tabs,
        on = function(v) return Kept()[v] end,
        set = function(v)
            local t = {}
            for k, on in pairs(Kept()) do if on then t[k] = true end end
            t[v] = not t[v] or nil
            ns.SetOption("sideHideExclude", next(t) and t or false)
        end,
        get = function()
            local names = {}
            for _, c in ipairs(Tabs()) do
                if Kept()[c[1]] then table.insert(names, c[2]) end
            end
            return #names > 0 and table.concat(names, ", ") or Tr["None"]
        end }
end
local function Color(key, label, tip)
    return { kind = "color", key = key, label = label, tip = tip }
end
local function Button(label, click, tip)
    return { kind = "button", label = label, click = click, tip = tip }
end
local SOUND_TIP = Tr["MedalUI's own, or one another addon shares (LibSharedMedia). The one you pick plays."]
-- the game's volume sliders a sound of ours can follow
local function Channel(key, tip)
    return Choice(key, Tr["Sound channel"], {
        { "Master", Tr["Master"] }, { "SFX", Tr["Sound effects"] }, { "Music", Tr["Music"] },
        { "Ambience", Tr["Ambience"] }, { "Dialog", Tr["Dialog"] } }, tip)
end
-- The unit-frame editor on a frame (options/editor.lua).
local function Editor(id, label)
    return Button(label or Tr["Edit the frames"], function()
        ns.OpenEditor(type(id) == "function" and id() or id)
    end, Tr["The unit-frame editor: move, size, show or hide each piece of these frames, and choose what their "
        .. "texts say. Also /mdlui edit."])
end

-- The theme (theme.lua): the gold, your class, then each class the client
-- has by name, in its colour whoever plays. Asked as the list opens, as the
-- classes come from the game.
local function ThemeChoice()
    local spec = Choice("theme", Tr["Theme"], {}, Tr["The colour of MedalUI's accents: the windows' edges "
        .. "and rules, their glyphs and tabs, the strips and the settings. A colour that tells you something (an "
        .. "item's quality, a quest, a warning) keeps its own."], true)
    function spec.list()
        -- (2026-11-29, the user's) no tooltip on each theme
        local out = { { "golden", Tr["Golden"] }, { "class", Tr["Current class"] } }
        for _, c in ipairs(ns.ThemeClasses()) do table.insert(out, { "class:" .. c[1], c[2] }) end
        return out
    end
    spec.choices = spec.list()
    return spec
end

-- A font for reading (ns.Fonts()): its choices asked as the list opens,
-- since other addons register theirs after us; each drawn in itself. A
-- shared font chosen whose addon is gone stays listed, saying so (the text
-- is MedalUI's own meanwhile).
local function FontChoice(key, label, tip)
    local spec = { kind = "choice", key = key, label = label, tip = tip }
    function spec.list()
        local out, chosen, there = {}, ns.db and ns.db[key], false
        for _, f in ipairs(ns.Fonts()) do
            table.insert(out, { f[1], f[2], nil, f[3] })
            there = there or f[1] == chosen
        end
        local name = not there and type(chosen) == "string" and chosen:match("^lsm:(.+)$")
        if name then table.insert(out, { chosen, format(Tr["%s (not loaded)"], name), nil, ns.font }) end
        return out
    end
    spec.choices = spec.list()
    return spec
end
-- (2026-11-30, the user's) a sound's file (ns.Sounds): MedalUI's own and
-- those other addons share, asked as the list opens; the one picked
-- plays. A shared one chosen whose addon is gone stays listed, saying so
-- (the default plays meanwhile).
local function SoundChoice(which, label, tip)
    local key = ns.SOUNDS[which].key
    local spec = { kind = "choice", key = key, label = label, tip = tip }
    function spec.list()
        local out, chosen, there = {}, ns.db and ns.db[key], false
        for _, s in ipairs(ns.Sounds(which)) do
            table.insert(out, { s[1], s[2] })
            there = there or s[1] == chosen
        end
        local name = not there and type(chosen) == "string" and chosen:match("^lsm:(.+)$")
        if name then table.insert(out, { chosen, format(Tr["%s (not loaded)"], name) }) end
        return out
    end
    function spec.picked() ns.PlaySound(which) end
    spec.choices = spec.list()
    return spec
end
local function Points(key, label, tip)
    return { kind = "slider", key = key, label = label, min = 9, max = 20, step = 1, tip = tip,
        text = function(v) return string.format(Tr["%d pt"], v) end }
end

local function Group(title, ...)
    return { title = title, items = { ... } }
end
-- the same, its items given as nil left out (one there only on a profile)
local function Packed(title, ...)
    local items = {}
    for i = 1, select("#", ...) do
        local it = select(i, ...)
        if it then items[#items + 1] = it end
    end
    return { title = title, items = items }
end
-- A group on a sheet; a list of groups, each on it.
local function On(sheet, g)
    g.sheet = sheet
    return g
end
local function AllOn(sheet, groups)
    for _, g in ipairs(groups) do g.sheet = sheet end
    return groups
end
-- A group and the chip on its band saying where its options are kept.
local function Kept(chip, g)
    g.chip = chip
    return g
end
-- A section headed by the switch its rows need: on its heading's line, the
-- rows greyed while it is off (unless they need something else).
local function Switched(switch, title, ...)
    local g = Group(title, ...)
    g.switch = switch
    for _, spec in ipairs(g.items) do
        if not spec.needs then spec.needs = switch.key end
    end
    return g
end
-- A group whose rows are greyed while another option is off (unless they
-- need something else of their own).
local function GroupNeeds(key, g)
    for _, spec in ipairs(g.items) do
        if not spec.needs then spec.needs = key end
    end
    return g
end
-- A group with a tip under its heading.
local function Tip(tip, g)
    g.tip = tip
    return g
end
-- A part (a window, a side panel tab) as a card on its page: its switch in
-- its head, its options under it, and a card of its own on Modules (by id,
-- MODULES' key). Its old page's groups, run together.
local function Part(id, title, forever, switch, groups)
    local items = {}
    for _, g in ipairs(groups or {}) do
        for _, spec in ipairs(g.items) do table.insert(items, spec) end
    end
    local g = Switched(switch, title, unpack(items))
    g.id, g.forever = id, forever or nil
    return g
end

-- An opacity, as a percentage; and a fade's length, in seconds.
local function Opacity(key, label, tip, needs)
    return { kind = "slider", key = key, label = label, min = 0, max = 1, step = 0.05, tip = tip, needs = needs,
        text = function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end }
end
local function Seconds(key, label, tip)
    return { kind = "slider", key = key, label = label, min = 0, max = 2, step = 0.05, tip = tip,
        text = function(v)
            if v < 0.025 then return Tr["At once"] end
            return string.format("%.2fs", v)
        end }
end

-- The lower row's choices: the swing timer only where the client has one
-- (bars/lowrow.lua)
local function LowRows()
    local out = {
        { "resource", Tr["Class resource"], Tr["Combo points, holy power, chi, soul shards, arcane charges, essence, "
            .. "runes or Maelstrom Weapon; vigor while skyriding. Empty for a class without one."] },
    }
    if ns.SwingTimerAvailable and ns.SwingTimerAvailable() then
        table.insert(out, { "swing", Tr["Swing timer"], Tr["Fills until your next main-hand swing or ranged shot, the "
            .. "seconds left at its right."] })
    end
    table.insert(out, { "mana", Tr["Mana"], Tr["Your mana, the amount at its right. Empty for a class without mana."] })
    return out
end

-- A module's medallion (media/strips) and its line on Modules, by path; an
-- addon's page has a card without a switch.
local MODULES = {
    ["console/bar"] = { "skills", "MedalUI's bar on top of the console, holding action bar 1." },
    ["console/overhead"] = { "view-full",
        Tr["Pet, focus and target of target frames, and bars, at the top of the screen."] },
    chat = { "chat", Tr["Blizzard's chat in a box over the micro menu."] },
    side = { "side-meter", Tr["Zone, auras, meter and loot tabs on the right strip."] },
    ["side/zone"] = { "side-zone", Tr["The minimap beside this zone's quests, in the side panel."] },
    ["side/auras"] = { "side-auras", Tr["Your buffs and debuffs, with the time each has left."] },
    ["side/meter"] = { "side-rate", Tr["Damage, healing and more for each member, from the game's meter."] },
    ["side/loot"] = { "side-loot", Tr["What your group looted, boss by boss, with who won each roll."] },
    quests = { "quests", Tr["Your tracked quests on the left of the screen, by zone."] },
    tray = { "misc", Tr["A rail on the left edge: a tab to open and close each window there."] },
    bags = { "view-bags", Tr["One window for every bag, sorted and searchable."] },
    bank = { "currency", Tr["The bank in a window of its own, with the bags' views and search."] },
    character = { "character", Tr["Gear, stats, reputation and currency."] },
    inspect = { "character", Tr["A player's gear, item level, talents and guild, beside your own."] },
    spellbook = { "spellbook", Tr["Spells in role cards, macros and the trainer."] },
    talents = { "talents", Tr["A tab for each tree, with Apply and your plans, or Wowhead's."] },
    professions = { "profession", Tr["An overview, and a tab for each profession that crafts."] },
    questlog = { "questlog", Tr["Every quest in your log, by zone, on the right strip."] },
    lfg = { "lfg", Tr["The group finder and Who."] },
    cdm = { "side-timeless", Tr["The game's Cooldown Manager, its spells as medallions."] },
    cc = { "mouse", Tr["The game's Click Casting, each binding with its keycaps."] },
    npc = { "social", Tr["Gossip, quests, vendors, trainers, flights and mail."] },
    tooltips = { "help", Tr["Tooltips reskinned, with a live sample of each kind."] },
    radial = { "radial", Tr["Hold a key, sweep, release: radial menus of spells, items and markers."], addon = true },
}
-- (translated: a translation of an intro begins with them as translated)
local FOREVER = Tr["Forever only."]
local SCOPES = { Tr["Shared by every profile."], Tr["Kept per profile."],
    Tr["Shared by every profile, unless this one keeps its own."] }

-- A page's or tab's extras for the window: Forever only, and the scope its
-- intro opened with (said once, in its header), off the intro; its
-- medallion and line.
local function Dress(content, path)
    local intro = content.intro
    if intro then
        if intro:sub(1, #FOREVER + 1) == FOREVER .. " " then
            content.forever = true
            intro = intro:sub(#FOREVER + 2)
        end
        for _, scope in ipairs(SCOPES) do
            if intro:sub(1, #scope) == scope then
                content.scope = scope:sub(1, -2)
                intro = (intro:sub(#scope + 1):gsub("^ +", ""))
            end
        end
        content.intro = intro ~= "" and intro or nil
    end
    local m = MODULES[path]
    if m then content.glyph, content.blurb, content.addon = m[1], m[2], m.addon end
    -- a part's card: its line under its head when it has no options, and
    -- Forever only when it is
    for _, g in ipairs(content.groups or {}) do
        if g.id then
            local pm = MODULES[g.id]
            if pm then g.glyph, g.blurb = pm[1], pm[2] end
            local tip = #g.items == 0 and g.blurb or nil
            if g.forever then tip = tip and (FOREVER .. " " .. tip) or FOREVER end
            g.tip = g.tip or tip
        end
    end
end

-- Lists of groups, one after another.
-- A group only on one console (a profile's id): built when that console is
-- the one built (ns.consoleBuilt), as a list for Concat; else none.
local function ForConsole(id, g)
    return ns.consoleBuilt == id and { g } or {}
end

local function Concat(...)
    local out = {}
    for _, list in ipairs({ ... }) do
        for _, g in ipairs(list) do table.insert(out, g) end
    end
    return out
end

-- A console's place and size (movers.lua), as one group; a tip under its title.
local function Placed(id, title, tip)
    local groups = ns.ConsolePlaceGroups(Group, { { id, title } })
    if groups[1] then groups[1].tip = tip end
    return groups
end

-- Bar 1's choices, and the extra bars'
local function Visibility(many)
    local V = ns.VISIBILITY
    return {
        { V.ALWAYS, Tr["Always"] },
        { V.COMBAT, Tr["In combat"],
            many and Tr["Faded out of combat; they come back while you drag a spell onto them. "
            .. "Faded to 0%, no clicks or tooltips; keys still press."]
            or Tr["Faded out of combat; it comes back while you drag a spell onto it. "
            .. "Faded to 0%, no clicks or tooltips; keys still press."] },
        { V.MOUSEOVER, Tr["On mouseover"],
            many and Tr["Faded until the pointer is over them, or a spell is being dragged."]
            or Tr["Faded until the pointer is over it, or a spell is being dragged."] },
        { V.COMBAT_OR_MOUSEOVER, Tr["In combat or on mouseover"] },
    }
end

-- A text size, as a scale of what the button draws on its own; first, a
-- choice before them (Hidden).
local function TextSizes(first)
    local sizes = {
        { 0.8, Tr["Small"] },
        { 1, Tr["Normal"], Tr["As the button draws it."] },
        { 1.25, Tr["Large"] },
        { 1.5, Tr["Larger"] },
    }
    if first then table.insert(sizes, 1, first) end
    return sizes
end

-- A Cooldown Manager viewer's tab (cooldowns/display.lua): the same options
-- for each, keyed cdm<letter><field> (settings.lua's CDM_FIELDS), an
-- option greyed while its layout does not use it.
-- (2026-12-05, the user's pick A of /workspace/strips-page-sheet.png) a
-- corner strip's drawer: what it rests on, in order (strips/infocells.lua)
local function StripOrder(side)
    local left = side == "left"
    return { kind = "order", side = side, label = left and Tr["Left drawer"] or Tr["Right drawer"],
        needs = left and "stripDrawerLeft" or "stripDrawerRight",
        across = left and Tr["right drawer"] or Tr["left drawer"],
        addTip = Tr["An element neither drawer shows, added at this one's end."],
        items = function() return ns.stripElements or {} end,
        lists = function()
            local l, r = ns.StripCellLists()
            if left then return l, r end
            return r, l
        end,
        set = function(mine, other)
            if left then ns.SetStripCells(mine, other) else ns.SetStripCells(other, mine) end
        end }
end
-- (2026-12-10, the user's: "sort by role (top to bottom). Options: Tanks,
-- Healers, DPS") the group frames' members by role (groupRoleOrder;
-- groups/box.lua ns.GroupRoleOrder): the three always there, moved up and down
local function RoleOrder()
    local GLYPH = { TANK = "role-tank", HEALER = "role-healer", DAMAGER = "role-damage" }
    local NAME = { TANK = Tr["Tanks"], HEALER = Tr["Healers"], DAMAGER = Tr["DPS"] }
    return { kind = "order", fixed = true, label = Tr["Order by role"],
        tip = Tr["The party's and each raid group's members, top to bottom, by role. Those with no role "
            .. "come last."],
        items = function()
            local out = {}
            for _, id in ipairs({ "TANK", "HEALER", "DAMAGER" }) do
                out[#out + 1] = { id = id, label = NAME[id], icon = ns.media .. "strips\\" .. GLYPH[id],
                    whole = true, tint = ns.gold.light }
            end
            return out
        end,
        lists = function() return ns.GroupRoleOrder(), {} end,
        set = function(mine) ns.SetOption("groupRoleOrder", table.concat(mine, ",")) end }
end
-- (2026-12-10, the user's) a frame set's aura timer sweep, a dropdown:
-- across (a line going down, the default) or round
local function SweepChoice(key)
    return { kind = "choice", key = key, label = Tr["Timer sweep"], menu = true, choices = {
        { "line", Tr["Horizontal"], Tr["A line across the icon, going down from the top as it runs."] },
        { "radial", Tr["Radial"], Tr["Round, as a clock's hand."] },
    }, tip = Tr["How the time left sweeps over these frames' aura icons."] }
end
local function Slider(key, label, min, max, step, tip, text)
    return { kind = "slider", key = key, label = label, min = min, max = max, step = step, tip = tip, text = text }
end
-- (2026-12-10) a debuff outlined from this many stacks, in combat too
local function StackAt(key)
    return Slider(key, Tr["Outline debuffs at"], 0, 10, 1,
        Tr["A debuff's icon gets an orange outline once it has this many stacks, in a fight too. 0: never."],
        function(v) return v == 0 and Tr["Never"] or string.format(Tr["%d stacks"], v) end)
end

-- (2026-12-07, the user's: "options for it in ... Long Resource Bar
-- (sub-section: Class Resource)") the class resource's: buff stacks counted,
-- and the cast over it or both (pick D1), the tints; greyed while the row
-- shows something else, the tints while the cast covers it
-- (2026-12-07, the user's) the buffs whose stacks count as the class
-- resource (bars/power.lua's STACKS); (the user's pick B of
-- /workspace/stackbuffs-ledger-B.png) a ledger of this character's class's
-- and the player's own (its name and segments in its row), a box each per
-- talent group (or spec, where the class has them), the character's own
local function StackBuffs()
    local NAME = { maelstrom = Tr["Maelstrom Weapon"], arcaneBlast = Tr["Arcane Blast"],
        serendipity = Tr["Serendipity"], waterShield = Tr["Water Shield"] }
    local ABOUT = {
        maelstrom = Tr["Each stack 20% off Lightning Bolt's cost and cast time."],
        arcaneBlast = Tr["Each stack raises Arcane Blast's cost."],
        serendipity = Tr["Each stack 20% off Greater Heal's and Prayer of Healing's cast time."],
        waterShield = Tr["Its orbs. In combat only where the game shows your buffs."],
    }
    local function Texture(id)
        if not id then return end
        if C_Spell and C_Spell.GetSpellTexture then return C_Spell.GetSpellTexture(id) end
        return GetSpellTexture and GetSpellTexture(id) or nil
    end
    -- (2026-12-07, the user's: "build the assisted version") a buff ticked
    -- that the Cooldown Manager does not track says so, and a button opens
    -- it to be added there (bars/power.lua's StackCdmState); the ledger
    -- looked at again as its window closes
    local pending, hooked
    local function Track(done)
        local f = ns.OpenCooldownManager and ns.OpenCooldownManager()
        if not f then return end
        pending = done
        if not hooked then
            hooked = true
            f:HookScript("OnHide", function()
                local fn = pending
                pending = nil
                if fn then fn() end
            end)
        end
    end
    local slots = #(ns.StackSlots())
    local function Note(id)
        local any = false
        for slot = 1, slots do if ns.StackBuffOn(id, slot) then any = true end end
        if not any or not ns.StackCdmState then return end
        local state = ns.StackCdmState(id)
        local e = ns.StackEntry and ns.StackEntry(id)
        local guessed = e and e.signal ~= nil
        if state == "untracked" then
            return guessed and Tr["Not in the Cooldown Manager: in combat only estimated."]
                    or Tr["Not in the Cooldown Manager: shown only out of combat."],
                { label = Tr["Track it"], click = Track,
                  tip = Tr["Opens the Cooldown Manager. Drag the buff into Tracked Buffs (or Tracked Bars) and "
                      .. "the row reads its stacks there in combat, where the game hides your buffs."] }
        elseif state == "unavailable" then
            return guessed and Tr["The Cooldown Manager cannot track it: in combat only estimated."]
                or Tr["The Cooldown Manager cannot track it: shown only out of combat."]
        end
    end
    local className, class = UnitClass("player")
    local mineRows = {}
    for _, e in ipairs(ns.RESOURCE_STACKS or {}) do
        if e.class == class then
            table.insert(mineRows, { id = e.id, label = NAME[e.id] or e.label, line = ABOUT[e.id],
                note = function() return Note(e.id) end,
                icon = function() return ns.StackIcon(e.id) end })
        end
    end
    -- (2026-12-09, the user's: "remove the text field, instead make it
    -- fully interactive via the /cdm menu (drag and drop)") the player's
    -- own, a row each, added on the Cooldown Manager's Resource bar tray
    -- (cooldowns/stacktray.lua); then a row saying so, its button opening it
    local addRow = { id = "own+", add = true, label = Tr["Your own buffs"],
        line = Tr["Drag buffs onto the Cooldown Manager's Resource bar tray, or a spell here from your spellbook."],
        icon = function() return 134400 end,
        note = function()
            if not (ns.OpenCooldownManager and C_CooldownViewer) then return end
            local full = #(ns.StackOwns()) >= (ns.STACK_OWN_MOST or 6)
            return full and Tr["As many as the tray holds. Remove one to add another."] or nil,
                { label = Tr["Open it"], click = Track,
                  tip = Tr["Opens the Cooldown Manager. Drag a buff from its lists onto the Resource bar tray "
                      .. "at its foot; there the mouse wheel sets its segments and a right-click removes it."] }
        end }
    local function Rows()
        local rows = {}
        for _, r in ipairs(mineRows) do rows[#rows + 1] = r end
        for _, e in ipairs(ns.StackOwns and ns.StackOwns() or {}) do
            local id = e.id
            rows[#rows + 1] = { id = id, own = true, label = e.name,
                note = function() return Note(id) end,
                icon = function() return ns.StackIcon(id) or Texture(tonumber(e.name) or e.name) end }
        end
        rows[#rows + 1] = addRow
        return rows
    end
    local function ByGroup() return select(3, ns.StackSlots()) == "group" end
    return { kind = "ledger", key = "barStackBuffs", label = Tr["Buff stacks"], head = Tr["Buff"],
        line = format("%s  \194\183  %s", className or "",
            ByGroup() and Tr["Counted as your class resource on each talent group. Kept for this character."]
                or Tr["Counted as your class resource on each spec. Kept for this character."]),
        tip = Tr["The buffs whose stacks count as your class resource, ticked for each talent group (or spec). "
            .. "Your own buffs come first when ticked. Kept for this character."],
        rows = Rows,
        cols = function()
            local list, now = ns.StackSlots()
            return list, now
        end,
        on = function(id, slot) return ns.StackBuffOn(id, slot) end,
        set = function(id, slot, on) ns.SetStackBuffOn(id, slot, on) end,
        mute = {
            on = function(id) return ns.StackMuted(id) end,
            set = function(id, muted) ns.SetStackMuted(id, muted) end,
            title = Tr["Run-out sound"],
            tip = Tr["The sound of the sweep as this buff runs out. Click to mute it for this buff alone; "
                .. "its gained and full sounds still play, and the other buffs' too."],
            head = Tr["The sound of the sweep as a buff on the row runs out, buff by buff. Gained and full "
                .. "sounds are not muted here."] },
        own = {
            most = function(id)
                local e = ns.StackOwnOf and ns.StackOwnOf(id)
                return e and e.max or 5
            end,
            step = function(id, d) if ns.StepStackOwn then ns.StepStackOwn(id, d) end end,
            remove = function(id) if ns.RemoveStackOwn then ns.RemoveStackOwn(id) end end,
            take = function(thing) return ns.TakeStackOwn and ns.TakeStackOwn(thing) end,
            mostTip = Tr["How many segments this buff has."],
            removeTip = Tr["Remove it from your own buffs."] } }
end
ns.StackLedgerSpec = StackBuffs          -- (the harness's: a class's own)

-- (2026-12-13, the user's) the Side panel's Zone tab card, built for its
-- page and again for the Quests page's Zone tab sheet ("copies its settings
-- over for congruency"; shown there while the tab is on): its switch in
-- its head, its options in Look and Behaviour tabs. id: the Side panel's
-- (its card on Modules); the copy has none.
local function ZoneTab(home)
    local g = Part(home and "side/zone" or nil, Tr["Zone tab"], false,
        Needs("side", Check("sideZone", Tr["Zone tab"],
            Tr["The zone's map in the panel, the minimap taking over as you zoom in close, and the "
            .. "quests of the zone you are in beside it. In an instance, the minimap."])),
        {
            Group(Tr["Zone tab"],
                { kind = "tab", title = Tr["Look"] },
                -- (2026-12-01, the user's) the Guide's route on the zone's map
                Choice("zoneRoute", Tr["Map"], {
                    { "well", Tr["In the well"], Tr["The zone's map, the list beside it."] },
                    { "wide", Tr["Wide"], Tr["The zone's map over the list too; the Guide's step in a row "
                        .. "under it."] },
                }, Tr["Where the zone's map sits; its corner button switches it too."]),
                Check("zoneRouteMarks", Tr["Route on the map"],
                    Tr["The Guide's quests on the zone's map, in its order, a line from you through "
                    .. "them. The list's rows keep their numbers either way. With the Guide only; the "
                    .. "tab's own button switches it too."]),
                -- (2026-12-01, the user's)
                { kind = "slider", key = "zoneRouteScale", label = Tr["Map icon size"], min = 0.6,
                    max = 1.8, step = 0.05, tip = Tr["The route map's stops and your arrow, against "
                    .. "their usual size."],
                    text = function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end },
                Check("zoneCoords", Tr["Coordinates"],
                    Tr["Where you stand, after the subzone over the list. The tab's controls switch "
                    .. "it too."]),
                Slider("zoneFontSize", Tr["Text size"], 9, 14, 1,
                    Tr["The list's text, in points; its rows follow. The tab's controls step it too."]),
                { kind = "tab", title = Tr["Behaviour"] },
                Choice("zoneSort", Tr["Sort"], {
                    { "log", Tr["Quest log"], Tr["As your quest log orders them."] },
                    { "distance", Tr["Distance"], Tr["The nearest quests first, by the game's objective "
                        .. "markers on the map."] },
                    { "guide", Tr["Guide"], Tr["What to do next for experience: quests to take near you, "
                        .. "then quick work, hand-ins and wide work, nearest first. Needs QuestieDB."] },
                }, Tr["How the zone's quests are ordered; the waypoint's quest stays first. The tab's "
                    .. "own button changes it too."]),
                Check("zoneGuideWaypoint", Tr["Guide sets the waypoint"],
                    Tr["While the Guide is shown, the waypoint follows the head of its list: a quest "
                    .. "to take points at its giver. A waypoint you set yourself is left alone until "
                    .. "you clear it."]),
                Check("zoneGuidePicks", Tr["Guide lists quests to take"],
                    Tr["The Guide lists quests to take near you, not only your log's. The tab's "
                    .. "controls switch it too."]),
                -- (2026-12-04, the user's)
                Slider("zoneWidePriority", Tr["Wide work first up to"], 0, 30, 1,
                    Tr["Among the Guide's wide work (kills or loot over a wide area), quests with no "
                    .. "more than this many left to do, over all their objectives, go before those "
                    .. "with more. 0: by distance only."],
                    function(v) return v == 0 and Tr["Off"] or tostring(v) end),
                -- (2026-12-06, the user's) the column's dual gathering button
                { kind = "sub", title = Tr["Dual gathering"] },
                Slider("gatherYards", Tr["Switch every"], 25, 400, 25,
                    Tr["With the tab's dual gathering button on, Find Herbs and Find Minerals take turns "
                    .. "on the minimap: the other one each time you have gone this far. Never in combat, "
                    .. "while casting or in a form that cannot cast it."],
                    function(v) return format(Tr["%d yards"], v) end)),
        })
    if not home then g.when = function() return ns.db.side and ns.db.sideZone and true or false end end
    return g
end

local function ClassResource()
    local function Resource() return (ns.db.barLowRow or "resource") == "resource" end
    local function Swing() return Resource() and ns.db.barSwingUnder == true end
    local function Both() return Resource() and ns.db.barCastOver == "both" or Swing() end
    local pct = function(v) return string.format("%d%%", v) end
    -- (2026-12-08, the user's pick B of /workspace/section-tabs-sheet.png:
    -- "some option wells, such as long resource bar, are too full of
    -- options ... indexed tabs under the sections title") its options in
    -- tabs ({ kind = "tab" } marks where each starts: options/window.lua)
    local items = {
        { kind = "tab", title = Tr["Class resource"],
            tip = Tr["While the row shows your class resource (Shows above)."] },
        -- (2026-12-07, the user's) bars/spare.lua's Instanced
        Check("barKeepInInstance", Tr["Prioritise resource in instances"],
            Tr["In instances your class resource stays on the row out of combat too, except while you eat "
                .. "or drink."]),
        -- (2026-12-10, the user's pick B of /workspace/resource-empty-mockup.gif)
        Check("barEmptySweep", Tr["Sweep when empty"], Tr["While the class resource is at 0, a soft light "
            .. "sweeps along the empty row, in its colour."]),
        -- (2026-12-11, the user's: "can tracked buffs usual cdm icon be
        -- hidden if the spell/buff is on the long resource bar?")
        Check("barStackHideCdm", Tr["Hide its Cooldown Manager icon"], Tr["While the row shows a buff, its "
            .. "icon among the Cooldown Manager's tracked buffs or bars is hidden. It stays tracked there: "
            .. "in combat the row reads its stacks from it."]),
        StackBuffs(),
        { kind = "tab", title = Tr["While casting"] },
        Choice("barCastOver", Tr["While casting"], {
            { "cover", Tr["The cast covers it"], Tr["Your cast bar takes the whole row while you cast."] },
            { "both", Tr["Both"], Tr["The class resource stays over the cast, in its own colour, "
                .. "tinted by the cast where it has passed; the spell's name and time on top."] },
        }, Tr["What the row shows while you cast, when it shows your class resource."]),
        Slider("barCastTint", Tr["Tint"], 0, 60, 5, Tr["How far the cast's colour (or the swing timer's) tints "
            .. "the lit points where it has passed. At 0 they keep their own colour."], pct),
        Slider("barCastSpent", Tr["Empty points"], 0, 100, 5, Tr["How much of the cast's colour (or the swing "
            .. "timer's) the empty points take where it has passed, so it reads across the row. At 0 they stay "
            .. "dark."], pct),
        -- (2026-12-07, the user's) its sounds (sounds.lua)
        { kind = "tab", title = Tr["Sounds"] },
        Check("resourceSound", Tr["Sounds"], Tr["A sound as the class resource fills up: a short one as a point "
            .. "is gained, a fuller one as it is full, a falling one as it empties."]),
        Needs("resourceSound", Check("resourceSoundBusy", Tr["Only in combat or instances"],
            Tr["Out of a fight and outside dungeons, raids and battlegrounds, the resource stays quiet."])),
        Needs("resourceSound", Check("resourceSoundGain", Tr["Also as a point is gained"],
            Tr["The short sound for each point. Off: only the sound as it is full."])),
        Needs("resourceSound", SoundChoice("resourceGain", Tr["Point gained"], SOUND_TIP)),
        Needs("resourceSound", SoundChoice("resourceMax", Tr["Full"], SOUND_TIP)),
        -- (2026-12-07, the user's) as it empties
        Needs("resourceSound", Check("resourceSoundEmpty", Tr["Also as it empties"],
            Tr["A falling sound as the last point is spent or the buff runs out."])),
        Needs("resourceSound", SoundChoice("resourceEmpty", Tr["Empty"], SOUND_TIP)),
        Needs("resourceSoundEmpty", Check("resourceSoundEmptyRepeat", Tr["Repeat with the sweep"],
            Tr["The empty sound again with each pass of the sweep, until a point comes back. "
                .. "Silent in a fight where the game hides the count."])),
        Needs("resourceSound", Channel("resourceSoundChannel",
            Tr["Which of the game's volume sliders the class resource's sounds follow. Master: only the "
                .. "master volume, however low the others are."])),
        Button(Tr["Play them"], function()
            ns.PlaySound("resourceGain")
            if C_Timer and C_Timer.After then
                C_Timer.After(0.5, function() ns.PlaySound("resourceGain") end)
                C_Timer.After(1.1, function() ns.PlaySound("resourceMax") end)
                C_Timer.After(2.1, function() ns.PlaySound("resourceEmpty") end)
            end
        end, Tr["Hear two points gained, then full, then empty."]),
    }
    -- (Forever: the swing timer is its) after While casting
    if ns.SwingTimerAvailable and ns.SwingTimerAvailable() then
        local at = #items + 1
        for i, it in ipairs(items) do if it.key == "barCastOver" then at = i + 1 end end
        table.insert(items, at, Check("barSwingUnder", Tr["Swing timer under it"],
            Tr["Your swing timer runs under the class resource and tints it up to the next swing, in the swing "
                .. "timer's colour. A cast over it takes its place while you cast."]))
    end
    local out = {}
    for _, it in ipairs(items) do
        if it.kind ~= "sub" and it.kind ~= "tab" then
            it.can = (it.key == "barCastTint" or it.key == "barCastSpent") and Both
                or Resource
        end
        out[#out + 1] = it
    end
    -- (2026-12-05) what takes the row while it is free (bars/spare.lua), in
    -- this order: (2026-12-08, the user's: "'Spare Row' is technically part
    -- of the long resource bar section") its last tab
    for _, it in ipairs({
        { kind = "tab", title = Tr["Spare row"], tip = Tr["While the row has nothing to show (out of combat, or a "
            .. "class without the resource), the first of these with something to say takes it, in this order."] },
        Check("barSpareFood", Tr["Eating and drinking"],
            Tr["The food or drink's time left, filling as your health or mana comes back."]),
        Check("barSpareQuest", Tr["Quest timers"],
            Tr["A timed or escort quest's name and the time left."]),
        Check("barSpareFlight", Tr["Flights"],
            Tr["Where you are flying to, and the time left once you have flown that route "
                .. "before."]),
        Check("barSpareWeapon", Tr["Weapon buffs"],
            Tr["A poison, oil, stone or imbue: its time left, amber under two minutes; out of "
                .. "combat and away from towns, one that has run out."]),
        Check("barSparePet", Tr["Pet happiness"],
            Tr["Hunters: your pet when it is not happy, and Feed Pet's time left."]),
        Check("barSpareAmmo", Tr["Ammo"],
            Tr["Hunters: your ammo against the Ammo gauge's full mark (Corner strips)."]),
    }) do out[#out + 1] = it end
    return out
end
local cdmLook = {}               -- by viewer letter: CooldownTab's look specs
function ns.CdmLookSpecs(letter) return cdmLook[letter] end
-- (2026-12-05) the texts' outline, their nudges, and the sweep's choices
local function CdmOutline(K)
    return Choice(K("Outline"), Tr["Outline"], {
        { "OUTLINE", Tr["Outline"], Tr["A thin dark edge round each letter."] },
        { "THICKOUTLINE", Tr["Thick outline"], Tr["A heavier edge: easier over a bright icon."] },
        { "SHADOW", Tr["Drop shadow"], Tr["No edge: a soft drop shadow under the letters."] },
    }, Tr["How the texts stand out from what is under them."])
end
local function Nudge(key, label, tip)
    return { kind = "slider", key = key, label = label, min = -20, max = 20, step = 1, tip = tip,
        text = function(n) return string.format(Tr["%d px"], n) end }
end
-- every viewer's tab: the simulation at its tabs' right, its fade on Visibility
local function CdmSimulate()
    return Check("simCdm", Tr["Simulate cooldowns"],
        Tr["Show every viewer's icons and bars as these options draw them, without a fight: your own spells or "
        .. "a random full set, cooling down, with charges and stacks, buffs coming and going. A small "
        .. "panel on the right sets what they show."])
end
-- its place: movers.lua's sliders, on Position after its layout
local function CdmPlace(groups, letter)
    for _, g in ipairs(ns.ConsolePlaceGroups(Group, { { "cdm" .. letter, Tr["Place"] } })) do
        g.tip = Tr["Drag it in Edit Mode, where it wears a blue mover, or set it here."]
        g.sheet = "position"
        table.insert(groups, 2, g)
    end
end
local function CooldownTab(v)
    local letter, id, name = v[1], v[2], v[3]
    local function K(field) return "cdm" .. letter .. field end
    -- an option its layout does not use: off the page meanwhile (greyed on
    -- the mover's popup)
    local function When(field, value, spec)
        spec.can = function() return ns.db[K(field)] == value end
        spec.hide = true
        return spec
    end
    local px = function(n) return string.format(Tr["%d px"], n) end
    local function Positions(below)
        local out = {
            { "bottomright", Tr["Bottom right"] }, { "topright", Tr["Top right"] }, { "bottomleft", Tr["Bottom left"] },
            { "topleft", Tr["Top left"] }, { "center", Tr["Centre"] },
        }
        if below then table.insert(out, { "below", Tr["Below"], Tr["Under the icon, outside it."] }) end
        return out
    end
    -- its look: on the page's Layout and Icons groups, and on its mover's
    -- popup in Edit Mode (movers.lua, ns.CdmLookSpecs), the same specs
    local look = {
        Choice(K("Layout"), Tr["Layout"], {
            { "bar", Tr["Bar"], Tr["Rows of icons, across or down."] },
            { "arch", Tr["Arch"], Tr["One arc of icons, standing upright."] },
        }, Tr["How its icons stand."]),
        When("Layout", "bar", Choice(K("Orient"), Tr["Bar runs"], {
            { "across", Tr["Across"], Tr["Left to right; another row above."] },
            { "down", Tr["Down"], Tr["Top to bottom; another column to the right."] },
        }, Tr["A bar's direction."])),
        When("Layout", "bar", Choice(K("Grows"), Tr["Grows"], {
            { "middle", Tr["From the middle"], Tr["Centred on its place: it widens both ways as icons come."] },
            { "right", Tr["To the right"], Tr["Its left end stays put: icons come on its right. A short row lines "
                .. "up at the left."] },
            { "left", Tr["To the left"], Tr["Its right end stays put: icons come on its left. A short row lines "
                .. "up at the right."] },
        }, Tr["Which way the bar widens as icons come and go. Fill order still says where the first stands."])),
        When("Layout", "bar", Slider(K("PerRow"), Tr["Icons per row"], 0, 20, 1,
            Tr["A row this long, then another. All in one row at 0."],
            function(n) return n == 0 and Tr["One row"] or tostring(n) end)),
        When("Layout", "arch", Slider(K("Span"), Tr["Arch span"], 60, 240, 5,
            Tr["How far round the arc reaches, end to end: wider is flatter for the same icons."],
            function(n) return string.format("%d°", n) end)),
        When("Layout", "arch", Choice(K("Opens"), Tr["Arch bends"], {
            { "up", Tr["Up"], Tr["Its middle highest, its ends lower: an arch."] },
            { "down", Tr["Down"], Tr["Its middle lowest, its ends higher: a bowl."] },
        }, Tr["Which way the arc curves."])),
        Choice(K("Shape"), Tr["Shape"], {
            { "round", Tr["Round medallion"], Tr["Round, in a gold rim, its sweep round."] },
            { "rounded", Tr["Rounded square"], Tr["A square with soft corners, in a gold rim."] },
            { "square", Tr["Square"], Tr["Square, in a gold rim."] },
            { "bare", Tr["Bare"], Tr["The icon alone, square, no rim."] },
        }, Tr["Each icon's shape; its sweep and out-of-range tint follow it."]),
        Slider(K("Size"), Tr["Size"], 16, 80, 1, Tr["Each icon's width."], px),
        Slider(K("Spacing"), Tr["Spacing"], 0, 30, 1, Tr["Between icons, and between rows."], px),
    }
    -- (Essential and Utility) icons there only while cooling down: on the
    -- page's Cooldowns group, and last on the Edit Mode popup's look
    if letter ~= "B" then
        local only = Check(K("OnlyCooling"), Tr["Only while cooling down"],
            Tr["A spell's icon shows only while it is on its own cooldown: not for the global cooldown, nor "
                .. "while a charge is left. Its place stays empty meanwhile. All show while the Cooldown "
                .. "Manager or Edit Mode is open."])
        table.insert(look, only)
        look.only = only
    end
    cdmLook[letter] = look
    local groups = {
        On("position", Group(Tr["Layout"],
            look[1], look[2], look[3], look[4], look[5], look[6],
            Choice(K("Order"), Tr["Fill order"], {
                { "middle", Tr["Middle out"], Tr["The first in the middle, then right of it, then left, outward."] },
                { "start", Tr["From the start"], Tr["The first at the left, or the top."] },
                { "finish", Tr["From the end"], Tr["The first at the right, or the bottom."] },
            }, Tr["The order is the Cooldown Manager's own, as you drag spells in it (/cdm): this is where its first "
                .. "stands."]),
            Check(K("Gaps"), Tr["Close gaps"],
                Tr["An icon that is hidden (a buff not up) leaves no hole: the others close ranks as it comes and "
                    .. "goes, "
                .. "in combat too. Off, each keeps its place."]))),
        On("look", Group(Tr["Icons"],
            look[7], look[8], look[9])),
        On("elements", Group(Tr["Text"],
            Choice(K("CdSize"), Tr["Cooldown number size"], TextSizes({ 0, Tr["Hidden"],
                Tr["The sweep alone says how long."] }),
                Tr["The time left on a cooling-down icon."]),
            Choice(K("CdPos"), Tr["Cooldown number at"], {
                { "center", Tr["Centre"] }, { "top", Tr["Top"] }, { "bottom", Tr["Bottom"] },
            }, Tr["Where the time left stands on the icon."]),
            Choice(K("CountSize"), Tr["Charges and stacks size"], TextSizes({ 0, Tr["Hidden"],
                Tr["No count on the icon."] }),
                Tr["A spell's charges, a buff's stacks."]),
            Choice(K("CountPos"), Tr["Charges and stacks at"], Positions(true), Tr["Where the count stands."]),
            Color(K("CdColour"), Tr["Cooldown number colour"], Tr["The time left's colour."]),
            Color(K("CountColour"), Tr["Charges and stacks colour"], Tr["The count's colour."]),
            CdmOutline(K),
            Nudge(K("CdX"), Tr["Cooldown number across"], Tr["Moves the time left right, or left below 0."]),
            Nudge(K("CdY"), Tr["Cooldown number up"], Tr["Moves the time left up, or down below 0."]),
            Nudge(K("CountX"), Tr["Charges and stacks across"], Tr["Moves the count right, or left below 0."]),
            Nudge(K("CountY"), Tr["Charges and stacks up"], Tr["Moves the count up, or down below 0."]))),
        On("elements", Packed(Tr["Cooldowns"],
            Check(K("Swipe"), Tr["Sweep"], Tr["The dark sweep over a cooling-down icon."]),
            Needs(K("Swipe"), Choice(K("Sweep"), Tr["Sweep style"], {
                { "radial", Tr["Radial"], Tr["Round, as a clock's hand."] },
                { "line", Tr["Line"], Tr["A line across the icon, going down from the top as it runs."] },
            }, Tr["Radial: round, as a clock. Line: a line down the icon."])),
            Needs(K("Swipe"), Check(K("Invert"), Tr["Inverted shade"],
                Tr["The shade over the time gone: the icon darkens as it runs."])),
            Needs(K("Swipe"), Slider(K("Shade"), Tr["Shade darkness"], 0, 1, 0.05, Tr["0%: no shade."],
                function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end)),
            Needs(K("Swipe"), Check(K("Edge"), Tr["Sweep edge"],
                Tr["A bright line along the round sweep's leading edge."])),
            Check(K("Flash"), Tr["Flash when ready"], Tr["The flash an icon gives as its cooldown ends."]),
            Check(K("CdColor"), Tr["Colour as it ends"], Tr["The cooldown number red under 3 seconds."]),
            Check(K("Pulse"), Tr["Pulse, last 3 s"], Tr["The icon throbs in its last 3 seconds."]),
            look.only,
            Check(K("Desat"), Tr["Grey while cooling down"],
                Tr["The game greys an icon while its spell cools down. Off, it keeps its colour."]),
            Check(K("Range"), Tr["Out-of-range tint"],
                Tr["A red tint over a spell whose target is out of its range."]),
            Check(K("Tips"), Tr["Tooltips"], Tr["The spell's tooltip with the pointer over its icon."]))),
    }
    CdmPlace(groups, letter)
    return {
        id = id, name = name, intro = Tr["Kept per profile."], aside = CdmSimulate(),
        enabled = function() return ns.db.cdmWindow and ns.db.cdmDisplay and true or false end,
        groups = groups,
    }
end

-- The tracked bars' tab: a bar each, so options of their own (settings.lua's
-- CDM_BAR_FIELDS, keyed cdmT<field>). Its look is on its mover's popup too.
local function BarsTab(v)
    local letter, id, name = v[1], v[2], v[3]
    local function K(field) return "cdm" .. letter .. field end
    local px = function(n) return string.format(Tr["%d px"], n) end
    local look = {
        Choice(K("Grow"), Tr["Grows"], {
            { "up", Tr["Up"], Tr["The first bar at the bottom, the next above it."] },
            { "down", Tr["Down"], Tr["The first bar at the top, the next below it."] },
        }, Tr["Which way the column runs from its first bar, which stays where it is."]),
        Slider(K("Width"), Tr["Width"], 80, 400, 5, Tr["Each bar's width, its icon included."], px),
        Slider(K("Size"), Tr["Height"], 12, 48, 1, Tr["Each bar's height; its icon is as tall."], px),
        Slider(K("Spacing"), Tr["Spacing"], 0, 20, 1, Tr["Between bars."], px),
        Choice(K("Icon"), Tr["Icon"], {
            { "left", Tr["On the left"] },
            { "right", Tr["On the right"] },
            { "none", Tr["None"], Tr["The bar alone, its full width."] },
        }, Tr["The spell's icon at one end of its bar."]),
        Choice(K("Shape"), Tr["Icon shape"], {
            { "round", Tr["Round medallion"], Tr["Round, in a gold rim."] },
            { "rounded", Tr["Rounded square"], Tr["A square with soft corners, in a gold rim."] },
            { "square", Tr["Square"], Tr["Square, in a gold rim."] },
            { "bare", Tr["Bare"], Tr["The icon alone, square, no rim."] },
        }, Tr["The icon's shape."]),
    }
    cdmLook[letter] = look
    local groups = {
        On("look", Group(Tr["Bars"],
            look[1], look[2], look[3], look[4],
            Check(K("Gaps"), Tr["Close gaps"],
                Tr["A bar whose buff is not up leaves no hole: the others close ranks as it comes and goes, in combat "
                .. "too. Off, each keeps its place."]))),
        On("look", Group(Tr["Icon"], look[5], look[6])),
        On("elements", Group(Tr["Text"],
            Choice(K("NameSize"), Tr["Name size"], TextSizes({ 0, Tr["Hidden"],
                Tr["The bar without its spell's name."] }),
                Tr["The spell's name, on its bar."]),
            Choice(K("TimeSize"), Tr["Time left size"], TextSizes({ 0, Tr["Hidden"],
                Tr["The bar alone says how long."] }),
                Tr["The time left, at the bar's end."]),
            Choice(K("CountSize"), Tr["Stacks size"], TextSizes({ 0, Tr["Hidden"], Tr["No count on the icon."] }),
                Tr["A buff's stacks, on its icon."]),
            Color(K("NameColour"), Tr["Name colour"], Tr["The spell's name's colour."]),
            Color(K("TimeColour"), Tr["Time left colour"], Tr["The time left's colour."]),
            Color(K("CountColour"), Tr["Stacks colour"], Tr["The count's colour."]),
            CdmOutline(K),
            Nudge(K("NameX"), Tr["Name across"], Tr["Moves the name right, or left below 0."]),
            Nudge(K("NameY"), Tr["Name up"], Tr["Moves the name up, or down below 0."]),
            Nudge(K("TimeX"), Tr["Time left across"], Tr["Moves the time left right, or left below 0."]),
            Nudge(K("TimeY"), Tr["Time left up"], Tr["Moves the time left up, or down below 0."]),
            Check(K("Tips"), Tr["Tooltips"], Tr["The spell's tooltip with the pointer over its bar."]))),
    }
    CdmPlace(groups, letter)
    return {
        id = id, name = name, intro = Tr["Kept per profile."], aside = CdmSimulate(),
        enabled = function() return ns.db.cdmWindow and ns.db.cdmDisplay and true or false end,
        groups = groups,
    }
end

-- How far a group's frames reach before they fade: who, the group's.
local RANGE_WORDS = {
    group = { Tr["Never fade group frames based on distance."],
        Tr["Fade group frames when members move beyond the chosen distance."] },
    party = { Tr["Never fade party frames based on distance."],
        Tr["Fade party frames when members move beyond the chosen distance."] },
    raid = { Tr["Never fade raid frames based on distance."],
        Tr["Fade raid frames when members move beyond the chosen distance."] },
    ["battleground team"] = { Tr["Never fade battleground team frames based on distance."],
        Tr["Fade battleground team frames when members move beyond the chosen distance."] },
}
local function Range(key, who)
    return Choice(key, Tr["Fade out of range"], {
        { 40, Tr["40 yards"], Tr["Standard spell and healing range."] },
        { 30, Tr["30 yards"], Tr["Mid-range distance."] },
        { 20, Tr["20 yards"], Tr["Short distance."] },
        { 10, Tr["10 yards"], Tr["Melee and interaction distance."] },
        { 0, Tr["Disabled"], RANGE_WORDS[who][1] },
    }, RANGE_WORDS[who][2])
end
-- a debuff's type (console/auras.lua's DISPEL_TYPES) as the options name it
local DISPEL_NAMES = { Magic = Tr["Magic"], Curse = Tr["Curse"], Poison = Tr["Poison"], Disease = Tr["Disease"],
    Bleed = Tr["Bleed"] }
local function Glow(key)
    return Check(key, Tr["Dispel glow on frame borders"],
        Tr["Glow the frame's border in the debuff's color (purple for Curse, green for Poison, etc.) when an ally has "
        .. "a debuff you can dispel. Which types, and their colours: Unit Frames > General > Highlights."])
end
local function Threat(key)
    return Check(key, Tr["Aggro glow on frame borders"],
        Tr["Glow the frame's border while that unit has aggro: something is attacking it. A dispel glow comes first. "
        .. "Its colour: Unit Frames > General > Highlights."])
end
-- The Highlights group (Unit Frames > General; "Glows" until 2026-11-21): the types the player
-- dispels, each one's on and colour, and the aggro glow's colour.
local function Glows()
    local items = {
        { kind = "note", text = function()
            local types, spells = ns.PlayerDispels()
            if not types[1] then return Tr["You dispel nothing: none of your spells removes a debuff."] end
            local names = {}
            for k, t in ipairs(types) do names[k] = DISPEL_NAMES[t] or t end
            return format(Tr["You dispel %s  (%s)."], table.concat(names, ", "), table.concat(spells, ", "))
        end },
        Choice("dispelStyle", Tr["Show a dispel as"], {
            { "glow", Tr["Border glow"], Tr["The frame's border glows in the debuff's colour."] },
            { "health", Tr["Health colour"], Tr["The health bar takes the debuff's colour instead of a glow."] },
        }, Tr["How a frame shows a debuff you can dispel: a glow round its border, or its health bar in the "
            .. "debuff's colour."]),
    }
    for _, t in ipairs(ns.DISPEL_TYPES) do
        local name = DISPEL_NAMES[t] or t
        local check = Check("dispel" .. t, name, format(Tr["Glow for a %s debuff. A type none of your spells "
            .. "dispels never glows."], name))
        check.can = function()
            for _, have in ipairs((ns.PlayerDispels())) do if have == t then return true end end
            return false
        end
        check.beside = Color("dispelColor" .. t, format(Tr["%s colour"], name),
            format(Tr["The glow's colour for a %s debuff."], name))
        check.beside.can = check.can
        table.insert(items, check)
    end
    table.insert(items, Color("threatColor", Tr["Aggro colour"], Tr["The aggro glow's colour."]))
    table.insert(items, Button(Tr["Reset colours"], function()
        for _, t in ipairs(ns.DISPEL_TYPES) do ns.SetOption("dispelColor" .. t, ns.OptionBase("dispelColor" .. t)) end
        ns.SetOption("threatColor", ns.OptionBase("threatColor"))
    end, Tr["Every glow's colour back to its first."]))
    return Group(Tr["Highlights"], unpack(items))
end
local CC_TIPS = {
    the = Tr["Display a large icon in the middle of the frame with a radial timer sweep when the unit is "
        .. "affected by CC."],
    ["a member's"] = Tr["Display a large icon in the middle of a member's frame with a radial timer sweep when the "
        .. "unit is affected by CC."],
    ["an enemy's"] = Tr["Display a large icon in the middle of an enemy's frame with a radial timer sweep when the "
        .. "unit is affected by CC."],
}
local function CC(key, whose)
    return Check(key, Tr["Crowd control center icon"], CC_TIPS[whose])
end
local function BossDebuffs(key)
    return Check(key, Tr["Boss debuffs"],
        Tr["Show a critical boss debuff in the middle of the frame, where crowd control would be; crowd control "
        .. "comes first."])
end
local function Buffs(key)
    return Check(key, Tr["Buffs"],
        Tr["Show a compact row of buffs on the outer corner of the health bar: your own (buffs and HoTs), or every "
        .. "one with From in the editor."])
end
-- where: in the bottom right corner (else the inner corner)
local function Debuffs(key, where)
    return Check(key, Tr["Debuffs"],
        where and Tr["Show a compact row of debuffs in the health bar's bottom right corner: every one, or only "
            .. "yours with From in the editor."]
        or Tr["Show a compact row of debuffs on the inner corner of the health bar: every one, or only yours with "
            .. "From in the editor."])
end
-- The corner minimap's place and size, and its grip's showing.
local function MinimapCorner()
    local groups = Placed("minimap", Tr["In the corner"])
    table.insert(groups[1].items, Check("minimapMoverHover", Tr["Movers only on mouseover"],
        Tr["Hide the corner minimap's header, the bar with the area's name that moves it, until the pointer is "
        .. "over the minimap."]))
    return groups
end
local MOVER_TIPS = {
    Party = Tr["Hide the party frames' tab, the grip that moves them, until the pointer is over them."],
    Raid = Tr["Hide the raid frames' tab, the grip that moves them, until the pointer is over them."],
    Boss = Tr["Hide the boss frames' tab, the grip that moves them, until the pointer is over them."],
    Arena = Tr["Hide the arena frames' tab, the grip that moves them, until the pointer is over them."],
}
local function Movers(key, what)
    return Check(key, Tr["Movers only on mouseover"],
        MOVER_TIPS[what])
end
local function Mine(key, who)
    return Check(key, Tr["Debuffs"],
        who == "a boss" and Tr["Up to three of your own debuffs on a boss, small icons in the health bar's top right "
            .. "corner. From in the editor shows every one instead."]
        or Tr["Up to three of your own debuffs on an enemy, small icons in the health bar's top right corner. "
            .. "From in the editor shows every one instead."])
end

-- ------------------------------------------------------------ Shared
-- Settings > Shared: what many parts have, in one place. Its own options
-- are the shared values (settings.lua's SHARED), which a frame's own choice
-- on its page overrides (marked Own there); the rest are the parts' own
-- options, the same ones, gathered by topic.

-- Every option on the pages by key, with the master that greys it there.
local function Specs(list)
    local specs = {}
    local function Walk(groups, master)
        for _, g in ipairs(groups or {}) do
            if g.switch and not specs[g.switch.key] then specs[g.switch.key] = { spec = g.switch, master = master } end
            for _, spec in ipairs(g.items) do
                if spec.key and not specs[spec.key] then specs[spec.key] = { spec = spec, master = master } end
            end
        end
    end
    for _, page in ipairs(list) do
        Walk(page.groups, page.master)
        for _, tab in ipairs(page.tabs or {}) do Walk(tab.groups, tab.master or page.master) end
    end
    return specs
end

local AURA_COLS = { { label = Tr["All"] }, { label = Tr["Console"] }, { label = Tr["Party"] }, { label = Tr["Raid"] },
    { label = Tr["BG"] }, { label = Tr["Boss"] }, { label = Tr["Arena"] } }
-- a row per piece: the shared key, then each frame set's (false: it has none)
local AURA_ROWS = {
    { label = Tr["Dispel glow"], tip = Tr["The frame's border in the debuff's colour while an ally has one you can "
        .. "dispel."], keys = { "sharedGlow", "auraGlow", "partyGlow", "raidGlow", "bgGlow", false, false } },
    { label = Tr["Aggro glow"], tip = Tr["The frame's border while that unit has aggro."],
        keys = { "sharedThreat", "auraThreat", "partyThreat", "raidThreat", "bgThreat", false, false } },
    { label = Tr["Crowd control"], tip = Tr["A large icon in the middle of the frame while the unit is crowd "
        .. "controlled."], keys = { "sharedCC", "auraCC", "partyCC", "raidCC", "bgCC", false, "arenaCC" } },
    { label = Tr["Buffs"], tip = Tr["A row of buffs on the frame."],
        keys = { "sharedBuffs", "auraBuffs", "partyBuffs", "raidBuffs", "bgBuffs", false, false } },
    { label = Tr["Debuffs"], tip = Tr["A row of debuffs on the frame."],
        keys = { "sharedDebuffs", "auraDebuffs", "partyDebuffs", "raidDebuffs", "bgDebuffs",
            "bossMine", "arenaMine" } },
    { label = Tr["Boss debuffs"], tip = Tr["A critical boss debuff in the middle of the frame."],
        keys = { "sharedBoss", "auraBoss", "partyBoss", "raidBoss", false, false, false } },
}

-- Minimal OoC Mode for the whole Cooldown Manager (cooldowns/display.lua):
-- its switch heading its choices, as the console's
local function CdmMinimal()
    return Tip(Tr["Out of combat, every Cooldown Manager viewer fades away: cooldowns, buffs and bars. Kept per "
            .. "profile."],
        Switched(Check("cdmMinimal", Tr["Minimal OoC Mode"],
                Tr["Out of combat, fade every Cooldown Manager viewer away. Combat always brings them back. While "
                .. "it is on, it takes over from each viewer's own Visibility (Cooldowns); each keeps its fade "
                .. "time."]), Tr["Cooldown Manager: Minimal OoC Mode"],
            Opacity("cdmMinimalAlpha", Tr["Opacity out of combat"],
                Tr["How much of the viewers shows out of combat. 0%: gone, and without tooltips unless mouseover "
                .. "brings them back."]),
            { kind = "check", key = "cdmMinimalTarget", label = Tr["Back with a target"],
                tip = Tr["Whole again while you have a target."] },
            { kind = "check", key = "cdmMinimalHurt", label = Tr["Back when health is not full"],
                tip = Tr["Whole again while your health is below its most."] },
            { kind = "check", key = "cdmMinimalGroup", label = Tr["Back in a group"],
                tip = Tr["Whole again while you are in a party or a raid."] },
            { kind = "check", key = "cdmMinimalMouse", label = Tr["Back on mouseover"],
                tip = Tr["Whole again while the pointer is over a viewer."] }))
end

-- the party and raid boxes' Minimal OoC Mode (groups/box.lua)
local function GroupMinimal()
    return Tip(Tr["Out of combat, the party and raid boxes fade away. Kept per profile."],
        Switched(Check("groupMinimal", Tr["Minimal OoC Mode"],
                Tr["Out of combat, fade the party and raid frames (a battleground's too) away. Combat always "
                    .. "brings them back."]),
            Tr["Group frames: Minimal OoC Mode"],
            Opacity("groupMinimalAlpha", Tr["Opacity out of combat"],
                Tr["How much of the boxes shows out of combat. 0%: gone, and out of the pointer's way unless "
                .. "mouseover brings them back."]),
            Opacity("groupMinimalTitleAlpha", Tr["Title strip opacity"],
                Tr["The strip behind a box's title while the pointer is off the box. 0%: the bare title. The "
                .. "words always show whole."]),
            { kind = "check", key = "groupMinimalHurt", label = Tr["Back when someone is hurt"],
                tip = Tr["Whole again while anyone in your group, you too, is below full health. The dead and "
                .. "offline don't count."] },
            { kind = "check", key = "groupMinimalMouse", label = Tr["Back on mouseover"],
                tip = Tr["Whole again while the pointer is over a box or its tab."] }))
end

local SHARED_NOTE = Tr["A frame's own choice, on its page, wins over a shared one there, and is marked Own."]

-- (2026-11-30, the user's: mockup 3, "Grid by piece") Shared > Auras, Look:
-- how the aura icons on the unit frames look, piece by piece, as the On the
-- frames grid has them (settings.lua's LOOK_PARTS; console/auras.lua draws
-- them). Each piece starts as it was drawn; All moves them all. (Later the
-- same day, the user's) the countdown's place and size are each frame's,
-- on its pieces' Look tab in the unit-frame editor.
local LOOK_COLS = { { label = Tr["All"] }, { label = Tr["Rows"] }, { label = Tr["Crowd control"] },
    { label = Tr["Boss debuff"] } }
local LOOK_SWEEPS = { { "radial", Tr["Radial"], Tr["Round, as a clock's hand."] },
    { "line", Tr["Line"], Tr["A line across the icon, going down from the top as it runs."] } }
local LOOK_SHADES = { { 0, "0%", Tr["No shade: the countdown alone."] }, { 0.2, "20%" }, { 0.4, "40%" },
    { 0.6, "60%" }, { 0.75, "75%" }, { 0.9, "90%" } }
-- a row per part: its keys, the shared then each piece's (false: none)
local function LookRow(part, label, tip, kind, choices)
    local keys = { "look" .. part }
    for _, piece in ipairs(ns.LOOK_PIECES) do
        local has = true
        for _, p in ipairs(ns.LOOK_PARTS) do
            if p[1] == part and p[4] == piece[1] then has = false end
        end
        table.insert(keys, has and ("look" .. piece[2] .. part) or false)
    end
    return { label = label, tip = tip, keys = keys, kind = kind, choices = choices }
end
local function LookGrid()
    local pieces = { false, "row", "cc", "boss" }
    local g = Group(Tr["On the icons"], { kind = "grid", label = Tr["Aura look"], cols = LOOK_COLS,
        colWidth = 96, tipLines = true, rows = {
            { kind = "sample", label = Tr["As each shows"], keys = {},
                sample = function(parent, i) return pieces[i] and ns.AuraSample(parent, pieces[i]) end },
            LookRow("CdColor", Tr["Colour as it ends"], Tr["Red under 3 seconds."]),
            LookRow("Sweep", Tr["Sweep"], Tr["Radial: round, as a clock. Line: a line down the icon."], "choice",
                LOOK_SWEEPS),
            LookRow("Invert", Tr["Inverted shade"], Tr["Darkens as it runs."]),
            LookRow("Shade", Tr["Shade darkness"], Tr["0%: no shade."], "choice", LOOK_SHADES),
            LookRow("Edge", Tr["Sweep edge"], Tr["A bright leading line."]),
            LookRow("Flash", Tr["Flash as it ends"], Tr["As the aura runs out."]),
            LookRow("Pulse", Tr["Pulse, last 3 s"], Tr["The icon throbs."]),
        } })
    g.wide = true
    g.tip = Tr["All sets every icon that has not chosen its own; a gold corner marks one that has. Each starts as "
        .. "it was drawn. The countdown's place and size are each frame's, in the unit-frame editor."]
    return g
end

local function Shared(list)
    local specs = Specs(list)
    -- a part's own options, by key, under a title (greyed with their
    -- page's master, as there)
    local function Mirror(title, keys, tip)
        local items = {}
        for _, key in ipairs(keys) do
            local e = specs[key]
            if e then
                if e.master and not e.spec.needs and e.spec ~= e.master then e.spec.needs = e.master.key end
                table.insert(items, e.spec)
            end
        end
        local g = Group(title, unpack(items))
        g.tip = tip
        return g
    end
    -- (2026-12-02, the user's) one section of subsections: each part's own
    -- options by key under its heading ({ title, keys, tip })
    local function Subsections(title, parts)
        local items = {}
        for _, part in ipairs(parts) do
            table.insert(items, { kind = "sub", title = part[1], tip = part[3] })
            for _, key in ipairs(part[2]) do
                local e = specs[key]
                if e then
                    if e.master and not e.spec.needs and e.spec ~= e.master then e.spec.needs = e.master.key end
                    table.insert(items, e.spec)
                end
            end
        end
        return Group(title, unpack(items))
    end
    local grid = Group(Tr["On the frames"], { kind = "grid", label = Tr["Auras"], cols = AURA_COLS, rows = AURA_ROWS })
    grid.wide = true
    grid.tip = Tr["All sets every frame that has not chosen its own; a gold corner marks one that has."]
    return {
        id = "shared", name = Tr["Shared"],
        tabs = {
            {
                id = "visibility", name = Tr["Visibility & fading"], intro = SHARED_NOTE,
                -- Immersion Mode: each profile's switch and its main choices;
                -- Advanced: every option, those the same ones (a key is one
                -- setting wherever it is shown)
                groups = Concat({
                    On("immersion", ns.consoleBuilt == "reticule"
                        and Mirror(Tr["Console: Minimal OoC Mode"], { "consoleMinimal", "consoleMinimalUnits",
                            "consoleMinimalRest", "consoleMinimalRegen", "consoleMinimalTarget", "consoleMinimalHurt",
                            "consoleMinimalGroup", "consoleMinimalMouse" },
                            Tr["Out of combat, the console fades away but for your player and target frames."])
                        or Tip(Tr["The Reticule's: choose it on Profiles to use it."],
                            Group(Tr["Console: Minimal OoC Mode"]))),
                    -- (2026-12-02, the user's) the chat a section; the side
                    -- panel one of three subsections: what keeps it whole,
                    -- its background, and all of it
                    On("immersion", Mirror(Tr["Chat"], { "chatImmersion", "chatBareCombat" },
                        Tr["The chat bare when idle, its box back on use."])),
                    On("immersion", Subsections(Tr["Side panel"], {
                        { Tr["General"], { "sideShowCombat", "sideShowTarget", "sideShowMouse" },
                            Tr["What keeps the panel whole, for the background's dim and the global fade alike."] },
                        { Tr["Background"], { "sideImmersion", "sideFadedAlpha" },
                            Tr["Only the panel's background dims when idle; its text, buttons and tabs stay."] },
                        { Tr["Global fade"], { "sideAutoHide", "sideHideAfter", "sideHideAlpha",
                            "sideHideExclude" },
                            Tr["All of the panel fades when left alone, but the glyph of the tab it shows."] },
                    })),
                    On("immersion", GroupMinimal()),
                    On("immersion", CdmMinimal()),
                }, AllOn("advanced", {
                    Group(Tr["Every frame"],
                        Check("moverHover", Tr["Movers only on mouseover"],
                            Tr["Hide each box's tab, the grip that moves it, and the corner minimap's, until the "
                            .. "pointer is over it."]),
                        Range("rangeFade", "group")),
                    Mirror(Tr["Console"], { "consoleFade", "consoleFadedAlpha", "consoleShowCombat",
                        "consoleShowTarget", "consoleShowHurt", "consoleShowGroup", "consoleShowMouse",
                        "consoleAlpha", "consoleFadeIn", "consoleFadeOut", "consoleMinimal", "consoleMinimalUnits",
                        "consoleMinimalRest", "consoleMinimalRegen", "consoleMinimalTarget", "consoleMinimalHurt",
                        "consoleMinimalGroup", "consoleMinimalMouse" }),
                    Mirror(Tr["Overhead"], { "overheadAlpha", "overheadFadeIn", "overheadFadeOut", "overheadRowVis",
                        "overheadRowFaded", "overheadRowFadeTime" }),
                    Mirror(Tr["Action bars"], { "visibility", "extraVisibility" }),
                    CdmMinimal(),
                    GroupMinimal(),
                    Mirror(Tr["Quest tracker, full view"], { "questsFullMouseover", "questsFullCombat" }),
                    Mirror(Tr["Quest tracker, minimal view"], { "questsMinimalMouseover", "questsMinimalCombat" }),
                    Mirror(Tr["Edge Draw"], { "trayDelay" }),
                    Mirror(Tr["Chat"], { "chatImmersion", "chatBareCombat", "chatBareDelay", "chatBands" }),
                    Mirror(Tr["Side panel: general"], { "sideShowCombat", "sideShowTarget", "sideShowHurt",
                        "sideShowGroup", "sideShowMouse", "sideFadeIn", "sideFadeOut" }),
                    Mirror(Tr["Side panel: background"], { "sideImmersion", "sideFadedAlpha" }),
                    Mirror(Tr["Side panel: global fade"], { "sideAutoHide", "sideHideAfter", "sideHideAlpha",
                        "sideHideExclude" }),
                })),
            },
            {
                id = "auras", name = Tr["Auras"], intro = SHARED_NOTE,
                groups = { On("general", grid), On("general", Glows()),
                    On("general", Mirror(Tr["Blizzard's auras"], { "blizzardAuras" })), On("look", LookGrid()) },
            },
            {
                -- (2026-12-01, the user's: out of Console, into Shared) the
                -- minimap in the screen's corner, where it always is now: its
                -- size and place, and its movers
                id = "minimap", name = Tr["Minimap"],
                intro = Tr["Kept per profile. The minimap in the screen's corner, on the Reticule and Unbound."],
                enabled = function() return ns.MinimapMoves and ns.MinimapMoves() end,
                groups = MinimapCorner(),
            },
            {
                -- (2026-11-30, the user's) every sound of MedalUI's own: the
                -- skill up's options live here; the Roll window's are its
                -- page's, gathered
                id = "sounds", name = Tr["Sound Effects"],
                intro = Tr["MedalUI's own sounds, each part's in one place."],
                groups = {
                    Group(Tr["Professions"],
                        Check("skillUpSound", Tr["Sound on a skill up"],
                            Tr["A sound as a profession's skill rises, a primary's or a secondary's. Not as you learn "
                                .. "one, nor as a trainer raises its most."]),
                        Needs("skillUpSound", SoundChoice("skillUp", Tr["Sound"], SOUND_TIP)),
                        Needs("skillUpSound", Channel("skillUpSoundChannel",
                            Tr["Which of the game's volume sliders the skill up's sound follows. Master: only the "
                                .. "master volume, however low the others are."])),
                        Button(Tr["Play it"], function() ns.PlaySound("skillUp") end,
                            Tr["Hear the skill up's sound, on its channel."])),
                    -- (2026-12-02, the user's) a quest's objectives: three
                    -- sounds, each a step up from the one before
                    Group(Tr["Quests"],
                        Check("questSound", Tr["Sound on quest objectives"],
                            Tr["A sound as one of a quest's objectives is done while others are left, and a fuller "
                                .. "one as all of them are."]),
                        Needs("questSound", Check("questSoundProgress", Tr["Also as an objective counts up"],
                            Tr["A short note each time an objective's count rises: a kill, an item looted."])),
                        Needs("questSound", SoundChoice("questProgress", Tr["Counts up"], SOUND_TIP)),
                        Needs("questSound", SoundChoice("questObjective", Tr["One objective done"], SOUND_TIP)),
                        Needs("questSound", SoundChoice("questComplete", Tr["All objectives done"], SOUND_TIP)),
                        Needs("questSound", Channel("questSoundChannel",
                            Tr["Which of the game's volume sliders the quest sounds follow. Master: only the "
                                .. "master volume, however low the others are."])),
                        Button(Tr["Play them"], function()
                            ns.PlaySound("questProgress")
                            if C_Timer and C_Timer.After then
                                C_Timer.After(0.8, function() ns.PlaySound("questObjective") end)
                                C_Timer.After(2.0, function() ns.PlaySound("questComplete") end)
                            end
                        end, Tr["Hear the three, the smallest first."])),
                    Mirror(Tr["Class resource"], { "resourceSound", "resourceSoundBusy", "resourceSoundGain",
                        "resourceSoundGainFile",
                        "resourceSoundMaxFile", "resourceSoundEmpty", "resourceSoundEmptyFile",
                        "resourceSoundEmptyRepeat",
                        "resourceSoundChannel" },
                        Tr["The class resource's sounds, the same options as on Cast Bars > Long Resource Bar."]),
                    Mirror(Tr["Roll window"], { "rollsSoundOpen", "rollsSoundOpenFile", "rollsSoundLate",
                        "rollsSoundLateFile", "rollsSoundChannel" },
                        Tr["The Roll window's sounds, the same options as on its own page."]),
                },
            },
            {
                id = "look", name = Tr["Colours & look"], intro = Tr["Each part's own, gathered here."],
                groups = {
                    Mirror(Tr["Unit frames"], { "deadColor" }),
                    Mirror(Tr["Action bars"], { "artColor", "hotkeySize", "cooldownTextSize" }),
                    Mirror(Tr["Quest tracker"], { "questsTitleFont", "questsTitleSize", "questsObjectiveFont",
                        "questsObjectiveSize" }),
                },
            },
        },
    }
end

-- Each part's page whose options are also on a Shared tab says so, in its
-- header's (?) tip: "Also on Shared > Auras."
local function AlsoOnShared(list)
    local on = {}  -- key -> the Shared tabs' names it is on
    local shared
    for _, page in ipairs(list) do if page.id == "shared" then shared = page end end
    for _, tab in ipairs(shared.tabs) do
        local function Add(key)
            on[key] = on[key] or {}
            if on[key][#on[key]] ~= tab.name then table.insert(on[key], tab.name) end
        end
        for _, g in ipairs(tab.groups) do
            for _, spec in ipairs(g.items) do
                if spec.key then
                    Add(spec.key)
                    for _, k in ipairs(ns.SHARED[spec.key] or {}) do Add(k) end
                end
                for _, row in ipairs(spec.rows or {}) do
                    for _, k in ipairs(row.keys) do if k then Add(k) end end
                end
            end
        end
    end
    local function Note(content)
        local names, seen = {}, {}
        for _, g in ipairs(content.groups or {}) do
            for _, spec in ipairs(g.items) do
                for _, name in ipairs(spec.key and on[spec.key] or {}) do
                    if not seen[name] then
                        seen[name] = true
                        table.insert(names, name)
                    end
                end
            end
        end
        if #names == 0 then return end
        content.also = format(Tr["Also on Shared > %s."], table.concat(names, ", "))
    end
    for _, page in ipairs(list) do
        if page ~= shared then
            Note(page)
            for _, tab in ipairs(page.tabs or {}) do Note(tab) end
        end
    end
end

-- Built when the window first opens: the lists come from modules loaded
-- after settings.lua (paging, the meter, the loot log).
function ns.OptionPages()
    local metrics, qualities = {}, {}
    for _, m in ipairs(ns.METER_METRICS) do table.insert(metrics, { m[1], m[2] }) end
    for _, q in ipairs(ns.LOOT_QUALITIES) do table.insert(qualities, { q[1], q[2] }) end
    local M = ns.METER_SESSION

    local paging = {}
    for _, pb in ipairs(ns.PAGING_BARS or {}) do
        -- Unbound's bars 4 to 8 on Unbound alone (where the client has them),
        -- the centre grid on the Reticule alone
        local here = pb.free and ns.unbound and ns.FreeBarExists(pb.free)
            or not pb.free and not (pb.grid and ns.unbound)
        if here then
            local items = {
                Needs("actionBar", Choice(pb.key, Tr["Pages"], ns.PagingChoices(pb),
                    Tr["Which action page the bar shows. A page is 12 slots: page n holds slots (n-1)x12+1 to nx12."])),
            }
            -- the grid's Forms, stealth, flying, a switch per condition, while it is picked
            if pb.grid then
                for _, p in ipairs(ns.GRID_PARTS or {}) do
                    local check = Check(p.key, format(Tr["%s  \194\183  page %d"], p.name, p.page), p.note
                        .. " " .. Tr["Off: the grid stays on page 7 there."])
                    check.line = p.note
                    check.can = function() return ns.db[pb.key] == "default" end
                    check.hide = true
                    table.insert(items, Needs("actionBar", check))
                end
            end
            table.insert(items, Needs("actionBar", Button(Tr["Edit conditional"], function() ns.EditPaging(pb) end,
                Tr["A macro conditional naming the page, e.g. [mod:shift] 2; [stealth] 7; 1. \"possess\" is the "
                .. "bar the game puts up for a vehicle, an override or a possessed unit. Saving it picks Custom."])))
            table.insert(paging, {
                -- Unbound has no rows: bars 1 to 8
                title = ns.unbound and not pb.grid and format(Tr["Bar %d"], tonumber(pb.name:match("%d"))) or pb.label,
                tip = pb.grid and Tr["The Reticule's 2x5 grid in the centre bay."]
                    or pb.free and Tr["Shown on Action Bars > Bars."]
                    or ns.unbound and (pb.base and Tr["Shown on Action Bars > Bars."] or Tr["Action bar 1."])
                    or pb.base and format(Tr["Shown with Rows at %s or more."], pb.name:match("%d"))
                    or Tr["Action bar 1, in the bar's frame."],
                items = items,
            })
        end
    end

    -- Unbound's bars (bars/free.lua): each one's shape, and its place back
    local freeBars = {}
    for n = 1, ns.unbound and #ns.FREE_BARS or 0 do
        if ns.FreeBarExists(n) then
            local specs = ns.FreeBarSpecs(n)
            local reset = Button(Tr["Reset place"], function() ns.ResetConsolePlace("bar" .. n) end,
                Tr["Back to where Unbound draws it, at its own size. Edit Mode moves and scales it."])
            local g
            if n == 1 then
                local gryphons = Check("bar1Gryphons", Tr["Gryphons"],
                    Tr["A gryphon at each end of the bar, on the plate's lip. Off, the plate is bare."])
                g = Group(Tr["Bar 1"], gryphons, specs[1], specs[2], specs[3], specs[4], reset)
                g.tip = Tr["Always shown: it wears the minimap buttons' drawer on its left end and the page "
                    .. "arrows on its right."]
            else
                local on = Check("bar" .. n .. "On", Tr["Shown"], format(Tr["MedalUI's bar %d, on its own. Off, "
                    .. "Blizzard's own action bar %d stays as it was."], n, n), true)
                for _, spec in ipairs(specs) do spec.needs = on.key end
                g = Group(format(Tr["Bar %d"], n), on, specs[1], specs[2], specs[3], specs[4], reset)
            end
            table.insert(freeBars, On("position", g))
        end
    end

    local list = {
        {
            -- (2026-12-09) the page /mui opens on: trays of shortcuts (options/dashboard.lua)
            id = "dashboard", name = Tr["Dashboard"], dashboard = true,
            intro = Tr["Your shortcuts, in trays of your own. Right-click a page in the sidebar to add it."],
            groups = {},
        },
        {
            id = "modules", name = Tr["Modules"], modules = true,
            intro = Tr["Turn MedalUI's parts on or off. Some take effect after a reload; the footer says when."],
            groups = {},
        },
        {
            -- (2026-12-02) a guide to each part, and its tour (options/tutorials.lua)
            id = "tutorials", name = Tr["Tutorials"], tutorials = true,
            intro = Tr["How each part of MedalUI works, a guide each. Show me walks you through it on the "
                .. "screen itself: it points at each part and waits for your click."],
            groups = {},
        },
        {
            -- (2026-12-13, the user's pick B) drawn as cards by options/general.lua
            id = "general", name = Tr["General"], intro = Tr["Shared by every profile."], general = true,
            groups = {
                Group(Tr["Preview"],
                    Check("simParty", Tr["Simulate party frames"],
                        Tr["Show simulated party members to preview the party frames while solo. The other "
                            .. "group frames show too. A small panel on the left sets what they show, a tab each "
                            .. "for the party, the raid, the enemies and the overhead frames: members and their "
                            .. "health, deaths, range, pets, auras, ready and role checks."]),
                    Check("simCdm", Tr["Simulate cooldowns"],
                        Tr["Show each Cooldown Manager viewer's icons as its options (Cooldowns) draw them, "
                        .. "without a fight: your own spells or a random full set, cooling down, with charges "
                        .. "and stacks, buffs coming and going. A small panel on the right sets what they show."]),
                    Check("simRolls", Tr["Simulate rolls"], Tr["Drop simulated items to roll on: the Roll window "
                        .. "pops up as for a real roll, its choices work, and a simulated group rolls too. A small "
                        .. "panel on the right sets what drops. Nothing is sent to the game."])),
                Group(Tr["Editor"],
                    Editor(nil, Tr["Edit unit frames"])),
                Group(Tr["Key bindings"],
                    Button(Tr["Bind keys"], function()
                        if ns.CloseOptions then ns.CloseOptions() end
                        ns.KeybindMode(true)
                    end, Tr["Closes this window. Point at an action button and press a key to bind it; Esc "
                        .. "over a button removes its keys. Also /mdlui kb. The action bars' keys are kept "
                        .. "per profile."])),
                Group(Tr["Game menu"],
                    Choice("gameMenu", Tr["Game menu"], {
                        { "docked", Tr["Docked"], Tr["A panel down the left edge: who you are at its top, the game's "
                            .. "buttons in sections under it, Log Out and Exit Game, and Return to Game at its "
                                .. "foot."] },
                        -- the medallion menu, being built: off till it is done
                        { "medallion", "(WIP)", Tr["The medallion menu, a ring around your character: still "
                            .. "being built, so it cannot be chosen yet."], wip = true },
                        { "game", Tr["The game's"], Tr["The game's own menu, as it stands."] },
                    }, Tr["How the menu Escape opens looks. Its buttons stay the game's own."], true)),
                -- the gold accents' colour (theme.lua): read as frames are
                -- built, so a switch takes a reload
                -- (2026-11-26, the user's: gold, your class, then every class)
                Group(Tr["Theme"], ThemeChoice()),
                -- (2026-12-08, the user's) the window's scale: its grip makes
                -- it taller instead (options/window.lua)
                -- (2026-12-13, the user's) the UI scale over it: MedalUI's text
                -- but the unit frames' and auras' (core.lua's ns.Text)
                Group(Tr["Settings window"],
                    Choice("textSize", Tr["UI font scale"], {
                        { "normal", Tr["Normal"] }, { "large", Tr["Large"] }, { "larger", Tr["Larger"] },
                    }, Tr["The size of MedalUI's text: its windows, panels, strips, the quest tracker and these "
                        .. "settings. Small lines grow most; Larger also draws it heavier. The unit frames and auras "
                        .. "keep theirs. Takes a reload."], true),
                    { kind = "slider", key = "optionsScale", label = Tr["This window's scale"], min = 0.7, max = 1.6,
                        step = 0.05, tip = Tr["/mui window scale."],
                        text = function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end }),
                -- (2026-12-14, the user's: "add a tab to the general page in
                -- /mui for blizzard tweaks") the page's second tab (tweaks.lua)
                On("tweaks", Group(Tr["Merchants"],
                    Check("merchantAutoRepair", Tr["Auto repair"],
                        Tr["A vendor who repairs mends everything you wear and carry as you open them, when "
                        .. "you can pay for it."]),
                    Needs("merchantAutoRepair", Check("tweakRepairGuild", Tr["Guild funds first"],
                        Tr["Auto repair pays from your guild's bank when it may cover the whole of it, and "
                        .. "from your own money otherwise."])),
                    Check("tweakSellJunk", Tr["Sell junk"],
                        Tr["Every grey item in your bags is sold as you open a vendor."]))),
                On("tweaks", Group(Tr["Quests"],
                    Check("tweakQuestSpace", Tr["Space accepts and hands in"],
                        Tr["While a quest's page is open, Space accepts it, hands it in, or takes its reward when "
                        .. "there is only one (a choice of rewards stays yours). Space jumps again once the page "
                        .. "closes; never while you type."]))),
                On("tweaks", Group(Tr["Camera"],
                    Check("tweakCameraFar", Tr["Farther camera"],
                        Tr["The camera zooms out to the farthest distance the game allows. Off, the game's own "
                        .. "limit comes back."]))),
                On("tweaks", Group(Tr["Windows"],
                    Check("tweakDragWindows", Tr["Drag the game's windows"],
                        Tr["Hold the left button on an empty part of one of the game's windows (character, "
                        .. "spellbook, friends, vendors, mail and others) and drag it. It stays on screen, and "
                        .. "opens in its usual place next time."]))),
                -- (Latin clients only: Cyrillic has Forum alone, Korean and
                -- Chinese the game's own)
                ns.faceChoosable and Group(Tr["Font"],
                    Choice("medaluiFace", Tr["MedalUI's font"], {
                        { "marcellus", "Marcellus SC", Tr["Carved capitals throughout, the small letters as "
                            .. "smaller capitals."], ns.FACES.marcellus },
                        { "forum", "Forum", Tr["Carved capitals with lower-case letters: easier to read at "
                            .. "length."], ns.FACES.forum },
                    }, Tr["The face of every text MedalUI draws: windows, frames, bars and the quest "
                        .. "tracker, and the Tooltips and Radial menu companions where they use MedalUI's. "
                        .. "A text given a font of its own keeps it."], true)) or nil,
            },
        },
        {
            id = "console", name = Tr["Console"],
            tabs = {
                {
                    id = "general", name = Tr["General"],
                    intro = Tr["Each profile keeps its Console, skills and keys."],
                    more = Tr["That is everything under Console but the Overhead and Cast Bars, its skills on the "
                        .. "bars and their keys. The overhead, Cast Bars (unless a profile keeps its own), the group "
                        .. "frames, Chat, Side panel and Bags are shared. What the frames show is under Unit Frames."],
                    groups = Concat(AllOn("general", {
                        Group(Tr["Profile"],
                            Choice("consoleProfile", Tr["Console profile"], ns.PROFILE_NAMES,
                                Tr["The console the pages under Console start from. Switching brings back the options, "
                                .. "skills and keys you chose on that profile. The skills go back on the bars by "
                                .. "the cursor, the game's only way to place one: you hear each picked up and "
                                .. "put down, and their icons flash on the cursor. Then it asks to reload the "
                                .. "interface, which builds the console (switched in combat, once combat ends)."]),
                            Button(Tr["Reset profile"], function() StaticPopup_Show("MEDALUI_RESET_PROFILE") end,
                                Tr["This profile's options under Console but the Overhead, back to its own. The "
                                    .. "overhead, the group frames, Chat, Side panel and Bags are left as they are."]),
                            Button(Tr["Run setup again"], function()
                                if ns.CloseOptions then ns.CloseOptions() end
                                if ns.OpenSetup then ns.OpenSetup() end
                            end, Tr["Closes this window and opens the setup a new character starts with: the console, "
                                .. "Immersion Mode and where the party frames sit. Also /mdlui setup."])),
                    }), AllOn("position", ns.unbound and { Tip(Tr["Unbound has no console: open Edit Mode and "
                        .. "drag each frame and bar where you want it, and click one for its scale (a bar's also "
                        .. "for its shape). Without Edit Mode, /mdlui move."],
                        Group(Tr["Position"], Button(Tr["Reset every place"], function()
                            for _, c in ipairs(ns.CONSOLE_MOVERS) do
                                if c.shown and c.id ~= "minimap" and not c.look and c.shown() then
                                    ns.ResetConsolePlace(c.id)
                                end
                            end
                        end, Tr["The frames and bars back where Unbound draws them, each at its own size."]))) }
                        or Placed("console", Tr["Position"],
                        Tr["Or open Edit Mode: drag a console anywhere, and click it for its scale. Without Edit "
                        .. "Mode, /mdlui move. The corner strips keep their own size and place."])),
                    AllOn("visibility", Concat({
                        Tip(Tr["A faded console still works: its keys press, and its buttons click unless it is "
                            .. "faded to "
                            .. "0% with On mouseover unticked. Binding keys, "
                            .. "a spell on the pointer, your casts, Edit Mode and Simulate party frames bring it "
                                .. "back."],
                        Switched(Check("consoleFade", Tr["Fade when idle"],
                                    Tr["Fade the console while none of what is ticked here is so."]), Tr["Visibility"],
                                Opacity("consoleFadedAlpha", Tr["Faded opacity"],
                                    Tr["How much of it shows while it is faded."], "consoleFade"),
                                { kind = "check", key = "consoleShowCombat", label = Tr["In combat"],
                                    tip = Tr["While you are in combat."], needs = "consoleFade" },
                                { kind = "check", key = "consoleShowTarget", label = Tr["With a target"],
                                    tip = Tr["While you have a target."], needs = "consoleFade" },
                                { kind = "check", key = "consoleShowHurt", label = Tr["Health not full"],
                                    tip = Tr["While your health is below its most."], needs = "consoleFade" },
                                { kind = "check", key = "consoleShowGroup", label = Tr["In a group"],
                                    tip = Tr["While you are in a party or a raid."], needs = "consoleFade" },
                                { kind = "check", key = "consoleShowMouse", label = Tr["On mouseover"],
                                    tip = Tr["While the pointer is over the console, its bars or its party. "
                                        .. "Unticked, at 0% it takes no clicks or tooltips."],
                                    needs = "consoleFade" })),
                    }, ForConsole("reticule", Tip(Tr["Out of combat, the console fades away but for your player "
                            .. "and target frames. While it is on, it takes over from Fade when idle. The corner "
                            .. "strips and the corner minimap keep their own."],
                        Switched(Check("consoleMinimal", Tr["Minimal OoC Mode"],
                                Tr["Out of combat, fade the console away but for your player and target frames. "
                                .. "Combat always brings it back."]), Tr["Minimal OoC Mode"],
                            Opacity("consoleMinimalUnits", Tr["Player and target opacity"],
                                Tr["How much of your player and target frames shows out of combat."]),
                            Opacity("consoleMinimalRest", Tr["Everything else"],
                                Tr["How much of the rest of the console, its bars and its party row shows out of "
                                .. "combat. The overhead keeps its own."]),
                            Opacity("consoleMinimalRegen", Tr["While regenerating"],
                                Tr["While your health, mana, energy or focus refills out of combat, the faded console "
                                .. "and your player and target frames show at least this much, hurt included. "
                                .. "0%: as faded. Combat and what brings it back below still make it whole, "
                                .. "but for health not full."]),
                            { kind = "check", key = "consoleMinimalTarget", label = Tr["Back with a target"],
                                tip = Tr["Whole again while you have a target."] },
                            { kind = "check", key = "consoleMinimalHurt", label = Tr["Back when health is not full"],
                                tip = Tr["Whole again while your health is below its most, unless While "
                                .. "regenerating is above 0%: then at that."] },
                            { kind = "check", key = "consoleMinimalGroup", label = Tr["Back in a group"],
                                tip = Tr["Whole again while you are in a party or a raid."] },
                            { kind = "check", key = "consoleMinimalMouse", label = Tr["Back on mouseover"],
                                tip = Tr["Whole again while the pointer is over the console, its bars or its party. "
                                    .. "Unticked, what is at 0% takes no clicks or tooltips."] }))),
                    { Group(Tr["Opacity"],
                        Opacity("consoleAlpha", Tr["Opacity"], Tr["How much of the console shows while it is not "
                            .. "faded. The corner strips and the corner minimap keep their own."]),
                        Seconds("consoleFadeIn", Tr["Fade in"], Tr["How long it takes to come back."]),
                        Seconds("consoleFadeOut", Tr["Fade out"], Tr["How long it takes to fade."])) }))),
                },
                {
                    id = "bar", name = Tr["Action Bars"], intro = Tr["Kept per profile."],
                    master = Check("actionBar", Tr["Action bar"],
                        Tr["MedalUI's bar on top of the console, holding action bar 1. Untick it to keep Blizzard's "
                        .. "bars or use another action-bar addon."], true),
                    sheetNames = ns.unbound and { position = Tr["Bars"] } or nil,
                    groups = Concat(freeBars, {
                        ns.unbound and On("look", Group(Tr["Bar"],
                            Check("bareIcons", Tr["Bare icons"],
                                Tr["Square icons with a thin black edge, the cooldown time on the icon and range as a "
                                .. "red tint, instead of Blizzard's button art."], true),
                            Check("hideEmpty", Tr["Hide empty buttons"],
                                Tr["Hides empty buttons and their keybind text on bars 2 to 8."]))) or
                        On("look", Group(Tr["Bar"],
                            Choice("rows", Tr["Rows"], {
                                { 1, Tr["1 row"], Tr["Action bar 1."] },
                                { 2, Tr["2 rows"], Tr["Action bar 2 stacked above action bar 1."] },
                                { 3, Tr["3 rows"], Tr["Action bars 2 and 3 stacked above action bar 1."] },
                            }, Tr["Stack Blizzard's bottom bars (action bars 2 and 3) above MedalUI's bar frame "
                                .. "instead of leaving them where Edit Mode puts them."], true),
                            Color("artColor", Tr["Art colour"],
                                Tr["Tints the bar's stone frame. White leaves it as drawn."]),
                            Check("bareIcons", Tr["Bare icons"],
                                Tr["Square icons with a thin black edge, the cooldown time on the icon and range as a "
                                .. "red tint, instead of Blizzard's button art."], true),
                            Check("hideEmpty", Tr["Hide empty buttons"],
                                Tr["Hides empty buttons and their keybind text on extra bars (action bars 2 and "
                                    .. "3)."]))),
                        On("elements", Group(Tr["Text"],
                            Choice("hotkeySize", Tr["Keybind text size"], TextSizes({ 0, Tr["Hidden"],
                                Tr["No keybind text."] }),
                                Tr["The key bound to each button, at its top right."]))),
                        On("elements", Group(Tr["Cooldowns"],
                            Choice("cooldownText", Tr["Cooldown numbers"], {
                                { "auto", Tr["Default"], Tr["Bare icons show them; Blizzard's art follows the game's "
                                    .. "Show cooldown numbers option (Options > Action Bars)."] },
                                { "show", Tr["Always"], Tr["On every button, bare icons or Blizzard's art."] },
                                { "hide", Tr["Never"], Tr["The sweep alone says how long is left."] },
                            }, Tr["The time left, on the icon. The global cooldown never shows one on bare icons."]),
                            Choice("cooldownTextSize", Tr["Cooldown number size"], TextSizes(),
                                Tr["The time left on a cooling-down button."]),
                            Check("cooldownSwipe", Tr["Sweep"],
                                Tr["The dark sweep over a cooling-down icon."]),
                            -- (2026-12-13, the user's) the auras' Horizontal sweep, the default
                            { kind = "choice", key = "cooldownSweep", label = Tr["Timer sweep"], menu = true,
                                needs = "cooldownSwipe", choices = {
                                    { "line", Tr["Horizontal"],
                                        Tr["A line across the icon, going down from the top as it runs."] },
                                    { "radial", Tr["Radial"], Tr["Round, as a clock's hand."] },
                                }, tip = Tr["How the time left sweeps over a cooling-down button."] },
                            Needs("cooldownSwipe", Check("cooldownEdge", Tr["Sweep edge"],
                                Tr["A bright line along the radial sweep's leading edge."])),
                            Check("cooldownBling", Tr["Flash when ready"],
                                Tr["The flash a button gives as its cooldown ends."]))),
                        On("visibility", Group(Tr["Fading"],
                            Choice("visibility", Tr["Bar 1 visibility"], Visibility(false),
                                Tr["A faded bar still works: its buttons and key bindings stay live."]),
                            -- (2026-12-07, the user's) faded part way, not away
                            Check("barFade", Tr["Fade"],
                                Tr["Fade bar 1 to the opacity below rather than all the way out, whenever its "
                                    .. "visibility above fades it."]),
                            Opacity("barFadeAlpha", Tr["Faded opacity"],
                                Tr["How much of bar 1 shows while it is faded."], "barFade"),
                            Choice("extraVisibility", Tr["Extra bar(s) visibility"], Visibility(true),
                                Tr["Manages the visibility of action bars 2 and 3. Faded bars still work: their "
                                    .. "buttons "
                                .. "and key bindings stay live."]))),
                        On("elements", Group(Tr["Minimap buttons"],
                            Choice("drawer", Tr["Drawer opens"], {
                                { ns.DRAWER.LEFT, Tr["Open left"], Tr["One row, out to the left of the bar."] },
                                { ns.DRAWER.UP, Tr["Open up"], Tr["One column, up from the bar's left end."] },
                            }, Tr["The addons' minimap buttons gather in a drawer behind the box on the bar's left "
                                .. "end. This is the way it opens."]))),
                    }),
                },
                {
                    -- under Action Bars in the sidebar; greyed while the bar is off
                    id = "paging", name = Tr["Paging"], under = "bar",
                    scope = Tr["Kept per profile & class"],
                    intro = Tr["Every character of a class shares it, separately for each profile."],
                    groups = paging,
                },
                {
                    -- (2026-12-06, the user's: the hybrid cast bar's options
                    -- in a menu of their own) bar 1's row (its cast bar, what
                    -- it shows, the spare row) and the cast bars on the
                    -- experience and reputation bars, gathered from General
                    -- and Action Bars; (2026-12-07, the user's) every
                    -- profile's, unless this one keeps its own (castOwn)
                    id = "cast", name = Tr["Cast Bars"],
                    intro = Tr["Shared by every profile, unless this one keeps its own."],
                    more = Tr["The row under bar 1's buttons is your cast bar while you cast; the rest of the "
                        .. "time it shows what you choose here. Its options are greyed while the Action bar is "
                        .. "off (Action Bars)."],
                    groups = Packed(nil,
                        Group(Tr["Profile"],
                            Check("castOwn", Tr["This profile's own"],
                                Tr["Off: these options are every profile's, the same whichever console you use. "
                                .. "On: this profile keeps its own, starting from the shared ones; turned off again, "
                                .. "it follows the shared ones and keeps its own for later."])),
                        GroupNeeds("actionBar", Group(Tr["Long Resource Bar"],
                            Choice("barLowRow", Tr["Shows"], LowRows(),
                                Tr["What the row under the buttons shows. Your cast bar covers it while you cast."]),
                            -- (2026-12-07, the user's) the class resource's own (bars/power.lua)
                            unpack(ClassResource()))),
                        -- (2026-11-29) not on Unbound's bar 1: its cast bar is
                        -- over its buttons, its experience bar one (the last
                        -- of the list: nil ends it)
                        -- (2026-11-30) Unbound's player and target: a strip under each
                        (ns.unbound or not ns.unboundStrips) and Packed(Tr["Other cast bars"],
                            ns.unbound and Check("unitCast", Tr["Cast bars under the player and target"],
                                Tr["A cast bar under each frame, inside its rim, clear while nothing is cast. Bar 1's "
                                .. "own cast bar is apart from these. Its height is the unit frame editor's (Player · "
                                .. "Target > Cast bar)."]) or nil,
                            not (ns.unbound and ns.unboundStrips) and Check("xpCast",
                                Tr["Player casts on the experience bar"],
                                Tr["The experience bar under your portrait becomes your cast bar while you cast, and "
                                .. "goes back to experience when you stop."]) or nil,
                            not (ns.unbound and ns.unboundStrips) and Check("repCast",
                                Tr["Target casts on the reputation bar"],
                                Tr["The reputation bar under your target becomes its cast bar while it casts, and goes "
                                .. "back to reputation when it stops or you change target."]) or nil) or nil
                    ).items,
                },
                {
                    id = "overhead", name = Tr["Overhead"], intro = Tr["Shared by every profile."],
                    master = Check("overhead", Tr["Overhead console"],
                        Tr["Top-of-screen cascading trapezoid structure for pet, focus, target of target, and "
                        .. "action bars."], true),
                    groups = Concat(AllOn("elements", {
                        Group(Tr["Frames"],
                            Check("topPet", Tr["Player pet frame"],
                                Tr["Player pet unit frame, on a tier of its own under the focus and target of "
                                .. "target frames."]),
                            Needs("topPet", Check("topPetMood", Tr["Pet's mood"],
                                Tr["A hunter's pet's mood on its frame: green when happy, yellow when content, red "
                                .. "when unhappy and close to leaving."])),
                            Check("topFocus", Tr["Focus frame"], Tr["Focus target unit frame on the top tier."]),
                            Check("topToT", Tr["Target of target frame"],
                                Tr["Target's target unit frame on the top tier."]),
                            Editor("overhead", Tr["Edit the overhead frames"])),
                        Group(Tr["Detached"],
                            Check("detachPet", Tr["Pet frame"],
                                Tr["Off the overhead, on its own, with the pet bar docked under it. Alt+drag a frame "
                                .. "off the overhead to detach it there, and back onto it to put it back."]),
                            Check("detachFocus", Tr["Focus frame"],
                                Tr["Off the overhead, on its own. Alt+drag it off the overhead, or back onto it."]),
                            Check("detachToT", Tr["Target of target frame"],
                                Tr["Off the overhead, on its own. Alt+drag it off the overhead, or back onto it."]),
                            -- (2026-11-27) what a detached frame shows that a docked one does not
                            Choice("undockedIcon", Tr["Icon"], {
                                { "glyph", Tr["Glyph"], Tr["The same mark as on the overhead."] },
                                { "face", Tr["Face"], Tr["The unit's portrait."] },
                                { "class", Tr["Class"], Tr["A player's class icon; anyone else's portrait."] },
                            }, Tr["What a detached frame shows at its left end."]),
                            Check("undockedCast", Tr["Cast bar"],
                                Tr["A bar under a detached frame while its unit casts. The target of target's is "
                                .. "checked a few times a second, as the game says nothing of its casts."]),
                            Check("undockedBuffs", Tr["Buffs"], Tr["A detached frame's buffs, over its top edge."]),
                            Check("undockedDebuffs", Tr["Debuffs"],
                                Tr["A detached frame's debuffs, over its top edge."]),
                            Editor("undocked", Tr["Edit the detached frames"])),
                        Group(Tr["Bars"],
                            Check("topPetBar", Tr["Pet action bar"],
                                Tr["Pet command and ability buttons on the bottom tier."],
                                true),
                            Check("topStances", Tr["Stance bar"],
                                Tr["Shapeshift forms, stealth, stances, and auras on the bottom tier."], true),
                            Check("topTotems", Tr["Totem bar"],
                                Tr["A shaman's totems on the outer tier: each element's totem, and its choices "
                                .. "opening from it."], true),
                            Choice("overheadFlyoutTips", Tr["Totem choices' tooltips"], {
                                { "right", Tr["Right"], Tr["Beside the totem hovered, on its right."] },
                                { "left", Tr["Left"], Tr["Beside the totem hovered, on its left."] },
                            }, Tr["Where a tooltip stands for the totems opening below the bar. The rest of the "
                                .. "overhead's stand under it, which would cover them."])),
                    }), AllOn("position", (function()
                        -- (2026-12-12, the user's) the edge it stands on, over its place
                        local groups = Placed("overhead", Tr["Position"])
                        table.insert(groups, 1, Group(Tr["Screen edge"],
                            Choice("overheadEdge", Tr["Screen edge"], {
                                { "bottom", Tr["Bottom"], Tr["Standing on the screen's bottom edge, its tiers "
                                    .. "rising from it. The top is left to enemy nameplates."] },
                                { "top", Tr["Top"], Tr["Hanging from the screen's top edge."] },
                            }, Tr["The edge of the screen the overhead stands on. Its position below is "
                                .. "measured from that edge."])))
                        return groups
                    end)()), AllOn("visibility", {
                        Group(Tr["Opacity"],
                            Opacity("overheadAlpha", Tr["Opacity"], Tr["How much of the overhead shows. It shows "
                                .. "whenever it holds a frame or a bar."]),
                            Seconds("overheadFadeIn", Tr["Fade in"], Tr["How long it takes to appear."]),
                            Seconds("overheadFadeOut", Tr["Fade out"],
                                Tr["How long it takes to go once it is empty."])),
                        Group(Tr["Action-bar row"],
                            Choice("overheadRowVis", Tr["Visibility"], Visibility(false),
                                Tr["The stance, pet and totem bars and the tier they sit on. Faded, its keys still "
                                .. "press and its icons still click, unless In combat fades it to 0%. Whole while a "
                                .. "totem's choices are open."]),
                            Opacity("overheadRowFaded", Tr["Faded opacity"], Tr["How see-through it is when faded: 0% "
                                .. "is gone."]),
                            Seconds("overheadRowFadeTime", Tr["Fade time"], Tr["How long a fade in or out takes."])),
                    })),
                },
            },
        },
        {
            id = "cooldowns", name = Tr["Cooldowns"],
            tabs = { CooldownTab(ns.CDM_VIEWERS[1]), CooldownTab(ns.CDM_VIEWERS[2]), CooldownTab(ns.CDM_VIEWERS[3]),
                BarsTab(ns.CDM_BARS) },
        },
        {
            id = "units", name = Tr["Unit Frames"],
            tabs = {
                {
                    id = "general", name = Tr["General"],
                    intro = Tr["Shared by every profile."],
                    groups = {
                        Group(Tr["Editor"], Editor(nil, Tr["Edit unit frames"])),
                        Group(Tr["Group order"], RoleOrder()),
                        -- (2026-12-10, the user's pick from DandersFrames)
                        Group(Tr["Health fade"],
                            Check("groupHealthFade", Tr["Fade the healthy"],
                                Tr["Party and raid members at or above the health below are veiled, "
                                .. "so the hurt stand out. In a fight too."]),
                            Needs("groupHealthFade", Slider("groupHealthFadeAt", Tr["From health"], 50, 100, 5,
                                Tr["At 100%, only those at full health are veiled."],
                                function(v) return string.format("%d%%", v) end))),
                        -- (2026-12-11, the user's: mana standing out)
                        Group(Tr["Mana"],
                            { kind = "choice", key = "groupPowerShow", label = Tr["Power bars on"], menu = true,
                                choices = {
                                    { "mana", Tr["Mana users"], Tr["Only members who use mana: rage, energy and focus "
                                        .. "bars go, and their health takes the room."] },
                                    { "healers", Tr["Healers"], Tr["Only members in the healer role (with no role "
                                        .. "chosen, those who use mana)."] },
                                    { "all", Tr["Everyone"], Tr["Every member's power, as before."] },
                                }, tip = Tr["Whose power shows under the party and raid frames."] },
                            Check("groupManaBright", Tr["Mana in full colour"],
                                Tr["Mana bars in a clear blue, not dimmed with the frame; other power stays muted."]),
                            Slider("groupManaLow", Tr["Red below"], 0, 50, 5,
                                Tr["A mana bar turns red under this much mana, in a fight too. 0: never."],
                                function(v) return v == 0 and Tr["Never"] or string.format("%d%%", v) end)),
                        Group(Tr["Dead and offline"],
                            Color("deadColor", Tr["Dead frame colour"],
                                Tr["A dead or offline friend's frame: the player's, the party's and the raid's. "
                                    .. "It shows the status icon, time or disconnection, and their name."])),
                        Group(Tr["Heal prediction"],
                            Check("healPrediction", Tr["Incoming heals"],
                                Tr["Heals on their way fill the missing health: yours lighter, everyone else's "
                                    .. "darker. A glow at the bar's full end says they would heal past full."]),
                            Check("absorbPrediction", Tr["Shields and heal absorbs"],
                                Tr["A damage shield shows as a striped tint laid back from the bar's full end, as "
                                    .. "long as the shield. A heal absorb darkens the end of the health it would "
                                    .. "take heals from."])),
                        Glows(),
                        Group(Tr["Blizzard's auras (shared by every profile)"],
                            Check("blizzardAuras", Tr["Blizzard's buff and debuff rows"],
                                Tr["Show Blizzard's own rows of buffs and debuffs at the top right of the screen. Off, "
                                .. "MedalUI's auras stand in for them: the column over the portrait and the side "
                                .. "panel's Auras tab."])),
                    },
                },
                {
                    id = "party", name = Tr["Party"],
                    intro = Tr["Shared by every profile. The party frames, under their Party tab; in a raid they "
                        .. "give way to the raid frames."],
                    sheetNames = { position = Tr["Position & look"] },
                    groups = {
                        On("position", Group(Tr["Editor"], Editor("party", Tr["Edit the party frames"]))),
                        On("position", Kept(Tr["Shared"], Group(Tr["Party frames"],
                            Movers("partyMoverHover", "Party")))),
                        On("visibility", Kept(Tr["Shared"], Group(Tr["Range"],
                            Range("partyRange", "party")))),
                        On("visibility", Kept(Tr["Per profile"], GroupMinimal())),
                        On("elements", Kept(Tr["Shared"], Group(Tr["Frames"],
                            Check("partyPlayer", Tr["Include yourself"],
                                Tr["Show your own unit frame as the first row of the party frames."])))),
                        On("auras", Kept(Tr["Shared"], Group(Tr["Glows and icons"],
                            Glow("partyGlow"), Threat("partyThreat"), CC("partyCC", "the")))),
                        On("auras", Kept(Tr["Shared"], Group(Tr["Aura rows"],
                            Buffs("partyBuffs"), Debuffs("partyDebuffs"),
                            BossDebuffs("partyBoss"), SweepChoice("partySweep"), StackAt("partyStackAt")))),
                    },
                },
                {
                    id = "raid", name = Tr["Raid"],
                    intro = Tr["Shared by every profile. The raid frames, out of battlegrounds; in one, the "
                        .. "Battleground tab's options take over."],
                    groups = {
                        Group(Tr["Raid"], Range("raidRange", "raid"), Movers("raidMoverHover", "Raid")),
                        GroupMinimal(),
                        Group(Tr["Auras"], Glow("raidGlow"), Threat("raidThreat"), CC("raidCC", "a member's"),
                            BossDebuffs("raidBoss"), Buffs("raidBuffs"),
                            Debuffs("raidDebuffs", true), SweepChoice("raidSweep"), StackAt("raidStackAt")),
                        Group(Tr["Editor"], Editor("raid")),
                    },
                },
                {
                    id = "battleground", name = Tr["Battleground"],
                    intro = Tr["Shared by every profile. The raid frames while you are in a battleground."],
                    groups = {
                        Group(Tr["Battleground"], Range("bgRange", "battleground team"),
                            Movers("bgMoverHover", "Raid")),
                        Group(Tr["Auras"], Glow("bgGlow"), Threat("bgThreat"), CC("bgCC", "a member's"),
                            Buffs("bgBuffs"), Debuffs("bgDebuffs", true), SweepChoice("bgSweep"),
                            StackAt("bgStackAt")),
                        Group(Tr["Editor"], Editor("raid", Tr["Edit the raid frames"])),
                    },
                },
                {
                    id = "boss", name = Tr["Boss"],
                    intro = Tr["Shared by every profile. The boss frames, one for each of the encounter's bosses."],
                    groups = {
                        Group(Tr["Boss frames"], Mine("bossMine", "a boss"),
                            Movers("bossMoverHover", "Boss")),
                        Group(Tr["Auras"], SweepChoice("bossSweep")),
                        Group(Tr["Editor"], Editor("boss", Tr["Edit the boss frames"])),
                    },
                },
                {
                    id = "arena", name = Tr["Arena"],
                    intro = Tr["Shared by every profile. The arena's enemy frames."],
                    groups = {
                        Group(Tr["Arena"], Movers("arenaMoverHover", "Arena")),
                        Group(Tr["Auras"], CC("arenaCC", "an enemy's"), Mine("arenaMine", "an enemy"),
                            SweepChoice("arenaSweep")),
                        Group(Tr["Editor"], Editor("arena")),
                    },
                },
            },
        },
        {
            id = "chat", name = Tr["Chat"], intro = Tr["Shared by every profile."],
            master = Check("chat", Tr["Chat box"],
                Tr["Blizzard's chat in a box on top of the micro menu, with the chat buttons beside its tabs, "
                .. "the timeless buffs and the edit box under it, and the quest tracker's full view above it. "
                .. "Untick it to keep the chat where Edit Mode puts it, or to use a chat addon."], true),
            groups = {
                Group(Tr["Names"],
                    Check("chatClassColors", Tr["Class colours"],
                        Tr["A speaker's name in their class's colour, whatever the game's own chat settings say."]),
                    Check("chatLevels", Tr["Levels"],
                        Tr["A speaker's level before their name, \"[60:Name]\", when it is known: from the game for "
                        .. "the line, else from your group, target, nameplates, guild, friends or a /who. It is "
                        .. "coloured by how it compares with yours, grey to red."])),
                Group(Tr["History"],
                    Choice("chatHistory", Tr["Lines kept"], {
                        { 0, Tr["Off"], Tr["Every session starts with empty chat windows."] },
                        { 100, "100", Tr["The last 100 lines of each window."] },
                        { 250, "250", Tr["The last 250 lines of each window."] },
                        { 500, "500", Tr["The last 500 lines of each window."] },
                        { 1000, "1000", Tr["The last 1000 lines of each window."] },
                    }, Tr["How many of each chat window's lines come back at your next login, dimmed under a "
                        .. "divider, and in the chat log. Kept for each character; not the combat log."]),
                    Button(Tr["Clear saved history"], function() if ns.chatLog then ns.chatLog.Clear() end end,
                        Tr["Forget the saved lines, and this session's so far: the next login starts empty."])),
                -- (2026-12-06, the user's) copying from the chat itself
                Group(Tr["Copying"],
                    Check("chatCopy", Tr["Alt+drag to copy"],
                        Tr["Hold Alt over a chat window: its messages turn to plain text you can drag across to "
                        .. "select, and Ctrl+C copies it. Let go of Alt, press Escape or click elsewhere to go back. "
                        .. "The chat log has every line too."])),
                Switched(Check("chatImmersion", Tr["Bare when idle"],
                        Tr["Left alone, the chat drops its box, tabs and buttons, each message on a faint band of "
                        .. "its own over the world. The box comes back while you type, point at it or scroll up."]),
                    Tr["Immersion"],
                    Check("chatBareCombat", Tr["Box in combat"], Tr["Keep the whole box while you are in combat."]),
                    { kind = "slider", key = "chatBareDelay", label = Tr["Bare again after"],
                        min = 0, max = 10, step = 0.5, tip = Tr["How long the box stays once you are done with it."],
                        text = function(v) return v < 0.25 and Tr["At once"] or string.format("%.1fs", v) end },
                    Opacity("chatBands", Tr["Band opacity"], Tr["How dark the band behind each message is."])),
            },
        },
        {
            id = "side", name = Tr["Side panel"], intro = Tr["Shared by every profile."],
            -- the panel itself, then a card for each of its tabs; those grey
            -- while the panel is off, through their switches
            master = Check("side", Tr["Side panel"],
                Tr["The chat panel's mirror on the right strip, over the stats, with a Zone tab, an Auras "
                .. "tab, a Meter tab and a Loot tab. Untick it to keep the right corner clear, or to use "
                .. "a meter addon."], true),
            groups = {
                ZoneTab(true),
                Part("side/auras", Tr["Auras tab"], false,
                    Needs("side", Check("sideAuras", Tr["Auras tab"],
                        Tr["Your buffs and debuffs, each with the time it has left, the longest first."])),
                    {
                        Group(Tr["Lists"],
                            Check("aurasTimeless", Tr["Auras that never run out"],
                                Tr["List forms, aspects, mounts and the like too, at the top. They are over the "
                                    .. "portrait "
                                .. "already. The infinity button switches this too."])),
                    }),
                Part("side/meter", Tr["Meter tab"], false,
                    Needs("side", Check("sideMeter", Tr["Meter tab"],
                        Tr["Damage, healing and more for each member of your group, from the game's own combat "
                            .. "meter."])),
                    {
                        Group(Tr["Lists"],
                            -- (2026-12-01, the user's)
                            Choice("meterStyle", Tr["Look"], {
                                { "gilded", Tr["Bars"], Tr["Full bars in each class's colour, shaded, the icon "
                                    .. "beside them."] },
                                { "steps", Tr["Steps"], Tr["Two lines a row: the name, tinted by its class, and the "
                                    .. "amount over a thin bar."] },
                            }, Tr["Out of combat each row shows its share of the whole too."]),
                            -- (2026-12-01, the user's)
                            Check("meterFit", Tr["Fit the rows to the panel"],
                                Tr["The rows grow to fill the panel when the list is short, up to the most height; "
                                .. "a long list shrinks them to the least, then scrolls. Off: always the least."]),
                            Slider("meterRowMin", Tr["Least row height"], 12, 40, 1,
                                Tr["A row's least height, in pixels. Steps rows stay at least 22, for their two "
                                .. "lines."]),
                            Needs("meterFit", Slider("meterRowMax", Tr["Most row height"], 12, 48, 1,
                                Tr["How tall a row may grow when the list is short, in pixels."])),
                            Check("meterAutoReset", Tr["Reset on entering an instance"],
                                Tr["Clear every fight from the meter when you enter a dungeon, raid or "
                                .. "battleground, or log in inside one. Not on a reload, nor when you walk back in "
                                .. "as a ghost."]),
                            Choice("meterColumns", Tr["Meter lists"], {
                                { 1, Tr["One"], Tr["One list across the panel."] },
                                { 2, Tr["Two"], Tr["Two lists side by side, each showing its own thing: damage and "
                                    .. "healing, say."] },
                            }, Tr["The column button with the bars on it switches this too."]),
                            Choice("meterLeft", Tr["First list shows"], metrics,
                                Tr["Clicking a list's heading steps through these too; a right click steps back."]),
                            Choice("meterRight", Tr["Second list shows"], metrics,
                                Tr["Shown when the meter has two lists."]),
                            Choice("meterSession", Tr["Fight"], {
                                { M.CURRENT, Tr["Current"], Tr["The fight you are in, or the last one."] },
                                { M.OVERALL, Tr["Overall"], Tr["Every fight since the meter was last reset."] },
                            }, Tr["The clock button switches this too."]),
                            Check("meterRate", Tr["Per second"],
                                Tr["Damage and healing as amounts per second instead of totals. The /s button switches "
                                .. "this too."])),
                    }),
                Part("side/loot", Tr["Loot tab"], false,
                    Needs("side", Check("sideLoot", Tr["Loot tab"],
                        Tr["What your group looted, boss by boss, with who won each roll. Not the chat's loot lines: "
                        .. "the chat keeps those."])),
                    {
                        Group(Tr["Lists"],
                            Choice("lootWho", Tr["Whose loot"], {
                                { ns.LOOT_WHO.GROUP, Tr["The group's"],
                                    Tr["Everything the group looted, yours included."] },
                                { ns.LOOT_WHO.MINE, Tr["Mine"], Tr["Only what you looted or won."] },
                            }, Tr["The funnel button switches this too."]),
                            Choice("lootQuality", Tr["Least quality"], qualities,
                                Tr["Items below this quality are left out. The diamond button steps through these "
                                    .. "too."]),
                            Check("lootMoney", Tr["Money and currencies"],
                                Tr["Your share of looted money on each heading, and the currencies you loot as "
                                    .. "lines."])),
                        Group(Tr["Rolls"],
                            Check("rollFrame", Tr["Roll cards"],
                                Tr["A small card of MedalUI's own pops up for each item to roll on: the item, its "
                                    .. "level against what you wear, need, greed or pass. Everyone's rolls stand in "
                                    .. "this tab: the die button shows them. Untick it to keep the game's roll "
                                    .. "frames."]),
                            { kind = "slider", key = "rollsScale", label = Tr["Cards' scale"], min = 0.6, max = 1.6,
                                step = 0.05, tip = Tr["The roll cards' size, all of them."],
                                text = function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end },
                            Choice("rollsTextSize", Tr["Text size"], {
                                { 1, Tr["Small"] }, { 1.15, Tr["Normal"] }, { 1.3, Tr["Large"] },
                                { 1.45, Tr["Larger"] } }, Tr["The roll cards' text, the cards kept as they are."]),
                            Check("rollsSoundOpen", Tr["Sound when it pops up"],
                                Tr["A sound as an item to roll on pops the roll cards up. Not while cards are up "
                                    .. "already."]),
                            Needs("rollsSoundOpen", SoundChoice("rollsOpen", Tr["Pop-up sound"], SOUND_TIP)),
                            Check("rollsSoundLate", Tr["Tick when time runs short"],
                                Tr["A tick each second once an item you have not chosen on has twenty seconds left, "
                                    .. "until you choose or its time is up."]),
                            Needs("rollsSoundLate", SoundChoice("rollsTick", Tr["Tick sound"], SOUND_TIP)),
                            Channel("rollsSoundChannel",
                                Tr["Which of the game's volume sliders the roll cards' sounds follow. Master: "
                                    .. "only the master volume, however low the others are."]),
                            Check("simRolls", Tr["Simulate rolls"], Tr["Drop simulated items to roll on: their cards "
                                .. "pop up as for a real roll, their choices work, and a simulated group rolls too. A "
                                .. "small panel on the right sets what drops. Nothing is sent to the game."])),
                    }),
                -- (2026-12-02, the user's) what keeps it whole, and the
                -- speeds, for the background's dim and the global fade alike
                Tip(Tr["What keeps the panel whole, for the background's dim and the global fade alike."],
                    Group(Tr["General"],
                    Check("sideShowCombat", Tr["In combat"], Tr["Whole while you are in combat."]),
                    Check("sideShowTarget", Tr["With a target"], Tr["Whole while you have a target."]),
                    Check("sideShowHurt", Tr["Health not full"], Tr["Whole while your health is below its most."]),
                    Check("sideShowGroup", Tr["In a group"], Tr["Whole while you are in a party or a raid."]),
                    Check("sideShowMouse", Tr["On mouseover"], Tr["Whole while the pointer is over the panel."]),
                    Seconds("sideFadeIn", Tr["Fade in"], Tr["How long it takes to come back."]),
                    Seconds("sideFadeOut", Tr["Fade out"], Tr["How long it takes to fade."]))),
                Switched(Check("sideImmersion", Tr["Dim when idle"],
                        Tr["Left alone, the panel's background dims to its dimmed opacity, whole again on what "
                            .. "is ticked under General. Its text, buttons and tabs stay as they are."]),
                    Tr["Background"],
                    Opacity("sideFadedAlpha", Tr["Dimmed opacity"],
                        Tr["How much of the panel's background shows while it is dimmed."])),
                -- (2026-12-01, the user's)
                Switched(Check("sideAutoHide", Tr["Fade when idle"],
                        Tr["Left alone, all of the panel fades to its faded opacity but the glyph of the tab it "
                            .. "shows, lit. What is ticked under General brings it back, and so does a click on a "
                            .. "tab; it never fades on a tab left out under Exclude."]),
                    Tr["Global fade"],
                    { kind = "slider", key = "sideHideAfter", label = Tr["After inactivity"], min = 2, max = 120,
                        step = 1, tip = Tr["How long the panel is left alone, nothing under General ticked so, "
                            .. "before it fades."],
                        text = function(v) return string.format(Tr["%ds"], math.floor(v + 0.5)) end },
                    Opacity("sideHideAlpha", Tr["Faded opacity"],
                        Tr["How much of the panel shows while it is faded: at 0% only the tab's glyph, the "
                            .. "minimap hidden."]),
                    SideExclude()),
            },
        },
        {
            id = "windows", name = Tr["Windows"],
            intro = Tr["Shared by every profile. Blizzard's windows, reskinned."],
            groups = {
                Part("bags", Tr["Bags"], false,
                    Check("bags", Tr["Bags window"],
                        Tr["Your backpack, bags and reagent bag in one window, with a search, the game's sort and the "
                        .. "items in groups if you like. Untick it to keep the game's bags, or to use a bag "
                        .. "addon."], true),
                    {
                        Group(Tr["Window"],
                            Choice("bagsView", Tr["Show"], {
                                { "bags", Tr["Bags"], Tr["Each bag on rows of its own, under its name."] },
                                { "grid", Tr["Grid"],
                                    Tr["Every slot, bag by bag, the reagent bag on rows of its own."] },
                                { "groups", Tr["Groups"], Tr["The items in groups: new, equipment, consumables, quest "
                                    .. "items, trade goods, other and junk, with one slot for the free ones."] },
                            }, Tr["The window's Bags, Grid and Groups buttons switch this too. Kept across reloads."]),
                            Check("bagsItemLevel", Tr["Item levels"],
                                Tr["The item level in the corner of each weapon and piece of armour, in its quality's "
                                .. "colour."]),
                            -- (2026-12-04, the user's: "give bags fading slider in the options")
                            Opacity("bagsFadedAlpha", Tr["Faded opacity"],
                                Tr["While the pointer is off the open bags, the window fades to this. Pointing at it, "
                                .. "holding an item or typing in its search brings it back. 100% never fades."])),
                    }),
                Part("bank", Tr["Bank"], true,
                    Check("bank", Tr["Bank window"],
                        Tr["The bank in a window of MedalUI's own, standing on the chat panel or, detached, wherever "
                        .. "you drag it: the same views and search as the bags window, the game's sort, and the bank's "
                        .. "bag slots and their purchase below. Untick it to keep the game's bank."], true),
                    {
                        Group(Tr["Window"],
                            Choice("bankView", Tr["Show"], {
                                { "bags", Tr["Bags"], Tr["Each bank bag on rows of its own, under its name."] },
                                { "grid", Tr["Grid"], Tr["Every slot, bag by bag."] },
                                { "groups", Tr["Groups"], Tr["The items in groups: new, equipment, consumables, quest "
                                    .. "items, trade goods, other and junk, with one slot for the free ones."] },
                            }, Tr["The window's Bags, Grid and Groups buttons switch this too. Kept across reloads."])),
                    }),
                Part("character", Tr["Character"], false,
                    Check("character", Tr["Character window"],
                        Tr["Your character, reputations and currencies (and on Forever your skills, PvP rank and "
                        .. "statistics) in one window standing on the chat panel, with the gear down both sides of "
                        .. "your model and the stats under it. Untick it to keep the game's window."], true),
                    nil),
                Part("inspect", Tr["Inspect"], false,
                    Check("inspect", Tr["Inspect window"],
                        Tr["The player you inspect in one window standing on the side panel, opposite your own "
                        .. "character window: their gear down both sides of their model, and under it their item "
                        .. "level, talents, PvP rank, guild and realm. Untick it to keep the game's window."], true),
                    nil),
                Part("spellbook", Tr["Spellbook"], true,
                    Check("spellbook", Tr["Spellbook window"],
                        Tr["Your spells in one list, a section for General and each specialisation (and your "
                            .. "pet's), its "
                        .. "ranks folded under each spell, in one window standing on the side panel. Cast and drag "
                        .. "them out of combat; in combat it reads. Untick it to keep the game's spellbook."], true),
                    {
                        Group(Tr["Spells"],
                            Check("spellbookMissing", Tr["Mark spells not on a bar"],
                                Tr["A red edge on a spell that is on none of your action bars, nor in a macro on "
                                    .. "one. Its "
                                .. "tooltip says so, or names the lower rank that is."]),
                            Choice("spellbookUpRank", Tr["Top rank"], {
                                { "all", Tr["Every spell"], Tr["Every spell on your bars rises to its highest rank."] },
                                { "marked", Tr["Only those marked"],
                                    Tr["Only the spells you mark: Shift+Right-click one in "
                                    .. "the spellbook."] },
                                { "none", Tr["None"], Tr["Your bars keep the ranks you put on them."] },
                            }, Tr["As you learn a rank, a lower rank of it on your action bars is swapped for it, out "
                                .. "of combat. Also the spellbook's Top rank button."]),
                            Check("spellbookClickCast", Tr["Mark click-cast bindings"],
                                Tr["A spell bound in Click Casting (/cc) wears a small mouse on its icon, and its "
                                    .. "click "
                                .. "follows its rank (Racial · Shift+Middle). While Click Casting is open, the spells "
                                .. "it can bind glow, the rest grey out, and a click binds a spell instead of casting "
                                .. "it."])),
                    }),
                Part("talents", Tr["Talents"], true,
                    Check("talents", Tr["Talents window"],
                        Tr["Your talents, a tab for each tree, in one window standing on the side panel. Spend points, "
                        .. "then Apply; switch between your Primary and Secondary talents in its margin. Plans, there, "
                        .. "draws and keeps the orders to learn them in, or brings one from Wowhead's talent "
                        .. "calculator. In combat it reads. Untick it to keep the game's talents."], true),
                    nil),
                Part("professions", Tr["Professions"], true,
                    Check("professions", Tr["Professions window"],
                        Tr["Your professions in one window standing on the side panel: an overview, and a tab for each "
                        .. "profession that crafts, with its recipes and Create. Crafting and the overview's spells "
                        .. "work out of combat. Untick it to keep the game's professions."], true),
                    {
                        Group(Tr["Overview"],
                            Choice("professionsArt", Tr["Overview art"], {
                                { "engraved", Tr["Engraved"], Tr["Gold etching on dark: calm behind the words."] },
                                { "painted", Tr["Painted"], Tr["Full colour, with painted light and haze."] },
                                { "poster", Tr["Poster"], Tr["A few flat tones for each scene, crisp."] },
                            }, Tr["The pictures behind the Overview's primary professions and its night sky."])),
                    }),
                Part("lfg", Tr["Group finder"], false,
                    Check("lfgWindow", Tr["Looking for group and Who"],
                        Tr["The groups listed, your own listing and Who in one box standing on the chat box, where the "
                        .. "quest tracker stands (it steps aside while the box is open): Browse shows each group's "
                        .. "activity, leader, note, the roles it needs, its size and age, and a click opens its "
                        .. "members with Whisper and Ask to join; List me lists you as the roles you pick, for the "
                        .. "activities you tick, with a note; Who asks who is online, with your zone, your level and "
                        .. "your guild a click away. It opens on the game's LFG button and key, and on the Friends "
                        .. "window's Who tab. Forever's group finder only: on retail the game's stays, and the box has "
                        .. "Who alone. Untick it to keep the game's."], true),
                    nil),
                Part("cdm", Tr["Cooldown Manager"], false,
                    Check("cdmWindow", Tr["Cooldown Manager window"],
                        Tr["The game's Cooldown Manager (/cdm, Edit Mode's Cooldown Settings) in MedalUI's dress, "
                        .. "standing on the chat box where the LFG window stands: its tabs across the top, its spells "
                        .. "as round medallions. Everything in it is still the game's own: dragging spells between "
                        .. "Essential, Utility and Not displayed, their order, the alerts on a right-click, the "
                        .. "layouts per spec, import and export. It and the LFG window close each other. Untick it to "
                        .. "keep the game's look."],
                        true),
                    {
                        Group(Tr["Display"], Check("cdmDisplay", Tr["Cooldowns in MedalUI's dress"],
                            Tr["The game's cooldown and buff icons and its tracked bars in MedalUI's dress, each "
                            .. "viewer placed, laid out and shaped on its own: Essential, Utility, Tracked buffs and "
                            .. "Tracked bars, under Cooldowns. Edit Mode moving them is undone out of combat; their "
                            .. "movers move them. Untick it for the game's own in their Edit Mode places."],
                            true)),
                    }),
                Part("cc", Tr["Click Casting"], false,
                    Check("ccWindow", Tr["Click Casting window"],
                        Tr["The game's Click Casting (/cc) in MedalUI's dress, standing on the chat box where "
                            .. "the LFG "
                        .. "window stands, the spellbook open beside it: each binding a round icon with its click as "
                        .. "keycaps under its name. Everything in it is still the game's own: binding a spell or a "
                        .. "macro, mouseover cast and its key, reset and save. It, the Cooldown Manager and the LFG "
                        .. "window close each other. Untick it to keep the game's look."], true),
                    nil),
                Part("npc", Tr["Gossip and vendors"], false,
                    Needs("chat", Check("npcWindows", Tr["Gossip, quest, vendor, trainer, flight and mailbox windows"],
                        Tr["What an NPC says, its quest pages, its wares and what it teaches in one box standing "
                            .. "on the "
                        .. "chat box, where the quest tracker stands (it steps aside while the box is open). A "
                        .. "vendor's tabs show its wares and what you sold it, with buttons to repair and to sell your "
                        .. "grey items; a trainer's tabs show what you can learn now, what you cannot yet, or what you "
                        .. "know; the flight map stands there bare, with the places you can fly to under it (Forever's "
                        .. "map: retail's other one stays the game's); the mailbox's tabs show your letters, with Open "
                        .. "all, and a letter to send, the names you write to offered as you type. Needs the chat box. "
                        .. "Untick it to keep the game's windows, or to use an addon for them."], true)),
                    {
                        Group(Tr["Keys"], Check("npcSpace", Tr["Spacebar for quests and gossip"],
                            Tr["Space presses a quest's Accept, Continue or Complete Quest while its page is open, "
                            .. "and picks a gossip window's first choice, instead of jumping. A gossip window's "
                            .. "choices are numbered either way: the keys 1 to "
                            .. "0, - and = pick them, and the action bar buttons on those keys wait until it "
                                .. "closes."])),
                        Group(Tr["Quests"], Check("npcQuestItems", Tr["Open quest items"],
                            Tr["When you get an item that begins a quest, the box opens on it: Read the quest (or "
                                .. "Space, "
                            .. "with the Spacebar option) shows the quest, Later puts it away. Items you carry already "
                            .. "when you log in do not ask."])),
                    }),
            },
        },
        {
            -- (2026-12-13, the user's: "tabs at the top instead of Look,
            -- Visibility, Behaviour. A tab for each quests element (General
            -- (if needed), Tracker, Log, and Zonetab (if enabled, copies its
            -- settings over for congruency). It should borrow from the long
            -- resource bars section tab system for look, visibility, and
            -- behaviour.") a sheet for each part, its own switch in its
            -- head, its options in tabs within its card
            id = "quests", name = Tr["Quests"], intro = Tr["Shared by every profile."],
            groups = {
                -- (not the tracker's: live while it is off; left out where the
                -- game has no such marker, and with it the General sheet)
                ns.waypoint.Navigation() and On("general", Group(Tr["Navigation"],
                    (function()
                        -- greyed, with why, while the game's is broken (Forever's
                        -- update of 21 November 2026); live again once it reads back
                        local works = ns.waypoint.NavigationWorks()
                        local c = Check("questsNavigation", Tr["Marker in the world"], works
                            and Tr["The game's own marker at your tracked quest's objective, or your waypoint: a "
                            .. "diamond in the world with its distance. MedalUI turns it on at each login; "
                            .. "switched off here, it is turned off once."]
                            or Tr["Off for now: the game's own marker has not worked since WoW Forever's update "
                            .. "of 21 November, even turned on by hand. It comes back here once the game has it "
                            .. "again."])
                        c.always = true
                        c.can = ns.waypoint.NavigationWorks
                        return c
                    end)())) or nil,
                On("tracker", Part("quests", Tr["Quest tracker"], false,
                    Check("quests", Tr["Quest tracker"],
                        Tr["Your tracked quests on the left of the screen: by zone, each zone folding, with a button "
                        .. "for a quest's item. Reads Questie's tracked quests when Questie is loaded; "
                        .. "Questie's own tracker is left to Questie's options."], true),
                    { Group(Tr["Tracker"],
                        { kind = "tab", title = Tr["Look"] },
                        Choice("questsTree", Tr["Objectives"], {
                            { false, Tr["Bullets"],
                                Tr["Each objective under its quest, bulleted, in the quest log's order."] },
                            { true, Tr["Tree"], Tr["On the branches of a tree, the finished ones risen to the top "
                                .. "and dimmed, what is left at the foot."] },
                        }, Tr["How a quest's objectives are drawn under it."]),
                        FontChoice("questsTitleFont", Tr["Title font"], Tr["The quests' titles. Fonts other addons "
                            .. "share (LibSharedMedia) are listed too."]),
                        Points("questsTitleSize", Tr["Title size"],
                            Tr["The quests' titles, and their marks with them."]),
                        FontChoice("questsObjectiveFont", Tr["Objective font"], Tr["The objectives under each quest."]),
                        Points("questsObjectiveSize", Tr["Objective size"], Tr["The objectives under each quest. Every "
                            .. "row is as tall as the larger of the two sizes needs."]),
                        { kind = "tab", title = Tr["Visibility"] },
                        { kind = "sub", title = Tr["Full view"] },
                        Check("questsFullMouseover", Tr["Only on mouseover"],
                            Tr["Hidden until the pointer is over the tracker's column."]),
                        Check("questsFullCombat", Tr["Hidden in combat"],
                            Tr["Gone in combat, items too, and clicks go through to what is behind it."]),
                        { kind = "sub", title = Tr["Minimal view"] },
                        Check("questsMinimalMouseover", Tr["Only on mouseover"],
                            Tr["Hidden until the pointer is over the box."]),
                        Check("questsMinimalCombat", Tr["Hidden in combat"],
                            Tr["Gone in combat, items too, and clicks go through to what is behind it."]),
                        { kind = "tab", title = Tr["Behaviour"] },
                        Choice("questsView", Tr["View"], {
                            { "full", Tr["Full"], Tr["The character window's place, on the strip up to the screen's "
                                .. "top, fading to a tenth at the right, over the chat."] },
                            { "minimal", Tr["Minimal"], Tr["A box of its own: drag its heading, size it by its "
                                .. "corner, Ctrl-wheel over its heading to scale it."] },
                        }, Tr["How the tracker stands. Its own button changes it too."]),
                        Choice("questsSort", Tr["Sort"], {
                            { "level", Tr["Level"],
                                Tr["The lowest quests first, and the zones by their lowest quest."] },
                            { "zone", Tr["Zone"], Tr["The zone you are in first, then the rest by name."] },
                            { "distance", Tr["Distance"], Tr["The nearest quests first, by the game's objective "
                                .. "markers on the map; the zones by their nearest quest."] },
                        }, Tr["How the quests are ordered. The tracker's own button changes it too."]),
                        Button(Tr["Reset the minimal view"], function() ns.SetOption("questsPlace", false) end,
                            Tr["The minimal view back to the top left, at its first size and scale."])) })),
                On("log", Part("questlog", Tr["Quest log"], false,
                    Check("questLog", Tr["Quest log"],
                        Tr["Every quest in your log in a window on the right strip, as the spellbook's: by zone, each "
                        .. "with its level, experience, coin and whether it gives an item; a zone's eye tracks or "
                        .. "stops tracking all its quests, Drop abandons the quests you tick, and a quest opens its "
                        .. "own page. It opens on the quest log key and the Quests button, and the map no longer shows "
                        .. "the game's quest log. Untick it to keep the game's."], true),
                    nil)),
                -- the Side panel's Zone tab card, as it is there, while the tab is on
                On("zone", ZoneTab(false)),
            },
        },
        {
            -- (2026-12-06, the user's: Blizzard's toasts in the iron, movable
            -- in Edit Mode; window/toasts.lua) their look, their place, a test
            id = "toasts", name = Tr["Toasts"], intro = Tr["Shared by every profile."],
            groups = Concat({
                Group(Tr["Look"],
                    Check("toastSkin", Tr["Iron toasts"],
                        Tr["Blizzard's toasts (loot, money, recipes, achievements, pets, mounts, toys, dungeons and "
                        .. "the rest) on an iron plate: the icon in a socket, the label on a band, the name under "
                        .. "it. Untick it for the game's own art."], true)),
            }, Placed("toasts", Tr["Place"],
                Tr["Or Alt + drag a toast, or drag the Toasts mover in Edit Mode. Above the "
                .. "screen's middle they stack down from it, below it up."]), {
                Group(Tr["Test"],
                    Button(Tr["Show test toasts"], function() if ns.toasts then ns.toasts.Test() end end,
                        Tr["An item, money, a recipe and, where the game has achievements, an achievement, a Feat of "
                        .. "Strength and a guild's: to see their look and place."])),
            }),
        },
        {
            -- (2026-12-05, the user's: "move it into its own menu in /mui > Interface") the
            -- drawers and what each rests on (strips/drawer.lua, strips/infocells.lua)
            id = "strips", name = Tr["Corner strips"], intro = Tr["Shared by every profile."],
            groups = {
                Group(Tr["Drawers"],
                    Check("stripDrawerLeft", Tr["Left drawer"],
                        Tr["The micro menu rolls away behind the chevron beside your portrait. The strip shows "
                        .. "the Left drawer's elements instead."]),
                    Check("stripDrawerRight", Tr["Right drawer"],
                        Tr["The shortcut keys and the clock roll away behind the chevron beside the backpack. "
                        .. "The strip shows the Right drawer's elements instead."])),
                Tip(Tr["From the medallion inward. An element there is nothing of (reagents a class has none "
                    .. "of, ammo off a hunter) shows nothing; more cells than the strip holds leave the last "
                    .. "off."], Group(Tr["Left drawer"], StripOrder("left"))),
                Group(Tr["Right drawer"], StripOrder("right")),
                Group(Tr["Gauges"],
                    Slider("stripAmmoFull", Tr["Ammo gauge"], 200, 5000, 100,
                        Tr["How many arrows or bullets fill the gauge a hunter's ammo shows. Red is under 200, "
                        .. "green is full; its tooltip gives the count."])),
            },
        },
        {
            id = "tray", name = Tr["Edge Draw"], intro = Tr["Shared by every profile."],
            master = Check("tray", Tr["Edge Draw"],
                Tr["Rails of tabs that slide out from the screen's edges when the pointer rests there: the left "
                .. "edge's for the windows on the left, the top edge's for quick settings. A click opens a "
                .. "window, or closes it when it is open (its tab lit gold). A rail goes a moment after the "
                .. "pointer leaves it; not while the game menu is open."], true),
            groups = {
                Group(Tr["Appearing"],
                    Seconds("trayDelay", Tr["Time to appear"],
                        Tr["How long the pointer rests at an edge before its rail comes out: a pass along the edge "
                        .. "on the way somewhere else does not bring it."])),
                -- (2026-12-12, the user's) each edge its own switch and tabs
                Switched(Check("trayLeft", Tr["Left edge"],
                        Tr["Touch the screen's left edge, near its middle: a rail of tabs slides out there, a tab "
                        .. "for each window on the left."]),
                    Tr["Left edge"],
                    Check("trayCharacter", Tr["Character"], Tr["The character window."]),
                    Check("trayQuests", Tr["Quest tracker"],
                        Tr["Hides or shows the quest tracker, until its tab shows it again; the chat box comes "
                        .. "down to the chat while it is hidden."]),
                    Check("trayLFG", Tr["Group finder"], Tr["The LFG / Who window, while its option is on."]),
                    Check("trayChatLog", Tr["Chat log"], Tr["The chat's log, while the chat panel is on."]),
                    Check("trayCdm", Tr["Cooldown Manager"],
                        Tr["The game's Cooldown Manager, where the client has one."]),
                    Check("trayCc", Tr["Click Casting"], Tr["The game's Click Casting, where the client has it."])),
                Switched(Check("trayTop", Tr["Top edge"],
                        Tr["Touch the screen's top edge: a rail of tabs slides down there, a tab for each quick "
                        .. "settings window. The top-left corner is the left edge's."]),
                    Tr["Top edge"],
                    Check("trayTopGroups", Tr["Group frames"],
                        Tr["Quick settings for the party and raid frames: power bars, mana, the health fade, "
                        .. "the editor."]),
                    Check("trayTopOverhead", Tr["Overhead"],
                        Tr["Quick settings for the overhead: its screen edge, frames and bars, its opacity."]),
                    Check("trayTopResource", Tr["Resource bar"],
                        Tr["Quick settings for the long resource bar: what it shows, its sweep and sounds."])),
            },
        },
        {
            id = "tooltips", name = Tr["Tooltips"],
            intro = Tr["Every tooltip in MedalUI's ornament: items, spells, units, auras, quests, mail and world "
                .. "objects."],
            -- (2026-12-12, the user's) the reskin is the page's switch: built
            -- in since mdlui_Tooltips merged, no longer an addon page
            master = Check("tooltips", Tr["Reskin tooltips"],
                Tr["Draws every tooltip as a MedalUI panel. Untick it to keep the game's tooltips, or to use "
                .. "a tooltip addon."], true),
            groups = {
                Group(Tr["Styles"],
                    Button(Tr["Open tooltip styles"], function()
                        if SlashCmdList and SlashCmdList.MDLUI_TOOLTIPS then
                            if ns.CloseOptions then ns.CloseOptions() end
                            SlashCmdList.MDLUI_TOOLTIPS("")
                        end
                    end, Tr["Closes this window and opens the tooltips' own: each kind of tooltip's look, with a "
                        .. "live sample (/mdltip)."]),
                    Button(Tr["Tooltip options"], function()
                        if SlashCmdList and SlashCmdList.MDLUI_TOOLTIPS then
                            if ns.CloseOptions then ns.CloseOptions() end
                            SlashCmdList.MDLUI_TOOLTIPS("options")
                        end
                    end, Tr["Closes this window and opens the tooltips' own on its Options page "
                        .. "(/mdltip options)."])),
            },
        },
        {
            -- (2026-11-28) quests to take on the world map, from QuestieDB
            -- (quests/available.lua)
            id = "questiedb", name = Tr["QuestieDB (ext)"], intro = Tr["Shared by every profile."],
            more = Tr["Enable the QuestieDB addon in your AddOns list: MedalUI reads it for the quests you can "
                .. "take and where they are given."],
            enabled = function() return ns.questGuide and ns.questGuide.Ready() end,
            master = Check("mapQuests", Tr["Quests to take on the map"],
                Tr["A \"!\" on the world map at each place a quest you can take now is given: its quests "
                .. "in its tooltip, a click for a waypoint there. Quests in your log, done, or not yet open "
                .. "to you are left out."]),
            groups = {
                Group(Tr["World map"],
                    Needs("mapQuests", Choice("mapQuestsZones", Tr["Zones"], {
                        { "all", Tr["All zones"], Tr["Every zone's quests: on its own map, and on the maps that "
                            .. "hold it, its continent's too."] },
                        { "here", Tr["Your zone"], Tr["Only the quests of the zone you are in, on the maps that "
                            .. "show it."] },
                    }, Tr["Whose quests the map shows."])),
                    -- (2026-11-28) the game's colours for a quest's level are
                    -- the ranges; its required level the limit
                    Needs("mapQuests", Choice("mapQuestsLevels", Tr["Levels"], {
                        { "near", Tr["Near your level"], Tr["The quests the game colours green or yellow for you."] },
                        { "all", Tr["Any level"], Tr["The grey ones too."] },
                    }, Tr["Which quests the map shows, by the game's colours for their levels. A quest above "
                        .. "the level it needs is never shown."])),
                    Needs("mapQuests", Check("mapQuestsHigh", Tr["Higher quests"],
                        Tr["The orange and red quests you can take already, to pick up early: a marker of their "
                        .. "colour."])),
                    Needs("mapQuests", Check("mapQuestsRepeatable", Tr["Repeatable quests"],
                        Tr["Quests you can take again and again, with a blue marker."])),
                    Needs("mapQuests", Slider("mapQuestsSize", Tr["Marker size"], 12, 32, 1,
                        Tr["A marker's size on the screen, the same at every zoom."]))),
                Group(Tr["Questie"],
                    Needs("mapQuests", Check("mapQuestsWithQuestie", Tr["Also beside Questie's"],
                        Tr["Questie marks quests to take on the map itself. While it is loaded with them on, "
                        .. "MedalUI's step aside; tick this to show both."]))),
            },
        },
        {
            -- (2026-12-13, the user's pick C of /workspace/f1-skin-mockup.png)
            -- window/f1skin.lua: F1 Forever's window in the iron
            id = "f1forever", name = Tr["F1 Forever (ext)"], intro = Tr["Shared by every profile."],
            more = Tr["Enable the F1 Forever addon in your AddOns list: MedalUI dresses its /f1 window."],
            enabled = function() return ns.f1skin and ns.f1skin.Loaded() end,
            master = Check("f1Skin", Tr["Iron /f1 window"],
                Tr["F1 Forever's window in MedalUI's iron: its frame, a bronze head, its list and entry on "
                .. "raised plates, its blues in gold, the selected row marked by a gold bar. Its layout and "
                .. "pages stay F1's own; nothing in its folder is changed."], true),
            -- (2026-12-14, the user's: "give f1 a menu in /mui > extensions")
            groups = {
                Group(Tr["F1 Forever"],
                    Button(Tr["Open F1 Forever"], function()
                        local run = SlashCmdList and SlashCmdList.FOREVERDB
                        if run then
                            if ns.CloseOptions then ns.CloseOptions() end
                            run("")
                        end
                    end, Tr["Its window, as /f1 opens it."])
                ),
                Group(Tr["Lookups"],
                    Check("f1AltQuests", Tr["Alt+click on quests"],
                        Tr["Alt+left click on a quest in the tracker, the quest log, the Zone tab or on the map "
                        .. "opens its page in F1 Forever: its tips and chain."]),
                    Check("f1AltItems", Tr["Alt+click on items"],
                        Tr["Alt+left click on an item in your bags or the bank looks it up in F1 Forever."])
                ),
            },
        },
        {
            id = "radial", name = Tr["Radial menu (ext)"],
            intro = Tr["Provided by the optional mdlui_RadialMenu companion addon."],
            more = Tr["Enable mdlui_RadialMenu in your AddOns list to build radial menus: hold a key, sweep the mouse "
                .. "towards a button and let go."],
            enabled = function() return SlashCmdList and SlashCmdList.MDLUI_RADIAL ~= nil end,
            groups = {
                Group("mdlui_RadialMenu",
                    Button(Tr["Open radial editor"], function()
                        if SlashCmdList and SlashCmdList.MDLUI_RADIAL then
                            if ns.CloseOptions then ns.CloseOptions() end
                            SlashCmdList.MDLUI_RADIAL("")
                        end
                    end, Tr["Closes this window and opens mdlui_RadialMenu's editor: its radials, their buttons "
                        .. "and keys (/mdlradial)."]),
                    Button(Tr["Radial options"], function()
                        if SlashCmdList and SlashCmdList.MDLUI_RADIAL then
                            if ns.CloseOptions then ns.CloseOptions() end
                            SlashCmdList.MDLUI_RADIAL("options")
                        end
                    end, Tr["Closes this window and opens the editor's Options tab: how a radial opens, its size, "
                        .. "names and fonts (/mdlradial options)."])),
            },
        },
    }
    table.insert(list, 2, Shared(list))
    for _, page in ipairs(list) do
        if page.tabs then
            for _, tab in ipairs(page.tabs) do Dress(tab, page.id .. "/" .. tab.id) end
        else
            Dress(page, page.id)
        end
    end
    AlsoOnShared(list)
    return list
end

-- The sidebar: its categories in order, each a heading over its items (a
-- page, or one of a page's tabs; a tab `under` another is indented below it). Only the shown page's category is open.
-- A category's scope or note sits by its heading on Modules; its glyph
-- (media/strips) by its heading in the sidebar.
function ns.OptionCategories()
    return {
        { name = Tr["Overview"], glyph = "menu", items = { "dashboard", "modules", "general", "tutorials" } },
        { name = Tr["Shared"], glyph = "channels", scope = Tr["Every part's, in one place"],
            items = { "shared/visibility", "shared/auras", "shared/minimap", "shared/sounds", "shared/look" } },
        { name = Tr["Console"], glyph = "skills", scope = Tr["Kept per profile"],
            items = { "console/general", "console/bar", "console/paging", "console/cast" } },
        -- shared by every profile, unlike the console (2026-11-15): its own
        -- heading, its one page opened by it (window.lua's Single)
        { name = Tr["Overhead"], glyph = "chevron-up", scope = Tr["Shared by every profile"],
            items = { "console/overhead" } },
        { name = Tr["Cooldowns"], glyph = "side-timeless", scope = Tr["Kept per profile"],
            items = { "cooldowns/essential", "cooldowns/utility", "cooldowns/buffs", "cooldowns/bars" } },
        { name = Tr["Unit frames"], glyph = "character",
            items = { "units/general", "units/party", "units/raid", "units/battleground", "units/boss",
                "units/arena" } },
        { name = Tr["Interface"], glyph = "view-full", scope = Tr["Shared by every profile"],
            items = { "chat", "side", "strips", "quests", "tray", "windows", "toasts", "tooltips" } },
        { name = Tr["Extensions"], glyph = "misc", note = Tr["Other addons"], items = { "questiedb", "f1forever",
            "radial" } },
    }
end
