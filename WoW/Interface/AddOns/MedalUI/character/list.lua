-- What the list pages share (Reputation, Currency, Skills, Statistics):
-- a scrolling list of headers and rows over the page, and the details
-- under it.
--
--   ns.character.List(body) -> list
--     list:Set(rows)   draws them; each row is
--       { header = true, label, collapsed, depth, click(), bright, count }   a heading: ± at its
--                                                     right; bright, a stronger band; count, its
--                                                     plate's number (else its entries')
--       { label, depth, icon, value, bar = { min, max, cur, color, text, nums },
--         selected, click(button), enter(row), dim, color, inset }   an entry; inset,
--                                                     how far short of the right its label stops
--     an entry may also have (the quest tracker's):
--       font = { path, size }   its label's, MedalUI's at 12 without
--       pad                     a gap before what follows, past its depth's indent
--       middle()                its middle click (no other entry hears that button)
--       badge = { atlas, file, tint, size }   a mark before its label: the
--                               atlas where the client has it, else the file
--                               (tinted); size square
--       lead = "bullet" | "mid" | "last" | "pass" | "blank", leadWidth
--                               before the label: a dot, a tree's branch (├ └),
--                               its stem going on past a wrapped line (│), or room
--       group                   rows with the same group light together under
--                               the pointer, the row's own glow over that
--       wash = { r, g, b, a }   its band's colour (the waypoint's quest)
--     list:Draw()      again, at the same scroll (after the body's height changes)
--     list.plain = true  headings a flat band with a +/- at their right,
--                       entries bare (the quest tracker's, over the world);
--                       otherwise a ledger (2026-11-28): a heading is a
--                       bronze plate (Plate, below) with its entries' count,
--                       a margin above it, its entries on glass hanging from
--                       it (Card), every other one faintly lit (Thread), in
--                       Forum (Face); an entry's value at its right, dots
--                       running to it from its label; its bar under its name,
--                       full width, the bar's words over it at the right and
--                       bar.nums (optional) under it. So rows are not all as tall.
--     list.fade = true  a plain list's headings fade out to the right, where
--                       the client has gradients
--     list.row          a plain list's row height (22)
--
--   ns.character.Plate(frame, title) -> plate   a heading's bronze plate
--     on frame (the talents' plans have one too), as the quest log's zones:
--     its art in three slices, a fold chevron before title (a font string
--     the caller places on the right), a count's chip after it
--     plate:Set{ inset, x, folded, foldable, bright, depth, count, room }
--       inset: the band's room above and below; x: where the chevron starts;
--       folded: the chevron turned to point right; foldable false: none;
--       depth over 0: darkened (a sub-heading) unless bright; count: the
--       chip's number (nil: no chip); room: the title's widest
--     plate:Hide()
--   ns.character.Thread(row) -> thread   an entry's stripe
--     thread:Set(x, striped, last)   (x ignored: the threads are gone)
--   ns.character.Card(frame) -> card   a slice of a group's glass: each
--     row of a plated list paints its own slice, so a card scrolls by row;
--     the talents' plans wrap each plan in one whole
--     card:Set{ top, h, first, last, plate, under }   top: the slice's y in
--       the whole list; h: its height, the frame's and a foot below it on
--       the last (the glass fading out there); first/last: the card's top
--       or bottom here; plate: a heading's slice (glass from the plate's
--       middle, none when it is also the last); under: the plate's shadow
--       across its top
--     card:Hide()
--   ns.character.Face() -> the entries' font file; ns.character.entrySize
--
--   ns.character.Details(foot, ticks, nothing, lines) -> details
--     details:Set{ title, sub, bar, text, lines }   (nil hides the lot; empty says so)
--     ticks = { { label, tip, click(on) } ... }: details.ticks[i]:Set(on, enabled)
--   ns.character.Tick(parent, { label, tip, click(on), at (its tooltip's
--   anchor, as ns.Tip takes) }) -> one such tick, alone
--     nothing: what it says with nothing chosen; lines: how many its text runs to (3)
--
-- The list fills the body; the wheel scrolls it a row at a time, and a thin
-- thumb on its right says where it is when there is more than it shows.
local _, ns = ...

local ROW, INDENT, BAR_W, BAR_H, ICON = 22, 12, 150, 16, 18
local LEAD, STEM, DOT = 12, 1, 4        -- a lead's room, its stem's width, a bullet's size
local MARGIN = 6                        -- the gap above a plated heading, between cards
local FOOT = 6                          -- a card's room under its last entry
local LIT = ns.Themed({ 1, 0.89, 0.6 })         -- a bar's lit share
local GOLD = ns.gold.light
local GOLD_D = ns.gold.dark
local TITLE_SIZE = 13                   -- a plated heading's title (the quest log's zone)
local LEDGER = 24                       -- a plated entry's row
local BAR_LINE, NUMS_LINE = 36, 46      -- an entry with its bar under its name, and its numbers under that
local THIN = 10                         -- that bar's height

local function Well(f, inset)
    local edge = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    edge:SetAllPoints()
    edge:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
    local well = f:CreateTexture(nil, "BACKGROUND", nil, 2)
    well:SetPoint("TOPLEFT", inset, -inset)
    well:SetPoint("BOTTOMRIGHT", -inset, inset)
    well:SetColorTexture(ns.colors.ink[1], ns.colors.ink[2], ns.colors.ink[3], 1)
    return edge, well
end

-- A bar in an ink well with a gold edge, its words over it. b.notches
-- (optional, values between min and max): a dark tick at each, and the
-- part filled past the last one passed a shade lighter. sleek: a flat
-- bronze fill, a sheen on its upper half and a bright top edge, its words
-- cream (the professions' pillars), so they read over it.
local NOTCH = { 0.07, 0.06, 0.04 }
local WHITE8 = "Interface\\Buttons\\WHITE8X8"
local BRONZE = { 0.42, 0.31, 0.11 }
local CREAM = { 1, 0.95, 0.82 }
local function Bar(parent, width, height, sleek)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width, height or BAR_H)
    holder.ticks = {}
    Well(holder, 1)
    local bar = CreateFrame("StatusBar", nil, holder)
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("BOTTOMRIGHT", -1, 1)
    bar:SetStatusBarTexture(sleek and WHITE8 or ns.bar)
    holder.bar = bar
    holder.sleek = sleek
    if sleek then
        local fill = bar:GetStatusBarTexture()
        local sheen = bar:CreateTexture(nil, "ARTWORK", nil, 2)
        sheen:SetColorTexture(1, 1, 1, 0.08)
        sheen:SetPoint("TOPLEFT", fill, "TOPLEFT")
        sheen:SetPoint("BOTTOMRIGHT", fill, "RIGHT")
        local top = bar:CreateTexture(nil, "ARTWORK", nil, 3)
        top:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.55)
        top:SetHeight(1)
        top:SetPoint("TOPLEFT", fill, "TOPLEFT")
        top:SetPoint("TOPRIGHT", fill, "TOPRIGHT")
        holder.sheen, holder.top = sheen, top
    end
    holder.text = ns.Text(bar, 11)
    holder.text:SetPoint("CENTER", 0, 0)
    if sleek then holder.text:SetTextColor(CREAM[1], CREAM[2], CREAM[3]) end
    function holder:Fill(b)
        local lo, hi, cur = b.min or 0, b.max or 1, b.cur or 0
        if hi <= lo then lo, hi, cur = 0, 1, 1 end
        self.bar:SetMinMaxValues(lo, hi)
        self.bar:SetValue(cur)
        local c = b.color or (self.sleek and BRONZE or GOLD)
        local mute = self.sleek and 1 or ns.mute
        self.bar:SetStatusBarColor(c[1] * mute, c[2] * mute, c[3] * mute)
        self.text:SetText(b.text or "")
        self:Notch(b.notches, lo, hi, cur)
    end
    function holder:Notch(list, lo, hi, cur)
        if not list and #self.ticks == 0 then return end    -- a plain bar makes nothing
        local inner = self:GetWidth() - 2
        local from = lo
        local n = 0
        for _, v in ipairs(list or {}) do
            if v > lo and v < hi then
                n = n + 1
                local t = self.ticks[n]
                if not t then
                    t = self.bar:CreateTexture(nil, "OVERLAY", nil, -1)
                    t:SetWidth(2)
                    t:SetColorTexture(NOTCH[1], NOTCH[2], NOTCH[3], 1)
                    self.ticks[n] = t
                end
                t:ClearAllPoints()
                t:SetPoint("TOP", self.bar, "TOPLEFT", math.floor(inner * (v - lo) / (hi - lo) + 0.5), 0)
                t:SetPoint("BOTTOM", self.bar, "BOTTOMLEFT", math.floor(inner * (v - lo) / (hi - lo) + 0.5), 0)
                t:Show()
                if v <= cur then from = v end
            end
        end
        for i = n + 1, #self.ticks do self.ticks[i]:Hide() end
        if not self.lit then
            self.lit = self.bar:CreateTexture(nil, "ARTWORK", nil, 1)
            self.lit:SetColorTexture(LIT[1], LIT[2], LIT[3], 0.12)
        end
        local x0, x1 = inner * (from - lo) / (hi - lo), inner * (math.min(cur, hi) - lo) / (hi - lo)
        self.lit:SetShown(n > 0 and x1 - x0 >= 1)
        if n > 0 then
            self.lit:ClearAllPoints()
            self.lit:SetPoint("TOPLEFT", self.bar, "TOPLEFT", math.floor(x0 + 0.5), 0)
            self.lit:SetPoint("BOTTOMLEFT", self.bar, "BOTTOMLEFT", math.floor(x0 + 0.5), 0)
            self.lit:SetWidth(math.max(1, math.floor(x1 - x0 + 0.5)))
        end
    end
    return holder
