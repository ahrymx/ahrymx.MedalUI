-- The inspect window's Talents page (Forever): the inspected player's
-- trees, drawn as the talents window draws yours (spells/talents.lua,
-- ns.talents.Draw), read only. The game keeps an inspection's talents as a
-- config of their own (Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID),
-- known once the inspection has come back (C_Traits.HasValidInspectData).
--
--   [ Arms        ][ Fury        ][ Protection  ]   <- joined under the head
--   [ ◆ 14 points ][ ◆ 0 points  ][ ◆ 0 points   ]      (a tab a tree)
--   14 points spent                                   <- their points
--        [o]     [o]
--         |                     (the tree, its talents' ranks)
--        [o] 2/5 [o]
--   ---------------------------------------------------------------
--   the chosen talent's name, rank and what each rank gives
--   ---------------------------------------------------------------
--   [ Character ][ Talents ]                (backpack)   <- the margin
--
-- (2026-11-29, the user's: as their own talents window) the tabs over the
-- tree switch it, the talents window's own panel (ns.talents.TreePanel);
-- the margin switches the window's pages (ns.inspect.Switch). Each
-- inspection opens on the tree with the most points. A click on a talent reads it in the details; Shift-click
-- links it. Its tab is not there where the game has no such config
-- (retail keeps Blizzard's own route to them: the window stays as it is).
local _, ns = ...
local Tr = ns.L

local LINES = 4

local page = { key = "inspectTalents", linen = false, label = Tr["Talents"], tip = Tr["Their talents"],
    glyph = "talents", order = 2,
    flex = true, height = 0, bandUsed = true, readonly = true, over = 8 }
page.nodes, page.edges = {}, {}
local tree                              -- the tree in view, by its place; nil: the fullest, chosen anew

local function T() return ns.talents end
local function Config()
    return Constants and Constants.TraitConsts and Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID or -1
end
-- the inspection's talents, when they are known
local function Valid()
    return C_Traits and C_Traits.HasValidInspectData and C_Traits.HasValidInspectData() and T() ~= nil
end

local function Read()
    if not Valid() then return end
    local config = Config()
    local ok, groups = pcall(T().Groups, config)
    if not ok or not groups or #groups == 0 then return end
    return config, groups, T().Spent(config, groups)
end

-- "14/0/0", for the summary's ribbon (inspect/page.lua)
function ns.inspect.TalentSplit()
    local _, groups, spent = Read()
    if not groups then return end
    local list = {}
    for i, g in ipairs(groups) do list[i] = spent[g.groupID] or 0 end
    return table.concat(list, "/")
end

-- the tree in view: the one chosen, else the one with the most points
local function InView(groups, spent)
    if tree and groups[tree] then return tree end
    local best, most = 1, -1
    for i, g in ipairs(groups) do
        if (spent[g.groupID] or 0) > most then best, most = i, spent[g.groupID] or 0 end
    end
    return best
end

local function Hide()
    for _, b in ipairs(page.nodes) do b:Hide() end
    for _, l in ipairs(page.edges) do l:Hide() end
    for _, l in ipairs(page.halos or {}) do l:Hide() end
end

function page.Refresh()
    local config, groups, spent = Read()
    page.waiting:SetShown(not config)
    page.switch.Refresh()
    if not config then
        Hide()
        page.console:Hide()
        page.details:Set(nil)
        return
    end
    local at = InView(groups, spent)
    local group = groups[at]
    local class = select(2, UnitClass(ns.inspect.Unit()))
    page.ground.Set(class, at)
    page.config = config
    local byID = T().Draw(page, config, group, groups)
    -- the tabs: a tree each, its points; under them all their points
    local c, all, counts = page.console, 0, {}
    for i, g in ipairs(groups) do counts[i] = spent[g.groupID] or 0 end
    for _, n in pairs(spent) do all = all + n end
    c:Show()
    c.held, c.class = at, class
    page.groups = groups
    T().TreeTabs(page, groups, counts)
    c.number:SetText(all)
    c.caption:SetText(ns.Plural(all, Tr["|4point:points; spent"]))
    local chosen = page.chosen and byID[page.chosen]
    if chosen then
        local node = chosen.node
        page.details:Set({ title = chosen.talent.name, sub = format(Tr["Rank %d/%d"], node.ranksPurchased,
            node.maxRanks),
            text = T().Describe(chosen) })
    else
        page.details:Set(nil)
    end
end

-- Forever's trees only, as the talents window's (its micro menu's own
-- talents button, the spec groups' configs)
function page.Available()
    return C_Traits ~= nil and C_Traits.HasValidInspectData ~= nil and ns.talents ~= nil
        and SpellbookMicroButton ~= nil and C_SpecializationInfo ~= nil
        and C_SpecializationInfo.GetCombatConfigIDForSpecGroup ~= nil
end

function page.Build(body, foot, band)
    page.body = body
    -- the tree's ground, in the colour of the role of the tree in view
    -- (Refresh)
    page.ground = T().Ground(body)
    -- the talents window's panel (spells/talents.lua) joined under the
    -- head: a tab a tree (a click views it), their points under them
    page.console = T().TreePanel(page, ns.inspect.W, function(i)
        if tree == i then return end
        tree = i
        page.chosen = nil
        page.Refresh()
    end, function(i)
        local g = page.groups and page.groups[i]
        local _, _, spent = Read()
        return g and format(Tr["%s: %d |4point:points;"], g.displayName or "?", spent and spent[g.groupID] or 0)
    end)
    page.waiting = ns.Text(body, 13)
    page.waiting:SetPoint("CENTER")
    page.waiting:SetTextColor(unpack(ns.colors.dim))
    page.waiting:SetText(Tr["Their talents have not come yet."])
    page.details = ns.character.Details(foot, nil, Tr["Choose a talent to read it."], LINES)
    page.footHeight = page.details.height
    page.switch = ns.inspect.Switch(band, page)
end

page.events = { "INSPECT_READY", "TRAIT_CONFIG_UPDATED" }
-- a new inspection opens on its fullest tree
function page.OnEvent(event)
    if event == "INSPECT_READY" then tree, page.chosen = nil, nil end
end

page.under = T() and T().panelHeight
ns.inspect.InspectPage(page)
ns.inspect.talents = page
