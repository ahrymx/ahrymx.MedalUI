-- The raid frames: a column per raid group that has members, under its
-- "Group N" tab, five units down; Blizzard's raid frames are retired. Each
-- group is a SecureGroupHeaderTemplate, which makes and fills its buttons
-- itself, in combat too, so a member joining mid-fight still shows. Columns
-- move only out of combat: a group that first fills in combat shows in the
-- column it was last given, the skin widened to it with no tab over the
-- empty columns between, and the box closes up when combat ends. The skin
-- is as tall as the fullest group (the holder keeps room for five).
local _, ns = ...
local Tr = ns.L

local W = ns.GROUP
local ROWS = 5
-- a cell is 112x36 until the editor sizes it (ns.CellSize, editor.lua)
local function Size() return ns.CellSize("raid") end
local function Height(rows)
    local _, h = Size()
    rows = rows or ROWS
    return rows * h + (rows - 1) * W.gap
end

local box = ns.GroupBox("MedalUIRaid", "raidPoint", { "TOPLEFT", "TOPLEFT", 40, -240 },
    function() return ns.InBattleground() and "bgMoverHover" or "raidMoverHover" end, true)
ns.raidBox = box

-- A header's new button, styled from its initial configuration (the
-- header calls back through CallMethod; a button's unit is set after).
local function Style(_, name)
    local b = _G[name]
    if not b or b.health then return end
    ns.GroupCell(b, Size())
    ns.GroupRole(b)
    ns.DeadLook(b)
    ns.AttachAuras(b, "raid")
    ns.EditableCell(b, "raid")
    ns.ApplyEdits(b)
    b:RegisterForClicks("AnyUp")
    b:HookScript("OnAttributeChanged", function(self, key, value)
        if key == "unit" then ns.WatchGroupUnit(self, value) end
    end)
    b:HookScript("OnShow", function(self) if self.unit then ns.UpdateGroupCell(self) end end)
    b:SetScript("OnEnter", function(self) if UnitFrame_OnEnter then UnitFrame_OnEnter(self) end end)
    b:SetScript("OnLeave", function(self) if UnitFrame_OnLeave then UnitFrame_OnLeave(self) end end)
    ns.WatchGroupUnit(b, b:GetAttribute("unit"))
end

-- at the cell size of the moment: set again when the editor changes it
local function Config()
    return ([[
    self:SetWidth(%d)
    self:SetHeight(%d)
    self:SetAttribute("*type1", "target")
    self:SetAttribute("*type2", "togglemenu")
    self:GetParent():CallMethod("Style", self:GetName())
]]):format(Size())
end

local headers = {}
for g = 1, 8 do
    local h = CreateFrame("Frame", "MedalUIRaidGroup" .. g, box, "SecureGroupHeaderTemplate")
    h.Style = Style
    h:SetAttribute("template", "SecureUnitButtonTemplate")
    h:SetAttribute("initialConfigFunction", Config())
    h:SetAttribute("showRaid", true)
    h:SetAttribute("groupFilter", tostring(g))
    h:SetAttribute("point", "TOP")
    h:SetAttribute("yOffset", -W.gap)
    h:SetAttribute("unitsPerColumn", ROWS)
    h:Show()
    headers[g] = h