end
ns.character.Bar = Bar

-- ---------------------------------------------------------------- plate
-- (2026-11-28, the user's pick A on the canvas "List windows: a new look":
-- the quest log's ledger on leather, quests/log.lua) A heading is a bronze
-- plate with cut corners (the quest log's art), its entries on smoked glass
-- hanging from it, in from its ends by its cut corners, its sides faintly
-- gold; the glass fades out under the last entry. No threads: every other
-- entry faintly lit.
-- a heading's plate keeps the gold as drawn, whatever the theme
local PLATE_L, PLATE_D = ns.goldKept.light, ns.goldKept.dark
local PLATE_H, CUT = 28, 14             -- a heading's plate, its cut ends' width
local CHEV, CHIP = 14, 16               -- its fold chevron, its count's chip (the quest log's)
local SIDE = 7                          -- the glass, in from the plate's ends by its cut corners
local PAD = SIDE + 6                    -- an entry's contents, in from the row's sides
local SUNK = 0.72                       -- a sub-heading's plate, darkened
local GLASS = { fill = 0.45, edge = 0.3 }
local SHADOW = { 5, 0.5 }               -- the plate's shadow on the glass: its height, its darkest
local STRIPE_C = { 1, 0.93, 0.75, 0.045 }
local LEADER = { 0.84, 0.73, 0.47, 0.4 }

-- a texture in colour c, a at its top falling to b at its foot (flat at
-- their middle where the client has no gradients)
local function Fall(t, c, a, b)
    if t.SetGradient and CreateColor then
        t:SetColorTexture(1, 1, 1, 1)
        t:SetGradient("VERTICAL", CreateColor(c[1], c[2], c[3], b), CreateColor(c[1], c[2], c[3], a))
    else
        t:SetColorTexture(c[1], c[2], c[3], (a + b) / 2)
    end
end

local function Plate(f, title)
    local plate = { title = title, slices = {} }
    -- the art in three slices: its two cut ends, its middle stretched
    for k, part in ipairs({ { 0, 0.25 }, { 0.25, 0.75 }, { 0.75, 1 } }) do
        local t = f:CreateTexture(nil, "BORDER", nil, -1)
        t:SetTexture(ns.media .. "quests\\plate")
        t:SetTexCoord(part[1], part[2], 0, 1)
        plate.slices[k] = t
    end
    -- (2026-11-28, the user's: the quest log's headings are the example; a
    -- lift of light along the middle read as a faint white box, gone) its
    -- fold chevron, then the title, then the count on a chip: a dark well,
    -- a lip of light under it
    plate.fold = f:CreateTexture(nil, "ARTWORK")
    plate.fold:SetSize(CHEV, CHEV)
    plate.fold:SetTexture(ns.media .. "strips\\chevron-down")
    plate.fold:SetVertexColor(PLATE_L[1], PLATE_L[2], PLATE_L[3])
    plate.well = f:CreateTexture(nil, "ARTWORK", nil, 1)
    plate.well:SetHeight(CHIP)
    plate.well:SetColorTexture(0.07, 0.06, 0.035, 1)
    plate.lip = f:CreateTexture(nil, "ARTWORK", nil, 2)
    plate.lip:SetHeight(1)
    plate.lip:SetPoint("TOPLEFT", plate.well, "BOTTOMLEFT", 0, 0)
    plate.lip:SetPoint("TOPRIGHT", plate.well, "BOTTOMRIGHT", 0, 0)
    plate.lip:SetColorTexture(1, 0.91, 0.67, 0.15)
    plate.count = ns.PlainText(f, 10)
    plate.count:SetPoint("CENTER", plate.well, "CENTER")
    plate.count:SetTextColor(PLATE_D[1], PLATE_D[2], PLATE_D[3])
    -- a folding heading: in gold whatever the theme (theme.lua)
    ns.KeepGold(plate.fold, title, plate.count)
    local parts = { plate.fold, plate.well, plate.lip, plate.count }
    function plate:Hide()
        for _, t in ipairs(self.slices) do t:Hide() end
        for _, t in ipairs(parts) do t:Hide() end
    end
    -- o.count: the number on the chip after the title (none: no chip)
    function plate:Set(o)
        local inset, x = o.inset or 0, o.x or 9
        local depth = o.depth or 0
        local s = self.slices
        for _, t in ipairs(s) do t:ClearAllPoints() end
        s[1]:SetPoint("TOPLEFT", 0, -inset)
        s[1]:SetPoint("BOTTOMLEFT", 0, inset)
        s[1]:SetWidth(CUT)
        s[3]:SetPoint("TOPRIGHT", 0, -inset)
        s[3]:SetPoint("BOTTOMRIGHT", 0, inset)
        s[3]:SetWidth(CUT)
        s[2]:SetPoint("TOPLEFT", s[1], "TOPRIGHT")
        s[2]:SetPoint("BOTTOMRIGHT", s[3], "BOTTOMLEFT")
        local v = depth > 0 and not o.bright and SUNK or 1
        for _, t in ipairs(s) do
            t:SetVertexColor(v, v, v)
            t:Show()
        end
        -- the chevron points down when open, right (a quarter turn) when folded
        local foldable = o.foldable ~= false
        self.fold:SetShown(foldable)
        self.fold:ClearAllPoints()
        self.fold:SetPoint("LEFT", s[1], "LEFT", x, 0)
        if self.fold.SetRotation then self.fold:SetRotation(o.folded and math.pi / 2 or 0) end
        local at = foldable and x + CHEV + 7 or x
        self.title:ClearAllPoints()
        self.title:SetPoint("LEFT", s[1], "LEFT", at, 0)
        self.title:SetTextColor(PLATE_L[1], PLATE_L[2], PLATE_L[3])
        self.title:SetShadowColor(0, 0, 0, 1)
        self.title:SetShadowOffset(0, -1)
        local n = o.count
        local chip = n ~= nil
        for _, t in ipairs({ self.well, self.lip, self.count }) do t:SetShown(chip) end
        if chip then
            -- after the title's words (no further than the room it has)
            local words = math.ceil(self.title:GetStringWidth() or 0)
            local room = o.room
            if room and room > 0 then words = math.min(words, room) end
            self.count:SetText(tostring(n))
            self.well:ClearAllPoints()
            self.well:SetPoint("LEFT", s[1], "LEFT", at + words + 7, 0)
            self.well:SetWidth(math.max(18, math.ceil(self.count:GetStringWidth() or 0) + 10))
        end
    end
    plate:Hide()
    return plate
end
ns.character.Plate = Plate

-- --------------------------------------------------------------- thread
-- An entry's stripe, every other row, on the glass. (Its thread and tick,
-- down from the heading, are gone with the parchment, 2026-11-28; x is
-- taken and ignored.)
local function Thread(r)
    local t = {}
    t.stripe = r:CreateTexture(nil, "BACKGROUND", nil, 0)
    t.stripe:SetColorTexture(STRIPE_C[1], STRIPE_C[2], STRIPE_C[3], STRIPE_C[4])
    t.stripe:SetPoint("TOPLEFT", SIDE + 1, 0)
    t.stripe:SetPoint("BOTTOMRIGHT", -(SIDE + 1), 0)
    function t:Set(_, striped, last)
        self.striped, self.last = striped and true or false, last and true or false
        self.stripe:SetShown(self.striped)
    end
    t:Set(nil, false, false)
    return t
