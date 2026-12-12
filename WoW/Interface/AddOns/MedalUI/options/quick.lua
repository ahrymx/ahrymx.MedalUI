-- The quick-settings windows (2026-12-12, the user's: "option panel windows
-- for group unit frames, overhead frames, and the long resource bar", a
-- short set each; look A of /workspace/quick-mockup.png, art/settings/
-- gen_quick_mockups.py): opened from the top Edge Draw (strips/traytop.lua),
-- hanging from its rail under the tab that opened it.
--
--   [(o)] Group frames                                [x]
--   ------------------------------------------------------
--   Power bars on                         [ Mana users v ]
--   Mana in full colour                              (=o)
--   ...
--   ------------------------------------------------------
--   Unit Frames > Party                    [ All options > ]
--
-- Its rows are the /mui pages' own specs (ns.OptionSpec), drawn by the
-- pages' own controls (ns.OptionControl): one option, one meaning, wherever
-- it is set. One window at a time; Escape closes it; it can be dragged.
local _, ns = ...
local Tr = ns.L
local I = ns.iron
local UI = ns.OptionsUI

local W, PAD, HEAD, FOOT, GAP = 300, 16, 46, 40, 8
local GOLD = ns.gold.light
local DIM = { 0.55, 0.52, 0.45 }

local quick = {}
ns.quick = quick

-- Each window's rows: an option by its key (a label of the window's own when
-- the page's reads wrong out of its section), or a button by its label.
quick.SETS = {
    { id = "groups", glyph = "side-group", name = Tr["Group frames"], path = "units/party",
        where = Tr["Unit Frames > Party"],
        rows = {
            { key = "groupPowerShow" }, { key = "groupManaBright" }, { key = "groupManaLow" },
            { key = "groupHealthFade" }, { key = "groupHealthFadeAt" },
            { key = "partyPlayer", label = Tr["Party: include yourself"] },
            { button = Tr["Edit the party frames"] }, { button = Tr["Edit the raid frames"] },
        } },
    { id = "overhead", glyph = "chevron-up", name = Tr["Overhead"], path = "console/overhead",
        where = Tr["Console > Overhead"], part = "overhead",
        rows = {
            { key = "overheadEdge" },
            { key = "topPet" }, { key = "topFocus" }, { key = "topToT" },
            { key = "topPetBar" }, { key = "topStances" }, { key = "topTotems" },
            { key = "overheadAlpha" },
            { key = "overheadRowVis", label = Tr["Action-bar row"] },
            { button = Tr["Edit the overhead frames"] },
        } },
    { id = "resource", glyph = "side-two", name = Tr["Resource bar"], path = "console/cast",
        where = Tr["Console > Cast Bars"], part = "actionBar",
        rows = {
            { key = "barLowRow" }, { key = "barKeepInInstance" }, { key = "barEmptySweep" },
            { key = "resourceSound" }, { key = "resourceSoundBusy" }, { key = "resourceSoundEmpty" },
            { key = "resourceSoundEmptyRepeat" },
        } },
}
local byId = {}
for _, set in ipairs(quick.SETS) do byId[set.id] = set end

local win, open
local bodies = {}
quick.bodies = bodies

-- ------------------------------------------------------------ the rows
-- Whether a spec's needs hold, and what they need in turn (as the /mui
-- window asks it), within its window's part.
local function Has(set, spec)
    if set.part and not ns.db[set.part] then return false end
    local key, n = spec.needs, 0
    while key and n < 8 do
        if not ns.db[key] then return false end
        local by = ns.OptionSpec(key)
        key, n = by and by.needs, n + 1
    end
    return not spec.can or spec.can() and true or false
end

local function Refresh(id)
    local body = bodies[id]
    if not body then return end
    for _, r in ipairs(body.rows) do
        r.on = Has(byId[id], r.spec)
        r.control:Refresh(r.on)
    end
end
quick.Refresh = Refresh

local function Body(set)
    local body = CreateFrame("Frame", nil, win)
    body:SetPoint("TOPLEFT", 0, -HEAD)
    body:SetPoint("TOPRIGHT", 0, -HEAD)
    body.rows = {}
    local width = W - 2 * PAD
    local y = 0
    for _, row in ipairs(set.rows) do
        local spec = row.key and ns.OptionSpec(row.key) or row.button and ns.OptionSpec(nil, row.button)
        if spec then
            local c = ns.OptionControl(body, spec, width, true)
            if row.label and c.label and c.label.SetText then c.label:SetText(row.label) end
            if #body.rows > 0 then
                local hair = I.Rule(body)
                hair:SetAlpha(0.5)
                hair:SetPoint("TOPLEFT", PAD, y + GAP / 2 + 1)
                hair:SetPoint("TOPRIGHT", -PAD, y + GAP / 2 + 1)
            end
            c:ClearAllPoints()
            c:SetPoint("TOPLEFT", PAD, y)
            y = y - math.ceil(c:GetHeight()) - GAP
            table.insert(body.rows, { control = c, spec = spec })
        end
    end
    body.tall = -y
    body:SetHeight(body.tall)
    return body
