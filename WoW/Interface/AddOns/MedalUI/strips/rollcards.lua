-- The roll cards (2026-12-11, the user's: "moving the roll window into the
-- loot tab. A more minimal window instead for choosing roll choice"; look A
-- of /workspace/rolls-split-mockup.png, "Tile cards"): a slim card for each
-- roll owed, stacked, in place of the game's roll frames. Each card leaves
-- once its choice is made (or the game ends the roll); the stack hides
-- when none is left. Everyone's rolls are the Loot tab's Rolls view
-- (strips/rolls.lua, the state's keeper): a card's key opens it on that item.
--
--   +----+ [Crimson Shocker]                      [=]   <- the key to everyone's rolls
--   |icon| 66 · Wand  ^ +6 over your wand
--   +----+                     [ 0:47 (die)(coin)(x) ]   <- one sunk lane
--   =================-----------------------------------   <- the time, the plate's width
--
-- (2026-12-11, the user's: look A of /workspace/rollcards-metal-mockup.png,
-- "the timer the whole width like B, the choices like C") in the iron of
-- the /mui window: the stack in the window's frame (ns.iron Box), each card
-- a raised plate on it (Cap), its icon in a socket, the choices keys with
-- the clock in one sunk lane (Sunk), the time a line along the plate's foot.
--
-- Its place (rollsPlace, its top's middle), scale (rollsScale) and text size
-- (rollsTextSize) are the old window's; dragged by any card's blank. A soft
-- light round it in the first card's quality, breathing. No secure frame:
-- in combat too.
local _, ns = ...
local Tr = ns.L

local W, PAD, GAP = 270, 8, 5                   -- a card's width; its inset; between cards
local ICON, TILE_W, TILE_H, BAR, KEY = 32, 24, 18, 2, 14   -- (2026-12-11) glyph keys; the time line
local CLOCK = 34                                -- the clock's room in the lane
local LANE = 24                                 -- the lane's height round the keys
local CARD = 72                                 -- a card's height: the lane under the meta line
local GRIP = 10                                 -- the drag's dots over the first card
local INSET = 9                                 -- (2026-12-11) the frame's rim round the cards
local MAX = 4                                   -- cards shown; the rest counted

local K                                         -- rolls.lua's kit (ns.rolls.kit), at login
local frame, more
local cards = {}

-- ----------------------------------------------------------------- place
-- the old window's rules (rolls.lua, 2026-12-08): its place is its top's
-- middle, kept in the screen's units, so it grows down and a scale change
-- does not move it
local function Place()
    local at, k = ns.db.rollsPlace, K.WindowScale()
    frame:SetScale(k)
    frame:ClearAllPoints()
    if type(at) == "table" and at.point == "CENTER" then
        at = { point = "TOP", relative = at.relative or "BOTTOMLEFT", x = at.x or 0,
            y = (at.y or 0) + (frame:GetHeight() or 0) * k / 2 }
        ns.SetOption("rollsPlace", at)
    end
    if type(at) == "table" then
        frame:SetPoint(at.point or "TOP", UIParent, at.relative or "BOTTOM", (at.x or 0) / k, (at.y or 640) / k)
    else
        frame:SetPoint("TOP", UIParent, "BOTTOM", 0, 640 / k)
    end
end

local dragging = false
local function Drag()
    dragging = true
    frame:StartMoving()
end
local function Dropped()
    if not dragging then return end
    dragging = false
    frame:StopMovingOrSizing()
    if frame.SetUserPlaced then frame:SetUserPlaced(false) end
    local l, r, t, b = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom()
    local k = K.WindowScale()
    if l and r and t and b then
        ns.SetOption("rollsPlace", { point = "TOP", relative = "BOTTOMLEFT", x = (l + r) / 2 * k, y = t * k })
    end
    Place()
end
local function Draggable(f)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", Drag)
    f:SetScript("OnDragStop", Dropped)
end

-- a tooltip of the stack stands beside it, towards the screen's middle
local function Outside(owner)
    local l, r, w = frame:GetLeft(), frame:GetRight(), UIParent:GetWidth()
    local right = l and r and w and w > 0
        and (l + r) / 2 * frame:GetEffectiveScale() > w * UIParent:GetEffectiveScale() / 2
    ns.window.Beside(frame, owner, right and 1 or -1)
end

-- ----------------------------------------------------------------- glow
-- (2026-12-08, the user's, kept from the window) a soft light round the
-- stack, outside its edge, in the first card's quality, breathing.
-- (2026-12-11, the user's) round the iron frame's cut corners: glow-cut
-- (art/strips/gen_glow_cut.py), each corner piece the glow's width out and
-- the cut in, the edges between the cuts
local GLOW, GLOW_CUT, BEAT = 14, 9, 1.6
local glow, glowOn, glowQ
local function MakeGlow()
    local E, g = GLOW, {}
    local function Piece(p1, at1, x1, y1, p2, at2, x2, y2, l, r, t, b)
        local tx = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
        tx:SetTexture(ns.media .. "strips\\glow-cut")
        tx:SetTexCoord(l, r, t, b)
        tx:SetPoint(p1, frame, at1, x1, y1)
        tx:SetPoint(p2, frame, at2, x2, y2)
        tx:SetBlendMode("ADD")
        tx:Hide()
        table.insert(g, tx)
    end
    local M0, M1 = 0.495, 0.505
    local C = GLOW_CUT
    -- the edges, between the cuts: E out, C in
    Piece("BOTTOMLEFT", "TOPLEFT", C, -C, "TOPRIGHT", "TOPRIGHT", -C, E, M0, M1, 0, 0.5)
    Piece("TOPLEFT", "BOTTOMLEFT", C, C, "BOTTOMRIGHT", "BOTTOMRIGHT", -C, -E, M0, M1, 0.5, 1)
    Piece("TOPRIGHT", "TOPLEFT", C, -C, "BOTTOMLEFT", "BOTTOMLEFT", -E, C, 0, 0.5, M0, M1)
    Piece("TOPLEFT", "TOPRIGHT", -C, -C, "BOTTOMRIGHT", "BOTTOMRIGHT", E, C, 0.5, 1, M0, M1)
    -- the corners: E out, C in, the cut's diagonal across them
    Piece("TOPLEFT", "TOPLEFT", -E, E, "BOTTOMRIGHT", "TOPLEFT", C, -C, 0, 0.5, 0, 0.5)
    Piece("TOPRIGHT", "TOPRIGHT", E, E, "BOTTOMLEFT", "TOPRIGHT", -C, -C, 0.5, 1, 0, 0.5)
    Piece("BOTTOMLEFT", "BOTTOMLEFT", -E, -E, "TOPRIGHT", "BOTTOMLEFT", C, C, 0, 0.5, 0.5, 1)
    Piece("BOTTOMRIGHT", "BOTTOMRIGHT", E, -E, "TOPLEFT", "BOTTOMRIGHT", -C, C, 0.5, 1, 0.5, 1)
    glow = g
end
local function SetGlow(q)
    if not glow then MakeGlow() end
    local L = K.Loot()
    local c = q and L.QualityColor and { L.QualityColor(q) }
    glowOn, glowQ = c and true or false, q
    for _, t in ipairs(glow) do
        t:SetShown(glowOn)
        if c then t:SetVertexColor(c[1], c[2], c[3], 0.85) end
    end
end

-- ---------------------------------------------------------------- choices
-- a choice: its glyph alone (2026-12-11, the user's), its name in the
-- tooltip; its edge lit on hover; greyed and in place when the game refuses
-- it, the tooltip saying why. (2026-12-08, the user's) two taps: the first
-- arms it (gold edge, the glyph lit), the second rolls
local function Look(b, hot, down)
    local c, on = b.card, b:IsEnabled()
    local armed = on and c.armed == b and c.armedRoll == c.roll
    -- the key's gold ring, hovered or armed; a dark wash when refused or held down
    for _, t in ipairs(b.ring) do K.Fill(t, K.GOLD, (hot and on or armed) and 0.9 or 0) end
    b.wash:SetColorTexture(0.04, 0.035, 0.03, not on and 0.6 or down and 0.35 or 0)
    b.glyph:SetDesaturated(not on)
    b.glyph:SetAlpha(on and 1 or 0.45)
    b.glyph:SetSize(armed and 16 or 14, armed and 16 or 14)
end

local function ChoiceButton(c, choice)
    local b = CreateFrame("Button", nil, c)
    b:SetSize(TILE_W, TILE_H)
    b.card, b.choice = c, choice
    b.key = ns.iron.Key(b, b, "BACKGROUND", 2)
    b.wash = b:CreateTexture(nil, "BORDER")
    b.wash:SetAllPoints()
    b.ring = {}
    for n, sp in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
        { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local t = b:CreateTexture(nil, "BORDER", nil, 1)
        t:SetPoint(sp[1])
        t:SetPoint(sp[2])
        if n <= 2 then t:SetHeight(1) else t:SetWidth(1) end
        b.ring[n] = t
    end
    b.edge = b.ring[1]
    b.glyph = b:CreateTexture(nil, "ARTWORK")
    b.glyph:SetSize(14, 14)
    local atlas = choice.atlas and b.glyph.SetAtlas and C_Texture and C_Texture.GetAtlasInfo
    if atlas and C_Texture.GetAtlasInfo(choice.atlas) then b.glyph:SetAtlas(choice.atlas)
    else b.glyph:SetTexture(choice.tex) end
    b.glyph:SetPoint("CENTER")
    b:SetScript("OnClick", function(self)
        local card, r = self.card, self.card.roll
        if card.armed == self and card.armedRoll == r then
            card.armed, card.armedRoll = nil, nil
            K.Choose(r, self.choice.type)
            return
        end
        local was = card.armed
        card.armed, card.armedRoll = self, r
        if was and was ~= self then Look(was) end
        if self:IsMouseOver() then self:GetScript("OnEnter")(self) else Look(self) end
    end)
    b:SetScript("OnEnter", function(self)
        local card = self.card
        Look(self, true)
        Outside(self)
        GameTooltip:SetText(K.Button(self.choice.word))
        if not self:IsEnabled() and card.roll then
            GameTooltip:AddLine(K.Reason(card.roll, self.choice), K.RED[1], K.RED[2], K.RED[3], true)
        elseif card.armed == self and card.armedRoll == card.roll then
            GameTooltip:AddLine(Tr["Click again to confirm."], K.GOLD[1], K.GOLD[2], K.GOLD[3], true)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self) Look(self); GameTooltip:Hide() end)
    b:SetScript("OnMouseDown", function(self) if self:IsEnabled() then Look(self, true, true) end end)
    b:SetScript("OnMouseUp", function(self) Look(self, self:IsMouseOver()) end)
    if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
    return b
end

-- ------------------------------------------------------------------ cards
-- A card: a pane with a bronze edge; the icon, its name in its quality,
-- what it is and how it compares; the tiles on the right, the time bar
-- beside them, the key at its top right.
local function Card(i)
    if cards[i] then return cards[i] end
    local c = CreateFrame("Frame", nil, frame)
    c:SetSize(W, CARD)
    c:EnableMouse(true)
    Draggable(c)
    -- a raised plate on the iron, its shadow on the iron under it
    c.cap = ns.iron.Cap(c, c, "BACKGROUND", 0)
    c.shadow = c:CreateTexture(nil, "BACKGROUND", nil, -7)
    c.shadow:SetPoint("TOPLEFT", c, "BOTTOMLEFT", 1, 0)
    c.shadow:SetPoint("TOPRIGHT", c, "BOTTOMRIGHT", -1, 0)
    c.shadow:SetHeight(3)
    c.shadow:SetColorTexture(0, 0, 0, 0.45)
    if c.shadow.SetGradient and CreateColor then
        c.shadow:SetColorTexture(1, 1, 1, 1)
        c.shadow:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0), CreateColor(0, 0, 0, 0.5))
    end
    c.edge, c.icon = K.MakeIcon(c, ICON)
    c.edge:SetPoint("TOPLEFT", PAD, -PAD)
    c.socket = ns.iron.Socket(c, c.edge, "BACKGROUND", 3)
    c.hit = CreateFrame("Frame", nil, c)
    c.hit:SetAllPoints(c.edge)
    c.hit:EnableMouse(true)
    c.hit:SetScript("OnEnter", function(self)
        local link = c.roll and c.roll.link
        if not link or ns.IsSecret(link) then return end
        Outside(self)
        GameTooltip:SetHyperlink(link)
        GameTooltip:Show()
    end)
    c.hit:SetScript("OnMouseUp", function(_, button) ns.ItemClick(c.roll and c.roll.link, button) end)
    c.hit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- the key: a small square with the ledger's lines, everyone's rolls
    c.key = CreateFrame("Button", nil, c)
    c.key:SetSize(KEY, KEY)
    c.key:SetPoint("TOPRIGHT", -7, -7)
    c.key.seat = ns.iron.Socket(c.key, c.key, "ARTWORK", 0)
    c.key.edge = c.key:CreateTexture(nil, "ARTWORK", nil, 1)
    c.key.edge:SetAllPoints()
    K.Fill(c.key.edge, K.GOLD, 0)
    c.key.lines = {}
    for n = 1, 3 do
        local l = c.key:CreateTexture(nil, "ARTWORK", nil, 3)
        l:SetHeight(1)
        l:SetPoint("TOPLEFT", 3, -3 - (n - 1) * 3)
        l:SetWidth(n == 3 and 5 or 8)
        K.Fill(l, K.GOLD)
        c.key.lines[n] = l
    end
    c.key:SetScript("OnEnter", function(self)
        K.Fill(self.edge, K.GOLD, 0.35)
        Outside(self)
        GameTooltip:SetText(Tr["Everyone's rolls"])
        GameTooltip:AddLine(Tr["Opens the Loot tab's rolls on this item."], K.DIM[1], K.DIM[2], K.DIM[3], true)
        GameTooltip:Show()
    end)
    c.key:SetScript("OnLeave", function(self) K.Fill(self.edge, K.GOLD, 0); GameTooltip:Hide() end)
    c.key:SetScript("OnClick", function() if c.roll then K.ViewRoll(c.roll) end end)
    c.link = K.Plain(c, 12)
    c.link:SetPoint("TOPLEFT", c.edge, "TOPRIGHT", 7, 0)
    c.link:SetPoint("RIGHT", c.key, "LEFT", -6, 0)
    c.link:SetJustifyH("LEFT")
    c.link:SetWordWrap(false)
    c.meta = K.Forum(c, 10)
    c.meta:SetPoint("TOPLEFT", c.link, "BOTTOMLEFT", 0, -3)
    c.meta:SetJustifyH("LEFT")
    c.meta:SetWordWrap(false)
    K.Paint(c.meta, K.DIM)
    c.arrow = c:CreateTexture(nil, "ARTWORK")
    c.arrow:SetSize(8, 8)
    c.up = K.Forum(c, 10)
    c.up:SetJustifyH("LEFT")
    c.up:SetWordWrap(false)
    -- the lane: sunk in the plate at its bottom right, the clock and the keys in it
    c.lane = CreateFrame("Frame", nil, c)
    c.lane:SetFrameLevel(c:GetFrameLevel() + 1)
    c.lane:SetHeight(LANE)
    c.lane:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -PAD + 2, BAR + 3)
    c.sunk = ns.iron.Sunk(c.lane, c.lane)
    c.buttons = {}
    for n, choice in ipairs(K.CHOICES) do
        c.buttons[n] = ChoiceButton(c, choice)
        c.buttons[n]:SetFrameLevel(c:GetFrameLevel() + 2)
    end
    -- (2026-12-11, the user's) the clock in the lane, larger and lit
    c.sec = K.Text(c.lane, 11)
    c.sec:SetPoint("LEFT", c.lane, "LEFT", 6, 0)
    c.sec:SetWidth(CLOCK - 4)
    c.sec:SetJustifyH("LEFT")
    -- (2026-12-11, the user's) the time: a line the plate's whole width along its foot
    c.track = c:CreateTexture(nil, "ARTWORK")
    c.track:SetPoint("BOTTOMLEFT", 1, 1)
    c.track:SetPoint("BOTTOMRIGHT", -1, 1)
    c.track:SetHeight(BAR)
    c.track:SetColorTexture(0, 0, 0, 0.7)
    c.bar = c:CreateTexture(nil, "ARTWORK", nil, 1)
    c.bar:SetPoint("BOTTOMLEFT", c.track)
    c.bar:SetHeight(BAR)
    cards[i] = c
    return c
end

local function Fill(c, r)
    if c.armedRoll ~= r then c.armed, c.armedRoll = nil, nil end
    c.roll = r
    K.SetIcon(c.edge, c.icon, r)
    c.link:SetText(r.link or r.name or "")
    local meta, lv, equip = K.Meta(r)
    c.meta:SetText(meta)
    local way, words = K.Upgrade(lv, equip)
    c.way = way
    c.up:SetText(words or "")
    c.arrow:SetShown(way == "up" or way == "down")
    local tint = way == "up" and K.GREEN or way == "down" and K.RED or K.DIM
    if way == "up" or way == "down" then
        c.arrow:SetTexture(ns.media .. "strips\\chevron-" .. way)
        c.arrow:SetVertexColor(tint[1], tint[2], tint[3])
    end
    K.Paint(c.up, tint)
    -- the tiles standing, right to left from the card's edge
    local stand = {}
    for n, choice in ipairs(K.CHOICES) do
        local can = choice.can == nil or r.can[choice.type]
        local b = c.buttons[n]
        b:SetShown((can or choice.always) and true or false)
        if b:IsShown() then
            b:SetEnabled(can and true or false)
            Look(b)
            table.insert(stand, b)
        end
    end
    local x = W - PAD - 1 - #stand * (TILE_W + 3) + 3
    for i, b in ipairs(stand) do
        b:ClearAllPoints()
        b:SetPoint("BOTTOMLEFT", x + (i - 1) * (TILE_W + 3), BAR + 3 + (LANE - TILE_H) / 2)
    end
    c.lane:SetWidth(W - PAD + 2 - x + CLOCK + 4)
    c.barW = W - 2
    -- (2026-12-11, the user's) what it is on its own line, the card's width;
    -- how it compares under the icon, left of the lane, cut short there
    -- never cut: a long one drawn smaller to fit (down to 8 at the text size)
    local scale = tonumber(ns.db and ns.db.rollsTextSize) or 1.15
    local path, _, flags = c.meta:GetFont()
    c.meta:SetFont(path, 10 * scale, flags or "")
    c.meta:SetWidth(0)
    local mw = math.ceil(c.meta:GetStringWidth() or 0)
    local roomMeta = W - PAD - (PAD + ICON + 7)
    if mw > roomMeta then
        c.meta:SetFont(path, math.max(8, 10 * roomMeta / mw) * scale, flags or "")
        mw = math.ceil(c.meta:GetStringWidth() or 0)
    end
    c.meta:SetWidth(math.max(1, math.min(mw, roomMeta)))
    local mid = BAR + 3 + LANE / 2
    c.arrow:ClearAllPoints()
    c.arrow:SetPoint("LEFT", c, "BOTTOMLEFT", PAD, mid)
    c.up:ClearAllPoints()
    if c.arrow:IsShown() then c.up:SetPoint("LEFT", c.arrow, "RIGHT", 3, 0)
    else c.up:SetPoint("LEFT", c, "BOTTOMLEFT", PAD, mid) end
    local laneLeft = x - CLOCK - 4
    c.up:SetWidth(0)
    local uw = math.ceil(c.up:GetStringWidth() or 0)
    local roomUp = laneLeft - 6 - PAD - (c.arrow:IsShown() and 11 or 0)
    c.up:SetWidth(math.max(1, math.min(uw, roomUp)))
    K.SetBar(c.bar, c.barW, r, c.sec)
end

-- ------------------------------------------------------------------- draw
local function Draw()
    if not frame then return end
    local owed = K.owed()
    if #owed == 0 then
        frame:Hide()
        return
    end
    local y = GRIP
    for i, r in ipairs(owed) do
        if i > MAX then break end
        local c = Card(i)
        Fill(c, r)
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", INSET, -y)
        c:Show()
        y = y + CARD + GAP
    end
    for i = math.min(#owed, MAX) + 1, #cards do cards[i]:Hide(); cards[i].roll = nil end
    more:SetShown(#owed > MAX)
    if #owed > MAX then
        more:SetText(string.format(Tr["+ %d more"], #owed - MAX))
        more:ClearAllPoints()
        more:SetPoint("TOP", frame, "TOP", 0, -y)
        y = y + 14
    end
    frame:SetHeight(y - GAP + INSET)
    local r = owed[1]
    local L = K.Loot()
    local q = r.quality or (r.link and not ns.IsSecret(r.link) and L.Quality and L.Quality(r.link)) or 1
    if q ~= glowQ or not glowOn then SetGlow(q) end
end

local function Show()
    if not frame then return end
    local popped = not frame:IsShown()
    Draw()
    if #K.owed() == 0 then return end
    frame:Show()
    if popped and ns.db.rollsSoundOpen then K.Sound("drop") end
end

-- the bars and clocks; a roll not chosen with WARN seconds or less left:
-- the clock ticks once a second, counted off the soonest such roll
local ticked
local function Tick()
    for _, c in ipairs(cards) do
        if c:IsShown() and c.roll then K.SetBar(c.bar, c.barW, c.roll, c.sec) end
    end
    local soonest, by
    for _, o in ipairs(K.owed()) do
        local left = K.TimeLeft(o)
        if left > 0 and left <= K.WARN and (not soonest or left < soonest) then soonest, by = left, o.id end
    end
    local second = soonest and (by .. ":" .. math.ceil(soonest))
    if second and second ~= ticked and ns.db.rollsSoundLate then K.Sound("tick") end
    ticked = second
end

local function Start()
    K = ns.rolls.kit
    frame = CreateFrame("Frame", "MedalUIRollCards", UIParent)
    frame:SetSize(W + 2 * INSET, CARD + GRIP + INSET)
    frame:SetFrameStrata("DIALOG")
    -- (2026-12-11, the user's pick A) the stack in the /mui window's iron:
    -- its face in the plate's rim; the cards stand on it
    frame.plate = ns.iron.Box(frame)
    frame.ink = frame.plate.face
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    Draggable(frame)
    -- the grip: a row of dots over the first card, to take it by
    for n = 1, 7 do
        local d = frame:CreateTexture(nil, "ARTWORK")
        d:SetSize(2, 2)
        d:SetPoint("TOP", frame, "TOP", (n - 4) * 4, -5)
        K.Fill(d, K.GOLD_D)
    end
    more = K.Text(frame, 10)
    K.Paint(more, K.DIM)
    more:Hide()
    frame:Hide()
    Place()
    frame:SetScript("OnHide", function() Dropped() end)
    local acc, beat = 0, 0
    frame:SetScript("OnUpdate", function(_, elapsed)
        if dragging and IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then Dropped() end
        if glowOn then
            beat = (beat + elapsed) % BEAT
            local k = 0.55 + 0.45 * math.cos(beat / BEAT * 2 * math.pi)
            for _, t in ipairs(glow) do t:SetAlpha(k) end
        end
        acc = acc + elapsed
        if acc < 0.1 then return end
        acc = 0
        Tick()
    end)
    ns.OnSetting("rollsScale", Place)
    ns.OnSetting("rollsTextSize", function()
        K.Resize()
        if frame:IsShown() then Draw() end
    end)
end

ns.rollcards = { Show = Show, Draw = function() if frame and frame:IsShown() then Draw() end end,
    Hide = function() if frame then frame:Hide() end end, cards = cards, Drag = Drag, Dropped = Dropped,
    glow = function() return glow, glowOn, glowQ end }
ns.On("PLAYER_LOGIN", function()
    if not ns.rolls or not ns.rolls.kit then return end
    Start()
    ns.rollcards.frame, ns.rollcards.more = frame, more
    -- rolls already open before a reload (rolls.lua owed them at its login)
    if #K.owed() > 0 then Show() end
end)