end
ns.character.Thread = Thread

-- ----------------------------------------------------------------- card
-- A slice of a group's glass (c.paper, by its old name): in from the
-- frame's sides, its sides faintly gold; at the card's foot it fades out,
-- no rim across it. A heading's slice is its plate's lower half (the glass
-- shows only past its cut corners), none while the heading is folded; the
-- slice under a plate wears its shadow.
local function Card(f)
    local c = { rim = {} }
    local ink = ns.colors.ink
    c.paper = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    c.paper:SetColorTexture(ink[1], ink[2], ink[3], GLASS.fill)
    c.foot = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    Fall(c.foot, ink, GLASS.fill, 0)
    c.shadow = f:CreateTexture(nil, "BACKGROUND", nil, -3)
    c.shadow:SetHeight(SHADOW[1])
    Fall(c.shadow, { 0, 0, 0 }, SHADOW[2], 0)
    for _, side in ipairs({ "LEFT", "RIGHT" }) do
        local t = f:CreateTexture(nil, "BORDER", nil, -2)
        t:SetWidth(1)
        t:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], GLASS.edge)
        c.rim[side] = t
        local fade = f:CreateTexture(nil, "BORDER", nil, -2)
        fade:SetWidth(1)
        Fall(fade, GOLD_D, GLASS.edge, 0)
        c.rim[side .. "FOOT"] = fade
    end
    local parts = { c.paper, c.foot, c.shadow }
    function c:Hide()
        self.top = nil
        for _, t in ipairs(parts) do t:Hide() end
        for _, t in pairs(self.rim) do t:Hide() end
    end
    function c:Set(o)
        self.top, self.h = o.top or 0, o.h or (f:GetHeight() or 0)
        self.first, self.last = o.first and true or false, o.last and true or false
        local frameH = f:GetHeight() or 0
        local below = math.max(0, self.h - frameH)      -- the foot, past the frame
        local plate = o.plate and true or false
        -- a heading's glass: from its plate's middle, while it has entries
        local shown = not plate or not self.last
        local from = plate and -math.floor(frameH / 2) or 0
        local p = self.paper
        p:ClearAllPoints()
        p:SetPoint("TOPLEFT", SIDE, from)
        p:SetPoint("BOTTOMRIGHT", -SIDE, 0)
        p:SetShown(shown)
        local foot = self.foot
        foot:ClearAllPoints()
        foot:SetPoint("TOPLEFT", f, "BOTTOMLEFT", SIDE, 0)
        foot:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", -SIDE, 0)
        foot:SetHeight(math.max(1, below))
        foot:SetShown(shown and self.last and below > 0)
        for _, side in ipairs({ "LEFT", "RIGHT" }) do
            local t, fade = self.rim[side], self.rim[side .. "FOOT"]
            local dx = side == "LEFT" and SIDE or -SIDE
            t:ClearAllPoints()
            t:SetPoint("TOP" .. side, dx, from)
            t:SetPoint("BOTTOM" .. side, dx, 0)
            t:SetShown(shown)
            fade:ClearAllPoints()
            fade:SetPoint("TOP" .. side, f, "BOTTOM" .. side, dx, 0)
            fade:SetHeight(math.max(1, below))
            fade:SetShown(shown and self.last and below > 0)
        end
        local s = self.shadow
        s:ClearAllPoints()
        s:SetPoint("TOPLEFT", SIDE + 1, 0)
        s:SetPoint("TOPRIGHT", -(SIDE + 1), 0)
        s:SetShown(o.under and true or false)
    end
    c:Hide()
    return c
