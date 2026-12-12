-- The top Edge Draw (2026-12-12, the user's: "a new edge draw on the top with
-- its own ledger of togglable shortcuts"; look A of /workspace/quick-mockup.png):
-- the left draw (strips/tray.lua) turned to hang from the screen's top edge.
-- Out of sight until the pointer rests at the top edge; then a rail slides
-- down there, as wide as its tabs, its ends angled back to the edge, a gold
-- rule between the tabs. A tab opens its quick-settings window
-- (options/quick.lua) hanging from the rail under it, or closes it when it
-- is open (its tab lit: the glyph gold, a wash, a gold bar along the edge).
--
--   ______________________________
--   \  [grp] | [ovh] | [res]     /
--    \______|_______|__________/
--
-- The tabs (each its own option, trayTop<Key>): the group frames', the
-- overhead's and the resource bar's windows. The top-left corner is the left
-- draw's. Its delay is the left draw's (trayDelay); not while the game menu
-- is open, nor while something is held on the cursor. No frame of it is
-- secure.
local _, ns = ...
local Tr = ns.L

local GOLD = ns.gold.light
local GOLD_D = ns.gold.dark
local H, SEC, CH = 42, 46, 16           -- the rail's height, a tab's width, a chamfer's
local GLYPH = 26
local EDGE = 2                          -- how near the edge the pointer must come
local GAP = 6                           -- the rail's least room from the screen's sides
local POLL, LINGER = 0.05, 0.4          -- how often the pointer is read; how long the rail stays after it
local FADE = 8                          -- the slide and fade, per second

local top = {}
ns.trayTop = top

-- ---------------------------------------------------------------- the tabs
local function Quick(id)
    return {
        IsOpen = function() return ns.quick ~= nil and ns.quick.IsOpen(id) end,
        Toggle = function(b)
            if not ns.quick then return end
            ns.quick.Toggle(id, b and top.TabX(b), H - 2)
        end,
    }
end

local TABS = {
    { key = "groups", setting = "trayTopGroups", glyph = "side-group", name = Tr["Group frames"] },
    { key = "overhead", setting = "trayTopOverhead", glyph = "chevron-up", name = Tr["Overhead"] },
    { key = "resource", setting = "trayTopResource", glyph = "side-two", name = Tr["Resource bar"] },
}
for _, tab in ipairs(TABS) do
    local q = Quick(tab.key)
    tab.IsOpen, tab.Toggle = q.IsOpen, q.Toggle
    tab.Available = function() return ns.quick ~= nil end
end
top.tabs = TABS

-- ---------------------------------------------------------------- the rail
local rail, driver
local buttons, rules = {}, {}
local used = {}                         -- the tabs on the rail now, in order

-- A line of the rail's edge, from (x1, y1) to (x2, y2) down from its top
-- left: a 1px texture turned to lie along it.
local function Line(layer, sub, c, a)
    local t = rail:CreateTexture(nil, layer, nil, sub)
    t:SetColorTexture(c[1], c[2], c[3], a)
    function t.Along(x1, y1, x2, y2)
        local dx, dy = x2 - x1, y2 - y1
        t:SetSize(math.sqrt(dx * dx + dy * dy) + 1, 1)
        t:ClearAllPoints()
        t:SetPoint("CENTER", rail, "TOPLEFT", (x1 + x2) / 2, -(y1 + y2) / 2)
        if t.SetRotation then t:SetRotation(-math.atan2(dy, dx)) end
    end
    return t
end

-- The ink: a row a pixel tall at each depth, as wide as the angled ends
-- leave it there.
local inkRows = {}
local function Ink(wide)
    local ink = ns.colors.ink
    for y = 0, H - 1 do
        local t = inkRows[y + 1]
        if not t then
            t = rail:CreateTexture(nil, "BACKGROUND")
            inkRows[y + 1] = t
        end
        local cut = CH * y / H
        t:SetColorTexture(ink[1], ink[2], ink[3], 0.92)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", cut, -y)
        t:SetSize(math.max(1, wide - 2 * cut), 1)
        t:Show()
    end
end

local edges
local function Edges(wide)
    if not edges then
        edges = {
            left = Line("BORDER", 1, GOLD, 1), foot = Line("BORDER", 1, GOLD, 1), right = Line("BORDER", 1, GOLD, 1),
            innerLeft = Line("BORDER", 0, GOLD_D, 0.55), innerFoot = Line("BORDER", 0, GOLD_D, 0.55),
            innerRight = Line("BORDER", 0, GOLD_D, 0.55),
        }
    end
    edges.left.Along(0, 0, CH, H)
    edges.foot.Along(CH, H, wide - CH, H)
    edges.right.Along(wide - CH, H, wide, 0)
    edges.innerLeft.Along(5, 0, CH + 3, H - 4)
    edges.innerFoot.Along(CH + 3, H - 4, wide - CH - 3, H - 4)
    edges.innerRight.Along(wide - CH - 3, H - 4, wide - 5, 0)
end

-- A rule between two tabs, fading out at both ends.
local function Rule(i)
    local r = rules[i]
    if r then return r end
    r = {}
    for side = 1, 2 do
        local t = rail:CreateTexture(nil, "ARTWORK")
        t:SetWidth(1)
        t:SetHeight((H - 10) / 2)
        if t.SetGradient and CreateColor then
            t:SetColorTexture(1, 1, 1, 1)
            local near, far = CreateColor(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.7),
                CreateColor(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.05)
            -- VERTICAL runs from the bottom up
            if side == 1 then t:SetGradient("VERTICAL", near, far) else t:SetGradient("VERTICAL", far, near) end
        else
            t:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.4)
        end
        r[side] = t
    end
    rules[i] = r
    return r
