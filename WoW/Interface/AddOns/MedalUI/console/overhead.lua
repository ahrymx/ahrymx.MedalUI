-- The overhead console: decks at a screen edge (overheadEdge: standing on
-- the foot by default, else hanging from the top), in the console's brown
-- and gold (art/console/gen_overhead.py, variant C).
--   the unit deck: focus, target of target, and the pet at its right end
--   the tray:      the stance bar, the pet bar and the totem bar, one row of
--                  bare icons; over the pet while it holds the pet's bar,
--                  else centred
-- (2026-12-12, the user's pick B, art/console/gen_overhead_row_mockups.py:
-- the three tiers became these two; before, focus and target of target had
-- a deck of their own over the pet's.)
-- Each deck is an inverted trapezoid; a lower one is narrower than the floor
-- above it, so the stack reads as an upside-down ziggurat. When a lower deck
-- is too wide for that, the decks above grow, and their cells stretch to fill. Every unit is one
-- cell: a gold edge, an icon column on its left that says who it is, then
-- health over a thin power strip. The geometry and the art come from the
-- generated console/overhead_art.lua; the sums below are the generator's.
-- Tooltips stand under the overhead, below what is hovered, out of its way
-- (a totem flyout's beside it, right or left as the option says);
-- a detached cell's beside it, towards the screen's middle (window/shell.lua's marks).
local _, ns = ...
local Tr = ns.L

local C = ns.colors
local A, PIECES, CHIPS = ns.overheadArt, ns.overheadPieces, ns.overheadChips
local MEDIA = ns.media .. "overhead\\"
-- a key's well, as the strips'
local KEY_TOP, KEY_FOOT = ns.Themed({ 0.341, 0.286, 0.165 }), ns.Themed({ 0.141, 0.114, 0.055 })
local GOLD_B = ns.Themed({ 0.910, 0.788, 0.431 })   -- the percentage
local GOLD_LIT = ns.gold.light                         -- (2026-12-12) a cell tile's lit foot

-- (2026-12-12, the user's) at the screen's foot (overheadEdge "bottom",
-- the default) the overhead is its hanging self mirrored: each piece placed
-- by its bottom where it was by its top, y counting up, the art turned
-- over; the cells and icons keep their way up. Up() says which; Turn() turns a
-- point over, Dy() the offset.
local function Up() return not (ns.db and ns.db.overheadEdge == "top") end
local function Turn(point)
    if not Up() then return point end
    if point:sub(1, 3) == "TOP" then return "BOTTOM" .. point:sub(4) end
    if point:sub(1, 6) == "BOTTOM" then return "TOP" .. point:sub(7) end
    return point
end
local function Dy(y) return Up() and y or -y end
ns.OverheadUp = Up

local function Muted(r, g, b)
    return r * ns.mute, g * ns.mute, b * ns.mute
end

local function HealthColor(unit)
    if not UnitIsConnected(unit) or UnitIsDeadOrGhost(unit) then
        return unpack(C.dead)
    end
    if UnitIsPlayer(unit) then
        local _, class = UnitClass(unit)
        local c = not ns.IsSecret(class) and class and RAID_CLASS_COLORS[class]
        if c then return Muted(c.r, c.g, c.b) end
    end
    if UnitIsTapDenied and UnitIsTapDenied(unit) then
        return unpack(C.dead)
    end
    local c = FACTION_BAR_COLORS[UnitReaction(unit, "player") or 4]
    return Muted(c.r, c.g, c.b)
end

-- There, as the unit watch has it (SecureStateDriver.lua): it exists, or the
-- game draws it. The layout hid what the watch, every 0.2s, showed again
-- (2026-11-11: the pet's cell flashing in a Darkmoon Faire vehicle, the pet
-- drawn but not existing).
local function Exists(unit)
    if UnitExists(unit) then return true end
    if not UnitIsVisible then return false end
    local ok, vis = pcall(UnitIsVisible, unit)
    return ok and (ns.IsSecret(vis) or vis) and true or false
end

local overhead = CreateFrame("Frame", "MedalUIOverhead", UIParent)
overhead:SetFrameStrata("LOW")
overhead:SetPoint(Turn("TOP"), UIParent, Turn("TOP"), 0, 0)
-- A frame with one anchor and no size has no rectangle, and nothing anchored
-- to it can be placed; Layout sizes it to what it holds.
overhead:SetSize(1, 1)
ns.overhead = overhead

local base = overhead:GetFrameLevel()
-- The plate is the backing, under the cells and the tray's icons; the cells'
-- text over everything.
local LEVELS = {
    plate = base + 1,
    cells = base + 2,
    buttons = base + 6,
    text = base + 8,
}

-- As the console's (console/frame.lua): its share of the screen, times the
-- player's Scale, moved by their offset in design units (movers.lua).
local function Rescale()
    ns.OutOfCombat(function()
        local dh = ns.layout and ns.layout.designHeight or 1080
        local k = tonumber(ns.db.overheadScale) or 1
        if k <= 0 then k = 1 end
        overhead:SetScale(UIParent:GetHeight() / dh * k)
        overhead:ClearAllPoints()
        overhead:SetPoint(Turn("TOP"), UIParent, Turn("TOP"), (tonumber(ns.db.overheadX) or 0) / k,
            (tonumber(ns.db.overheadY) or 0) / k)
        -- the cells' and icons' combat anchor, and the way its snippet places them
        if ns.overheadUnitRow then
            local row = ns.overheadUnitRow
            row:ClearAllPoints()
            row:SetPoint(Turn("TOP"), overhead, Turn("TOP"))
            row:SetAttribute("pt", Turn("TOPLEFT"))
            row:SetAttribute("rel", Turn("TOP"))
            row:SetAttribute("sgn", Up() and 1 or -1)
        end
    end)
end
ns.PlaceOverhead = Rescale
Rescale()
ns.On("UI_SCALE_CHANGED", Rescale)
ns.On("DISPLAY_SIZE_CHANGED", Rescale)
ns.On("PLAYER_ENTERING_WORLD", Rescale)

-- ------------------------------------------------------------ the plate
local plate = CreateFrame("Frame", nil, overhead)
plate:SetAllPoints()
plate:SetFrameLevel(LEVELS.plate)

-- One art piece: the art sits at the top-left of its power-of-two texture.
local function Piece(tex, name, mirrored)
    local p = PIECES[name]
    tex:SetTexture(MEDIA .. name)
    local u, v = p.w / p.tw, p.h / p.th
    local top, foot = 0, v
    if Up() then top, foot = v, 0 end
    if mirrored then tex:SetTexCoord(u, 0, top, foot) else tex:SetTexCoord(0, u, top, foot) end
    tex:SetSize(p.w, p.h)
end

-- A deck slot, top down. A lower slot draws on a higher sublevel, because its
-- pieces repaint where it meets the deck above. The plate's gradient is fixed
-- to the screen, so a piece is chosen by the deck's kind AND the y it hangs at.
local function DeckSlot(slot)
    local d = { slot = slot }
    d.left = plate:CreateTexture(nil, "ARTWORK", nil, slot)
    d.right = plate:CreateTexture(nil, "ARTWORK", nil, slot)
    d.mid = plate:CreateTexture(nil, "ARTWORK", nil, slot)
    -- the dark channel the deck's keys sit in (mockup C, 2026-11-10): in by
    -- A.channel from its top, its floor and the floor's corners
    d.channel = plate:CreateTexture(nil, "OVERLAY", nil, slot)
    d.channel:SetColorTexture(0.031, 0.024, 0.012, 0.86)
    d.lip = plate:CreateTexture(nil, "OVERLAY", nil, slot)
    d.lip:SetColorTexture(unpack(A.edge))
    -- cx: the deck's centre off the overhead's (the bar's tier over the pet).
    -- (2026-12-12, the tab pick C) flushL/flushR: a tab side meeting the
    -- row's end runs straight on as the row's side (its flush piece), else
    -- it slopes down into the row (its wing)
    function d:Place(kind, y, half, id, cx, flushL, flushR)
        cx = cx or 0
        local name = kind .. "-" .. y
        local ln = name .. ((flushL and PIECES[name .. "-flush"]) and "-flush" or "-wing")
        local rn = name .. ((flushR and PIECES[name .. "-flush"]) and "-flush" or "-wing")
        local lw, rw = PIECES[ln], PIECES[rn]
        Piece(self.left, ln, false)
        Piece(self.right, rn, true)
        Piece(self.mid, name .. "-mid", false)
        self.left:ClearAllPoints()
        self.left:SetPoint(Turn("TOPLEFT"), overhead, Turn("TOP"), cx - half + lw.dx, Dy(y + lw.dy))
        self.right:ClearAllPoints()
        self.right:SetPoint(Turn("TOPRIGHT"), overhead, Turn("TOP"), cx + half - rw.dx, Dy(y + rw.dy))
        self.mid:ClearAllPoints()
        self.mid:SetPoint("TOPLEFT", self.left, "TOPRIGHT")
        self.mid:SetPoint("BOTTOMRIGHT", self.right, "BOTTOMLEFT")
        -- (2026-12-12, the tab pick C) the tab's face a sunk lane the icons
        -- sit in, a gold lip along its edge by the row; the row's cells sit
        -- in wells of their own
        if kind == "tray" then
            local l, r = cx - half + A.side, cx + half - A.side
            self.channel:ClearAllPoints()
            self.channel:SetPoint(Turn("TOPLEFT"), overhead, Turn("TOP"), l, Dy(y + A.trayTop - 2))
            self.channel:SetSize(r - l, A.icon + 4)
            self.channel:Show()
            self.lip:ClearAllPoints()
            self.lip:SetPoint(Turn("TOPLEFT"), overhead, Turn("TOP"), l, Dy(y + A.trayTop - 2))
            self.lip:SetSize(r - l, 1)
            self.lip:Show()
        else
            self.channel:Hide()
            self.lip:Hide()
        end
        self.flushL, self.flushR = flushL, flushR
        self.kind, self.id, self.y, self.half, self.cx, self.shown = kind, id, y, half, cx, true
        self.left:Show(); self.right:Show(); self.mid:Show()
    end
    function d:Clear()
        self.shown = false
        self.left:Hide(); self.right:Hide(); self.mid:Hide(); self.channel:Hide(); self.lip:Hide()
    end
    d:Clear()
    return d
end
local decks = { DeckSlot(1), DeckSlot(2), DeckSlot(3) }
ns.overheadDecks = decks

-- A deck's width for n cells: the cells fit its floor, a framed side
-- (A.side) and a margin in from each end (2026-12-12, the metal pick A;
-- the sides were the deck's height, ramps).
local function DeckWidth(kind, n)
    return n * A.cell[kind] + (n - 1) * A.gap + 2 * A.side + 2 * A.margin
end

-- The cells share a deck's floor less its margins, filling it: a deck the
-- one under it has widened (a full pet bar under the pet) stretches its
-- cells across. The total is kept even so the
-- row is centred on whole pixels. Never under A.cell from Layout: a deck is
-- at least DeckWidth wide.
local function CellWidth(kind, n, w)
    local floor = w - 2 * A.side - 2 * A.margin
    local cw = math.floor((floor - (n - 1) * A.gap) / n)
    if (n * cw + (n - 1) * A.gap) % 2 == 1 then cw = cw - 1 end
    return cw
end
ns.OverheadCellWidth = CellWidth

-- The command row's width: its icons, and a separator before each group
-- but the first (breaks: the indices a separator comes before).
local function RowWidth(n, breaks)
    if n == 0 then return 0 end
    local seps = 0
    for _ in pairs(breaks) do seps = seps + 1 end
    return n * (A.icon + A.iconGap) - A.iconGap + seps * A.iconSep, A.iconSep
end

-- ------------------------------------------------------------ the cells
local UpdateUnitStatus
local Face                  -- a cell's icon column (below)
-- true while Layout runs: the shows and hides it makes are not news to it
local laying = false
local UpdateOverhead
local TintRow       -- the bottom row's alpha on its icons and deck (its visibility, below)

-- A cell's name and value as its own code lays them: the editor's places,
-- sizes and fonts (editor.lua, the undocked cells' Overhead frame) undone
-- when the cell goes back on the overhead.
local function LayTexts(b)
    b.value:ClearAllPoints()
    b.value:SetPoint("RIGHT", b.text, "RIGHT", -4, 0)
    b.value:SetJustifyH("RIGHT")
    b.name:ClearAllPoints()
    b.name:SetPoint("LEFT", b.text, "LEFT", 4, 0)
    b.name:SetPoint("RIGHT", b.value, "LEFT", -4, 0)   -- a long name stops short of the value
    b.name:SetJustifyH("LEFT")
    b.name:SetAlpha(1)
    b.value:SetAlpha(1)
end

-- ------------------------------------------------------------ the cast strip
-- (2026-11-27) A cell off the overhead casts on a strip under it (Overhead >
-- Detached > Cast bar): a key as wide as the cell, its well the channel,
-- the spell's name left and the time right, wholly clear while the unit
-- casts nothing (casting.lua). Its room is kept while it is on, cast or not,
-- so nothing under it (the pet's dock) moves in a fight. On the overhead it
-- is off. Its height is the editor's (the Undocked Overhead frame's Cast bar).
local CAST_H, CAST_GAP = 12, 3
ns.overheadCastHeight = CAST_H

local function CastStrip(b)
    local e = A.cellEdge
    local bar = CreateFrame("StatusBar", nil, b)
    bar:SetStatusBarTexture(ns.bar)
    bar:SetPoint("TOPLEFT", b, "BOTTOMLEFT", e, -(CAST_GAP + e))
    bar:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", -e, -(CAST_GAP + e))
    bar:SetHeight(CAST_H)
    -- the key round it (a bar's textures may lie past it), and its channel
    local edge = bar:CreateTexture(nil, "BACKGROUND", nil, 0)
    edge:SetPoint("TOPLEFT", -e, e)
    edge:SetPoint("BOTTOMRIGHT", e, -e)
    edge:SetColorTexture(unpack(A.edge))
    local channel = bar:CreateTexture(nil, "BACKGROUND", nil, 1)
    channel:SetAllPoints()
    channel:SetColorTexture(0.043, 0.035, 0.024, 1)
    local spark = bar:CreateTexture(nil, "OVERLAY")
    spark:SetColorTexture(1, 1, 1, 0.8)
    spark:SetWidth(2)
    spark:SetPoint("TOP", bar:GetStatusBarTexture(), "TOPRIGHT")
    spark:SetPoint("BOTTOM", bar:GetStatusBarTexture(), "BOTTOMRIGHT")
    local name, clock = ns.Text(bar, 10), ns.Text(bar, 10)
    name:SetPoint("LEFT", 3, 0)
    name:SetPoint("RIGHT", clock, "LEFT", -3, 0)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    clock:SetPoint("RIGHT", -3, 0)
    clock:SetJustifyH("RIGHT")
    bar.name, bar.clock, bar.spark = name, clock, spark
    b.cast = bar
    b.castDriver = ns.CastBar(bar, b.unit, { spark = spark, name = name, clock = clock })
    b.castDriver:SetEnabled(false)
    b.castOn = false
end

-- Whether a cell's strip is on, and the room under the cell it takes.
local function CastRoom(b)
    if not (b.mounted and ns.db and ns.db.undockedCast ~= false) then return 0 end
    local ch = ns.CastHeight and ns.CastHeight("undocked", CAST_H) or CAST_H
    return CAST_GAP + ch + 2 * A.cellEdge
end
ns.OverheadCastRoom = CastRoom

local function LayCast(b)
    local on = CastRoom(b) > 0
    b.cast:SetHeight(ns.CastHeight and ns.CastHeight("undocked", CAST_H) or CAST_H)
    if b.castOn ~= on then
        b.castOn = on
        b.castDriver:SetEnabled(on)
    end
end

-- The power bar's height: the editor's (ns.PowerHeight), its Undocked
-- Overhead frame's while the cell hangs on its holder, else its Overhead
-- frame's; the health fills what is left. (And the cast strip's, which
-- the editor lays with it.)
-- The health hangs from two points, so its foot moves rather than its height.
local function LayPower(b)
    if b.cast then LayCast(b) end
    local ph = A.power
    if ns.PowerHeight then ph = ns.PowerHeight(b.mounted and "undocked" or "overhead", A.power) end
    b.power:SetHeight(math.max(ph, 0.001))
    b.power:SetAlpha(ph > 0 and 1 or 0)
    b.health:ClearAllPoints()
    b.health:SetPoint("TOPLEFT")
    b.health:SetPoint("BOTTOMRIGHT", 0, ph > 0 and ph + 1 or 0)
end

local function CreateCell(unit, kind, chip)
    local b = CreateFrame("Button", "MedalUIUnit_" .. unit, overhead, "SecureUnitButtonTemplate")
    b.unit, b.kind = unit, kind
    b:SetFrameLevel(LEVELS.cells)
    b:SetAttribute("unit", unit)
    b:SetAttribute("*type1", "target")
    b:SetAttribute("*type2", "togglemenu")
    b:RegisterForClicks("AnyUp")
    b:SetSize(A.cell[kind], A.deck[kind] - A.cellTop - A.cellBottom)

    -- (2026-12-12, the diagonal pick A; was a well sunk in the plate) a
    -- tile inlaid in the plate: ink, its four corners cut at 45 (Corners,
    -- below), the bars filling it to a pixel of its edge (the trough and
    -- the window one rect: one dark ring, not two), a lit hairline along
    -- its foot. No well, no gold foot.
    local e = A.cellEdge
    local edge = b:CreateTexture(nil, "BACKGROUND", nil, 0)
    edge:SetAllPoints()
    edge:SetColorTexture(0.020, 0.017, 0.012, 0.95)
    local K = ns.overheadCorner
    local foot = b:CreateTexture(nil, "BACKGROUND", nil, 2)
    foot:SetColorTexture(GOLD_LIT[1], GOLD_LIT[2], GOLD_LIT[3], 0.35)
    foot:SetPoint("BOTTOMLEFT", K.size, 0)
    foot:SetPoint("BOTTOMRIGHT", -K.size, 0)
    foot:SetHeight(1)
    b.wellFoot = foot

    -- the icon column on the left: chip and glyph, on the key
    local c = CHIPS[chip]
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(MEDIA .. c.file)
    icon:SetTexCoord(0, c.w / c.tw, 0, c.h / c.th)
    icon:SetSize(c.w, c.h)
    icon:SetPoint("TOPLEFT", e, -e)
    b.chip, b.chipW = icon, c.w
    -- (2026-11-27) off the overhead, the unit's face or class in its place
    -- (Face, Overhead > Detached > Icon)
    b.portrait = b:CreateTexture(nil, "ARTWORK")
    b.portrait:SetPoint("TOPLEFT", e, -e)
    b.portrait:Hide()

    -- the trough, sunk in the key: health, one ink row, power, in the window
    -- a pixel inside it
    local trough = b:CreateTexture(nil, "BACKGROUND", nil, 3)
    trough:SetColorTexture(0.043, 0.035, 0.024, 1)
    trough:SetPoint("TOPLEFT", e + c.w + 2, -1)
    trough:SetPoint("BOTTOMRIGHT", -1, 1)
    b.trough = trough
    local window = CreateFrame("Frame", nil, b)
    b.window = window
    window:SetPoint("TOPLEFT", e + c.w + 2, -1)
    window:SetPoint("BOTTOMRIGHT", -1, 1)
    local health = CreateFrame("StatusBar", nil, window)
    health:SetStatusBarTexture(ns.bar)
    -- a gloss over the health, light at its top
    local gloss = health:CreateTexture(nil, "OVERLAY")
    gloss:SetAllPoints(health:GetStatusBarTexture())
    if gloss.SetGradient and CreateColor then
        gloss:SetColorTexture(1, 1, 1, 1)
        gloss:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.18), CreateColor(1, 1, 1, 0.20))
    else
        gloss:SetColorTexture(1, 1, 1, 0)
    end
    b.health = health
    ns.AttachPrediction(b)
    local power = CreateFrame("StatusBar", nil, window)
    power:SetPoint("BOTTOMLEFT")
    power:SetPoint("BOTTOMRIGHT")
    power:SetStatusBarTexture(ns.bar)
    b.power = power
    b.LayPower = LayPower
    b.powerDefault = A.power    -- what the editor shows as its height untouched
    LayPower(b)

    local text = CreateFrame("Frame", nil, b)
    text:SetAllPoints(health)
    text:SetFrameLevel(LEVELS.text)
    b.text = text                  -- the editor reads it as the health (OnOf, editor.lua)
    b.value = ns.Text(text, 10)
    b.value:SetTextColor(unpack(GOLD_B))
    b.name = ns.Text(text, 10)
    b.name:SetWordWrap(false)
    LayTexts(b)
    -- the cut corners, over the bars and the chip, under the words
    b.corners = {}
    for i, at in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
        local t = text:CreateTexture(nil, "BACKGROUND")
        t:SetTexture(MEDIA .. K.file)
        local u, v = K.size / K.tw, K.size / K.th
        local l, r = at:find("RIGHT") and u or 0, at:find("RIGHT") and 0 or u
        local tp, bt = at:find("BOTTOM") and v or 0, at:find("BOTTOM") and 0 or v
        t:SetTexCoord(l, r, tp, bt)
        t:SetSize(K.size, K.size)
        t:SetPoint(at, b, at)
        t.top = i <= 2
        b.corners[i] = t
    end
    CastStrip(b)

    -- Each button hears its own unit: RegisterUnitEvent keeps one unit per
    -- event per frame, so a shared watcher only ever heard the last one.
    for _, event in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE", "UNIT_NAME_UPDATE",
        "UNIT_PORTRAIT_UPDATE", "UNIT_MODEL_CHANGED" }) do
        ns.RegisterUnitEvent(b, event, unit)
    end
    local predicts = {}
    for _, event in ipairs(ns.PREDICTION_EVENTS) do
        predicts[event] = true
        ns.RegisterUnitEvent(b, event, unit)
    end
    b:SetScript("OnEvent", function(self, event)
        if predicts[event] then return ns.UpdatePrediction(self) end
        if event == "UNIT_PORTRAIT_UPDATE" or event == "UNIT_MODEL_CHANGED" or event == "UNIT_NAME_UPDATE" then
            Face(self)
        end
        UpdateUnitStatus(self)
    end)
    -- the game's unit tooltip (a simulated one says so); the marks place it.
    -- (2026-12-02) its key row: alt+drag moves it off the overhead or back
    -- (Drag, below), greyed in combat, when a drag is refused
    -- The game redraws a unit frame's tooltip while the mouse is on it
    -- (UnitFrame_UpdateTooltip, a new SetUnit each time, its lines gone):
    -- the row written again after each redraw.
    local function DragKey() return { "key", "left", "Alt", Tr["Drag"], off = InCombatLockdown() } end
    local function Keys(self)
        if GameTooltip:GetOwner() ~= self then return end
        ns.TipKeys({ DragKey() })
        GameTooltip:Show()
    end
    -- (2026-12-12) the entry and the redraw set the unit themselves, never
    -- through the game's UnitFrame_OnEnter / UnitFrame_UpdateTooltip: their
    -- GameTooltip_SetDefaultAnchor, from here (tainted, the tooltip owned by
    -- a secure cell), was refused, "anchor family connection". SetOwner is
    -- enough: the marks place the tooltip beside the overhead (shell.lua's
    -- Own), and the redraw leaves it there.
    local function Redraw(self)
        if GameTooltip:GetOwner() ~= self or not GameTooltip:SetUnit(self.unit, self.hideStatusOnTooltip) then
            self.UpdateTooltip = nil
            return
        end
        Keys(self)
        self.UpdateTooltip = Redraw
    end
    b:SetScript("OnEnter", function(self)
        if self.stub and not UnitExists(self.unit) then
            ns.Tip(self, "ANCHOR_RIGHT", { title = self.stub.name or self.unit, color = C.white,
                { "body", Tr["Simulated"], C.grey }, DragKey() })
        else
            GameTooltip:SetOwner(self, "ANCHOR_NONE")
            if GameTooltip:SetUnit(self.unit, self.hideStatusOnTooltip) then
                self.UpdateTooltip = Redraw
                Keys(self)
            else
                self.UpdateTooltip = nil
                GameTooltip:Show()
            end
        end
    end)
    b:SetScript("OnLeave", function(self)
        if self.stub and not UnitExists(self.unit) then
            GameTooltip_Hide()
        elseif UnitFrame_OnLeave then
            UnitFrame_OnLeave(self)
        end
    end)

    RegisterUnitWatch(b)
    b.watching = true
    b:Hide()
    return b
end

local petUnit = CreateCell("pet", "unit", "pet")

-- (2026-12-10, the user's pick from PugUnitFrames' Mood.lua) a hunter's
-- pet's mood on its cell's top right: the game's own face, green happy,
-- yellow content, red unhappy. Where the game has no mood (retail), none.
do
    local mood = CreateFrame("Frame", nil, petUnit)
    mood:SetSize(14, 14)
    mood:SetPoint("CENTER", petUnit, "TOPRIGHT", -4, -4)
    mood:SetFrameLevel(petUnit:GetFrameLevel() + 12)
    local face = mood:CreateTexture(nil, "OVERLAY")
    face:SetAllPoints()
    face:SetTexture("Interface\\PetPaperDollFrame\\UI-PetHappiness")
    mood:Hide()
    petUnit.mood, petUnit.moodFace = mood, face
    -- the game's: 1 unhappy, 2 content, 3 happy, across its strip
    local CUT = { { 0.375, 0.5625 }, { 0.1875, 0.375 }, { 0, 0.1875 } }
    local function Mood()
        local happy = GetPetHappiness and ns.db.topPetMood and UnitExists("pet") and select(2, UnitClass("player"))
            == "HUNTER" and GetPetHappiness()
        local cut = type(happy) == "number" and not ns.IsSecret(happy) and CUT[happy]
        if cut then face:SetTexCoord(cut[1], cut[2], 0, 0.359375) end
        mood:SetShown(cut and true or false)
    end
    petUnit.Mood = Mood
    ns.On("UNIT_HAPPINESS", function(_, u) if u == "pet" then Mood() end end)
    ns.On("UNIT_PET", function(_, u) if u == "player" then Mood() end end)
    ns.On("PET_UI_UPDATE", Mood)
    ns.On("PLAYER_ENTERING_WORLD", Mood)
    ns.OnSetting("topPetMood", Mood)
end
local focusUnit = CreateCell("focus", "unit", "focus")
local totUnit = CreateCell("targettarget", "unit", "targettarget")

-- The unit rows, as their cells come and go: row 1 the upper deck's (focus,
-- target of target), row 2 the pet's. Out of combat a cell the unit watch
-- shows or hides lays the overhead out again. In combat the layout waits
-- for it to end (UpdateOverhead), but the watch does not: a target's target
-- that turns up mid-fight showed where it last stood, over the pet standing
-- there now. So in combat the rows lay themselves out, securely: each row's
-- cells shown, centred on the deck the last layout drew for it, each at
-- most its drawn width, narrower when more show than that deck was drawn
-- for. A row with a cell shown is a deck: the rows and the command row's
-- icons under it step down one when it turns up (2026-11-05: a target's
-- target over the totems), and back up when its last cell goes. The plates
-- follow on the next frame (CombatPlates): they are textures, free in combat.
local unitCells = { petUnit, focusUnit, totUnit }
ns.overheadCells = unitCells        -- the editor's Overhead and Undocked Overhead frames (editor.lua)
local ROW = { [petUnit] = 2, [focusUnit] = 1, [totUnit] = 1 }
-- (2026-12-12, the user's pick B) one unit tier: focus and target of target,
-- the pet at its right end; ROW says only which is the pet (2)
for b in pairs(ROW) do b.deck = "units" end
-- each cell's switch on the Overhead page, and its name in the detach
-- settings (console/overhead.lua's detached cells)
for i, b in ipairs(unitCells) do
    b.detachOrder = i
    b.switch = ({ "topPet", "topFocus", "topToT" })[i]
    b.detach = ({ "Pet", "Focus", "ToT" })[i]
end
-- The header is the cells' anchor in combat: a restricted snippet may only
-- anchor to a protected frame, and the overhead is not one (2026-11-02: the
-- cells were anchored to it, refused, and vanished). It sits on the
-- overhead's top centre (its foot's, standing: overheadEdge), where Layout
-- anchors them.
local unitRow = CreateFrame("Frame", nil, overhead, "SecureHandlerBaseTemplate")
unitRow:SetSize(1, 1)
unitRow:SetPoint(Turn("TOP"), overhead, Turn("TOP"))
unitRow:SetAttribute("cell", A.cell.unit)
unitRow:SetAttribute("gap", A.gap)
-- floor_<n1><n2>: the width the row's cells fill with n1 others and n2 pets
-- shown, trayX_<n1><n2> the bar's centre then (Layout's, the plates the
-- combat ones draw: 0 until then, a cell each)
unitRow:SetAttribute("top", A.cellTop)
unitRow:SetAttribute("trayBase", A.trayTop)
unitRow:SetAttribute("icons", 0)
unitRow:SetAttribute("unitDeck", A.deck.unit)
-- the cells on the rows, not detached (Layout keeps cell1.. and their
-- row1.. to this count)
unitRow:SetAttribute("cells", 3)
-- how the snippet places them: Rescale sets these by the edge
unitRow:SetAttribute("pt", Turn("TOPLEFT"))
unitRow:SetAttribute("rel", Turn("TOP"))
unitRow:SetAttribute("sgn", Up() and 1 or -1)
ns.overheadUnitRow = unitRow
-- Restricted code has no math library; everything is worked out before a
-- cell is touched, and each keeps its point until the new one is set.
local UNIT_ROW = [=[
    if not PlayerInCombat() then return end
    -- one row: the others in order, the pet at the right end
    local cells, pet, n1 = newtable(), nil, 0
    for i = 1, owner:GetAttribute("cells") do
        local c = owner:GetFrameRef("cell" .. i)
        if c and c:IsShown() then
            if owner:GetAttribute("row" .. i) == 2 then
                pet = c
            else
                n1 = n1 + 1
                cells[n1] = c
            end
        end
    end
    local n2 = 0
    if pet then
        n2 = 1
        cells[n1 + 1] = pet
    end
    local n, key = n1 + n2, n1 .. n2
    local deck = owner:GetAttribute("unitDeck")
    local pt, rel, sgn = owner:GetAttribute("pt"), owner:GetAttribute("rel"), owner:GetAttribute("sgn")
    -- the bar's tier: over the unit tier with a cell shown, else in its place;
    -- over the pet when it holds the pet's bar (trayX, Layout's for each count)
    local icons = owner:GetAttribute("icons")
    if icons > 0 then
        local y = owner:GetAttribute("trayBase")
        if n > 0 then y = y + deck end
        local tx = owner:GetAttribute("trayX_" .. key) or 0
        for i = 1, icons do
            local b = owner:GetFrameRef("icon" .. i)
            if b then b:SetPoint(pt, owner, rel, tx + owner:GetAttribute("iconX" .. i), sgn * y) end
        end
    end
    if n > 0 then
        -- floor: the unit tier drawn for these cells, less its sides, the cells filling it
        local gap, y = owner:GetAttribute("gap"), owner:GetAttribute("top")
        local cw, floor = owner:GetAttribute("cell"), owner:GetAttribute("floor_" .. key) or 0
        if floor > 0 then
            cw = (floor - (n - 1) * gap) / n
            cw = cw - cw % 1
        end
        if (n * cw + (n - 1) * gap) % 2 == 1 then cw = cw - 1 end
        local left = -(n * cw + (n - 1) * gap) / 2
        for i = 1, n do
            cells[i]:SetWidth(cw)
            cells[i]:SetPoint(pt, owner, rel, left + (i - 1) * (cw + gap), sgn * y)
        end
    end
]=]
-- The watch shows and hides a cell from inside its walk over every watched
-- frame, so the layout a cell asks for runs on the next frame, never inside
-- that walk (2026-11-03: run there, it disconnected the client). Asks within
-- one frame make one layout. A frame of its own: it updates while the
-- overhead, or the whole interface (Alt+Z), is hidden.
local soon = CreateFrame("Frame")
soon:Hide()
soon:SetScript("OnUpdate", function(self)
    self:Hide()
    UpdateOverhead()
end)
ns.overheadSoon = soon
local function LayoutSoon()
    if not laying then soon:Show() end
end
for i, b in ipairs(unitCells) do
    unitRow:SetFrameRef("cell" .. i, b)
    SecureHandlerWrapScript(b, "OnShow", unitRow, UNIT_ROW)
    SecureHandlerWrapScript(b, "OnHide", unitRow, UNIT_ROW)
    b:HookScript("OnShow", LayoutSoon)
    b:HookScript("OnHide", LayoutSoon)
end

-- A cell's cut corners take the plate's colour where they stand (its
-- near rows on the art, as the cell hangs; turned over at the foot); off
-- the overhead, on no plate, the cell is square
local function Corners(b)
    local K, up = ns.overheadCorner, Up()
    for _, t in ipairs(b.corners or {}) do
        local c = (t.top ~= up) and K.near or K.far
        t:SetVertexColor(c[1], c[2], c[3], 1)
        t:SetShown(not b.mounted)
    end
end

ns.overheadUnits = {
    pet = petUnit,
    focus = focusUnit,
    targettarget = totUnit,
}

-- A watched button is shown and hidden by its unit's existence, every frame:
-- a simulated (stubbed) unit does not exist, so the watch must let go of it,
-- and a switched-off frame must not come back with its unit.
--
-- The watch is registered or let go only when that CHANGES (2026-11-03: the
-- pet's return disconnected the client). Re-registering on every layout
-- rewrote the watch manager's list of frames, and a layout run from a cell's
-- OnShow ran inside the manager's walk over that very list.
local function SetWatched(b, on)
    if b.watching == on then return end
    b.watching = on
    if on then RegisterUnitWatch(b) else UnregisterUnitWatch(b) end
end
local function Watch(b, stub)
    b.stub = stub
    SetWatched(b, not stub)
end

local function Retire(b)
    b.stub = nil
    SetWatched(b, false)
    b:Hide()
end

-- ------------------------------------------------------------ the icon
-- (2026-11-27) The icon column: the docked glyph on the overhead, and off it
-- as Overhead > Detached > Icon says: "glyph", the same; "face", the
-- unit's portrait; "class", a player's class circle, anyone else's face.
-- Off the overhead the column is as tall as the key's inside, and square;
-- the bars move over for it. A simulated unit has no face: its class circle
-- (the pet's, none: its glyph).
local function Column(b, w)
    if b.column == w then return end
    b.column = w
    local e = A.cellEdge
    b.trough:SetPoint("TOPLEFT", e + w + 2, -1)
    b.window:SetPoint("TOPLEFT", e + w + 2, -1)
end

local function Circle(t, class)
    local coords = class and not ns.IsSecret(class) and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    if not coords then return false end
    t:SetTexture(ns.CLASS_CIRCLES)
    t:SetTexCoord(unpack(coords))
    return true
end

function Face(b)
    local mode = b.mounted and ns.db and ns.db.undockedIcon or "glyph"
    local unit, drawn = b.unit, false
    if mode == "face" or mode == "class" then
        local t = b.portrait
        if b.stub and not Exists(unit) then
            drawn = unit ~= "pet" and Circle(t, b.stub.class)
        elseif Exists(unit) then
            -- (a secret answer may not be tested: the face then)
            local player = UnitIsPlayer(unit)
            if mode == "class" and not ns.IsSecret(player) and player then
                drawn = Circle(t, select(2, UnitClass(unit)))
            end
            if not drawn and SetPortraitTexture then
                t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                drawn = pcall(SetPortraitTexture, t, unit) and true or false
            end
        end
    end
    local e = A.cellEdge
    local size = math.max(b.chipW, (b.cellH or 0) - 2 * e)
    b.portrait:SetSize(size, size)
    b.portrait:SetShown(drawn)
    b.chip:SetShown(not drawn)
    b.iconMode = drawn and mode or "glyph"      -- (the harness)
    Column(b, drawn and size or b.chipW)
end
ns.OverheadFace = Face

function UpdateUnitStatus(b)
    if not b then return end
    local stub = b.stub
    if stub then
        local health = stub.dead and 0 or stub.health or 100
        b.health:SetMinMaxValues(0, stub.maxHealth or 100)
        b.health:SetValue(health)
        local c = RAID_CLASS_COLORS[stub.class] or FACTION_BAR_COLORS[2]
        if c then b.health:SetStatusBarColor(Muted(c.r, c.g, c.b)) end
        ns.UpdatePrediction(b)
        b.name:SetText(ns.EditedName(b, stub.name or b.unit))
        if stub.dead then
            b.value:SetText(DEAD)
        else
            local max = stub.maxHealth or 100
            ns.HealthValue(b, health, max, math.floor(health / max * 100 + 0.5))
        end
        b.power:SetMinMaxValues(0, 100)
        b.power:SetValue(stub.power or 80)
        b.power:SetStatusBarColor(0.2, 0.5, 0.85)
        return
    end

    local unit = b.unit
    if not Exists(unit) then return end

    local max = UnitHealthMax(unit)
    local cur = UnitHealth(unit)
    if not ns.IsSecret(max) and max <= 0 then max = 1 end
    b.health:SetMinMaxValues(0, max)
    b.health:SetValue(cur)
    b.health:SetStatusBarColor(HealthColor(unit))
    ns.UpdatePrediction(b)

    b.name:SetText(ns.EditedName(b, ns.Or(UnitName(unit), unit)))
    if not UnitIsConnected(unit) then
        b.value:SetText(PLAYER_OFFLINE)
    elseif UnitIsDeadOrGhost(unit) then
        b.value:SetText(DEAD)
    else
        -- through the curve when health is secret (it read 100% in combat
        -- before, 2026-11-11): a secret percentage formats as any other; as
        -- the editor's format has it while the cell is off the overhead
        ns.HealthValue(b, cur, max, ns.HealthPercent(unit, cur, max))
    end

    local pMax = UnitPowerMax(unit)
    local pCur = UnitPower(unit)
    if not ns.IsSecret(pMax) and pMax <= 0 then pMax = 1 end
    b.power:SetMinMaxValues(0, pMax)
    b.power:SetValue(pCur)
    local c = PowerBarColor[UnitPowerType(unit)] or PowerBarColor.MANA
    b.power:SetStatusBarColor(Muted(c.r, c.g, c.b))
end

-- ------------------------------------------------------------ the command row
-- Blizzard's stance, pet and totem buttons, adopted as bare icons. Their
-- bars are parked, not killed (blizzard.lua): the bars' own events still
-- give the buttons their icons and show the ones that are in use.
local stanceButtons, petButtons = {}, {}
local totems = {}           -- the totem bar's adopted buttons, as a set

-- Each icon edged in gold, as the unit cells are (variant A, chosen
-- 2026-11-01 from art/console/render/overhead-frames.png): a 1px black edge
-- inside the button, around the icon, and a 1px gold one outside it, light
-- at the top and dark at the foot, as the art's gold gradient runs.
local GOLD_TOP, GOLD_FOOT = ns.gold.light, ns.Themed({ 0.659, 0.510, 0.227 })  -- #f0d488, #a8823a

local function Frame(btn)
    local gold = btn:CreateTexture(nil, "BACKGROUND", nil, -8)
    gold:SetPoint("TOPLEFT", -1, 1)
    gold:SetPoint("BOTTOMRIGHT", 1, -1)
    if gold.SetGradient and CreateColor then
        gold:SetColorTexture(1, 1, 1, 1)
        gold:SetGradient("VERTICAL", CreateColor(GOLD_FOOT[1], GOLD_FOOT[2], GOLD_FOOT[3], 1),
            CreateColor(GOLD_TOP[1], GOLD_TOP[2], GOLD_TOP[3], 1))
    else
        gold:SetColorTexture((GOLD_TOP[1] + GOLD_FOOT[1]) / 2, (GOLD_TOP[2] + GOLD_FOOT[2]) / 2,
            (GOLD_TOP[3] + GOLD_FOOT[3]) / 2, 1)
    end
    local black = btn:CreateTexture(nil, "BACKGROUND", nil, -7)
    black:SetAllPoints()
    black:SetColorTexture(0, 0, 0, 1)
    btn.medaluiFrame = gold
end

-- (2026-12-12) an icon w wide (A.icon tall): stretched across the pet's
-- partition, the picture cropped top and foot to keep its shape
local function Shape(btn, w)
    btn:SetSize(w, A.icon)
    local icon = btn.medaluiIcon
    if icon then
        local k = 0.42 * A.icon / w
        icon:SetTexCoord(0.08, 0.92, 0.5 - k, 0.5 + k)
    end
    btn.overheadW = w
end

local function Bare(btn)
    btn:SetSize(A.icon, A.icon)
    if ns.StyleButton then ns.StyleButton(btn) end
    Frame(btn)
    -- StyleButton's text is sized for the 36px action bar
    if btn.medaluiTimer then btn.medaluiTimer:SetFont(ns.font, 10, "OUTLINE") end
    if btn.medaluiHotkey then btn.medaluiHotkey:SetFont(ns.font, 8, "OUTLINE") end
    local count = btn.Count or _G[btn:GetName() .. "Count"]
    if count then count:SetFont(ns.font, 9, "OUTLINE") end
end

-- A pet ability that can autocast wears Blizzard's yellow corner brackets
-- (AutoCastOverlay.Corners, shown by PetActionBar for autoCastAllowed). They
-- are faded out; the rest of the overlay, the moving shine that says autocast
-- is ON, is left alone. Alpha, not Hide: Blizzard shows and hides the overlay
-- but never sets the corners' alpha, and a texture's alpha is free in combat.
-- Found by key, else by atlas; if neither is there, nothing is touched.
local function FadeAutoCastCorners(btn)
    local overlay = btn.AutoCastOverlay
    if not overlay then return end
    local corners = overlay.Corners
    if not corners and overlay.GetRegions then
        for _, r in ipairs({ overlay:GetRegions() }) do
            local atlas = r.GetAtlas and r:GetAtlas()
            if type(atlas) == "string" and atlas:find("Corners") then corners = r; break end
        end
    end
    if corners then corners:SetAlpha(0) end
end

local function Adopt(btn, list, keepParent)
    if not keepParent then btn:SetParent(overhead) end
    btn:SetFrameStrata(overhead:GetFrameStrata())
    btn:SetFrameLevel(LEVELS.buttons)
    Bare(btn)
    FadeAutoCastCorners(btn)
    -- a button Blizzard shows or hides changes the row: lay it out again
    btn:HookScript("OnShow", function() if not laying then UpdateOverhead() end end)
    btn:HookScript("OnHide", function() if not laying then UpdateOverhead() end end)
    table.insert(list, btn)
end

-- Forever's totem bar (MultiCastActionBarFrame, Wrath's): the summon spell,
-- the current page's action per element, the recall spell. Its pages move,
-- not their buttons, so a page Blizzard hides still takes its four with it.
-- Its flyouts (an element's totems, the summons) and the arrow that opens
-- them hang above a button on Blizzard's bar; the tray hangs from the
-- screen's top, so here they open below it instead.
local function Flip(tex)
    local ulx, uly, _, lly, urx = tex:GetTexCoord()
    if ulx then tex:SetTexCoord(ulx, urx, lly, uly) end
end

-- (2026-12-07, the user's) the calls' list (Call of the Elements, of the
-- Ancestors, of the Spirits): beside each, in a row to its right, the four
-- totems it puts down, its page's actions in the bar's order. Pictures
-- only: no mouse, nothing secure; kept here by the call's button, never as
-- a field on Blizzard's frame.
local callRows = setmetatable({}, { __mode = "k" })
local CALL_GAP = 2

local function PageTexture(page, k)
    local per = NUM_MULTI_CAST_BUTTONS_PER_PAGE or 4
    local btn = _G["MultiCastActionButton" .. ((page - 1) * per + k)]
    if not (btn and btn:IsShown()) then return nil, false end
    local tex = btn.action and GetActionTexture and GetActionTexture(btn.action)
    if not tex and btn.icon and btn.icon.GetTexture then tex = btn.icon:GetTexture() end
    return tex, true
end

local function CallRow(b, page)
    local row = callRows[b]
    if not row then
        row = CreateFrame("Frame", nil, b)
        row:EnableMouse(false)
        row.cells = {}
        callRows[b] = row
    end
    local size = b:GetHeight() or 24
    if size <= 0 then size = 24 end
    local per = NUM_MULTI_CAST_BUTTONS_PER_PAGE or 4
    local prev, n = nil, 0
    for k = 1, per do
        local cell = row.cells[k]
        if not cell then
            cell = CreateFrame("Frame", nil, row)
            cell.back = cell:CreateTexture(nil, "BACKGROUND")
            cell.back:SetAllPoints()
            cell.back:SetColorTexture(0, 0, 0, 0.75)
            cell.icon = cell:CreateTexture(nil, "ARTWORK")
            cell.icon:SetPoint("TOPLEFT", 1, -1)
            cell.icon:SetPoint("BOTTOMRIGHT", -1, 1)
            cell.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            row.cells[k] = cell
        end
        local tex, slot = PageTexture(page, k)
        if slot then
            cell:SetSize(size, size)
            cell:ClearAllPoints()
            if prev then cell:SetPoint("LEFT", prev, "RIGHT", CALL_GAP, 0) else cell:SetPoint("LEFT", row, "LEFT", 0, 0) end
            cell.icon:SetTexture(tex)
            cell.icon:SetShown(tex ~= nil)
            cell:Show()
            prev, n = cell, n + 1
        else
            cell:Hide()
        end
    end
    row:ClearAllPoints()
    row:SetPoint("LEFT", b, "RIGHT", CALL_GAP * 2, 0)
    row:SetSize(math.max(1, n * size + math.max(0, n - 1) * CALL_GAP), size)
    row:SetShown(n > 0)
end

local function CallRows(flyout)
    for b, row in pairs(callRows) do row:Hide() end
    if flyout.type ~= "page" then return end
    -- (2026-12-07, the user's) the call on the bar now has its totems there:
    -- no row of its own
    local bar = MultiCastActionBarFrame
    local current = bar and bar.currentPage
    for _, b in ipairs(flyout.buttons or {}) do
        if b:IsShown() and b.page and b.page ~= current then CallRow(b, b.page) end
    end
end

-- (2026-12-07, the user's) the calls' list leaves out the call on the bar
-- now, when it has another to show (the flyout's height is laid below,
-- from the buttons shown).
-- Blizzard's list shows every known call afresh each time it opens.
local function DropCurrentCall(flyout)
    if flyout.type ~= "page" then return end
    local bar = MultiCastActionBarFrame
    local current = bar and bar.currentPage
    local drop, others = nil, 0
    for _, b in ipairs(flyout.buttons or {}) do
        if b:IsShown() and b.page then
            if b.page == current then drop = b else others = others + 1 end
        end
    end
    if drop and others > 0 then drop:Hide() end
end

-- (2026-12-12) standing at the screen's foot, they open upward again, as
-- Blizzard's own: laid the same way, mirrored, their art left as drawn.
local function FlyoutDown(flyout)
    local parent = flyout.parent
    if not (flyout:IsShown() and totems[parent]) then return end
    DropCurrentCall(flyout)
    local up = Up()
    flyout:ClearAllPoints()
    if up then flyout:SetPoint("BOTTOM", parent, "TOP", 0, 0) else flyout:SetPoint("TOP", parent, "BOTTOM", 0, 0) end
    local prev, used = nil, 0
    for _, b in ipairs(flyout.buttons or {}) do
        if b:IsShown() then
            -- a spell's icon cut past its own square border, as the bar's are;
            -- the empty slot's art (spellId 0, a piece of the totem bar) left whole
            if b.icon and b.spellId and b.spellId ~= 0 then b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
            b:ClearAllPoints()
            if up then
                if prev then
                    b:SetPoint("BOTTOM", prev, "TOP", 0, 2)
                else
                    b:SetPoint("BOTTOM", flyout, "BOTTOM", 0, 4)
                end
            elseif prev then
                b:SetPoint("TOP", prev, "BOTTOM", 0, -2)
            else
                b:SetPoint("TOP", flyout, "TOP", 0, -4)
            end
            prev = b
            used = used + (used > 0 and 2 or 4) + (b:GetHeight() or 0)
        end
    end
    -- the cap and the close arrow at the foot now, both turned over
    local close = MultiCastFlyoutFrameCloseButton
    if close then
        close:ClearAllPoints()
        if up then
            close:SetPoint("TOP", flyout, "TOP", 0, 0)
        else
            close:SetPoint("BOTTOM", flyout, "BOTTOM", 0, 0)
            if close.normalTexture then Flip(close.normalTexture) end
        end
    end
    -- (2026-12-07) as tall as the buttons shown, Blizzard's spacing (4 above
    -- the first, 2 between, 2 and the close arrow below): a call left out
    -- leaves no gap
    if used > 0 then flyout:SetHeight(used + 2 + (close and close:GetHeight() or 0)) end
    if flyout.top and flyout.middle and up then
        flyout.top:ClearAllPoints()
        flyout.top:SetPoint("TOP", flyout, "TOP", 0, -10)
        flyout.middle:ClearAllPoints()
        flyout.middle:SetPoint("BOTTOM", flyout, "BOTTOM", 0, 0)
        flyout.middle:SetPoint("TOP", flyout.top, "BOTTOM", 0, 0)
    elseif flyout.top and flyout.middle then
        flyout.top:ClearAllPoints()
        flyout.top:SetPoint("BOTTOM", flyout, "BOTTOM", 0, 10)
        Flip(flyout.top)
        flyout.middle:ClearAllPoints()
        flyout.middle:SetPoint("TOP", flyout, "TOP", 0, 0)
        flyout.middle:SetPoint("BOTTOM", flyout.top, "TOP", 0, 0)
        Flip(flyout.middle)
    end
    CallRows(flyout)
end

local function ArrowDown(arrow, _, parent)
    if not (totems[parent] and arrow:IsShown()) then return end
    arrow:ClearAllPoints()
    if Up() then
        arrow:SetPoint("BOTTOM", parent, "TOP", 0, 0)
        return
    end
    arrow:SetPoint("TOP", parent, "BOTTOM", 0, 0)
    if arrow.normalTexture then Flip(arrow.normalTexture) end
end

local function AdoptTotems()
    local bar = MultiCastActionBarFrame
    if not bar then return end
    local perPage = NUM_MULTI_CAST_BUTTONS_PER_PAGE or 4
    for p = 1, NUM_MULTI_CAST_PAGES or 3 do
        local page = _G["MultiCastActionPage" .. p]
        if page then
            page:SetParent(overhead)
            page:SetFrameStrata(overhead:GetFrameStrata())
            for i = 1, perPage do
                local btn = _G["MultiCastActionButton" .. ((p - 1) * perPage + i)]
                if btn then
                    Adopt(btn, {}, true)
                    totems[btn] = true
                    -- the element's coloured ring: the gold edge says it here
                    if btn.overlayTex then btn.overlayTex:SetAlpha(0) end
                end
            end
        end
    end
    for _, btn in ipairs({ MultiCastSummonSpellButton, MultiCastRecallSpellButton }) do
        Adopt(btn, {})
        totems[btn] = true
        -- the totem bar's ring round a summon or recall (always drawn, never
        -- touched by Blizzard's code): the gold edge stands for it, as the
        -- elements' overlayTex
        local ring = _G[btn:GetName() .. "Highlight"]
        if ring then ring:SetAlpha(0) end
    end
    local flyout = MultiCastFlyoutFrame
    if flyout then
        flyout:SetParent(overhead)
        flyout:SetFrameStrata(overhead:GetFrameStrata())
        flyout:SetFrameLevel(LEVELS.buttons + 4)
    end
    if MultiCastFlyoutFrame_ToggleFlyout then hooksecurefunc("MultiCastFlyoutFrame_ToggleFlyout", FlyoutDown) end
    if MultiCastFlyoutFrameOpenButton_Show then
        hooksecurefunc("MultiCastFlyoutFrameOpenButton_Show", ArrowDown)
    end
    -- the recall's update anchors it beside the last slot on Blizzard's bar;
    -- a page change shows other buttons: either way the row is laid again
    if MultiCastRecallSpellButton_Update then
        hooksecurefunc("MultiCastRecallSpellButton_Update", function() if not laying then UpdateOverhead() end end)
    end
    if ChangeMultiCastActionPage then hooksecurefunc("ChangeMultiCastActionPage", UpdateOverhead) end
end

-- An element's colour, polled. Blizzard greys a totem it cannot cast now
-- (UpdateUsable: Ghost Wolf, dead, out of mana) and colours it back on
-- ACTION_USABLE_CHANGED, which a button hears only once registered in the
-- mixin's OnShow. The totem template's own OnShow replaces that one, so an
-- element that has hidden and shown again never hears it: it stayed grey
-- until a reload (2026-11-22). Polled here, as the bars' ticker does
-- (bars/buttons.lua), in Blizzard's colours.
local USABLE, NO_MANA, UNUSABLE = { 1, 1, 1 }, { 0.5, 0.5, 1 }, { 0.4, 0.4, 0.4 }
local function TintTotem(btn)
    local action, icon = btn.action, btn.medaluiIcon or btn.icon
    if not (action and icon and btn:IsVisible() and ns.HasAction(action)) then return end
    local usable, noMana = ns.IsUsableAction(action)
    local c = (ns.IsSecret(usable) or ns.IsSecret(noMana) or usable) and USABLE or noMana and NO_MANA or UNUSABLE
    icon:SetVertexColor(c[1], c[2], c[3])
end
local totemWatch = CreateFrame("Frame", nil, overhead)
ns.overheadTotemWatch = totemWatch
local totemElapsed = 0
totemWatch:SetScript("OnUpdate", function(_, dt)
    totemElapsed = totemElapsed + dt
    if totemElapsed < 0.2 then return end
    totemElapsed = 0
    for btn in pairs(totems) do pcall(TintTotem, btn) end
end)

-- The totem bar's row: the summon, the current page's elements, the recall,
-- as Blizzard's bar has them. None while the bar has no element (not a
-- shaman, or none learned yet).
local function TotemRow()
    local list, bar = {}, MultiCastActionBarFrame
    if not (bar and next(totems)) then return list end
    if not bar:IsShown() then
        -- Blizzard updates (and hides) the summon and recall only while its
        -- bar shows, so on a class with no totem bar they keep the shown
        -- state they were made with: hidden by their bar there, not here
        -- (2026-11-14: a warlock's two empty squares at the screen's corner)
        for _, btn in ipairs({ MultiCastSummonSpellButton, MultiCastRecallSpellButton }) do
            if btn and totems[btn] then btn:Hide() end
        end
        return list
    end
    if MultiCastSummonSpellButton:IsShown() then table.insert(list, MultiCastSummonSpellButton) end
    local perPage = NUM_MULTI_CAST_BUTTONS_PER_PAGE or 4
    local first = ((bar.currentPage or 1) - 1) * perPage
    for i = 1, perPage do
        local btn = _G["MultiCastActionButton" .. (first + i)]
        if btn and btn:IsShown() then table.insert(list, btn) end
    end
    if MultiCastRecallSpellButton:IsShown() then table.insert(list, MultiCastRecallSpellButton) end
    return list
end

local function AdoptCommandButtons()
    if ns.db and ns.db.overhead == false then return end
    if ns.db and ns.db.topStances ~= false then
        for i = 1, 10 do
            local btn = _G["StanceButton" .. i]
            if btn then Adopt(btn, stanceButtons) end
        end
    end
    if ns.db and ns.db.topPetBar ~= false then
        for i = 1, 10 do
            local btn = _G["PetActionButton" .. i]
            if btn then Adopt(btn, petButtons) end
        end
    end
    if ns.db and ns.db.topTotems ~= false then AdoptTotems() end
end

-- ------------------------------------------------------------ layout
-- The pet, focus and target of target each while the simulation panel's
-- Overhead tab has them (simulate.lua), hurt with it.
local OVERHEAD_STUBS = {
    pet = { name = Tr["Shadowfiend"], health = 75, maxHealth = 100, power = 80, class = "PRIEST" },
    focus = { name = Tr["Lady Sacrolash"], health = 60, maxHealth = 100, power = 100, class = "MAGE" },
    targettarget = { name = Tr["Main Tank"], health = 88, maxHealth = 100, power = 40, class = "WARRIOR" },
}

-- (2026-12-06) a tour's samples (options/tutorials.lua): a unit's stub
-- while it has none, simulating or not (ns.PreviewOverhead, below)
local samples = {}

-- Which cells show: a real unit, or a stub while simulating.
local function Present(b, key)
    if ns.db and ns.db[key] == false then
        Retire(b)
        return false
    end
    local sim = ns.db and ns.db.simParty
    local tour = samples[b.unit]
    local stub = (sim or tour) and OVERHEAD_STUBS[b.unit]
    if stub then
        if ns.sim.overhead[b.unit] or tour then ns.SimApply(stub, "overhead", 1, 1) else stub = nil end
    end
    if not Exists(b.unit) and stub then
        Watch(b, stub)
    else
        Watch(b, nil)
        if not Exists(b.unit) then
            b:Hide()
            return false
        end
    end
    UpdateUnitStatus(b)
    return true
end

-- Which command icons show, in order: stances in use, the pet bar's, the
-- totem bar's; a separator comes before each group but the first.
local function CommandRow(petAway)
    -- real buttons only, simulating or not: an invented stance or pet slot is
    -- an empty, invisible button that still takes its place in the row
    local row, breaks = {}, {}
    local function Group(list)
        if #list == 0 then return end
        if #row > 0 then breaks[#row + 1] = true end
        for _, btn in ipairs(list) do table.insert(row, btn) end
    end
    local stances, pets = {}, {}
    local forms = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
    for i, btn in ipairs(stanceButtons) do
        if i <= forms then table.insert(stances, btn) else btn:Hide() end
    end
    -- a button hidden here while there was no pet bar comes back with one
    -- (2026-11-11: a shaman possessing the Steam Tonk, its controls gone);
    -- one Blizzard hides (an empty slot) stays out
    local hasPetBar = PetHasActionBar and PetHasActionBar()
    for _, btn in ipairs(petButtons) do
        if hasPetBar and btn.medaluiAway then
            btn.medaluiAway = nil
            btn:Show()
        end
        if hasPetBar and btn:IsShown() then
            table.insert(pets, btn)
        else
            if not hasPetBar and btn:IsShown() then btn.medaluiAway = true end
            btn:Hide()
        end
    end
    Group(stances)
    if not petAway then Group(pets) end
    Group(TotemRow())
    return row, #stances, breaks, pets
end

-- The decks the last layout drew, by id (units, tray): their widths
-- (nil, not drawn).
local drawn = {}

-- (2026-12-12, the user's pick B) one unit tier and one bar tier. The pet's
-- cell is the row's right end. (2026-12-12, the user's) each cell is a
-- partition of the row, a divider between; the pet's bar stands on the pet's
-- partition, as wide as it, flush with the row's right end, and a bar too
-- long for it grows to the left, toward the screen's centre. Stances and
-- totems stand centred, the unit tier a ledge wider each side.
-- The left edge of the last of n cells' partition on a unit tier w wide:
-- the divider before it, or the tier's left end.
local function PetPartition(n, w)
    if n <= 1 then return -w / 2 end
    local cw = CellWidth("unit", n, w)
    local left = -(n * cw + (n - 1) * A.gap) / 2
    return left + (n - 1) * (cw + A.gap) - A.gap / 2
end
-- The unit tier's width, the bar's centre and its width for n1 others and
-- n2 (0/1) pets shown, the bar trayW wide at least (nil: none), over the
-- pet or not.
local function Fit(n1, n2, trayW, overPet)
    local n = n1 + n2
    local uw = n > 0 and DeckWidth("unit", n) or nil
    local tx, tw, fl, fr = 0, trayW, false, false
    if trayW and uw then
        if overPet and n2 > 0 then
            -- longer than the whole row: the row grows to it
            if trayW > uw then uw = trayW + trayW % 2 end
            local pl = PetPartition(n, uw)
            tw = math.max(trayW, uw / 2 - pl)
            fr = true
            -- (pick C) a tab whose shoulder would reach the row's cut
            -- corner takes the whole row, flush both ends
            if tw > uw - (A.shoulder + A.cut + 2) then tw, fl = uw, true end
            tx = uw / 2 - tw / 2
        else
            local need = trayW + 2 * A.ledge
            uw = math.max(uw, need + need % 2)
        end
    end
    return uw, tx, tw, fl, fr
end

-- The dividers between the cells of a unit tier w wide holding n, at the
-- gaps; hidden past n - 1. Plain textures on the plate, so they follow the
-- cells in combat too (CombatPlates).
local dividers = {}
local function Divider(i)
    local d = dividers[i]
    if d then return d end
    d = {}
    -- (2026-12-12, the divider pick B; was a hollow pill) a stud: a faceted
    -- gold lozenge, a hairline above and below fading out (gen_overhead.py)
    local P = ns.overheadDivider
    d.pill = plate:CreateTexture(nil, "OVERLAY", nil, 2)
    d.pill:SetTexture(MEDIA .. P.file)
    d.pill:SetTexCoord(0, P.w / P.tw, 0, P.h / P.th)
    d.pill:SetSize(P.w, P.h)
    dividers[i] = d
    return d
end
local function Dividers(n, w, y)
    local cw = n > 1 and CellWidth("unit", n, w) or 0
    local left = -(n * cw + (n - 1) * A.gap) / 2
    local h = A.deck.unit
    for i = 1, 2 do
        local d = Divider(i)
        if w and i < n then
            local x = left + i * (cw + A.gap) - A.gap / 2
            d.pill:ClearAllPoints()
            d.pill:SetPoint(Turn("TOP"), overhead, Turn("TOP"), x, Dy(y + ns.overheadDivider.inset))
            d.pill:Show()
            d.x = x
        else
            d.pill:Hide()
            d.x = nil
        end
    end
end
ns.overheadDividers = dividers

-- In combat: the plates only, for the cells the watch shows now. The cells
-- and icons are secure, and unitRow has placed them; the bar's tier follows
-- Fit, as unitRow moves its icons.
local trayNeed, overPetDrawn
local function CombatStack(n1, n2)
    local stack = {}
    local uw, tx, tw, fl, fr = Fit(n1, n2, trayNeed, overPetDrawn)
    if uw then table.insert(stack, { id = "units", kind = "unit", w = uw, cx = 0, n = n1 + n2 }) end
    if trayNeed then
        table.insert(stack, { id = "tray", kind = "tray", w = tw, cx = tx, fl = uw and fl, fr = uw and fr })
    end
    return stack
end

local function CombatPlates()
    if not overhead:IsShown() then return end
    local n1, n2 = 0, 0
    for _, b in ipairs(unitCells) do
        if b:IsShown() and not ns.OverheadOff(b) then
            if ROW[b] == 2 then n2 = 1 else n1 = n1 + 1 end
        end
    end
    local stack = CombatStack(n1, n2)
    local y = 0
    Dividers(0)
    for slot = 1, #decks do
        local d = stack[slot]
        if d then
            decks[slot]:Place(d.kind, y, d.w / 2, d.id, d.cx, d.fl, d.fr)
            if d.kind == "unit" then Dividers(d.n, d.w, y) end
            y = y + A.deck[d.kind]
        else
            decks[slot]:Clear()
        end
    end
    -- the tray may be in another slot now
    TintRow()
end

-- ------------------------------------------------------------ detached cells
-- A unit cell alt+dragged off the overhead stands on its own (mockup D3,
-- 2026-11-11: the bare key with a shadow), where it was left; alt+dragged
-- back onto the overhead's unit deck it rejoins the row in its place. The
-- pet takes its bar with it, docked under it on a strip of its own, held on
-- by two brackets. Kept per profile (detach<Unit>, detach<Unit>X/Y).
--
-- A detached cell hangs from a holder of its own on UIParent, not from the
-- overhead, which fades and hides when it is empty. The cells are secure:
-- they change hands only out of combat, and a drag is refused in combat. In
-- combat the unit watch still shows and hides each where it stands, and the
-- dock, a child of the pet's cell, goes with it. The row's combat snippet
-- (unitRow) walks only the cells still on it.
local DOCK_PAD, BRACKET = 4, 7
local holders = {}
local dragging              -- the cell being dragged, nil when none

-- Off the row: detached, or on its way off
function ns.OverheadOff(b)
    if not b.detach then return false end
    return dragging == b or (ns.db and ns.db["detach" .. b.detach]) and true or false
end

local function Alpha()
    local v = tonumber(ns.db and ns.db.overheadAlpha) or 1
    return math.max(0, math.min(1, v))
end

local function Holder(b)
    local h = holders[b]
    if h then return h end
    h = CreateFrame("Frame", "MedalUIDetached" .. b.detach, UIParent)
    h:SetFrameStrata(overhead:GetFrameStrata())
    h:SetMovable(true)
    h:SetClampedToScreen(true)
    h:Hide()
    ns.window.Mark(h, 1)        -- its tooltips beside it, towards the middle
    holders[b] = h
    return h
end

-- the shadow a detached key casts, outside its edge
for _, b in ipairs(unitCells) do
    b.shadow = b:CreateTexture(nil, "BACKGROUND", nil, -8)
    b.shadow:SetColorTexture(0, 0, 0, 0.5)
    b.shadow:SetPoint("TOPLEFT", -3, 3)
    b.shadow:SetPoint("BOTTOMRIGHT", 3, -3)
    b.shadow:Hide()
end

-- (2026-11-27) Off the overhead, a cell's buffs and debuffs (console/auras.lua,
-- Overhead > Detached > Buffs, Debuffs): over its top edge, the buffs from
-- its left corner rightward, the debuffs from its right corner leftward.
-- The editor's Undocked Overhead frame moves them from there. On the
-- overhead a cell shows none (their options answer no while it is docked).
local ROW_GAP = 2
local function LayRows(b)
    for _, set in ipairs({ { b.buffWidgets, "BOTTOMLEFT", "TOPLEFT", 1 },
        { b.mineWidgets, "BOTTOMRIGHT", "TOPRIGHT", -1 } }) do
        local row, point, rel, dir = unpack(set)
        for i, btn in ipairs(row or {}) do
            local step = (i - 1) * ((btn:GetWidth() or 15) + ROW_GAP)
            btn:ClearAllPoints()
            btn:SetPoint(point, b, rel, dir * step, ROW_GAP)
        end
    end
end
if ns.AttachAuras then
    for _, b in ipairs(unitCells) do
        ns.AttachAuras(b, "overhead")
        -- laid by side by no one: they hang where LayRows puts them
        if b.mineWidgets then b.mineWidgets.bySide = nil end
        LayRows(b)
    end
end
local function Auras(b)
    if ns.UpdateUnitAuras and b.buffWidgets then ns.UpdateUnitAuras(b) end
end

-- The pet's dock: a key under its cell, the bar's icons in its dark
-- channel, two gold brackets from the cell's foot. A child of the cell, so
-- the unit watch hides it with the pet, in combat too.
local dock = CreateFrame("Frame", nil, petUnit)
dock:SetPoint("TOP", petUnit, "BOTTOM", 0, -BRACKET)
dock:Hide()
do
    local shadow = dock:CreateTexture(nil, "BACKGROUND", nil, -8)
    shadow:SetColorTexture(0, 0, 0, 0.5)
    shadow:SetPoint("TOPLEFT", -3, 3)
    shadow:SetPoint("BOTTOMRIGHT", 3, -3)
    local e = A.cellEdge
    local edge = dock:CreateTexture(nil, "BACKGROUND", nil, 0)
    edge:SetAllPoints()
    edge:SetColorTexture(unpack(A.edge))
    local well = dock:CreateTexture(nil, "BACKGROUND", nil, 1)
    well:SetPoint("TOPLEFT", e, -e)
    well:SetPoint("BOTTOMRIGHT", -e, e)
    if well.SetGradient and CreateColor then
        well:SetColorTexture(1, 1, 1, 1)
        well:SetGradient("VERTICAL", CreateColor(KEY_FOOT[1], KEY_FOOT[2], KEY_FOOT[3], 1),
            CreateColor(KEY_TOP[1], KEY_TOP[2], KEY_TOP[3], 1))
    else
        well:SetColorTexture(KEY_TOP[1], KEY_TOP[2], KEY_TOP[3], 1)
    end
    local channel = dock:CreateTexture(nil, "BACKGROUND", nil, 2)
    channel:SetColorTexture(0.051, 0.043, 0.027, 0.65)
    channel:SetPoint("TOPLEFT", e, -e)
    channel:SetPoint("BOTTOMRIGHT", -e, e)
    dock.brackets = {}
    for i, side in ipairs({ "LEFT", "RIGHT" }) do
        local br = dock:CreateTexture(nil, "BACKGROUND", nil, 3)
        br:SetColorTexture(unpack(A.edge))
        br:SetSize(8, BRACKET + 2)
        br:SetPoint("BOTTOM" .. side, dock, "TOP" .. side, (i == 1 and 14 or -14), -1)
        local rivet = dock:CreateTexture(nil, "ARTWORK")
        rivet:SetColorTexture(GOLD_B[1], GOLD_B[2], GOLD_B[3], 1)
        rivet:SetSize(2, 2)
        rivet:SetPoint("CENTER", br)
        dock.brackets[i] = br
    end
end
ns.overheadDock = dock

-- A cell gone over to the editor's other frame (editor.lua: Overhead on the
-- overhead, Undocked Overhead on its holder): what the frame it left changed
-- goes (its texts' sizes and fonts, then their places as its own code lays
-- them), and the frame it joined lays them.
local function Relay(b)
    if ns.editor then ns.editor.Relaid(b, "name", "value", "buffs", "mine") end
    LayTexts(b)
    LayRows(b)
    Face(b)
    if ns.ApplyEdits then ns.ApplyEdits(b) end
    LayPower(b)
    UpdateUnitStatus(b)
end

-- A cell back on the overhead, and the pet's buttons back in the tray. Off
-- its holder, it is the overhead's frame again, its height the overhead's
-- (Layout sets its width).
local function Unmount(b)
    b.mounted = nil
    Corners(b)
    if b:GetParent() ~= overhead then
        b:SetParent(overhead)
        b:SetFrameLevel(LEVELS.cells)
        b:SetHeight(A.deck[b.kind] - A.cellTop - A.cellBottom)
        Relay(b)
    end
    LayCast(b)
    Face(b)
    Auras(b)
    b.shadow:Hide()
    Holder(b):Hide()
end

-- Where a holder stands: where it was left, else under the overhead's
-- centre, a row apart for each, in the holder's own units.
local function Place(b, h, w)
    local x, y = ns.db["detach" .. b.detach .. "X"], ns.db["detach" .. b.detach .. "Y"]
    if not (tonumber(x) and tonumber(y)) then
        local k = h:GetScale()
        local order = b.detachOrder - 1
        x = (UIParent:GetWidth() or 1024) / k / 2 - w / 2
        -- (100: a cell with its aura rows over it, its cast strip and the
        -- pet's dock under it, 2026-11-27; it was 60)
        y = (UIParent:GetHeight() or 768) / k - 160 - order * 100
    end
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
end

-- On its holder, a cell is the editor's Undocked Overhead frame: its size the
-- editor's (the pet's at least as wide as its dock, minw), its pieces as
-- the editor left them.
local function Mount(b, minw)
    local h = Holder(b)
    local w, ht = A.cell.unit, A.deck[b.kind] - A.cellTop - A.cellBottom
    if ns.CellSize then w, ht = ns.CellSize("undocked") end
    w = math.max(w, minw or 0)
    h:SetScale(overhead:GetScale())
    h:SetAlpha(Alpha())
    b.cellH = ht
    -- (its cast strip's room in it, so the strip is kept on the screen too)
    h:SetSize(w, ht + CastRoom({ mounted = true }))
    if dragging ~= b then Place(b, h, w) end
    if b:GetParent() ~= h then b:SetParent(h) end
    b:SetFrameLevel(h:GetFrameLevel() + 1)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", h, "TOPLEFT")
    b:SetSize(w, ht)
    local was = b.mounted
    b.mounted = true
    Corners(b)
    b.shadow:Show()
    h:Show()
    if not was then
        Relay(b)
    else
        if ns.ApplyEdits then ns.ApplyEdits(b) end
        Face(b)
        UpdateUnitStatus(b)
    end
    LayCast(b)
    Auras(b)
end

-- The pet's bar in the dock, centred under a cell at least as wide as it;
-- nil: the pet's buttons back to the overhead, for the tray.
local function Dock(pets)
    local n = pets and #pets or 0
    local docked = {}
    for i = 1, n do docked[pets[i]] = true end
    for _, btn in ipairs(petButtons) do
        if btn:GetParent() == dock and not docked[btn] then
            btn:SetParent(overhead)
            btn:SetFrameLevel(LEVELS.buttons)
        end
    end
    if n == 0 then
        dock:Hide()
        return A.cell.unit
    end
    local step = A.icon + A.iconGap
    local bw = n * step - A.iconGap
    dock:SetSize(bw + 2 * DOCK_PAD, A.icon + 2 * DOCK_PAD)
    for i, btn in ipairs(pets) do
        Shape(btn, A.icon)
        if btn:GetParent() ~= dock then btn:SetParent(dock) end
        btn:SetFrameLevel(dock:GetFrameLevel() + 2)
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", dock, "TOPLEFT", DOCK_PAD + (i - 1) * step, -DOCK_PAD)
        btn:Show()
    end
    dock:Show()
    return math.max(A.cell.unit, bw + 2 * DOCK_PAD)
end

-- The drop zone: the overhead's unit deck, or where one would hang; lit
-- while a dragged cell is over it.
local zone = CreateFrame("Frame", nil, UIParent)
zone:SetFrameStrata("HIGH")
zone:Hide()
do
    local fill = zone:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    fill:SetColorTexture(ns.gold.mid[1], ns.gold.mid[2], ns.gold.mid[3], 0.28)
    zone.edges = {}
    for i, pts in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
        { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local t = zone:CreateTexture(nil, "ARTWORK")
        t:SetColorTexture(GOLD_B[1], GOLD_B[2], GOLD_B[3], 1)
        t:SetPoint(pts[1])
        t:SetPoint(pts[2])
        if i <= 2 then t:SetHeight(2) else t:SetWidth(2) end
        zone.edges[i] = t
    end
end
ns.overheadZone = zone
local zoneAt = { w = 0, h = 0 }

local function OverZone()
    local x, y = GetCursorPosition()
    local s = zone:GetEffectiveScale()
    x, y = x / s, y / s
    local l, r, t, b = zone:GetLeft(), zone:GetRight(), zone:GetTop(), zone:GetBottom()
    if not (l and r and t and b) then return false end
    return x >= l - 12 and x <= r + 12 and y <= t + 12 and y >= b - 12
end

local function ShowZone()
    zone:SetScale(overhead:GetScale())
    zone:ClearAllPoints()
    zone:SetPoint(Turn("TOP"), overhead, Turn("TOP"))
    zone:SetSize(zoneAt.w, zoneAt.h)
    zone:Show()
end

-- what Layout tells it: the detached on their holders, the pet's dock, and
-- the drop zone over the unit decks: the top one's width and their height
-- as drawn (nil: none, one cell's deck)
function ns.OverheadDetached(pets, unitW, unitH)
    for _, b in ipairs(unitCells) do
        if b == dragging then
            -- under the pointer: left where it is until the drop; the pet's
            -- bar into the dock, which it carries
            if b == petUnit then Dock(pets) end
        elseif ns.OverheadOff(b) and ns.db[b.switch] ~= false then
            -- the pet at least as wide as the dock it carries
            local minw = 0
            if b == petUnit then
                Dock(pets)
                if dock:IsShown() then minw = dock:GetWidth() end
            end
            Mount(b, minw)
            -- the dock under the cast strip while it is on
            if b == petUnit then
                dock:ClearAllPoints()
                dock:SetPoint("TOP", petUnit, "BOTTOM", 0, -(BRACKET + CastRoom(petUnit)))
            end
        else
            if b == petUnit then Dock(nil) end
            Unmount(b)
        end
    end
    zoneAt.w = unitW or DeckWidth("unit", 1)
    zoneAt.h = unitH or A.deck.unit
end

-- The drag moves the cell itself, from wherever it hangs, and it changes
-- hands (onto its holder, or back onto the overhead) only once it is let go:
-- handed over under the pointer, the game stopped telling it the drag was
-- over, and it stuck to the pointer until a reload (2026-11-11). The drop is
-- the cell's OnDragStop, or else the button found let go by the watcher.
local watcher = CreateFrame("Frame")
watcher:Hide()
ns.overheadDragWatch = watcher

local function Drop(b)
    if dragging ~= b then return end
    b:StopMovingOrSizing()
    if b.SetUserPlaced then b:SetUserPlaced(false) end     -- not the game's to remember
    dragging = nil
    watcher:Hide()
    local back = OverZone()
    zone:Hide()
    local key = "detach" .. b.detach
    if not back then
        -- the cell's own units are its holder's: both the overhead's scale
        ns.db[key .. "X"], ns.db[key .. "Y"] = b:GetLeft(), b:GetTop()
    end
    if (ns.db[key] and true or false) == not back then
        UpdateOverhead()
    else
        ns.SetOption(key, not back)
    end
end

watcher:SetScript("OnUpdate", function()
    local b = dragging
    if not b then watcher:Hide() return end
    if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
        Drop(b)
        return
    end
    zone:SetAlpha(OverZone() and 1 or 0.35)
end)

local function Lift(b)
    if dragging or InCombatLockdown() or not IsAltKeyDown() then return end
    dragging = b
    b:StartMoving()
    -- the row closes up behind it (Layout leaves the dragged cell alone)
    UpdateOverhead()
    ShowZone()
    zone:SetAlpha(0.35)
    watcher:Show()
end

for _, b in ipairs(unitCells) do
    b:SetMovable(true)
    b:RegisterForDrag("LeftButton")
    -- an Alt release is the drop, not a click on the unit
    b:SetAttribute("alt-type1", "none")
    b:SetScript("OnDragStart", Lift)
    b:SetScript("OnDragStop", Drop)
end
-- a fight starting mid-drag: let go where it is, while that is still allowed
ns.On("PLAYER_REGEN_DISABLED", function() if dragging then Drop(dragging) end end)
ns.On("UI_SCALE_CHANGED", function() if UpdateOverhead then UpdateOverhead() end end)
ns.OnSetting("overheadAlpha", function()
    for _, h in pairs(holders) do h:SetAlpha(Alpha()) end
end)
for _, b in ipairs(unitCells) do
    ns.OnSetting("detach" .. b.detach, function() UpdateOverhead() end)
end
-- the editor's Undocked Overhead frame: its cell size sizes the holders
-- (editor.lua has already laid its pieces)
ns.OnSetting("editUndocked", function() UpdateOverhead() end)
-- (2026-11-27) the detached cells' icon, cast strip and aura rows
for _, key in ipairs({ "undockedIcon", "undockedCast", "undockedBuffs", "undockedDebuffs" }) do
    ns.OnSetting(key, function() UpdateOverhead() end)
end

-- A cell whose unit changed, in combat too (the layout waits for its end):
-- its icon, words and auras again. The target's target is told nothing
-- (no event names it): off the overhead, it is asked every TOT_POLL seconds.
local function Refresh(b)
    if not b.mounted then return end
    Face(b)
    UpdateUnitStatus(b)
    Auras(b)
end
ns.On("PLAYER_FOCUS_CHANGED", function() Refresh(focusUnit) end)
ns.On("UNIT_PET", function(_, u) if u == "player" then Refresh(petUnit) end end)
ns.On("PLAYER_TARGET_CHANGED", function() Refresh(totUnit) end)
ns.On("UNIT_TARGET", function(_, u) if u == "target" then Refresh(totUnit) end end)
for _, b in ipairs(unitCells) do
    -- shown again by its watch (a unit back): drawn again
    b:HookScript("OnShow", Refresh)
end
local TOT_POLL = 0.5
local totPoll = CreateFrame("Frame", nil, totUnit)     -- (ticks only while the cell is shown)
totPoll.since = 0
totPoll:SetScript("OnUpdate", function(self, dt)
    self.since = self.since + (dt or 0)
    if self.since < TOT_POLL then return end
    self.since = 0
    if totUnit.mounted and not totUnit.stub then
        UpdateUnitStatus(totUnit)
        Auras(totUnit)
    end
end)
ns.overheadToTPoll = totPoll

-- ------------------------------------------------------------ the bottom row's visibility
-- The command row (stances, the pet bar, the totems) and the tray deck it
-- sits in fade as an action bar does (bars/bar.lua), on Overhead > Visibility
-- > Bottom row; the decks above keep the overhead's opacity. Alpha only,
-- which is free in combat: faded, its keys still press and its icons still
-- click. Whole while binding keys, with a spell on the cursor, a totem's
-- choices open or the console's movers out. The pet bar docked under a
-- detached pet is off the row, and stays whole.
local rowArea = CreateFrame("Frame", nil, overhead)    -- the tray's rectangle, for the pointer
ns.overheadRowArea = rowArea
rowArea:Hide()
local rowAlpha = 1
local rowTouch                  -- out of the pointer's way at nothing (below)
local function TrayDeck()
    for _, d in ipairs(decks) do
        if d.shown and d.kind == "tray" then return d end
    end
end
function TintRow()
    local tray = TrayDeck()
    for _, d in ipairs(decks) do
        local a = d == tray and rowAlpha or 1
        d.left:SetAlpha(a); d.right:SetAlpha(a); d.mid:SetAlpha(a); d.channel:SetAlpha(a)
    end
    if tray then
        rowArea:ClearAllPoints()
        rowArea:SetPoint(Turn("TOPLEFT"), overhead, Turn("TOP"), (tray.cx or 0) - tray.half, Dy(tray.y))
        rowArea:SetSize(2 * tray.half, A.deck.tray)
        rowArea:Show()
    else
        rowArea:Hide()
    end
    local onRow = {}
    for _, btn in ipairs(ns.overheadRow or {}) do onRow[btn] = true end
    local function Tint(btn) btn:SetAlpha(onRow[btn] and rowAlpha or 1) end
    for _, btn in ipairs(stanceButtons) do Tint(btn) end
    for _, btn in ipairs(petButtons) do Tint(btn) end
    for btn in pairs(totems) do Tint(btn) end
    if rowTouch then
        rowTouch:Update()
        rowTouch:Refresh()     -- the row's buttons may have changed
    end
end

local function RowOver()
    if rowArea:IsShown() and rowArea:IsMouseOver() then return true end
    for _, btn in ipairs(ns.overheadRow or {}) do
        if btn:IsVisible() and btn:IsMouseOver() then return true end
    end
    return false
end

local rowCombat = InCombatLockdown()
function ns.OverheadRowWanted()
    local V = ns.VISIBILITY
    local mode = tonumber(ns.db.overheadRowVis) or V.ALWAYS
    if mode == V.ALWAYS or ns.keybinding or (GetCursorInfo and GetCursorInfo())
        or (ns.ConsoleMoversShown and ns.ConsoleMoversShown()) then
        return true
    end
    local flyout = MultiCastFlyoutFrame
    if flyout and flyout:IsShown() and totems[flyout.parent] then return true end
    if mode == V.COMBAT then return rowCombat end
    local over = RowOver()
    if mode == V.MOUSEOVER then return over end
    return rowCombat or over
end

local function RowNum(key, lo, hi)
    local v = tonumber(ns.db[key])
    if v == nil then v = tonumber(ns.OptionBase(key)) or lo end
    return math.max(lo, math.min(hi, v))
end
local function RowGoal()
    return ns.OverheadRowWanted() and 1 or RowNum("overheadRowFaded", 0, 1)
end
-- at nothing on In combat, out of the pointer's way (core.lua)
rowTouch = ns.Untouchable(function() return ns.overheadRow end, function()
    return (tonumber(ns.db.overheadRowVis) or ns.VISIBILITY.ALWAYS) == ns.VISIBILITY.COMBAT
        and rowAlpha == 0 and RowGoal() == 0
end)
ns.overheadRowTouch = rowTouch
rowTouch.name = "action-bar row"
local rowWatch = CreateFrame("Frame", nil, UIParent)
ns.overheadRowWatch = rowWatch
-- asleep while the row is always whole (a choice of Always snaps it there):
-- nothing to watch
local function Always() return (tonumber(ns.db.overheadRowVis) or ns.VISIBILITY.ALWAYS) == ns.VISIBILITY.ALWAYS end
rowWatch:SetScript("OnUpdate", function(_, dt)
    local goal = RowGoal()
    if rowAlpha == goal then return end
    local time = RowNum("overheadRowFadeTime", 0, 10)
    if time <= 0 then
        rowAlpha = goal
    else
        local step = dt / time
        rowAlpha = goal > rowAlpha and math.min(goal, rowAlpha + step) or math.max(goal, rowAlpha - step)
    end
    TintRow()
end)
ns.On("PLAYER_REGEN_DISABLED", function() rowCombat = true end)
ns.On("PLAYER_REGEN_ENABLED", function() rowCombat = false end)
-- a choice made shows at once, as it will be
for _, key in ipairs({ "overheadRowVis", "overheadRowFaded" }) do
    ns.OnSetting(key, function()
        rowAlpha = RowGoal()
        TintRow()
        rowWatch:SetShown(not Always())
    end)
end
ns.On("PLAYER_LOGIN", function() rowWatch:SetShown(not Always()) end)
function ns.OverheadRowAlpha() return rowAlpha end

local finishing = false     -- the pass after a fade out, that clears and hides
local function Layout()
    if ns.db and ns.db.overhead == false then
        overhead:Hide()
        return
    end
    laying = true

    -- (2026-12-12, the user's pick B) one row: focus and target of target,
    -- the pet at its right end
    local cells, pet, attached = {}, nil, 0
    for _, b in ipairs(unitCells) do
        Corners(b)
        local on = Present(b, b.switch)
        if not ns.OverheadOff(b) then
            if on then
                if ROW[b] == 2 then pet = b else table.insert(cells, b) end
            end
            if ns.db[b.switch] ~= false then
                attached = attached + 1
                unitRow:SetFrameRef("cell" .. attached, b)
                unitRow:SetAttribute("row" .. attached, ROW[b])
            end
        end
    end
    local n1 = #cells
    if pet then table.insert(cells, pet) end
    unitRow:SetAttribute("cells", attached)

    -- the bar: over the pet while it holds the pet's bar, else centred
    local petAway = ns.OverheadOff(petUnit) and ns.db.topPet ~= false
    local row, stances, breaks, pets = CommandRow(petAway)
    local rowW, sep = RowWidth(#row, breaks)
    local trayW = #row > 0 and rowW + 2 * A.side + 2 * A.margin or nil
    local overPet = not petAway and #pets > 0 and #row > 0
    local uw, tx, tw, fl, fr = Fit(n1, pet and 1 or 0, trayW, overPet)
    -- (2026-12-12) over the pet, a bar shorter than the pet's partition: its
    -- icons stretched across it (to A.iconWide), no dead space in the tab.
    -- Out of combat only; a cell coming or going in combat lays the bar by
    -- Fit as it is, until this runs again.
    local iw = A.icon
    if overPet and uw and tw > trayW then
        local seps = rowW - (#row * (A.icon + A.iconGap) - A.iconGap)
        local inner = tw - 2 * A.side - 2 * A.margin
        iw = math.min(A.icon * A.iconWide, (inner - (#row - 1) * A.iconGap - seps) / #row)
        iw = math.max(A.icon, iw - iw % 1)
        rowW = #row * iw + (#row - 1) * A.iconGap + seps
        trayW = rowW + 2 * A.side + 2 * A.margin
        uw, tx, tw, fl, fr = Fit(n1, pet and 1 or 0, trayW, overPet)
    end
    local stack = {}
    if uw then table.insert(stack, { id = "units", kind = "unit", cells = cells, w = uw, cx = 0 }) end
    if trayW then table.insert(stack, { id = "tray", kind = "tray", w = tw, cx = tx, fl = uw and fl, fr = uw and fr }) end
    -- the detached on their holders, the pet's bar in its dock; before an
    -- emptied overhead fades, so they do not fade with it
    ns.OverheadDetached(petAway and pets or nil, uw, uw and A.deck.unit or nil)

    -- emptied: the plate stays as it was while it fades out (console/fade.lua),
    -- then this runs again to clear it and hide
    local show = #stack > 0 or #row > 0
    local wasShown = overhead:IsShown()
    if not show and wasShown and not finishing and ns.OverheadFadeOut
        and ns.OverheadFadeOut(function()
            finishing = true
            UpdateOverhead()
            finishing = false
        end) then
        laying = false
        return
    end

    local y, widest = 0, 0
    drawn = {}
    Dividers(0)
    for slot = 1, #decks do
        local d = stack[slot]
        if d then
            decks[slot]:Place(d.kind, y, d.w / 2, d.id, d.cx, d.fl, d.fr)
            if d.kind == "tray" then
                -- the icons inside the tray, centred on it
                local x, step = -rowW / 2, iw + A.iconGap
                for i, btn in ipairs(row) do
                    if breaks[i] then x = x + sep end
                    Shape(btn, iw)
                    btn:ClearAllPoints()
                    btn:SetPoint(Turn("TOPLEFT"), overhead, Turn("TOP"), d.cx + x, Dy(y + A.trayTop))
                    btn:Show()
                    unitRow:SetFrameRef("icon" .. i, btn)
                    unitRow:SetAttribute("iconX" .. i, x)
                    x = x + step
                end
            else
                local n = #d.cells
                Dividers(n, d.w, y)
                local cw = CellWidth(d.kind, n, d.w)
                local left = -(n * cw + (n - 1) * A.gap) / 2
                for i, b in ipairs(d.cells) do
                    b:SetWidth(cw)
                    b:ClearAllPoints()
                    b:SetPoint(Turn("TOPLEFT"), overhead, Turn("TOP"), left + (i - 1) * (cw + A.gap), Dy(y + A.cellTop))
                    b:Show()
                end
            end
            y = y + A.deck[d.kind]
            widest = math.max(widest, d.w + 2 * math.abs(d.cx))
            drawn[d.id] = d.w
        else
            decks[slot]:Clear()
        end
    end
    trayNeed, overPetDrawn = drawn.tray and trayW, overPet
    unitRow:SetAttribute("icons", drawn.tray and #row or 0)
    -- the floor the row's cells fill in combat and the bar's centre, for
    -- every count of cells shown (unitRow): the plates CombatPlates draws
    for c1 = 0, 2 do
        for c2 = 0, 1 do
            local w, x = Fit(c1, c2, trayNeed, overPet)
            unitRow:SetAttribute("floor_" .. c1 .. c2, w and w - 2 * A.side - 2 * A.margin or 0)
            unitRow:SetAttribute("trayX_" .. c1 .. c2, x)
        end
    end

    ns.overheadRow, ns.overheadRowStances = row, stances

    overhead:SetSize(math.max(widest, 1), math.max(y, 1))
    overhead:SetShown(show)
    -- appearing fades in from nothing; a fade out cut short turns back
    if show and ns.OverheadFadeIn then
        if not wasShown then ns.OverheadSettle(false) end
        ns.OverheadFadeIn()
    end
    TintRow()
    laying = false
end

-- The cells and icons are secure buttons, so they are laid out out of combat
-- only; in combat a unit watch still shows and hides each cell where it stands.
--
-- A runaway guard (2026-11-03: the pet's return after landing, with the pet
-- frame and the pet bar both on, disconnected the client every time). A loop
-- that freezes the client within one frame is on the stack, so it shows as
-- the layout asked for again from inside itself; Layout's own shows and hides
-- never ask (laying), so one level is all a real change needs. Deeper asks
-- are dropped, and the first of the session is reported with its stack.
local pending = false
local depth, reported = 0, false
local MAX_DEPTH = 2
local function Runaway()
    if depth < MAX_DEPTH then return false end
    if not reported then
        reported = true
        local report = geterrorhandler and geterrorhandler() or print
        report("MedalUI: the overhead's layout asked for itself " .. MAX_DEPTH
            .. " deep and was stopped; please send this report.\n" .. (debugstack and debugstack(2) or ""))
    end
    return true
end
-- An error in the layout goes to the game's handler with its stack, and the
-- depth comes back down whatever happens.
local function Guarded(fn)
    depth = depth + 1
    local ok = xpcall(fn or Layout, geterrorhandler and geterrorhandler() or function(e) print("Lua error", e) end)
    depth = depth - 1
    if not ok then laying = false end
end
function UpdateOverhead()
    if Runaway() then return end
    if pending and not InCombatLockdown() then return end
    if InCombatLockdown() then
        Guarded(CombatPlates)
        if pending then return end
        pending = true
        ns.OutOfCombat(function()
            pending = false
            Guarded()
        end)
        return
    end
    Guarded()
end
ns.UpdateOverhead = UpdateOverhead

-- (2026-12-06) the tour's samples: each of units (pet, focus,
-- targettarget) that has no real one, shown as the simulation shows it;
-- on, whether any was put out. Not in combat.
function ns.PreviewOverhead(units, on)
    if InCombatLockdown() then return false end
    local any = false
    for _, u in ipairs(units) do
        if on then
            if not Exists(u) and OVERHEAD_STUBS[u] then samples[u], any = true, true end
        else
            samples[u] = nil
        end
    end
    UpdateOverhead()
    return any
end
ns.UpdateOverheadCell = UpdateUnitStatus    -- the editor redraws its words (editor.lua)

-- ------------------------------------------------------------ events
ns.On("PLAYER_LOGIN", AdoptCommandButtons)
-- its tooltips under it (window/shell.lua loads after this file); a totem
-- flyout's beside the button hovered, on the side its option says, since
-- under the overhead they would cover the flyout opening below it
ns.On("PLAYER_LOGIN", function()
    -- (2026-12-12) above it when it stands at the screen's foot
    ns.window.Mark(overhead, function() return Up() and "up" or "down" end)
    if MultiCastFlyoutFrame then
        -- (2026-12-07) the calls' list: its tooltips on the left always, its
        -- right is the calls' totems
        ns.window.Mark(MultiCastFlyoutFrame, function()
            if MultiCastFlyoutFrame.type == "page" then return 1 end
            return ns.db.overheadFlyoutTips == "left" and 1 or -1
        end)
    end
end)
ns.On("PLAYER_LOGIN", UpdateOverhead)
ns.On("PLAYER_ENTERING_WORLD", UpdateOverhead)
ns.On("GROUP_ROSTER_UPDATE", UpdateOverhead)
ns.On("UNIT_TARGET", function(_, u)
    if u == "target" or u == "player" then UpdateOverhead() end
end)
ns.On("PLAYER_TARGET_CHANGED", UpdateOverhead)
ns.On("PLAYER_FOCUS_CHANGED", UpdateOverhead)
ns.On("UNIT_PET", function(_, u)
    if u == "player" then UpdateOverhead() end
end)
ns.On("UPDATE_SHAPESHIFT_FORMS", UpdateOverhead)
ns.On("PET_BAR_UPDATE", UpdateOverhead)
ns.On("UPDATE_MULTI_CAST_ACTIONBAR", UpdateOverhead)

ns.OnSetting("overhead", UpdateOverhead)
-- the edge turned: placed again from it, and laid again (the art, its way up)
-- (2026-12-12) and the bottom consoles, which stand clear of it at the foot
-- (ns.OverheadRoom), placed again as its room changes
local function Clear()
    if ns.PlaceConsole then ns.PlaceConsole() end
    for id in pairs(ns.UNBOUND_AT or {}) do
        if ns.unboundHolders and ns.unboundHolders[id] then ns.PlaceUnbound(id) end
    end
    if ns.cooldownDisplay and ns.cooldownDisplay.Place then ns.cooldownDisplay.Place() end
end
ns.OnSetting("overheadEdge", function()
    Rescale()
    UpdateOverhead()
    Clear()
end)
for _, key in ipairs({ "overhead", "overheadScale", "overheadY" }) do ns.OnSetting(key, Clear) end
-- the overhead's art is loaded now: the console placed by its room
Clear()
ns.OnSetting("topPet", UpdateOverhead)
ns.OnSetting("topFocus", UpdateOverhead)
ns.OnSetting("topToT", UpdateOverhead)
ns.OnSetting("topPetBar", UpdateOverhead)
ns.OnSetting("topStances", UpdateOverhead)
ns.OnSetting("topTotems", UpdateOverhead)
ns.OnSetting("simParty", UpdateOverhead)