end
ns.character.Card = Card

-- an entry's face on a plated list (and the talents' plans): Forum, the
-- carved capitals' lower-case companion, where the client's letters allow
-- it (core.lua's faces), else MedalUI's
local ENTRY_SIZE = 14
local function Face() return ns.faceChoosable and ns.FACES and ns.FACES.forum or ns.font end
ns.character.Face = Face
ns.character.entrySize = ENTRY_SIZE

-- ----------------------------------------------------------------- rows
local function Row(list)
    local r = CreateFrame("Button", nil, list)
    r:SetHeight(ROW)
    r.fill = r:CreateTexture(nil, "BACKGROUND", nil, 1)
    r.fill:SetAllPoints()
    r.mark = r:CreateTexture(nil, "BACKGROUND", nil, 2)
    r.mark:SetAllPoints()
    -- the selected entry's band: on a plain list a gold hairline along each
    -- edge; on a plated one a gold wash fading to the right from a gold edge
    -- at its left (r.markEdges, whichever the list's)
    r.edgesPlain = {}
    for i, point in ipairs({ "TOP", "BOTTOM" }) do
        local t = r:CreateTexture(nil, "BACKGROUND", nil, 2)
        t:SetHeight(1)
        t:SetPoint(point .. "LEFT", r.mark, point .. "LEFT")
        t:SetPoint(point .. "RIGHT", r.mark, point .. "RIGHT")
        t:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.4)
        r.edgesPlain[i] = t
    end
    local left = r:CreateTexture(nil, "BACKGROUND", nil, 3)
    left:SetWidth(2)
    left:SetPoint("TOPLEFT", r.mark, "TOPLEFT")
    left:SetPoint("BOTTOMLEFT", r.mark, "BOTTOMLEFT")
    left:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    r.edgesPlated = { left }
    r.markEdges = r.edgesPlain
    r.glow = r:CreateTexture(nil, "HIGHLIGHT")
    r.glow:SetAllPoints()
    r.glow:SetColorTexture(1, 1, 1, 0.06)
    -- the group's light, the glow's colour, on every row of it
    r.lit = r:CreateTexture(nil, "BACKGROUND", nil, 3)
    r.lit:SetAllPoints()
    r.lit:SetColorTexture(1, 1, 1, 0.06)
    r.lit:Hide()
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(ICON, ICON)
    r.badge = r:CreateTexture(nil, "ARTWORK")
    -- a lead: a dot, or a stem down the row and a branch across to the label
    r.dot = r:CreateTexture(nil, "ARTWORK")
    r.dot:SetSize(DOT, DOT)
    r.stem = r:CreateTexture(nil, "ARTWORK")
    r.stem:SetWidth(STEM)
    r.branch = r:CreateTexture(nil, "ARTWORK")
    r.branch:SetHeight(STEM)
    r.label = ns.Text(r, 12)
    r.label:SetJustifyH("LEFT")
    r.label:SetWordWrap(false)
    -- a heading's plate (its title the label) and an entry's thread
    r.plate = Plate(r, r.label)
    r.thread = Thread(r)
    r.card = Card(r)
    r.value = ns.Text(r, 12)
    -- a plated entry's dots from its label to its value, its bar's numbers
    -- under the bar
    r.leader = r:CreateTexture(nil, "ARTWORK")
    r.leader:SetTexture(ns.media .. "character\\leader", "REPEAT", "REPEAT")
    if r.leader.SetHorizTile then r.leader:SetHorizTile(true) end
    r.leader:SetHeight(4)
    r.leader:SetVertexColor(LEADER[1], LEADER[2], LEADER[3], LEADER[4])
    r.nums = ns.PlainText(r, 10)
    r.nums:SetTextColor(0.62, 0.58, 0.48)
    r.sign = ns.Text(r, 14)
    r.sign:SetPoint("RIGHT", -6, 0)
    r.sign:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    r.bar = Bar(r, BAR_W)
    r.bar:SetPoint("RIGHT", -4, 0)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
    r:SetScript("OnClick", function(self, button)
        local d = self.data
        if not d then return end
        -- the middle button only for an entry that asks for it
        if button == "MiddleButton" then
            if d.middle then d.middle() end
        elseif d.click then
            d.click(button)
        end
    end)
    r:SetScript("OnEnter", function(self)
        list:Light(self.data and self.data.group)
        if self.data and self.data.enter then self.data.enter(self) end
    end)
    r:SetScript("OnLeave", function()
        list:Light(nil)
        GameTooltip:Hide()
    end)
    r:EnableMouseWheel(true)
    r:SetScript("OnMouseWheel", function(_, delta) list:Scroll(-delta) end)
    return r
end

-- The mark before a label: the atlas where the client has one, its own
-- colours; else the file, tinted.
local function Badge(t, b)
    local atlas = b.atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(b.atlas) and b.atlas
    if atlas then
        t:SetAtlas(atlas)
        t:SetVertexColor(1, 1, 1)
    else
        t:SetTexture(b.file)
        t:SetTexCoord(0, 1, 0, 1)
        local c = b.tint or { 1, 1, 1 }
        t:SetVertexColor(c[1], c[2], c[3])
    end
    t:SetDesaturated(not atlas and b.tint ~= nil)
end
ns.character.Badge = Badge     -- the NPC windows' quest marks too (npc/window.lua)

-- The lead at x, w wide, in the label's colour: a dot, or a stem (the
-- whole row, or down to the middle for the last) and a branch from it.
local function Lead(r, d, x, w, c)
    local kind = d.lead
    local mid = x + math.floor(w / 2) - 2
    r.dot:SetShown(kind == "bullet")
    r.stem:SetShown(kind == "mid" or kind == "last" or kind == "pass")
    r.branch:SetShown(kind == "mid" or kind == "last")
    for _, t in ipairs({ r.dot, r.stem, r.branch }) do t:SetColorTexture(c[1], c[2], c[3], 0.6) end
    r.dot:ClearAllPoints()
    r.dot:SetPoint("CENTER", r, "LEFT", mid, 0)
    r.stem:ClearAllPoints()
    r.stem:SetPoint("TOPLEFT", mid, 0)
    r.stem:SetPoint("BOTTOMLEFT", mid, kind == "last" and r:GetHeight() / 2 or 0)
    r.branch:ClearAllPoints()
    r.branch:SetPoint("LEFT", r, "LEFT", mid, 0)
    r.branch:SetPoint("RIGHT", r, "LEFT", x + w - 2, 0)