end
ns.raidHeaders = headers
-- (2026-12-10, the user's) each group's members by role, in the player's
-- order (groupRoleOrder), those with none last; the header sorts them
-- itself, a member joining in combat too. Set out of combat.
local function Sorted()
    if not UnitGroupRolesAssigned then return end
    local order = table.concat(ns.GroupRoleOrder(), ",") .. ",NONE"
    ns.OutOfCombat(function()
        for _, h in ipairs(headers) do
            h:SetAttribute("groupBy", "ASSIGNEDROLE")
            h:SetAttribute("groupingOrder", order)
        end
    end)
end
Sorted()
ns.On("PLAYER_LOGIN", Sorted)
ns.OnSetting("groupRoleOrder", Sorted)

-- The preview's raid: the simulation panel's groups of five (simulate.lua),
-- plain frames (a header shows only real members), in the Raid set's state.
local NAMES = {
    { "Nokamii", "MAGE" }, { "Thalric", "PRIEST" }, { "Ahrymx", "PALADIN" }, { "Velis", "ROGUE" },
    { "Brannoc", "HUNTER" }, { "Isolde", "DRUID" }, { "Kerrin", "SHAMAN" }, { "Mardu", "WARLOCK" },
    { "Ysolt", "DEATHKNIGHT" }, { "Orrin", "WARRIOR" },
}
-- (2026-12-09) a tank and a healer in each group of five, the rest damage
local ROLES = { "TANK", "HEALER", "DAMAGER", "DAMAGER", "DAMAGER" }
local STUBS = {}
for i = 1, 40 do
    local who = NAMES[(i - 1) % #NAMES + 1]
    STUBS[i] = { name = who[1], class = who[2], health = 100 - (i * 13) % 60, maxHealth = 100,
        power = 70, maxPower = 100, powerType = 0, role = ROLES[(i - 1) % 5 + 1] }
end
-- A cell at a size: its role and texts placed again on its band (the
-- editor's writes undone first, then put back, as the party's are)
local function Fit(b, w, h)
    ns.SizeGroupCell(b, w, h)
    ns.editor.Relaid(b, "name", "level", "value", "role")
    ns.PlaceGroupRole(b)
    ns.ApplyEdits(b)
end
local previews = {}
local function Preview(i)
    if previews[i] then return previews[i] end
    local b = ns.GroupCell(CreateFrame("Frame", nil, box), Size())
    b:SetFrameLevel(box:GetFrameLevel() + 2)    -- over the skin, as a header's cells are
    ns.GroupRole(b)
    ns.DeadLook(b)
    ns.AttachAuras(b, "raid")
    ns.EditableCell(b, "raid")
    ns.ApplyEdits(b)
    b.unit = "raidpreview" .. i
    b.stub = STUBS[i]
    b:Hide()
    previews[i] = b
    return b
end

-- The groups with members now, in order, and the most any of them has.
local function Groups()
    local used, most = {}, 1
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do
            local _, _, group = GetRaidRosterInfo(i)
            if group then
                used[group] = (used[group] or 0) + 1
                most = math.max(most, used[group])
            end
        end
    end
    local list = {}
    for g = 1, 8 do if used[g] then table.insert(list, g) end end
    return list, most
end

-- Each group's column, as last laid out (out of combat).
local placed = {}

-- The tabs, a column each: the groups in use in theirs, by where they were
-- last placed, which in combat may leave columns empty.
local function Titles(groups, preview)
    local titles = {}
    if preview or not next(placed) then
        for i, g in ipairs(groups) do titles[i] = format(Tr["Group %d"], g) end
    else
        local last = 0
        for _, g in ipairs(groups) do last = math.max(last, placed[g]) end
        for i = 1, last do titles[i] = false end
        for _, g in ipairs(groups) do titles[placed[g]] = format(Tr["Group %d"], g) end
    end
    if #titles == 0 then titles[1] = format(Tr["Group %d"], 1) end
    return titles
end

local function Update()
    local CELL_W, CELL_H = Size()
    local HEIGHT = Height()
    local preview = ns.db.simParty and not IsInRaid()
    local groups, rows = Groups()
    local n = 0
    if preview then
        groups, rows = {}, ROWS
        for g = 1, ns.sim.raid.groups do groups[g] = g end
        n = #groups * ROWS
    end
    -- out of range shows only while the raid's range fade is on
    local fade = ns.RaidRange() ~= 0
    -- (the preview's groups sorted by role as the headers sort theirs)
    local rowOf = {}
    for first = 1, n, ROWS do
        local list = {}
        for i = first, math.min(n, first + ROWS - 1) do list[#list + 1] = i end
        table.sort(list, function(a, b)
            local ra, rb = ns.GroupRoleRank(STUBS[a].role), ns.GroupRoleRank(STUBS[b].role)
            if ra ~= rb then return ra < rb end
            return a < b
        end)
        for k, i in ipairs(list) do rowOf[i] = k end
    end
    for i = 1, n do
        local b = Preview(i)
        ns.SimApply(b.stub, "raid", i, n)
        local col, row = math.floor((i - 1) / ROWS) + 1, rowOf[i]
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", box, "TOPLEFT", ns.GroupColumnX(col, CELL_W), ns.GroupRowY(row, CELL_H + W.gap))
        Fit(b, CELL_W, CELL_H)
        b:Show()
        ns.UpdateGroupCell(b)
        b:SetAlpha(fade and (b.stub.offline or not b.stub.inRange) and 0.45 or 1)
    end
    for i, b in pairs(previews) do
        if i > n then b:Hide() end
    end
    ns.OutOfCombat(function()
        -- the groups in use in their columns; the rest after them, out of
        -- the box, where a group filling in combat waits for its column
        local col = 0
        wipe(placed)
        for _, g in ipairs(preview and {} or groups) do
            col = col + 1
            placed[g] = col
        end
        for g = 1, 8 do
            if not placed[g] then
                col = col + 1
                placed[g] = col
            end
            local h = headers[g]
            h:ClearAllPoints()
            h:SetPoint("TOPLEFT", box, "TOPLEFT", ns.GroupColumnX(placed[g], CELL_W), ns.GroupRowY(1, 0))
        end
        ns.GroupHolder(box, ns.GroupSize(math.max(#groups, 1), CELL_W, HEIGHT))
        ns.GroupVisibility(box, preview and "show" or "[group:raid] show; hide")
    end)
    ns.GroupSkin(box, Titles(groups, preview), CELL_W, Height(rows))
end
ns.OnGroupUpdate(Update)
ns.OnSetting("groupRoleOrder", function() if ns.db.simParty then Update() end end)
-- the preview's out-of-range cells fade by the range that counts
for _, key in ipairs({ "raidRange", "bgRange" }) do
    ns.OnSetting(key, function() if ns.db.simParty then Update() end end)
end

-- The editor's cell size: every header's buttons, the ones it has and the
-- ones it will make, out of combat; the box laid again. Only when the size
-- changed (the pieces follow the editor at once, in combat too).
local laidSize
local function Resize()
    local w, h = Size()
    if w .. "x" .. h == laidSize then return end
    laidSize = w .. "x" .. h
    ns.OutOfCombat(function()
        for g, header in ipairs(headers) do
            header:SetAttribute("initialConfigFunction", Config())
            local i = 1
            while _G["MedalUIRaidGroup" .. g .. "UnitButton" .. i] do
                local b = _G["MedalUIRaidGroup" .. g .. "UnitButton" .. i]
                if b.health then Fit(b, w, h) end
                i = i + 1
            end
            -- the header places its buttons again by their new height
            header:SetAttribute("yOffset", -W.gap)
        end
    end)
    Update()
end
ns.OnSetting("editRaid", Resize)
ns.On("PLAYER_LOGIN", Resize)

-- Blizzard's raid frames and their manager give way to the box.
ns.On("PLAYER_LOGIN", function()
    ns.Kill(_G.CompactRaidFrameManager)
    ns.Kill(_G.CompactRaidFrameContainer)
end)
