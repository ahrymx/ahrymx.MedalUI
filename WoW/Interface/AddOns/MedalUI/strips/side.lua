-- The side panel, on the right strip: the chat panel's mirror (chat.lua),
-- holding MedalUI's own views instead of Blizzard's chat: the Loot log
-- (loot.lua), the Meter (meter.lua), the Auras (auras.lua) and the Zone
-- (zone.lua: the minimap and this zone's quests).
--
-- In a box as the chat's is (ns.window.Dress, its ink solid at the
-- screen's edge here), standing on the strip:
--
--   |  the view's list      |  [o]    <- the body; the button column on
--   |                       |  [o]       the OUTER edge (the right), the
--   |                       |  [o]       scroll bar against it
--   ---------------------------------
--   [  *  |  =  |  #  ] |     (bag)   <- the margin: the tabs edge to edge,
--                                        up to a break divider before the bag
--
-- The tabs run inward from the break divider in the views' order: Loot
-- outermost, then Meter, then Auras, then Zone, sharing the row edge to edge. They and
-- the column's buttons wear the windows' box (ns.window.Face), a view's
-- button marked while it is lit.
--
-- A view hands the panel its tab label, the option that switches it, its
-- column buttons (top down, and one at the foot), and draws itself into a
-- body frame from the box's inner edge to the scroll bar. The panel draws the
-- buttons, the tabs and the scroll bar, and passes the mouse wheel on.
--
--   ns.SideView{ key, label, option, Available(), Build(body), Refresh(),
--                Scroll(lines), Thumb() -> first, shown, total,
--                buttons = { spec... }, foot = spec, Shown(shown) }
--   spec = { glyph(), lit(), tint() (optional), click(mouse), tip() -> title, line }
--        or a ladder: { steps, color(i) -> r, g, b, lit(i), click(i, mouse),
--                       tip(i) -> title, line }: a stack of swatches, one
--                       per step, top down, picked directly; a lit one in
--                       its colour, the rest faint. Last in the list, it
--                       fills the column down to the foot, SPACE clear of
--                       the button above and the foot.
--
-- BACKGROUND strata, like the chat panel. Built at login, and only when the
-- Side panel option is on; its tabs come and go with their own options.
local _, ns = ...
local Tr = ns.L

local L = ns.stripLayout
local PARTS = ns.media .. "strips\\"
local BUTTON, GLYPH = 24, 28                    -- a button's height, and its glyph's 32x32 art in it
local COLUMN = 30                               -- the column's width, and its buttons'
local PAD, RULE, TABS = 8, 6, 28                -- as the chat box's (chat.lua)
local PIN = 14                                  -- a tab's pin, kept out of the global fade (its corner)
-- The column (2026-11-10, was the old panel's 29 and centred buttons):
-- COLUMN wide, between the divider and the box's outer edge, its buttons
-- flush in it, top down from the box's top edge, each sharing its edges
-- with the next, the box's and the divider's; the foot's on the rule.
-- The scroll bar (2026-11-11, was on the inner edge, where the chat's is):
-- against the divider, so the body runs from the box's inner edge.
local TRACK, TRACK_GAP = 8, 1                   -- the track's width, and its gap to the divider
local TRACK_AT = COLUMN - PAD + TRACK_GAP       -- the track's outer edge, from the room's (the divider is COLUMN in)
local INNER = TRACK_AT + TRACK + 3              -- the body's outer edge, from the room's
local OUTER = 3                                 -- the body's inner edge, from the room's
local SPACE = 6                                 -- a ladder's room clear of the buttons above and below it
local GOLD_D = ns.gold.dark

local views = {}
ns.side = { views = views }

function ns.SideView(view)
    table.insert(views, view)
end

-- Plain text, where the panel's own face reads badly (money's "g", links).
-- (at the UI font scale's size, as ns.Text's)
function ns.PlainText(parent, size)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs.madeSize = ns.SizeText(fs, size, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF")
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 1)
    fs:SetTextColor(unpack(ns.colors.text))
    return fs
end

local panel, area, row, track, thumb
local current

local function On(view)
    return view.available and ns.db[view.option] and true or false
end

-- ------------------------------------------------------------ scroll bar
-- Against the divider, at the body's outer edge. The
-- thumb only when there is more than the body shows.
local function Thumb()
    if not current then
        thumb:Hide()
        return
    end
    local first, shown, total = current.Thumb()
    if total <= shown or shown <= 0 then
        thumb:Hide()
        return
    end
    local h = track:GetHeight()
    local th = math.max(12, h * shown / total)
    thumb:SetHeight(th)
    thumb:ClearAllPoints()
    thumb:SetPoint("TOP", track, "TOP", 0, -(h - th) * math.min(1, first / (total - shown)))
    thumb:Show()
end

local function Wheel(delta)
    if current then
        current.Scroll(-delta)
        Thumb()
    end
end

-- ------------------------------------------------------- column buttons
local function Paint(b)
    local spec = b.spec
    if b.step then
        local on = spec.lit(b.step) and true or false
        local r, g, bl = spec.color(b.step)
        b.fill:SetColorTexture(r, g, bl, on and 0.9 or 0.18)
        b.mark:SetShown(on)
        return
    end
    b.mark:SetShown(spec.lit() and true or false)
    b.glyph:SetTexture(PARTS .. spec.glyph())
    if spec.tint then b.glyph:SetVertexColor(spec.tint()) end
end

-- a tooltip outside the panel, at its left (it stands on the right strip)
function ns.side.Beside(owner) ns.window.Beside(panel, owner, 1) end

local function Tip(b)
    local title, line = b.spec.tip(b.step)
    ns.Tip(b, ns.side.Beside, { title = title, line and { "body", line } or false })
end

-- a button with its top (from "TOPRIGHT") or its foot ("BOTTOMRIGHT") y
-- from the panel's
local function Button(view, spec, y, from)
    local b = CreateFrame("Button", nil, view.column)
    b.spec = spec
    b:SetSize(COLUMN, BUTTON)
    b:SetPoint(from, panel, from, 0, y)
    ns.window.Face(b)
    b.glyph = b:CreateTexture(nil, "ARTWORK")
    b.glyph:SetSize(GLYPH, GLYPH)
    b.glyph:SetPoint("CENTER")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function(self, mouse)
        self.spec.click(mouse, self)
        ns.side.Changed()
        if GameTooltip:IsOwned(self) then Tip(self) end
    end)
    b:SetScript("OnEnter", Tip)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    table.insert(view.paint, b)
    Paint(b)
    return b
end

-- A ladder: its swatches from y down to bottom (from the panel's top),
-- sharing their edges, the room shared out among them. Laid again when the
-- panel's height changes (PlaceLadder).
local ladders = {}
local function PlaceLadder(l, bottom)
    l.bottom = bottom
    local room = l.y - bottom - 1
    for i, b in ipairs(l.buttons) do
        local t = math.floor((i - 1) * room / #l.buttons + 0.5)
        local h = math.floor(i * room / #l.buttons + 0.5) - t + 1
        b:SetSize(COLUMN, h)
        b:ClearAllPoints()
        b:SetPoint("TOPRIGHT", panel, l.from, 0, l.y - t)
    end
end
local function Ladder(view, spec, y, bottom, from)
    local l = { view = view, y = y, from = from, foot = view.foot ~= nil, buttons = {} }
    table.insert(ladders, l)
    for i = 1, spec.steps do
        local b = CreateFrame("Button", nil, view.column)
        b.spec, b.step = spec, i
        l.buttons[i] = b
        ns.window.Face(b)
        b.fill = b:CreateTexture(nil, "ARTWORK")
        b.fill:SetPoint("TOPLEFT", 3, -3)
        b.fill:SetPoint("BOTTOMRIGHT", -3, 3)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetScript("OnClick", function(self, mouse)
            self.spec.click(self.step, mouse)
            ns.side.Changed()
            if GameTooltip:IsOwned(self) then Tip(self) end
        end)
        b:SetScript("OnEnter", Tip)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        table.insert(view.paint, b)
        Paint(b)
    end
    PlaceLadder(l, bottom)
end

-- ----------------------------------------------------------------- tabs
-- Closed (a click on the lit tab), the panel is its tab row alone: the body,
-- its box and the column gone, no tab lit; a tab clicked opens it again.
local closed = false
-- the tabs' glyphs' strength in minimal mode (strips/corners.lua)
local cornerStrength = 1

-- (2026-12-01) auto-hidden (sideAutoHide): veil is the panel's alpha over
-- its own fades, 0 hidden; the current tab's glyph goes the other way, to
-- whole and lit. Only alpha: nothing hides, so the Zone tab keeps the
-- minimap and every frame stays where the pointer finds it.
local veiled = false            -- going or gone
local veil = 1

local function Glyph(view)
    local a = (view.tab.mark:IsShown() and 1 or 0.6) * cornerStrength
    if view == current then
        a = a * veil + (1 - veil)
        if view.tab.lit then view.tab.lit:SetAlpha(1 - veil) end
    else
        a = a * veil
        if view.tab.lit then view.tab.lit:SetAlpha(0) end
    end
    view.tab.glyph:SetAlpha(a)
    -- (2026-12-02, the user's) the tab's pin, with the global fade on: lit
    -- while the tab is kept out of it (sideHideExclude), faint under the
    -- pointer while it is not, else not there; faded with the panel
    local pin = view.tab.pin
    if pin then
        local kept = type(ns.db.sideHideExclude) == "table" and ns.db.sideHideExclude[view.key]
        local over = view.tab:IsMouseOver() or pin:IsMouseOver()
        local on = ns.db.sideAutoHide and (kept or over) and true or false
        pin:SetShown(on)
        pin.glyph:SetDesaturated(not kept)
        pin.glyph:SetAlpha(((kept and 1 or 0.45) + (pin:IsMouseOver() and 0.3 or 0)) * cornerStrength * veil)
    end
end

local function Selected(view, on)
    on = on and not closed
    view.tab.mark:SetShown(on)
    Glyph(view)
end

local function Select(view)
    current = view
    if view then ns.db.sideTab = view.key end
    for _, v in ipairs(views) do
        if v.available then
            local shown = v == view
            v.body:SetShown(shown)
            v.column:SetShown(shown)
            Selected(v, shown)
            if v.Shown then v.Shown(shown and not closed) end
        end
    end
    if ns.side.FitHeight then ns.side.FitHeight() end
    if view and not closed then view.Refresh() end
    ns.side.Changed()
end

local function Close(on)
    closed = on and true or false
    ns.db.sideClosed = closed
    area:SetShown(not closed)
    ns.side.grip:SetShown(not closed)
    ns.side.dress:SetShown(not closed)
    ns.side.divider:SetShown(not closed)
    -- the views told after the body went or came (the Zone lends the
    -- minimap by whether its body is visible)
    Select(current)
end

-- (2026-11-23) the current view's quest items are out in combat (the Zone
-- tab's, strips/zone.lua): its body cannot go until the end, its buttons
-- standing over it
local gated = false              -- the tabs covered by the gate's buttons (Gated, below)
local function Holds()
    if gated then return false end
    return current ~= nil and not closed and current.Holds ~= nil and current.Holds() and true or false
end
ns.side.Holds = Holds

-- The tabs that are on, from the outer end inward, sharing the row edge to
-- edge; the panel goes when none is.
local function Arrange()
    -- (the gate's buttons over the tabs stay where they were laid)
    if Holds() or gated and InCombatLockdown() then return ns.OutOfCombat(Arrange) end
    local shown, pick = {}, nil
    for _, v in ipairs(views) do
        if v.available then
            local on = On(v)
            v.tab:SetShown(on)
            if on then
                table.insert(shown, v)
                if v.key == ns.db.sideTab then pick = v end
            end
        end
    end
    local n, full, prev = #shown, row:GetWidth(), nil
    for i, v in ipairs(shown) do
        local x0 = math.floor((i - 1) * (full - 1) / n)
        local x1 = math.floor(i * (full - 1) / n) + 1
        v.tab:SetWidth(x1 - x0)
        v.tab:ClearAllPoints()
        if prev then
            v.tab:SetPoint("RIGHT", prev.tab, "LEFT", 1, 0)
        else
            v.tab:SetPoint("RIGHT", row, "RIGHT", 0, 0)
        end
        prev = v
    end
    panel:SetShown(n > 0)
    Select(pick or shown[1])
end

local function Tab(view)
    local tab = CreateFrame("Button", nil, row)
    tab:SetHeight(row:GetHeight())
    tab.well, tab.edge = ns.window.Face(tab)
    tab.glyph = tab:CreateTexture(nil, "ARTWORK")
    tab.glyph:SetSize(GLYPH, GLYPH)
    tab.glyph:SetPoint("CENTER")
    tab.glyph:SetTexture(PARTS .. "side-" .. view.key)
    -- auto-hidden, the current tab's glyph lit: a soft gold glow round the
    -- glyph itself, its own shape added over twice, a little larger each
    -- time (tab.lit's alpha the glow's)
    tab.lit = CreateFrame("Frame", nil, tab)
    tab.lit:SetAllPoints(tab.glyph)
    tab.lit:SetAlpha(0)
    for i, grow in ipairs({ 3, 7 }) do
        local g = tab.lit:CreateTexture(nil, "ARTWORK", nil, -1)
        g:SetTexture(PARTS .. "side-" .. view.key)
        g:SetBlendMode("ADD")
        g:SetVertexColor(ns.gold.light[1], ns.gold.light[2], ns.gold.light[3], i == 1 and 0.45 or 0.22)
        g:SetPoint("TOPLEFT", tab.glyph, "TOPLEFT", -grow, grow)
        g:SetPoint("BOTTOMRIGHT", tab.glyph, "BOTTOMRIGHT", grow, -grow)
    end
    tab:SetScript("OnClick", function(self)
        self:Pick()
    end)
    function tab.Pick(self)
        if ns.side.Wake then ns.side.Wake() end
        if Holds() then return end      -- (told so by its tooltip)
        if closed then
            current = view
            Close(false)
        elseif current == view then
            Close(true)
        else
            Select(view)
        end
        if self:IsMouseOver() and self.OnEnter then self:OnEnter() end
    end
    tab.OnEnter = function(self)
        ns.Tip(self, ns.side.Beside, { title = view.label,
            { "hint", Holds() and Tr["Its quest items are out: after combat."]
                or closed and Tr["Click to open the panel."] or current == view and Tr["Click to close the panel."]
                or Tr["Click to show it."] } })
    end
    tab:SetScript("OnEnter", function(self)
        self.OnEnter(self)
        Glyph(view)
    end)
    tab:SetScript("OnLeave", function()
        GameTooltip:Hide()
        Glyph(view)
    end)
    -- (2026-12-02, the user's) a pin in its top right corner, while the
    -- global fade is on: a click keeps the tab out of the fade, or lets it
    -- fade again (the Exclude list of the fade's options)
    local pin = CreateFrame("Button", nil, tab)
    pin:SetSize(PIN, PIN)
    pin:SetPoint("TOPRIGHT", -1, -1)
    pin:SetFrameLevel(tab:GetFrameLevel() + 4)
    pin.glyph = pin:CreateTexture(nil, "OVERLAY")
    pin.glyph:SetAllPoints()
    pin.glyph:SetTexture(PARTS .. "side-pin")
    pin:Hide()
    pin:SetScript("OnClick", function(self)
        local t = {}
        for k, on in pairs(type(ns.db.sideHideExclude) == "table" and ns.db.sideHideExclude or {}) do
            if on then t[k] = true end
        end
        t[view.key] = not t[view.key] or nil
        ns.SetOption("sideHideExclude", next(t) and t or false)
        if ns.side.Wake then ns.side.Wake() end
        if self:IsMouseOver() then self:GetScript("OnEnter")(self) end
    end)
    pin:SetScript("OnEnter", function(self)
        local kept = type(ns.db.sideHideExclude) == "table" and ns.db.sideHideExclude[view.key]
        ns.Tip(self, ns.side.Beside, { title = kept and Tr["Kept from fading"] or Tr["Fades when idle"],
            { "hint", kept and Tr["Click to let the panel fade on this tab."]
                or Tr["Click to keep the panel from fading on this tab."] } })
        Glyph(view)
    end)
    pin:SetScript("OnLeave", function()
        GameTooltip:Hide()
        Glyph(view)
    end)
    tab.pin = pin
    view.tab = tab
    Glyph(view)
end
-- the pins as the fade, or what it leaves out, changes
for _, key in ipairs({ "sideAutoHide", "sideHideExclude" }) do
    ns.OnSetting(key, function()
        for _, v in ipairs(views) do if v.tab then Glyph(v) end end
    end)
end

-- ---------------------------------------------------------------- views
-- After a view's data or options change: its buttons and the scroll bar.
function ns.side.Changed()
    if not panel then return end
    for _, v in ipairs(views) do
        for _, b in ipairs(v.paint or {}) do Paint(b) end
    end
    Thumb()
end

-- A row that takes the mouse passes the wheel on to the panel, so the list
-- scrolls wherever the pointer is over it.
function ns.side.PassWheel(frame)
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(_, delta) Wheel(delta) end)
end

function ns.side.IsCurrent(view)
    return panel ~= nil and current == view and panel:IsShown() and not closed
end

-- closed to its tab row (the bags stand over the row instead)
function ns.side.Closed() return closed end

-- (2026-12-06, the tours': options/tour.lua) the panel open on view key (nil:
-- on the one it has), woken from its fade; what it was, to put back with
-- Put, or nil when it was so already. A view not there (its option off):
-- nothing done.
function ns.side.Show(key)
    local view = current
    if key then
        view = nil
        for _, v in ipairs(views) do if v.key == key and v.available then view = v end end
        if not view then return end
    end
    if ns.side.Wake then ns.side.Wake() end
    if Holds() or (not closed and view == current) then return end
    local was = { view = current, closed = closed }
    current = view
    if closed then Close(false) else Select(view) end
    return was
end
function ns.side.Put(was)
    if not was or Holds() then return end
    current = was.view
    if was.closed ~= closed then Close(was.closed) else Select(current) end
end

-- The backpack's corner in minimal mode (strips/corners.lua): the tabs'
-- boxes and the well over the medallion at box, the tabs' glyphs at
-- strength of their own.
function ns.side.Corner(box, strength)
    cornerStrength = strength
    if not panel then return end
    ns.side.well:SetAlpha(box * veil)
    for _, v in ipairs(views) do
        if v.tab then
            local a = box * veil
            v.tab.well:SetAlpha(a)
            v.tab.edge:SetAlpha(a)
            v.tab.mark:SetAlpha(a)
            Glyph(v)
        end
    end
end

-- ---------------------------------------------------------------- height
-- (2026-12-01, the user's) A left drag on the panel's top edge sets its
-- height (the box's, the body's room; 0 the chat's, as built; at first
-- with Alt, then none). Near the chat's it snaps back to it, and letting go
-- there forgets the drag. Not in combat: the Zone tab's quest items are
-- protected buttons that cannot move then.
-- (2026-12-02, the user's) each tab its own: sideHeights[key], kept per
-- character; a tab never dragged has sideHeight, the one height there was
-- before.
local SNAP = 12                                 -- within this of the chat's height, it is the chat's
local LEAST = 100                               -- the box's least height
local function Natural() return L.chatHeight + TABS - PAD end
local function Heights()
    if type(ns.db.sideHeights) ~= "table" then ns.db.sideHeights = {} end
    return ns.db.sideHeights
end
-- the height of the tab key (the current one's when none)
local function Tall(key)
    key = key or (current and current.key)
    local h = key and Heights()[key]
    if h == nil then h = ns.db.sideHeight end
    h = tonumber(h) or 0
    if h <= 0 then return Natural() end
    return math.max(LEAST, math.floor(h + 0.5))
end
ns.side.Tall, ns.side.Natural = Tall, Natural

-- (2026-12-01, the user's) a tab may hold the panel at the chat's height
-- (view.Natural: the Zone tab but for its wide map): the dragged height
-- kept for the others, and the edge not dragged meanwhile
local function Held()
    return current ~= nil and current.Natural ~= nil and current.Natural() and true or false
end
ns.side.Held = Held

-- (2026-12-02, the user's) a tab's own least height (view.Least: the Zone
-- tab's wide map over one row of its list), else LEAST
local function Least()
    local own = current and current.Least and current.Least()
    return math.max(LEAST, tonumber(own) or 0)
end
local fitting
function ns.side.FitHeight()
    if not (ns.side.Resize and ns.side.Height) then return end
    if InCombatLockdown() then
        -- (out of combat: the quest items hang off the Zone tab's rows)
        if not fitting then
            fitting = true
            ns.OutOfCombat(function()
                fitting = false
                ns.side.FitHeight()
            end)
        end
        return
    end
    local t = Held() and Natural() or math.max(Least(), Tall())
    if t ~= ns.side.Height() then ns.side.Resize(t) end
end

local function Build()
    local strip = ns.strips[1]
    local width = L.chatLeft + L.chatWidth
    local margin = ns.window.band               -- the windows' margin, as the chat's
    local foot = margin + RULE                  -- the body's foot, over the margin's rule
    local tall = Tall()                         -- the chat's messages and tab row: the same box, or as dragged
    panel = CreateFrame("Frame", "MedalUISide", strip)
    panel:SetFrameStrata("BACKGROUND")
    panel:SetWidth(width)
    panel:SetHeight(foot + tall + PAD)
    panel:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, L.stripHeight)
    -- whatever the mouse finds on the strip or the panel (its row, the
    -- backpack, the game's own buttons): its tooltips and menus just outside
    -- the panel, towards the screen's middle (ns.window.Outside)
    ns.window.Mark(strip, 1, panel, true)
    local breakAt = ns.stripWell.x + L.ringRadius + 5
    local dress = ns.window.Dress(panel, margin, true)
    dress.rule:SetPoint("BOTTOMLEFT", 0, margin)
    dress.rule:SetPoint("BOTTOMRIGHT", 0, margin)
    -- the body's room, the old panel's: the column at its right
    area = CreateFrame("Frame", nil, panel)
    area:SetPoint("BOTTOMRIGHT", -PAD, foot)
    area:SetSize(width - 2 * PAD, tall)
    area:EnableMouseWheel(true)
    area:SetScript("OnMouseWheel", function(_, delta) Wheel(delta) end)
    -- the tabs' row, edge to edge under the margin's rule up to a break
    -- divider before the backpack's medallion
    row = CreateFrame("Frame", nil, panel)
    row:SetPoint("BOTTOMRIGHT", -breakAt, 0)
    row:SetSize(width - breakAt, margin + 1)
    -- the margin's rest, over the backpack's medallion, stays whole while
    -- the box fades when idle (Immersion Mode): its own ink (the dress's,
    -- its gradient carried on), trim and rule over the dress's
    local well = CreateFrame("Frame", nil, panel)
    well:SetPoint("BOTTOMRIGHT")
    well:SetSize(breakAt, margin + 1)
    local tint = ns.colors.ink
    local wellInk = well:CreateTexture(nil, "BACKGROUND", nil, 1)
    wellInk:SetPoint("TOPLEFT", 0, 0)
    wellInk:SetPoint("BOTTOMRIGHT", -1, 1)
    if wellInk.SetGradient and CreateColor then
        local from = 0.10 + 0.90 * (width - breakAt - 1) / (width - 2)
        wellInk:SetColorTexture(1, 1, 1, 1)
        wellInk:SetGradient("HORIZONTAL", CreateColor(tint[1], tint[2], tint[3], from),
            CreateColor(tint[1], tint[2], tint[3], 1))
    else
        wellInk:SetColorTexture(tint[1], tint[2], tint[3], 0.55)
    end
    for _, edge in ipairs({ { "BOTTOMLEFT", "BOTTOMRIGHT", "SetHeight", 0 },
        { "TOPRIGHT", "BOTTOMRIGHT", "SetWidth", 0 } }) do
        local t = well:CreateTexture(nil, "BACKGROUND", nil, 2)
        t:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
        t:SetPoint(edge[1])
        t:SetPoint(edge[2])
        t[edge[3]](t, 1)
    end
    local wellRule = well:CreateTexture(nil, "ARTWORK")
    wellRule:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
    wellRule:SetHeight(1)
    wellRule:SetPoint("TOPLEFT")
    -- to the edge, closing the corner on the trim: the dress's stops short,
    -- which the panel's solid ink hides only while it is whole
    wellRule:SetPoint("TOPRIGHT")
    well.rule = wellRule
    ns.side.well = well

    -- the divider between the body and the button column, edge to edge:
    -- from the box's top edge down to the margin's rule, the buttons' inner edge
    -- (the box's: it fades with it)
    local divider = dress:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
    divider:SetWidth(1)
    divider:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -(COLUMN - 1), 0)
    divider:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -(COLUMN - 1), margin)

    -- the scroll bar's track, against the divider
    track = area:CreateTexture(nil, "BORDER")
    track:SetColorTexture(0, 0, 0, 0.35)
    track:SetSize(TRACK, tall - 12)
    track:SetPoint("TOPRIGHT", area, "TOPRIGHT", -TRACK_AT, -6)
    thumb = area:CreateTexture(nil, "ARTWORK")
    thumb:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.8)
    thumb:SetWidth(6)

    -- the grip: a strip over the box's top edge; a gold line along the edge
    -- while it is under the pointer, or dragged (paler when snapped to the
    -- chat's height)
    local grip = CreateFrame("Frame", nil, panel)
    grip:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 4)
    grip:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, 4)
    grip:SetHeight(7)
    grip:SetFrameLevel(panel:GetFrameLevel() + 20)
    grip:EnableMouse(true)
    grip.line = grip:CreateTexture(nil, "OVERLAY")
    grip.line:SetHeight(2)
    grip.line:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 1)
    grip.line:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, 1)
    grip.line:Hide()
    ns.side.grip = grip

    -- the panel at height t (the box's): its frame, the room, the scroll
    -- bar's track, the ladders, and every view told
    local function Resize(t)
        tall = t
        panel:SetHeight(foot + t + PAD)
        area:SetSize(width - 2 * PAD, t)
        track:SetSize(TRACK, t - 12)
        for _, l in ipairs(ladders) do
            PlaceLadder(l, -(foot + t + PAD) + margin + (l.foot and BUTTON + SPACE or 0))
        end
        for _, v in ipairs(views) do
            if v.body then
                v.body:SetSize(width - 2 * PAD - OUTER - INNER, t - 8)
                if v.Resized then v.Resized() end
            end
        end
        if current and not closed then current.Refresh() end
        ns.side.Changed()
    end
    ns.side.Resize = Resize
    ns.side.Height = function() return tall end

    local function Lit(on, snapped)
        grip.line:SetShown(on and true or false)
        if snapped then
            grip.line:SetColorTexture(1, 0.96, 0.82, 0.95)
        else
            grip.line:SetColorTexture(ns.gold.light[1], ns.gold.light[2], ns.gold.light[3], 0.9)
        end
    end
    local drag
    -- the cursor's height, in the panel's scale
    local function CursorY()
        local _, y = GetCursorPosition()
        return y / panel:GetEffectiveScale()
    end
    local function Most()
        local top = UIParent:GetTop() * UIParent:GetEffectiveScale() / panel:GetEffectiveScale()
        return math.max(LEAST, math.floor(top - (panel:GetBottom() or 0) - foot - PAD - 20))
    end
    local function Stop()
        if not drag then return end
        local t = drag.t
        drag = nil
        grip:SetScript("OnUpdate", nil)
        if current then Heights()[current.key] = (t == Natural()) and 0 or t end
        Lit(grip:IsMouseOver() and not closed, false)
    end
    ns.side.StopDrag = Stop
    ns.side.Dragging = function() return drag ~= nil end
    grip:SetScript("OnMouseDown", function(_, mouse)
        if mouse ~= "LeftButton" or InCombatLockdown() or closed or Held() then return end
        drag = { y = CursorY(), from = tall, t = tall, most = Most() }
        grip:SetScript("OnUpdate", function()
            local t = math.floor(drag.from + CursorY() - drag.y + 0.5)
            t = math.max(Least(), math.min(drag.most, t))
            local snapped = math.abs(t - Natural()) <= SNAP
            if snapped then t = Natural() end
            Lit(true, snapped)
            if t ~= drag.t then
                drag.t = t
                Resize(t)
            end
        end)
    end)
    grip:SetScript("OnMouseUp", Stop)
    grip:SetScript("OnEnter", function()
        if not drag then Lit(not closed and not Held(), false) end
    end)
    grip:SetScript("OnLeave", function()
        if not drag then Lit(false) end
    end)

    ns.side.panel, ns.side.area, ns.side.row, ns.side.dress = panel, area, row, dress
    ns.side.divider = divider
    for _, v in ipairs(views) do
        v.available = v.Available() and true or false
        if v.available then
            v.body = CreateFrame("Frame", nil, area)
            v.body:SetPoint("TOPLEFT", area, "TOPLEFT", OUTER, -4)
            v.body:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT", -INNER, 4)
            v.body:SetSize(width - 2 * PAD - OUTER - INNER, tall - 8)
            v.column = CreateFrame("Frame", nil, area)
            v.column:SetAllPoints()
            v.paint = {}
            -- a ladder's foot: SPACE over the foot's button, or the rule
            local bottom = -(foot + tall + PAD) + margin + (v.foot and BUTTON + SPACE or 0)
            for i, spec in ipairs(v.buttons) do
                local y = -(i - 1) * (BUTTON - 1)
                if spec.steps then Ladder(v, spec, y - (i > 1 and SPACE + 1 or 0), bottom, "TOPRIGHT")
                else Button(v, spec, y, "TOPRIGHT") end
            end
            if v.foot then Button(v, v.foot, margin, "BOTTOMRIGHT") end
            Tab(v)
            v.Build(v.body)
            ns.OnSetting(v.option, Arrange)
        end
    end
    Arrange()
    if ns.db.sideClosed then Close(true) end
end

-- --------------------------------------------------------------- auto hide
-- (2026-12-01, the user's) Side panel: Auto hide: left alone sideHideAfter
-- seconds (none of General's conditions so: Held), the panel fades to
-- nothing but the current tab's glyph, lit (sideFadeOut), and the minimap
-- lent to its Zone tab hides; one of them so, or a click on a tab, brings
-- it back (sideFadeIn). (2026-12-02, the user's) the Zone tab with the
-- Guide's route up fades too, as any tab: Exclude (sideHideExclude) keeps it.
local idle = 0
local veiler

-- the veil's alpha on everything but the tab's glyph: the room (the views,
-- their columns, the scroll bar), the grip, the dress over its own fade,
-- the tabs' boxes and the backpack's well (ns.side.Corner)
local function ApplyVeil()
    area:SetAlpha(veil)
    ns.side.grip:SetAlpha(veil)
    ns.side.grip:EnableMouse(not veiled)
    ns.side.dress:SetAlpha((ns.sideFader and ns.sideFader.alpha or 1) * veil)
    if ns.CornerPaint then ns.CornerPaint(1) else ns.side.Corner(1, cornerStrength) end
end

local function Num(key, lo, hi)
    local v = tonumber(ns.db[key])
    if v == nil then v = tonumber(ns.OptionBase(key)) or lo end
    return math.max(lo, math.min(hi, v))
end

-- now: at once (the option turned off), rather than fade
local function Veil(on, now)
    on = on and true or false
    if not panel or (veiled == on and not now) then return end
    veiled = on
    if not veiler then
        veiler = ns.Fader({ GetAlpha = function() return veil end,
            SetAlpha = function(_, a) veil = a; ApplyVeil() end })
    end
    -- (2026-12-02, the user's) to sideHideAlpha: at 0, only the glyph and
    -- the minimap hidden; above it, all of it at that
    local least = Num("sideHideAlpha", 0, 1)
    -- the minimap: hidden once faded away, back as the fade in starts (or
    -- at once, faded no further than some)
    if (not on or least >= 0.01) and ns.VeilMinimap then ns.VeilMinimap(false) end
    veiler:Go(on and least or 1, (not now) and Num(on and "sideFadeOut" or "sideFadeIn", 0, 10) or 0, function()
        if veiled and least < 0.01 and ns.VeilMinimap then ns.VeilMinimap(true) end
    end)
    ApplyVeil()
end
ns.side.Veil = Veil
ns.OnSetting("sideHideAlpha", function()
    if veiled then Veil(true, true) end
end)
function ns.side.Veiled() return veiled end
function ns.side.VeilAlpha() return veil end

-- the pointer where the panel is, unseen or not: its tabs, its room
-- (2026-12-01, the user's: not the glyph alone)
local function Over()
    if panel:IsMouseOver(4, -2, -2, 2) then return true end
    for _, v in ipairs(views) do
        if v.available and v.tab:IsShown() and v.tab:IsMouseOver(4, -4, -4, 4) then return true end
    end
    return false
end

-- (2026-12-02, the user's) what keeps the panel whole, for the background's
-- dim and the global fade alike (Side panel > General): combat, a target,
-- health not full, a group, the pointer where the panel is
local function KeptWhole()
    local db = ns.db
    return (db.sideShowCombat and (UnitAffectingCombat("player") or InCombatLockdown()))
        or (db.sideShowTarget and UnitExists("target"))
        or (db.sideShowHurt and ns.PlayerHurt and ns.PlayerHurt())
        or (db.sideShowGroup and IsInGroup())
        or (db.sideShowMouse and Over())
        or false
end

-- a click on a tab or its pin: the panel back, the wait begun again
function ns.side.Wake()
    idle = 0
    if veiled then Veil(false) end
end

function ns.side.AutoHide(dt)
    if not panel then return end
    if not ns.db.sideAutoHide or not panel:IsShown() then
        idle = 0
        if veiled then Veil(false, true) end
        return
    end
    -- (2026-12-02, the user's) a tab left out of the fade (sideHideExclude)
    local kept = ns.db.sideHideExclude
    local excluded = current and not closed and type(kept) == "table" and kept[current.key]
    if KeptWhole() or excluded or (ns.side.Dragging and ns.side.Dragging()) then
        idle = 0
        if veiled then Veil(false) end
        return
    end
    idle = idle + dt
    if not veiled and idle >= Num("sideHideAfter", 1, 600) then Veil(true) end
end

-- --------------------------------------------------------------- immersion
-- Faded when idle (Shared > Visibility & fading, Immersion Mode): the
-- panel's box (the dress: its ink, trim, rules and the divider) at its faded
-- opacity while none of what is ticked is so, whole again when one is. What
-- stands in it (the views, their buttons and text, the scroll bar) stays
-- whole throughout; the tabs' boxes and the corner over the medallion fade
-- with it while the panel is open (strips/corners.lua: closed, they go
-- with the chat's bare chrome).
local inCombat = false
local fader, wanted

function ns.SideWanted()
    local db = ns.db
    if not db.sideImmersion then return true end
    return (db.sideShowCombat and inCombat)
        or (db.sideShowTarget and UnitExists("target"))
        or (db.sideShowHurt and ns.PlayerHurt and ns.PlayerHurt())
        or (db.sideShowGroup and IsInGroup())
        or (db.sideShowMouse and panel:IsVisible() and panel:IsMouseOver())
        or false
end

-- now: a setting changed, so go there at once rather than fade
local function Immerse(now)
    if not fader then return end
    local want = ns.SideWanted()
    local goal = want and 1 or Num("sideFadedAlpha", 0, 1)
    if not now and want == wanted and goal == fader.goal then return end
    wanted = want
    fader:Go(goal, (not now) and Num(want and "sideFadeIn" or "sideFadeOut", 0, 10) or 0)
end
ns.UpdateSideFade = Immerse

local function Immersion()
    local dress = ns.side.dress
    fader = ns.Fader({
        GetAlpha = function() return dress:GetAlpha() end,
        SetAlpha = function(_, a)
            dress:SetAlpha(a * veil)
            if ns.CornerPaint then ns.CornerPaint(1) end
        end,
    })
    ns.sideFader = fader
    -- the pointer has no event: the panel looks ten times a second
    local watch = CreateFrame("Frame", nil, UIParent)
    local since = 0
    watch:SetScript("OnUpdate", function(_, dt)
        since = since + dt
        if since < 0.1 then return end
        if ns.side.AutoHide then ns.side.AutoHide(since) end
        since = 0
        Immerse()
    end)
    ns.sideFadeWatch = watch
    inCombat = UnitAffectingCombat("player") and true or false
    Immerse(true)
end

-- (2026-12-04, the user's: "can't switch zone tabs while in combat") A
-- view whose secure buttons cannot be hidden in a fight (the Zone tab's
-- quest items: view.Armed, view.Gate) has its gate: as the fight starts,
-- while the lockdown still waits (PLAYER_REGEN_DISABLED), a secure button
-- over each tab shown, its click hiding the gate when another tab is
-- picked, or flipping it with the view's own tab (shown as it opens, gone
-- as it closes), before the tab's own click runs. Away again after.
local covers = {}
local function Cover(v, gate)
    local c = covers[v]
    if c then return c end
    c = CreateFrame("Button", "MedalUISideCover" .. v.key, ns.strips[1], "SecureHandlerClickTemplate")
    c:RegisterForClicks("LeftButtonUp")
    c:Hide()
    c:SetScript("OnEnter", function() local f = v.tab:GetScript("OnEnter"); if f then f(v.tab) end end)
    c:SetScript("OnLeave", function() local f = v.tab:GetScript("OnLeave"); if f then f(v.tab) end end)
    c:HookScript("OnClick", function() v.tab:Pick() end)
    covers[v] = c
    return c
end
local function Gated(on)
    if InCombatLockdown() then return end
    local owner, gate
    for _, v in ipairs(views) do
        if on and v.Gate and v.Armed and v == current and not closed and v.Armed() then
            owner, gate = v, v.Gate()
        end
    end
    gated = gate ~= nil and panel ~= nil and panel:IsVisible()
    for _, v in ipairs(views) do
        local c = covers[v]
        if gated and v.available and v.tab:IsShown() then
            c = Cover(v, gate)
            c:SetFrameRef("gate", gate)
            c:SetAttribute("_onclick", v == owner
                and [[local g = self:GetFrameRef("gate")
                    local up = not g:GetAttribute("up")
                    g:SetAttribute("up", up)
                    if up then g:Show() else g:Hide() end]]
                or [[local g = self:GetFrameRef("gate")
                    g:SetAttribute("up", false)
                    g:Hide()]])
            c:SetFrameStrata(v.tab:GetFrameStrata())
            c:SetFrameLevel(v.tab:GetFrameLevel() + 10)
            if ns.window.Over(c, v.tab) then c:Show() else c:Hide() end
        elseif c then
            c:Hide()
        end
    end
    if gate then gate:SetAttribute("up", true) end
end
ns.side.Gated = function() return gated end
ns.side.Covers = covers         -- (the harness's)

ns.On("PLAYER_REGEN_DISABLED", function()
    Gated(true)
    inCombat = true
    if ns.side.StopDrag then ns.side.StopDrag() end
    Immerse()
end)
ns.On("PLAYER_REGEN_ENABLED", function()
    Gated(false)
    inCombat = false
    Immerse()
end)
ns.On("PLAYER_TARGET_CHANGED", function() Immerse() end)
ns.On("GROUP_ROSTER_UPDATE", function() Immerse() end)
for _, key in ipairs({ "sideImmersion", "sideFadedAlpha", "sideShowCombat", "sideShowTarget", "sideShowHurt",
    "sideShowGroup", "sideShowMouse" }) do
    ns.OnSetting(key, function() Immerse(true) end)
end

ns.On("PLAYER_LOGIN", function()
    if ns.db.side then
        Build()
        Immersion()
    end
end)