end

-- the row's washes (its fill, mark, group light and glow): the whole row,
-- or inside the glass
local function Inside(r, inside)
    if r.inside == inside then return end
    r.inside = inside
    for _, t in ipairs({ r.fill, r.mark, r.lit, r.glow }) do
        t:ClearAllPoints()
        if inside then
            t:SetPoint("TOPLEFT", SIDE + 1, 0)
            t:SetPoint("BOTTOMRIGHT", -(SIDE + 1), 0)
        else
            t:SetAllPoints()
        end
    end
end

local function Font(t, face, size)
    if t.face ~= face .. size then
        t:SetFont(face, size, "")
        t.face = face .. size
    end
end

-- meta: the row's place in its group and card (List:Place): { striped,
-- first, last, under, top, h, count }
local function Paint(r, d, list, meta)
    r.data = d
    if ns.QuestHover then ns.QuestHover(r, d.questID) end
    local plain = list.plain and true or false
    local plated = d.header and not plain
    local entry = not d.header and not plain
    if meta then
        r.card:Set({ top = meta.top, h = meta.h, first = meta.first, last = meta.last, plate = d.header,
            under = meta.under })
    else
        r.card:Hide()
    end
    Inside(r, entry)
    local depth = d.depth or 0
    local x = entry and PAD + math.max(0, depth - 1) * INDENT + (d.pad or 0)
        or 6 + depth * INDENT + (d.pad or 0)
    local font = plated and { ns.font, TITLE_SIZE } or d.font or entry and { Face(), ENTRY_SIZE } or { ns.font, 12 }
    Font(r.label, font[1], font[2])
    -- a plated entry with a bar wears it under its name, full width
    local tall = entry and d.bar ~= nil
    r.icon:SetShown(d.icon ~= nil)
    if d.icon then
        r.icon:SetTexture(d.icon)
        r.icon:ClearAllPoints()
        r.icon:SetPoint("LEFT", x, 0)
        x = x + ICON + 4
    end
    r.badge:SetShown(d.badge ~= nil)
    if d.badge then
        local size = d.badge.size or ICON
        Badge(r.badge, d.badge)
        r.badge:SetSize(size, size)
        r.badge:ClearAllPoints()
        r.badge:SetPoint("LEFT", x, 0)
        x = x + size + 4
    end
    local lead = d.lead and d.leadWidth or LEAD
    Lead(r, d, x, lead, d.dim and ns.colors.dim or d.color or ns.colors.text)
    if d.lead then x = x + lead end
    r.lit:SetShown(d.group ~= nil and d.group == list.lit)
    r.label:ClearAllPoints()
    if tall then r.label:SetPoint("TOPLEFT", x, -5) else r.label:SetPoint("LEFT", x, 0) end
    r.label:SetText(d.label or "")
    r.thread:Set(nil, meta and meta.striped, meta and meta.last)
    -- (a plate's title shadows straight down, the quest log's; the rest as made)
    r.label:SetShadowOffset(1, -1)
    if plated then
        r.fill:SetColorTexture(0, 0, 0, 0)
        local n = d.count or meta and meta.count
        r.plate:Set({ folded = d.collapsed, foldable = d.click ~= nil, bright = d.bright, depth = depth,
            count = n and n > 0 and n or nil, room = r.label:GetWidth() })
        r.sign:SetText("")
    elseif d.header then
        r.plate:Hide()
        local a = d.bright and 0.55 or depth == 0 and 0.30 or 0.15
        if list.fade and r.fill.SetGradient and CreateColor then
            r.fill:SetColorTexture(1, 1, 1, 1)
            r.fill:SetGradient("HORIZONTAL", CreateColor(GOLD_D[1], GOLD_D[2], GOLD_D[3], a),
                CreateColor(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0))
        else
            r.fill:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], a)
        end
        r.label:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
        r.sign:SetText(d.collapsed and "+" or "-")
    else
        r.plate:Hide()
        local w = d.wash
        r.fill:SetColorTexture(w and w[1] or 0, w and w[2] or 0, w and w[3] or 0, w and w[4] or 0)
        r.label:SetTextColor(unpack(d.color or d.dim and ns.colors.dim or ns.colors.text))
        r.sign:SetText("")
    end
    -- the selected entry's band
    local on = d.selected and true or false
    local edges = entry and r.edgesPlated or r.edgesPlain
    local other = entry and r.edgesPlain or r.edgesPlated
    r.markEdges = edges
    for _, t in ipairs(other) do t:Hide() end
    for _, t in ipairs(edges) do t:SetShown(on) end
    r.mark:SetShown(on)
    if entry then
        if r.mark.SetGradient and CreateColor then
            r.mark:SetColorTexture(1, 1, 1, 1)
            r.mark:SetGradient("HORIZONTAL", CreateColor(GOLD[1], GOLD[2], GOLD[3], 0.26),
                CreateColor(GOLD[1], GOLD[2], GOLD[3], 0.05))
        else
            r.mark:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.16)
        end
    else
        r.mark:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.35)
    end
    -- the bar: under a plated entry's name; else at the row's right (a
    -- heading's, a reputation's, left of its sign on a plain list)
    r.bar:SetShown(d.bar ~= nil)
    r.bar:ClearAllPoints()
    r.nums:SetShown(tall and d.bar.nums ~= nil)
    r.value:ClearAllPoints()
    if tall then
        r.bar:SetPoint("TOPLEFT", x, -24)
        r.bar:SetPoint("TOPRIGHT", -PAD, -24)
        r.bar:SetHeight(THIN)
        r.bar:Fill(d.bar)
        r.bar.text:SetText("")
        r.nums:ClearAllPoints()
        r.nums:SetPoint("TOPRIGHT", r.bar, "BOTTOMRIGHT", 0, -2)
        r.nums:SetText(d.bar.nums or "")
        -- the standing (or the rank) at its right, over the bar
        Font(r.value, ns.font, 12)
        r.value:SetPoint("TOPRIGHT", -PAD, -6)
        r.value:SetTextColor(0.80, 0.75, 0.61)
        r.value:SetText(d.bar.text or "")
        r.value:Show()
        r.label:SetPoint("RIGHT", r.value, "LEFT", -8, 0)
        r.leader:Hide()
        return
    end
    r.bar:SetHeight(BAR_H)
    r.bar:SetWidth(BAR_W)
    r.bar:SetPoint("RIGHT", plated and -CUT or d.header and -20 or -4, 0)
    if d.bar then r.bar:Fill(d.bar) end
    r.value:SetShown(d.bar == nil and d.value ~= nil)
    r.value:SetText(d.value or "")
    if entry then
        Font(r.value, Face(), ENTRY_SIZE)
        r.value:SetPoint("RIGHT", -PAD, 0)
        r.value:SetTextColor(unpack(d.dim and ns.colors.dim or ns.colors.text))
    else
        r.value:SetPoint("RIGHT", -6, 0)
    end
    local right = d.inset and -d.inset or d.bar and -(BAR_W + 10) or d.value and -60 or -24
    if entry and d.value and not d.inset then
        r.label:SetPoint("RIGHT", r.value, "LEFT", -8, 0)
    else
        r.label:SetPoint("RIGHT", r, "RIGHT", right, 0)
    end
    -- the dots from the label's words to the value
    local dots = entry and d.value ~= nil and d.value ~= ""
    if dots then
        local words = r.label:GetStringWidth() or 0
        local room = r.label:GetWidth() or 0
        if room > 0 then words = math.min(words, room) end
        r.leader:ClearAllPoints()
        r.leader:SetPoint("LEFT", r, "LEFT", x + math.ceil(words) + 6, -4)
        r.leader:SetPoint("RIGHT", r.value, "LEFT", -6, -4)
    end
    r.leader:SetShown(dots)