end

function top.Tip(b)
    local tab = b.tab
    local open = tab.IsOpen()
    ns.Tip(b, "ANCHOR_BOTTOM", { title = tab.name, color = GOLD,
        { "hint", open and Tr["Open. Click: close it."] or Tr["Click: open it."] } })
end

local function Paint(b)
    local tab, on = b.tab, b.tab and b.tab.IsOpen()
    b.lit = on
    local c = on and GOLD or { 1, 1, 1 }
    b.glyph:SetVertexColor(c[1], c[2], c[3])
    b.glyph:SetAlpha(on and 1 or b:IsMouseOver() and 0.85 or 0.55)
    b.wash:SetShown(on)
    b.bar:SetShown(on)
    if tab and GameTooltip:IsOwned(b) then top.Tip(b) end
end

function top.Repaint()
    for i = 1, #used do Paint(buttons[i]) end
end

local function Button(i)
    local b = buttons[i]
    if b then return b end
    b = CreateFrame("Button", nil, rail)
    b:SetSize(SEC - 6, H - 6)
    b:RegisterForClicks("LeftButtonUp")
    b.wash = b:CreateTexture(nil, "BACKGROUND", nil, 2)
    b.wash:SetAllPoints()
    b.wash:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.10)
    b.bar = b:CreateTexture(nil, "ARTWORK", nil, 2)
    b.bar:SetPoint("TOPLEFT")
    b.bar:SetPoint("TOPRIGHT")
    b.bar:SetHeight(3)
    b.bar:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    b.glyph = b:CreateTexture(nil, "ARTWORK")
    b.glyph:SetSize(GLYPH, GLYPH)
    b.glyph:SetPoint("CENTER", 0, 0)
    b:SetScript("OnClick", function(self)
        self.tab.Toggle(self)
        top.Repaint()
    end)
    b:SetScript("OnEnter", function(self)
        Paint(self)
        top.Tip(self)
    end)
    b:SetScript("OnLeave", function(self)
        Paint(self)
        GameTooltip:Hide()
    end)
    buttons[i] = b
    return b
end