end

-- ------------------------------------------------------------ the window
local function Make()
    win = CreateFrame("Frame", "MedalUIQuick", UIParent)
    win:SetFrameStrata("DIALOG")
    win:SetToplevel(true)
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    win:SetWidth(W)
    win:Hide()
    win.box = I.Box(win)
    win.medal = I.Medallion(win, 28, "side-group")
    win.medal.Place("TOPLEFT", PAD, -9)
    win.title = I.Engrave(UI.Serif(win, 15, GOLD))
    win.title:SetPoint("LEFT", win.medal.face, "RIGHT", 10, 0)
    win.close = CreateFrame("Button", nil, win)
    win.close:SetSize(20, 20)
    win.close:SetPoint("TOPRIGHT", -PAD + 4, -12)
    win.close.tex = win.close:CreateTexture(nil, "ARTWORK")
    win.close.tex:SetAllPoints()
    win.close.tex:SetTexture(ns.media .. "strips\\close")
    win.close.tex:SetVertexColor(DIM[1], DIM[2], DIM[3])
    win.close:SetScript("OnEnter", function(self) self.tex:SetVertexColor(GOLD[1], GOLD[2], GOLD[3]) end)
    win.close:SetScript("OnLeave", function(self) self.tex:SetVertexColor(DIM[1], DIM[2], DIM[3]) end)
    win.close:SetScript("OnClick", function() win:Hide() end)
    win.rule = I.Rule(win)
    win.rule:SetPoint("TOPLEFT", PAD, -(HEAD - 6))
    win.rule:SetPoint("TOPRIGHT", -PAD, -(HEAD - 6))
    win.footRule = I.Rule(win)
    win.footRule:SetPoint("BOTTOMLEFT", PAD, FOOT - 4)
    win.footRule:SetPoint("BOTTOMRIGHT", -PAD, FOOT - 4)
    win.where = I.Engrave(UI.Plain(win, 11, DIM))
    win.where:SetPoint("BOTTOMLEFT", PAD, 15)
    win.more = UI.Button(win, Tr["All options"] .. "  \226\128\186", 110, 22, function()
        local set = open and byId[open]
        win:Hide()
        if set then ns.OpenOptions(set.path) end
    end, Tr["This part's whole page in the settings window."])
    win.more:SetPoint("BOTTOMRIGHT", -PAD, 10)
    win:SetScript("OnHide", function()
        open = nil
        if ns.trayTop and ns.trayTop.Repaint then ns.trayTop.Repaint() end
    end)
    table.insert(UISpecialFrames, "MedalUIQuick")
    quick.window = win
end

-- Open window id, hanging from the top edge under x (the tab's middle),
-- `down` below the screen's top.
local function Show(id, x, down)
    local set = byId[id]
    if not set or not ns.OptionSpec(set.rows[1].key or "") and not ns.OptionSpec(nil, set.rows[1].button or "") then
        return false
    end
    if not win then Make() end
    for k, b in pairs(bodies) do b:SetShown(k == id) end
    bodies[id] = bodies[id] or Body(set)
    local body = bodies[id]
    body:Show()
    open = id
    win.medal.glyph:SetTexture(ns.media .. "strips\\" .. set.glyph)
    win.title:SetText(set.name)
    win.where:SetText(set.where)
    win:SetHeight(HEAD + body.tall + FOOT)
    win:ClearAllPoints()
    win:SetPoint("TOP", UIParent, "TOPLEFT", x or UIParent:GetWidth() / 2, -(down or 0))
    Refresh(id)
    win:Show()
    win:Raise()
    return true
end
quick.Show = Show

function quick.Toggle(id, x, down)
    if quick.IsOpen(id) then
        win:Hide()
        return false
    end
    return Show(id, x, down)
end

function quick.IsOpen(id)
    return win ~= nil and win:IsShown() and (id == nil or open == id)
end

function quick.Close()
    if win then win:Hide() end
end

-- a change made anywhere (here, in /mui, a slash command) redrawn here
ns.OnAnySetting(function()
    if open and win and win:IsShown() then Refresh(open) end
end)