end

-- ----------------------------------------------------------------- list
local List = {}

function List:Shown() return math.max(1, math.floor((self.body:GetHeight() or 0) / self.row)) end

-- the rows of a group lit together (nil: none)
function List:Light(group)
    self.lit = group
    for _, r in ipairs(self.rows) do
        r.lit:SetShown(group ~= nil and r.data ~= nil and r.data.group == group)
    end
end

-- row k's own height (its frame's): a plain list's all one; a plated
-- heading's its plate, an entry's its line, or its bar's under its name
function List:Line(k)
    if self.plain then return self.row end
    local d = self.data[k]
    if d.header then return PLATE_H end
    if d.bar then return d.bar.nums and NUMS_LINE or BAR_LINE end
    return LEDGER
end

-- the room row k takes: a plated heading's the gap above it too (not the
-- first's), a card's last entry its foot
function List:Height(k)
    if self.plain then return self.row end
    local d, m = self.data[k], self.meta[k]
    if d.header then return self:Line(k) + (k > 1 and MARGIN or 0) end
    return self:Line(k) + (m and m.last and FOOT or 0)
end

-- the furthest the list scrolls: the first row from which the rest fit
function List:Most()
    if self.plain then return math.max(0, #self.data - self:Shown()) end
    local room, y = self.body:GetHeight() or 0, 0
    for k = #self.data, 1, -1 do
        y = y + self:Height(k)
        if y > room then return k end
    end
    return 0
end

function List:Scroll(lines)
    local most = self:Most()
    self.offset = math.max(0, math.min(most, self.offset + lines))
    self:Draw()
end

-- A plated list's rows, each as tall as it is, down to the body's foot
-- (one at least).
function List:DrawPlated()
    self.offset = math.max(0, math.min(self.offset, self:Most()))
    local room, y, n = self.body:GetHeight() or 0, 0, 0
    for k = self.offset + 1, #self.data do
        local d = self.data[k]
        local h = self:Height(k)
        if n > 0 and y + h > room then break end
        n = n + 1
        local r = self.rows[n]
        if not r then
            r = Row(self)
            self.rows[n] = r
        end
        -- the row's frame is its line: a heading's below its gap, an
        -- entry's foot painted past it by its card
        local gap = d.header and k > 1 and MARGIN or 0
        r:SetHeight(self:Line(k))
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -(y + gap))
        r:SetPoint("TOPRIGHT", -6, -(y + gap))
        r:Show()
        Paint(r, d, self, self.meta[k])
        y = y + h
    end
    for i = n + 1, #self.rows do self.rows[i]:Hide() end
    local total, most = #self.data, self:Most()
    self.empty:SetShown(total == 0)
    self.track:SetShown(most > 0)
    if most > 0 then
        local h = room
        local size = math.max(12, h * n / total)
        self.thumb:SetHeight(size)
        self.thumb:ClearAllPoints()
        self.thumb:SetPoint("TOP", self.track, "TOP", 0, -(h - size) * self.offset / most)
    end