-- The rail laid out for the tabs whose options are on; none (or the top
-- edge's draw off), and it never shows.
function top.Layout()
    if not rail then return end
    wipe(used)
    if ns.db.trayTop ~= false then
        for _, tab in ipairs(TABS) do
            if ns.db[tab.setting] and tab.Available() then table.insert(used, tab) end
        end
    end
    local wide = 2 * CH - 8 + #used * SEC
    rail:SetSize(wide, H)
    Ink(wide)
    Edges(wide)
    for i, tab in ipairs(used) do
        local b = Button(i)
        b.tab = tab
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", CH - 4 + (i - 1) * SEC + 3, 0)
        b.middle = CH - 4 + (i - 1) * SEC + 3 + (SEC - 6) / 2     -- its middle, in from the rail's left
        b.glyph:SetTexture(ns.media .. "strips\\" .. tab.glyph)
        Paint(b)
        b:Show()
    end
    for i = #used + 1, #buttons do buttons[i]:Hide() end
    for i = 1, math.max(#rules, #used - 1) do
        local r = Rule(i)
        local on = i < #used
        for side = 1, 2 do
            local t = r[side]
            t:ClearAllPoints()
            t:SetPoint(side == 1 and "BOTTOM" or "TOP", rail, "TOPLEFT", CH - 4 + i * SEC, -(H - 4) / 2)
            t:SetShown(on)
        end
    end
    top.used = used
end

-- ------------------------------------------------------------ the reveal
local out, wanted, since, last = 0, false, 0, 0   -- slid out (0..1), wanted, time since wanted went, poll
local waited = 0                        -- how long the pointer has asked while it was not out yet
local at                                -- the rail's middle, across from the screen's left

local function Blocked()
    return (GameMenuFrame and GameMenuFrame:IsShown()) or (GetCursorInfo and GetCursorInfo() ~= nil) or false
end

-- The rail's middle for the pointer at x: there, kept on screen.
local function Clamp(x)
    local half = rail:GetWidth() / 2
    return math.max(GAP + half, math.min(UIParent:GetWidth() - GAP - half, x))
end

-- Whether the pointer asks for the rail: on it, or at the top edge (which
-- brings it to the pointer, where it is not already). The top-left corner
-- is the left draw's.
-- A tab's middle, across from the screen's left (its window hangs there).
function top.TabX(b)
    return (at or UIParent:GetWidth() / 2) - rail:GetWidth() / 2 + (b.middle or 0)
end

local function Asked()
    if #used == 0 then return false end
    if top.held then return true end
    if Blocked() then return false end
    if rail:IsShown() and rail:IsMouseOver() then return true end
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    x, y = x / scale, y / scale
    if y < UIParent:GetHeight() - EDGE or x <= EDGE then return false end
    local half = rail:GetWidth() / 2
    if not (at and out > 0 and x >= at - half and x <= at + half) then at = Clamp(x) end
    return true
end
top.Asked = Asked

local function Place()
    rail:ClearAllPoints()
    rail:SetPoint("TOP", UIParent, "TOPLEFT", at or UIParent:GetWidth() / 2, out >= 1 and 0 or H * (1 - out))
    rail:SetAlpha(out)
    rail:SetShown(out > 0)
end

local function Tick(_, elapsed)
    last = last + elapsed
    if last >= POLL then
        local was = at
        local asked = Asked()
        if at ~= was then Place() end
        if asked and not wanted then
            waited = waited + last
            if out > 0 or waited >= (tonumber(ns.db.trayDelay) or 0) then wanted, since = true, 0 end
        elseif asked then
            since = 0
        else
            waited = 0
        end
        if not asked and wanted then
            since = since + last
            if since >= LINGER then wanted = false end
        end
        last = 0
        if rail:IsShown() then
            for i = 1, #used do
                local b = buttons[i]
                if b.lit ~= b.tab.IsOpen() then Paint(b) end
            end
        end
    end
    local want = wanted and 1 or 0
    if out ~= want then
        local step = elapsed * FADE
        out = want > out and math.min(want, out + step) or math.max(want, out - step)
        Place()
        if out == 0 then GameTooltip:Hide() end
    end
end

local function Start()
    if not ns.db.tray then return end
    rail = CreateFrame("Frame", "MedalUITrayTop", UIParent)
    rail:SetFrameStrata("HIGH")
    rail:SetClampedToScreen(false)
    rail:EnableMouse(true)
    rail:Hide()
    driver = CreateFrame("Frame", nil, UIParent)
    driver:SetScript("OnUpdate", Tick)
    top.rail, top.driver = rail, driver
    top.Layout()
    Place()
    for _, tab in ipairs(TABS) do ns.OnSetting(tab.setting, top.Layout) end
    ns.OnSetting("trayTop", top.Layout)
end

-- held out (the harness's, as the left draw's tray.Hold)
function top.Hold(on)
    if not rail then return false end
    top.held = on and true or nil
    if on and #used == 0 then top.held = nil end
    return top.held == true
end

ns.On("PLAYER_LOGIN", Start)