end

function List:Draw()
    if not self.plain then return self:DrawPlated() end
    local shown = self:Shown()
    self.offset = math.max(0, math.min(self.offset, #self.data - shown))
    for i = 1, shown do
        local r = self.rows[i]
        if not r then
            r = Row(self)
            self.rows[i] = r
        end
        r:SetHeight(self.row)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -(i - 1) * self.row)
        r:SetPoint("TOPRIGHT", -6, -(i - 1) * self.row)
        local d = self.data[self.offset + i]
        r:SetShown(d ~= nil)
        if d then Paint(r, d, self) end
    end
    for i = shown + 1, #self.rows do self.rows[i]:Hide() end
    local total = #self.data
    self.empty:SetShown(total == 0)
    self.track:SetShown(total > shown)
    if total > shown then
        local h = shown * self.row
        local size = math.max(12, h * shown / total)
        self.thumb:SetHeight(size)
        self.thumb:ClearAllPoints()
        self.thumb:SetPoint("TOP", self.track, "TOP", 0, -(h - size) * self.offset / (total - shown))
    end
end

-- Each row's place in its group, on a plated list: an entry striped every
-- other row from its heading (the first not), the one under a heading
-- shadowed by its plate. A card starts at a heading (or at the first row,
-- before any heading) and ends at the row before the next heading or the
-- end. A heading's count: the entries under it before the next heading.
-- top and h: the row's slice of its card, in the whole list (a heading's
-- below its gap, a last entry's with its foot).
function List:Place()
    self.meta = {}
    if self.plain then return end
    local n, y, head = 0, 0, nil
    for k, d in ipairs(self.data) do
        local nextOne = self.data[k + 1]
        local last = nextOne == nil or nextOne.header == true
        local m = { last = last }
        if d.header then
            n = 0
            m.first, m.count = true, 0
            head = m
        else
            n = n + 1
            m.first = k == 1
            m.striped = n % 2 == 0
            m.under = k > 1 and self.data[k - 1].header == true
            if head then head.count = head.count + 1 end
        end
        self.meta[k] = m
        local h = self:Height(k)
        local gap = d.header and k > 1 and MARGIN or 0
        m.top, m.h = y + gap, h - gap
        y = y + h
    end
end

function List:Set(rows)
    self.data = rows
    self:Place()
    self:Draw()
end

function ns.character.List(body, empty)
    local list = CreateFrame("Frame", nil, body)
    list:SetAllPoints()
    for k, v in pairs(List) do list[k] = v end
    list.body, list.rows, list.data, list.offset, list.row, list.meta = body, {}, {}, 0, ROW, {}
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(self, delta) self:Scroll(-delta) end)
    list.track = list:CreateTexture(nil, "ARTWORK")
    list.track:SetPoint("TOPRIGHT")
    list.track:SetPoint("BOTTOMRIGHT")
    list.track:SetWidth(3)
    list.track:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.35)
    list.thumb = list:CreateTexture(nil, "OVERLAY")
    list.thumb:SetWidth(3)
    list.thumb:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    hooksecurefunc(list.track, "SetShown", function(_, on) list.thumb:SetShown(on) end)
    list.empty = ns.Text(list, 13)
    list.empty:SetPoint("CENTER")
    list.empty:SetTextColor(unpack(ns.colors.dim))
    list.empty:SetText(empty or "")
    return list
end

-- -------------------------------------------------------------- details
local TICK = 16
local TITLE, SUB, LINE = 18, 14, 15      -- the details' title, its sub-line, a line of its text

local function Tick(foot, spec)
    local b = CreateFrame("Button", nil, foot)
    b:SetHeight(TICK)
    b.box = CreateFrame("Frame", nil, b)
    b.box:SetSize(TICK, TICK)
    b.box:SetPoint("LEFT")
    Well(b.box, 1)
    b.check = b.box:CreateTexture(nil, "ARTWORK")
    b.check:SetPoint("TOPLEFT", 3, -3)
    b.check:SetPoint("BOTTOMRIGHT", -3, 3)
    b.check:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    b.label = ns.Text(b, 12)
    b.label:SetPoint("LEFT", b.box, "RIGHT", 5, 0)
    b.label:SetText(spec.label)
    b:SetWidth(TICK + 5 + b.label:GetStringWidth() + 4)
    b:SetScript("OnClick", function(self)
        if self.enabled then spec.click(not self.on) end
    end)
    b:SetScript("OnEnter", function(self)
        ns.Tip(self, spec.at or "ANCHOR_TOP", { title = spec.tip, color = ns.colors.white, wrap = true })
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    function b:Set(on, enabled)
        self.on, self.enabled = on and true or false, enabled ~= false
        self.check:SetShown(self.on)
        self.label:SetTextColor(unpack(self.enabled and ns.colors.text or ns.colors.dim))
        self:SetAlpha(self.enabled and 1 or 0.5)
    end
    return b
end

ns.character.Tick = Tick

function ns.character.Details(foot, ticks, nothing, lines)
    local d = { ticks = {} }
    lines = lines or 3
    d.title = ns.Text(foot, 15)
    d.title:SetPoint("TOP", 0, -2)
    d.title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    d.sub = ns.Text(foot, 12)
    d.sub:SetPoint("TOP", d.title, "BOTTOM", 0, -3)
    d.sub:SetTextColor(unpack(ns.colors.dim))
    d.bar = Bar(foot, 220)
    d.bar:SetPoint("TOP", d.sub, "BOTTOM", 0, -5)
    d.text = ns.PlainText(foot, 12)
    d.text:SetPoint("TOPLEFT", 4, -(TITLE + 3 + SUB + 5 + BAR_H + 6))
    d.text:SetPoint("TOPRIGHT", -4, -(TITLE + 3 + SUB + 5 + BAR_H + 6))
    d.text:SetJustifyH("LEFT")
    d.text:SetJustifyV("TOP")
    d.text:SetHeight(lines * LINE)           -- more trail off
    -- the line said when nothing is chosen: as wide as the foot, wrapping
    -- (one with only its centre placed runs past the window's edges)
    d.nothing = ns.Text(foot, 13)
    d.nothing:SetPoint("LEFT", 8, 0)
    d.nothing:SetPoint("RIGHT", -8, 0)
    d.nothing:SetJustifyH("CENTER")
    d.nothing:SetWordWrap(true)
    d.nothing:SetTextColor(unpack(ns.colors.dim))
    d.nothing:SetText(nothing or "")
    local prev
    for i, spec in ipairs(ticks or {}) do
        local b = Tick(foot, spec)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 16, 0) else b:SetPoint("BOTTOMLEFT", 4, 2) end
        d.ticks[i], prev = b, b
    end
    d.height = TITLE + 3 + SUB + 5 + BAR_H + 6 + lines * LINE + ((ticks and #ticks > 0) and (6 + TICK + 2) or 0)
    local parts = { d.title, d.sub, d.bar, d.text }
    function d:Set(info)
        for _, p in ipairs(parts) do p:SetShown(info ~= nil) end
        for _, b in ipairs(self.ticks) do b:SetShown(info ~= nil) end
        self.nothing:SetShown(info == nil)
        if not info then return end
        self.title:SetText(info.title or "")
        self.sub:SetText(info.sub or "")
        self.bar:SetShown(info.bar ~= nil)
        if info.bar then self.bar:Fill(info.bar) end
        local text = info.text or ""
        if info.lines then
            text = (text ~= "" and text .. "\n\n" or "") .. table.concat(info.lines, "\n")
        end
        self.text:SetText(text)
    end
    return d
end
