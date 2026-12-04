-- The bags: one window for the backpack, the bags and the reagent bag, in
-- the console's ink and gold. Baganator is the reference, kept simple: no
-- other characters, no filters of one's own.
--
--   [the bags' slots]                              <- the drawer, from Bags
--   [Bags]  [search .......]  [Bags|Grid|Groups] [Sort] [x]
--   ------------------------------------------------------
--   each bag on rows of its own under its name, or one grid of every slot,
--   bag by bag (the reagent bag on its own rows), or the items in fixed
--   groups: New, Equipment, Consumables, Quest items, Trade goods, Other,
--   Junk, and one slot for the free ones
--   [money]                                       [Free 23 / 120] .:
--
-- The corner's dots resize it: dragging them sets how many slots go across,
-- and the height follows what is in the bags. Bags opens a drawer above the
-- window with the equipped bags' slots (Blizzard's own, as on its bag bar:
-- put a bag in, swap one, take one out).
--
-- The slots are Blizzard's own (ContainerFrameItemButtonTemplate), each in
-- a holder frame whose ID is its bag, as Blizzard's bags hold them: using,
-- moving, splitting, selling, tooltips and the new-item glow are the
-- client's, and a click is never ours.
--
-- Opening and closing are Blizzard's too. Its bag frames still open and
-- close (keybinds, the backpack, the bank, a vendor), but under a hidden
-- parent, so they are never seen: this window shows while any of them is
-- open. Nothing of Blizzard's is replaced, so nothing is tainted.
--
-- The search is the client's (C_Container.SetItemSearch): names, types and
-- the rest, and the template dims what does not match. Sort is the client's
-- (C_Container.SortBags).
--
-- Only on clients with Blizzard's combined bags (Forever and retail).
local _, ns = ...
local Tr = ns.L

local Container = C_Container
-- (2026-12-04, the user's pick "C2b" of /workspace/bags-C2b-iron-plates.png)
-- the window is Unbound bar 1's plate (inventory/iron.lua): its rim round
-- it, its pieces cut into it. (Round 4, their pick "D2" of
-- /workspace/bags-axis-sheet.png: "windows head turned into medalui's house
-- style... search bar and sort options replaces title") the head the
-- floating window's (window/shell.lua): its medallion over the corner, a
-- band across the top, the step under it; on the band the search and the
-- buttons. PAD inside the rim; the body HEAD down; the foot plate FOOT tall.
local SLOT, GAP, PAD = 37, 5, 16
local HEAD, FOOT = 52, 44               -- (the step's foot at 45: the medallion's base and 2)
-- the head's buttons (2026-12-04, the user's pick "B/D" of
-- /workspace/bags-buttons-sheet.png: "first three grouped, sort and close
-- separated"): KEY tall, the views CELL wide each on one iron bar, Sort and
-- the cross keys of their own, APART between
-- (2026-12-04, the user's pick A of /workspace/title-keys-sheet.png) seated:
-- smaller, each key in a recess cut in the band (I.Seat), RIGHT in from the rim
local MEDAL, KEY, CELL, APART, RIGHT = 46, 18, 24, 8, 11
local STEP_R = 166                      -- the right step, under the head's keys (8 in, 142 wide): past them, its slant
local GLYPH, CROSS = 16, 13             -- the buttons' glyphs (the cross's heavier art smaller)
local NUDGE = 3                         -- the medallion up and out over the corner (the shell's)
local I = ns.iron
local COLUMNS_MIN, COLUMNS_MAX = 8, 24
local GOLD = ns.gold.light
local GOLD_D = ns.gold.dark

-- The views, as the header's buttons show them.
local VIEWS = {
    { key = "bags", name = Tr["Bags"], icon = "view-bags",
        tip = Tr["Show each bag on rows of its own, under its name."] },
    { key = "grid", name = Tr["Grid"], icon = "view-grid", tip = Tr["Show every slot in one grid, bag by bag."] },
    { key = "groups", name = Tr["Groups"], icon = "view-groups",
        tip = Tr["Show the items in groups: new, equipment, consumables and the rest."] },
}

local window, body, search, money, free, drawer
local set                   -- the slots (inventory/slots.lua)
local head                  -- the header's buttons, one joined row
local dirty = true
local Remember              -- below: the window's place, saved
local blizzard = {}         -- Blizzard's bag frames: kept, never seen

-- --------------------------------------------------------------- the bags
local function ReagentBag()
    return Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag
end

-- The key ring, Forever's only: its keys shown while its button in the
-- drawer is pressed, for the session, as Blizzard's ring opens a bag of its own.
local keysShown = false
local function KeyRing()
    return KeyRingButton and KEYRING_CONTAINER or nil
end

-- The bags shown, in order: the backpack, the equipped bags, the reagent bag,
-- the key ring while its keys are shown (all: shown or not, for the slots made).
local function Bags(all)
    local out = {}
    for bag = 0, NUM_BAG_SLOTS or 4 do table.insert(out, bag) end
    local reagent = ReagentBag()
    if reagent and Container.GetContainerNumSlots(reagent) > 0 then table.insert(out, reagent) end
    local ring = KeyRing()
    if ring and (keysShown or all) and Container.GetContainerNumSlots(ring) > 0 then table.insert(out, ring) end
    return out
end

-- The key ring's slots shown as Blizzard's ring shows them: rows of four,
-- one more than the last key fills.
local function Size(bag)
    if bag == KeyRing() and GetKeyRingSize then return GetKeyRingSize() end
    return Container.GetContainerNumSlots(bag)
end

-- A bag's name, as its tooltip gives it.
local function BagName(bag)
    local name = Container.GetBagName and Container.GetBagName(bag)
    if name and name ~= "" then return name end
    if bag == KeyRing() then return KEYRING or Tr["Key ring"] end
    if bag == 0 then return Tr["Backpack"] end
    if bag == ReagentBag() then return Tr["Reagent bag"] end
    return format(Tr["Bag %d"], bag)
end

-- A bag's icon, for its mark on the axis (inventory/slots.lua): the
-- backpack's and the key ring's the game's art, the others the bag's own.
local function BagIcon(bag)
    if bag == 0 then return "Interface\\Buttons\\Button-Backpack-Up" end
    if bag == KeyRing() then return "Interface\\ContainerFrame\\KeyRing-Bag-Icon" end
    local ok, inv = pcall(Container.ContainerIDToInventoryID or function() end, bag)
    return ok and inv and GetInventoryItemTexture and GetInventoryItemTexture("player", inv) or nil
end

-- the money as gold, silver and copper (those above the first not left out)
local function Coins()
    local copper = GetMoney and GetMoney() or 0
    return math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
end

-- the free slots by kind: the bags', and the reagent bag's when there is one
local function Spare()
    local reagent, ring = ReagentBag(), KeyRing()
    local spare, total, rSpare, rTotal = 0, 0, 0, 0
    for _, bag in ipairs(Bags()) do
        local n, f = Container.GetContainerNumSlots(bag), Container.GetContainerNumFreeSlots(bag)
        if bag == reagent then
            rSpare, rTotal = f, n
        elseif bag ~= ring then
            spare, total = spare + f, total + n
        end
    end
    return spare, total, rSpare, rTotal
end

local function Free()
    local reagent, ring = ReagentBag(), KeyRing()
    local spare, total, rSpare, rTotal = 0, 0, 0, 0
    for _, bag in ipairs(Bags()) do
        local n, f = Container.GetContainerNumSlots(bag), Container.GetContainerNumFreeSlots(bag)
        if bag == reagent then
            rSpare, rTotal = f, n
        elseif bag ~= ring then         -- a key ring's room holds keys only
            spare, total = spare + f, total + n
        end
    end
    local text = string.format(Tr["Free %d / %d"], spare, total)
    if rTotal > 0 then text = text .. string.format(Tr["   Reagents %d / %d"], rSpare, rTotal) end
    return text
end

-- the view in use, marked in the head's row
local function Paint()
    for _, v in ipairs(VIEWS) do head:Set(v.key, { selected = ns.db.bagsView == v.key }) end
end

-- the foot plate: the coins in their recesses, a channel for each kind of
-- free slot, filled as far as they are used. (2026-12-04, polished: at 9
-- columns the copper ran under "Bags") laid to fit the plate: the kinds by
-- name when there is room (full), by name on a shorter channel (short), by
-- glyph on it (compact), and the copper left out when even that is too wide.
local FOOT_IN, FOOT_RIGHT, FOOT_GAP = 12, 26, 10        -- the coins' start, the bars' end (clear of the dots), between
local BAR_FULL, BAR_COMPACT = 58, 40
-- the steps, widest first: the bar's width, and the kind by glyph
local STEPS = { { mode = "full", bar = BAR_FULL }, { mode = "short", bar = BAR_COMPACT },
    { mode = "compact", bar = BAR_COMPACT, glyph = true } }
local function Bar(f, k, step)
    local w, compact = step.bar, step.glyph or false
    f.label:SetShown(not compact)
    f.glyph:SetShown(compact)
    f.label:SetText(k.name)
    f.glyph:SetTexture(ns.media .. "strips\\" .. k.glyph)
    f.bar:ClearAllPoints()
    f.bar:SetPoint("LEFT", compact and f.glyph or f.label, "RIGHT", compact and 4 or 6, 0)
    f.bar:SetWidth(w)
    for t, tick in ipairs(f.ticks) do
        tick:ClearAllPoints()
        tick:SetPoint("LEFT", f.bar, "LEFT", w * t / 10, 0)
    end
    f.recess.Fit()
    f.count:SetText(tostring(k.spare))
    f.bar:SetMinMaxValues(0, math.max(1, k.total))
    f.bar:SetValue(k.total - k.spare)
    local head = compact and 12 + 4 or f.label:GetStringWidth() + 6
    f:SetWidth(head + w + 6 + math.max(14, f.count:GetStringWidth()))
    return f:GetWidth()
end

local function Foot()
    local g, s, c = Coins()
    local amounts = { g, s, c }
    local widths, shown = {}, {}
    for i, v in ipairs(amounts) do
        local coin = money[i]
        shown[i] = v > 0 or i == 3 or (i == 2 and g > 0)
        coin.text:SetText(tostring(v))
        widths[i] = coin.text:GetStringWidth() + 26
    end
    local spare, total, rSpare, rTotal = Spare()
    local kinds = { { name = Tr["Bags"], glyph = "view-bags", spare = spare, total = total } }
    if rTotal > 0 then
        table.insert(kinds, { name = Tr["Reagents"], glyph = "profession", spare = rSpare, total = rTotal })
    end
    local room = (window:GetWidth() or 0) - 18                  -- the plate: in by 9 at each side
    local function CoinsWidth()
        local w = 0
        for i = 1, 3 do if shown[i] then w = w + widths[i] + 8 end end
        return w - 8
    end
    local function BarsWidth(step)
        local w = 0
        for i, k in ipairs(kinds) do w = w + Bar(free[i], k, step) + (i > 1 and 14 or 0) end
        return w
    end
    local function Fits(step) return FOOT_IN + CoinsWidth() + FOOT_GAP + BarsWidth(step) + FOOT_RIGHT <= room end
    local step, mode = STEPS[#STEPS], nil
    for _, st in ipairs(STEPS) do
        if Fits(st) then
            step, mode = st, st.mode
            break
        end
    end
    if not mode then
        mode = "compact"
        if g > 0 then
            mode = "no copper"
            shown[3] = false
        end
    end
    BarsWidth(step)
    money.mode = mode
    local x = FOOT_IN
    for i, coin in ipairs(money) do
        coin:SetShown(shown[i])
        if shown[i] then
            coin:SetWidth(widths[i])
            coin:ClearAllPoints()
            coin:SetPoint("LEFT", money.plate, "LEFT", x, 0)
            x = x + widths[i] + 8
        end
    end
    local right = -FOOT_RIGHT
    for i = #free, 1, -1 do
        local f = free[i]
        f:SetShown(kinds[i] ~= nil)
        if kinds[i] then
            f:ClearAllPoints()
            f:SetPoint("RIGHT", money.plate, "RIGHT", right, 0)
            right = right - f:GetWidth() - 14
        end
    end
    free.text = Free()
end

local function Refresh()
    if not window then return end
    dirty = false
    local width, height = set.Refresh()
    window:SetSize(width + PAD * 2, height + HEAD + FOOT + PAD)
    Foot()
    Paint()
end

-- --------------------------------------------------------------- the window
-- Where the window sits: where it was dragged, or over the side panel.
local function Anchor()
    window:ClearAllPoints()
    local at = ns.db.bagsPoint
    if at then
        -- { point, relativePoint, x, y }; one saved before the corner, { point,
        -- x, y }, reads as SetPoint(point, UIParent, x, y), which is the same place
        window:SetPoint(at[1], UIParent, at[2], at[3], at[4])
    elseif ns.side and ns.side.panel and ns.side.panel:IsShown() then
        -- closed to its tabs, over the row (the medallion's corner spans it to the edge)
        local over = ns.side.Closed() and ns.side.well or ns.side.panel
        window:SetPoint("BOTTOMRIGHT", over, "TOPRIGHT", 0, 36)
    else
        window:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -24, 260)
    end
end

-- Where it is now, kept for the next opening and the next session.
Remember = function()
    local point, _, relative, x, y = window:GetPoint()
    ns.db.bagsPoint = { point, relative, x, y }
end

-- The new items are seen once the bags close, as Blizzard's bags do it;
-- New lets go of the ones it held (slots.lua)
local function Seen()
    ns.NewItemsSeen()
    if not C_NewItems then return end
    for _, bag in ipairs(Bags()) do
        for slot = 1, Container.GetContainerNumSlots(bag) do
            if C_NewItems.IsNewItem(bag, slot) then C_NewItems.RemoveNewItem(bag, slot) end
        end
    end
end

-- ------------------------------------------------------------- the drawer
-- The equipped bags' slots, left to right as the bags are numbered, then
-- the reagent bag and the key ring. Blizzard's own buttons, off its bag bar
-- (which blizzard.lua kills), styled as the old strip drawer styled them.
local DRAWER_SLOT, DRAWER_PAD = 30, 6
local OVER = { pushed = { 0, 0, 0, 0.35 }, highlight = { 1, 1, 1, 0.15 },
    checked = ns.Themed({ 0.77, 0.65, 0.34, 0.35 }) }
local bagSlots = {}
local placing = false

local function StyleBagSlot(btn)
    local icon = ns.BagIcon(btn)
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if btn.SquareMask then icon:RemoveMaskTexture(btn.SquareMask) end
    local edge = btn:CreateTexture(nil, "BACKGROUND")
    edge:SetColorTexture(0, 0, 0)
    edge:SetAllPoints()
    btn.medalui = {
        pushed = btn:CreateTexture(), highlight = btn:CreateTexture(),
        checked = btn.SetCheckedTexture and btn:CreateTexture() or nil,
        restore = function(m)
            for key, c in pairs(OVER) do
                local t = m[key]
                if t then
                    t:ClearAllPoints()
                    t:SetAllPoints(icon)
                    t:SetColorTexture(unpack(c))
                    t:SetBlendMode("BLEND")
                    t:SetAlpha(1)
                end
            end
            local open = btn.SlotHighlightTexture       -- marks the bag whose window is open
            if open then
                open:ClearAllPoints()
                open:SetAllPoints(icon)
                open:SetColorTexture(unpack(OVER.checked))
            end
        end,
    }
    ns.WatchBagButton(btn)
end

-- The key ring keeps its own tall art, which Forever sizes for its own
-- 33x45 button: fitted to ours, and again whenever Blizzard re-sets it.
local function FitRing(ring)
    local function Fit()
        for _, t in ipairs({ ring:GetNormalTexture(), ring:GetPushedTexture(), ring:GetHighlightTexture() }) do
            if t then
                t:ClearAllPoints()
                t:SetAllPoints(ring)
            end
        end
    end
    Fit()
    if ring.UpdateTextures then hooksecurefunc(ring, "UpdateTextures", Fit) end
end

-- Pressed, the ring shows its keys in the window, on rows of their own, and
-- again hides them. Blizzard's click would open the ring's own bag (with the
-- combined bags, it closes ours); a key held on the cursor still goes in.
local function PressRing(ring)
    local lit = ring:CreateTexture(nil, "OVERLAY", nil, 7)
    lit:SetAllPoints()
    lit:SetColorTexture(unpack(OVER.checked))
    lit:Hide()
    ring.medaluiLit = lit
    ring:SetScript("OnClick", function()
        if CursorHasItem and CursorHasItem() then
            if PutKeyInKeyRing then PutKeyInKeyRing() end
            return
        end
        keysShown = not keysShown
        lit:SetShown(keysShown)
        dirty = true
        if GameTooltip:GetOwner() == ring then ring:GetScript("OnEnter")(ring) end
    end)
    ring:HookScript("OnEnter", function(self)
        if GameTooltip:GetOwner() ~= self then return end
        GameTooltip:AddLine(keysShown and Tr["Hide your keys."] or Tr["Show your keys in your bags."], 1, 1, 1, true)
        GameTooltip:Show()
    end)
end

local function PlaceBagSlots()
    placing = true
    local x = DRAWER_PAD
    for _, b in ipairs(bagSlots) do
        local w = b == KeyRingButton and DRAWER_SLOT / 2 or DRAWER_SLOT
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", drawer.inner, "TOPLEFT", x, -DRAWER_PAD)
        b:SetSize(w, DRAWER_SLOT)
        x = x + w + 4                 -- (the drawer's own gap, not the slots')
    end
    placing = false
    drawer.full = x - 4 + DRAWER_PAD
    drawer.inner:SetSize(drawer.full, DRAWER_SLOT + 2 * DRAWER_PAD)
end

-- It opens out of the window's top-left corner and grows to the right.
local GROW = 0.15           -- seconds

local function Drawer()
    drawer = CreateFrame("Frame", "MedalUIBagsDrawer", window)
    drawer:SetPoint("BOTTOMLEFT", window, "TOPLEFT", 0, 2)
    drawer:SetHeight(DRAWER_SLOT + 2 * DRAWER_PAD)
    drawer:SetClipsChildren(true)
    drawer:EnableMouse(true)
    drawer.inner = CreateFrame("Frame", nil, drawer)
    drawer.inner:SetPoint("TOPLEFT")
    local edge = drawer:CreateTexture(nil, "BACKGROUND", nil, 1)
    edge:SetAllPoints()
    edge:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
    local bg = drawer:CreateTexture(nil, "BACKGROUND", nil, 2)
    bg:SetPoint("TOPLEFT", 1, -1)
    bg:SetPoint("BOTTOMRIGHT", -1, 1)
    bg:SetColorTexture(ns.colors.ink[1], ns.colors.ink[2], ns.colors.ink[3], 0.94)
    for _, name in ipairs({ "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot",
        "CharacterReagentBag0Slot", "KeyRingButton" }) do
        local b = _G[name]
        if b then
            b:SetParent(drawer.inner)
            b:SetFrameLevel(drawer:GetFrameLevel() + 2)
            if b == KeyRingButton then
                FitRing(b)
                PressRing(b)
            else
                StyleBagSlot(b)
            end
            -- Blizzard's collapsed bag bar would hide them
            if b.SetBarExpanded then hooksecurefunc(b, "SetBarExpanded", b.Show) end
            b:Show()
            table.insert(bagSlots, b)
        end
    end
    PlaceBagSlots()
    for _, b in ipairs(bagSlots) do
        hooksecurefunc(b, "SetPoint", function()
            if not placing then PlaceBagSlots() end
        end)
    end
    drawer:SetScript("OnShow", function(self)
        self.t = 0
        self:SetWidth(1)
    end)
    drawer:SetScript("OnUpdate", function(self, elapsed)
        if self.t >= GROW then return end
        self.t = math.min(GROW, self.t + elapsed)
        self:SetWidth(math.max(1, self.full * self.t / GROW))
    end)
    drawer:Hide()
end

-- The title: the bags' medallion (2026-12-04, the user's: "the bags text in
-- the upper-left should be replaced with a medallion"), which opens and
-- closes the drawer.
-- the medallion's glow behind its glyph: inside the face (MEDAL - 4), its
-- light at the middle, fading out before the ring
local GLOW_SIZE, GLOW_ALPHA = MEDAL - 8, 0.45

local function Title()
    local b = CreateFrame("Button", nil, window)
    b:SetPoint("CENTER", window, "TOPLEFT", MEDAL / 2 - NUDGE, -(MEDAL / 2 - NUDGE))
    b:SetSize(MEDAL, MEDAL)
    b:SetFrameLevel(window:GetFrameLevel() + 10)
    b.medal = I.Medallion(b, MEDAL, "view-bags")
    b.medal.Place("CENTER", b, "CENTER")
    -- (2026-12-04, the user's: "a soft glow on mouseover", for the glyph
    -- inside, not the ring) a soft gold light behind the glyph, on the
    -- face, fading to nothing inside the ring: in as the pointer comes, out
    -- as it goes
    local glow = b:CreateTexture(nil, "ARTWORK", nil, 0)        -- under the glyph (ARTWORK 1)
    glow:SetTexture(ns.media .. "character\\glow")
    glow:SetBlendMode("ADD")
    glow:SetSize(GLOW_SIZE, GLOW_SIZE)
    glow:SetPoint("CENTER", b.medal.glyph)
    glow:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
    glow:SetAlpha(0)
    b.glow, b.glowFader = glow, ns.Fader(glow)
    b:SetScript("OnClick", function()
        if not drawer then Drawer() end
        drawer:SetShown(not drawer:IsShown())
    end)
    b:SetScript("OnEnter", function(self)
        self.medal.glyph:SetVertexColor(1, 1, 1, 1)
        self.glowFader:Go(GLOW_ALPHA, 0.15)
        ns.Tip(self, ns.window.OutsideTop, { title = drawer and drawer:IsShown() and Tr["Hide your bags' slots."]
            or Tr["Show your bags' slots: put a bag in, swap one or take one out."], color = ns.colors.white,
                wrap = true })
    end)
    b:SetScript("OnLeave", function(self)
        self.medal.glyph:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
        self.glowFader:Go(0, 0.25)
        GameTooltip:Hide()
    end)
    window.title = b
    return b
end

-- The right step's ledge, under the head's keys: the Characters shortcut,
-- its word cut into it, bold, lit as the pointer comes; a click opens the
-- alts window on its Characters tab, the playing character shown.
-- (2026-12-04, the user's: no glyph, the word larger and bold) the house's
-- faces have no bold: the word twice, the second a unit along and with no
-- shadow, its strokes thickened
local CHARS_SIZE = 13
local function Characters(open)
    local rim = 13 / I.UA                       -- the rim's inner edge (iron.lua's RIM)
    local b = CreateFrame("Button", nil, window)
    b:SetPoint("TOPRIGHT", -rim, -(I.HEAD_H - 1))
    b:SetSize(STEP_R - rim - 14, I.STEP)        -- the ledge's flat run, short of its slant
    b.label = I.Engrave(ns.Text(b, CHARS_SIZE))
    b.label:SetText(Tr["Characters"])
    b.label:SetPoint("CENTER", -0.5, 0)
    b.bold = ns.Text(b, CHARS_SIZE)
    b.bold:SetText(Tr["Characters"])
    b.bold:SetShadowOffset(0, 0)
    b.bold:SetShadowColor(0, 0, 0, 0)
    b.bold:SetPoint("CENTER", 0.5, 0)
    -- the pointer over it: a faint light on the ledge
    b.lit = b:CreateTexture(nil, "HIGHLIGHT")
    b.lit:SetPoint("TOPLEFT", 0, -1)
    b.lit:SetPoint("BOTTOMRIGHT", 0, 2)
    b.lit:SetColorTexture(1, 1, 1, 0.05)
    b.lit:SetBlendMode("ADD")
    local CUT = { 0.8, 0.77, 0.67 }             -- engraved, as the groups' counts
    local function Tint(on)
        local c = on and GOLD or CUT
        b.label:SetTextColor(c[1], c[2], c[3])
        b.bold:SetTextColor(c[1], c[2], c[3])
    end
    Tint(false)
    b:SetScript("OnClick", function() open() end)
    b:SetScript("OnEnter", function(self)
        Tint(true)
        ns.Tip(self, ns.window.OutsideTop, { title = Tr["Characters"], color = GOLD,
            { "body", Tr["Every character: its professions, items and notes."] } })
    end)
    b:SetScript("OnLeave", function()
        Tint(false)
        GameTooltip:Hide()
    end)
    window.characters = b
    return b
end

-- ---------------------------------------------------------- the corner
-- Six dots in a stair, the corner's mark: dragging them sets the columns.
local function Columns(width)
    local n = math.floor((width - 2 * PAD - (set and set.Axis() or 0) + GAP) / (SLOT + GAP) + 0.5)
    return math.max(COLUMNS_MIN, math.min(COLUMNS_MAX, n))
end

local function Grip()
    local g = CreateFrame("Button", "MedalUIBagsGrip", window)
    g:SetSize(12, 12)
    -- (2026-12-04, polished) on the foot plate's end, not over the rim's corner
    g:SetPoint("BOTTOMRIGHT", window.money.plate, "BOTTOMRIGHT", -8, 7)
    g:SetFrameLevel(window.money.plate:GetFrameLevel() + 2)
    g.dots = {}
    for row = 0, 2 do
        for col = 0, 2 - row do         -- three dots on the bottom, one at the top
            local d = g:CreateTexture(nil, "OVERLAY")
            d:SetSize(2, 2)
            d:SetPoint("BOTTOMRIGHT", -col * 4, row * 4)
            d:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
            table.insert(g.dots, d)
        end
    end
    local function Tint(c)
        for _, d in ipairs(g.dots) do d:SetColorTexture(c[1], c[2], c[3], 1) end
    end
    g:SetScript("OnEnter", function() Tint(GOLD) end)
    g:SetScript("OnLeave", function(self) if not self.held then Tint(GOLD_D) end end)
    -- held: the window pinned by its top-left, the columns following the pointer
    g:SetScript("OnMouseDown", function(self)
        local left, top = window:GetLeft(), window:GetTop()
        window:ClearAllPoints()
        window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
        self.held = true
    end)
    g:SetScript("OnMouseUp", function(self)
        self.held = false
        Remember()
        if not self:IsMouseOver() then Tint(GOLD_D) end
    end)
    g:SetScript("OnUpdate", function(self)
        if not self.held then return end
        local x = GetCursorPosition() / window:GetEffectiveScale()
        local n = Columns(x - window:GetLeft())
        if n ~= ns.db.bagsColumns then ns.SetOption("bagsColumns", n) end
    end)
    window.grip = g
end

local function Build()
    window = CreateFrame("Frame", "MedalUIBags", UIParent)
    ns.window.Mark(window, 1)                    -- its tooltips beside it
    window:SetFrameStrata("MEDIUM")
    window:SetToplevel(true)
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        Remember()
    end)
    window:Hide()
    window.plate = I.Box(window)
    -- (2026-12-04, the user's) a step at the right too, under the head's
    -- keys, its ledge the Characters shortcut (the alts window's roster:
    -- professions/alts.lua), where there is one
    local roster = ns.professions and ns.professions.OpenRoster
    window.band = I.Head(window, roster and STEP_R)
    if roster then Characters(roster) end

    local title = Title()
    window.rule = window.band.hair

    -- the head's buttons on the band: the views, Sort, and (apart) the
    -- cross, each a glyph (art/strips), its name and what it does in its
    -- tooltip; the view in use gold, a gold line under it
    local items = {}
    for _, v in ipairs(VIEWS) do
        table.insert(items, { key = v.key, label = v.name, icon = v.icon, group = "views",
            click = function() ns.SetOption("bagsView", v.key) end, tip = function() return v.tip end })
    end
    table.insert(items, { key = "sort", label = Tr["Sort"], icon = "sort", group = "sort",
        click = function() if Container.SortBags then Container.SortBags() end end,
        tip = function() return Tr["Sort the bags, as the game sorts them."] end })
    table.insert(items, { key = "close", label = Tr["Close"], icon = "close", group = "close",
        click = function() CloseAllBags() end })
    local views = #VIEWS
    head = CreateFrame("Frame", nil, window)
    head:SetSize(views * CELL + 2 * (APART + CELL), KEY)
    head:SetPoint("TOPRIGHT", -RIGHT, -(I.HEAD_MID - KEY / 2))
    head.byKey, head.buttons = {}, {}
    -- the views' bar: one iron key across them, an engraved groove between two
    head.bar = CreateFrame("Frame", nil, head)
    head.bar:SetSize(views * CELL, KEY)
    head.bar:SetPoint("LEFT")
    head.bar.seat = I.Seat(head.bar, head.bar)
    head.bar.key = I.Key(head.bar, head.bar)
    for i = 1, views - 1 do
        for j, c in ipairs({ { 0.03, 0.03, 0.03, 0.9 }, { 1, 0.95, 0.85, 0.12 } }) do
            local t = head.bar:CreateTexture(nil, "ARTWORK")
            t:SetSize(1, KEY - 6)
            t:SetPoint("LEFT", i * CELL - 1 + j, 0)
            t:SetColorTexture(c[1], c[2], c[3], c[4])
        end
    end
    local DIM = { 0.67, 0.65, 0.59 }
    for i, it in ipairs(items) do
        local inBar = i <= views
        local b = CreateFrame("Button", nil, head)
        b:SetSize(CELL, KEY)
        b:SetPoint("LEFT", inBar and (i - 1) * CELL or views * CELL + (i - views) * APART + (i - views - 1) * CELL, 0)
        b.data = it
        local size = it.key == "close" and CROSS or GLYPH
        local file = ns.media .. "strips\\" .. it.icon
        if inBar then
            -- a view: pressed into the bar while in use (dark, shaded at
            -- its top, a gold line along its floor); faintly lit under the pointer
            local l, rr = i == 1 and 1.5 or 0.5, i == views and 1.5 or 0.5
            b.pressed = b:CreateTexture(nil, "BACKGROUND")
            b.pressed:SetPoint("TOPLEFT", l, -1)
            b.pressed:SetPoint("BOTTOMRIGHT", -rr, 1)
            b.pressed:SetColorTexture(0.063, 0.059, 0.051, 1)
            b.pressed:Hide()
            b.pressedTop = b:CreateTexture(nil, "BACKGROUND", nil, 1)
            b.pressedTop:SetPoint("TOPLEFT", b.pressed)
            b.pressedTop:SetPoint("TOPRIGHT", b.pressed)
            b.pressedTop:SetHeight(1)
            b.pressedTop:SetColorTexture(0, 0, 0, 0.7)
            b.pressedTop:Hide()
            local hl = b:CreateTexture(nil, "HIGHLIGHT")
            hl:SetPoint("TOPLEFT", l, -1)
            hl:SetPoint("BOTTOMRIGHT", -rr, 1)
            hl:SetColorTexture(1, 0.94, 0.82, 0.07)
        else
            -- Sort and the cross: keys of their own, lit under the pointer
            b.seat = I.Seat(b, b)
            b.key = I.Key(b, b, "BACKGROUND")
            local hl = I.Key(b, b, "HIGHLIGHT")
            hl.SetBlendMode("ADD")
            hl.SetAlpha(0.22)
        end
        b.shade = b:CreateTexture(nil, "ARTWORK", nil, 0)
        b.shade:SetTexture(file)
        b.shade:SetSize(size, size)
        b.shade:SetVertexColor(0, 0, 0, 0.75)
        b.glyph = b:CreateTexture(nil, "ARTWORK", nil, 1)
        b.glyph:SetSize(size, size)
        b.glyph:SetTexture(file)
        b.lit = b:CreateTexture(nil, "OVERLAY")
        b.lit:SetSize(14, 1)
        b.lit:SetPoint("BOTTOM", 0, 2)
        b.lit:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
        b.lit:Hide()
        b.mark, b.icon = b.lit, b.glyph          -- (as the joined rows name them)
        -- its word, for its tooltip (and the harness)
        b.label = b:CreateFontString(nil, "OVERLAY")
        b.label:SetFontObject(GameFontNormalSmall)
        b.label:SetText(it.label)
        b.label:Hide()
        local function Tint(self)
            local c = (self.selected or self:IsMouseOver()) and GOLD or DIM
            self.glyph:SetVertexColor(c[1], c[2], c[3], 1)
            self.label:SetTextColor(c[1], c[2], c[3])
            -- pressed in, the glyph sits a little lower
            local y = self.selected and 0 or 0.5
            self.glyph:ClearAllPoints()
            self.glyph:SetPoint("CENTER", 0, y)
            self.shade:ClearAllPoints()
            self.shade:SetPoint("CENTER", 0, y - 1)
        end
        b.Tint = Tint
        b:SetScript("OnClick", function() it.click() end)
        b:SetScript("OnEnter", function(self)
            Tint(self)
            ns.Tip(self, ns.window.OutsideTop, { title = it.label, it.tip and { "body", it.tip() } or nil })
        end)
        b:SetScript("OnLeave", function(self)
            Tint(self)
            GameTooltip:Hide()
        end)
        Tint(b)
        head.byKey[it.key] = b
        head.buttons[i] = b
    end
    function head:Set(key, state)
        local b = self.byKey[key]
        if not b then return end
        b.selected = state.selected and true or false
        b.lit:SetShown(b.selected)
        if b.pressed then
            b.pressed:SetShown(b.selected)
            b.pressedTop:SetShown(b.selected)
        end
        b.Tint(b)
    end
    window.head = head

    -- the search in a recess of its own; the template's frame put away.
    -- (2026-12-04, the user's: "search bar could be improved") centred on
    -- the band as it shows (the rim over its top), its recess let the iron
    -- through a little, the glass a dim gold; held, the glass gold and a
    -- gold line along the recess's floor
    local SEARCH_H = 18
    search = CreateFrame("EditBox", "MedalUIBagsSearch", window, "SearchBoxTemplate")
    search:SetHeight(SEARCH_H)
    search:SetPoint("TOPLEFT", window, "TOPLEFT", MEDAL - NUDGE + 13, -(I.HEAD_MID - SEARCH_H / 2))
    search:SetPoint("RIGHT", head, "LEFT", -10, 0)
    search:SetAutoFocus(false)
    for _, key in ipairs({ "Left", "Middle", "Right" }) do
        if search[key] then search[key]:SetAlpha(0) end
    end
    search.recess = I.Recess(search, search, 22, nil, nil, { 6, 3 }, 2)
    search.recess.SetAlpha(0.85)
    search.focus = search:CreateTexture(nil, "ARTWORK")
    search.focus:SetHeight(1)
    search.focus:SetPoint("BOTTOMLEFT", search.recess.left, "BOTTOMLEFT", 4, 3)
    search.focus:SetPoint("BOTTOMRIGHT", search.recess.right, "BOTTOMRIGHT", -4, 3)
    search.focus:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.7)
    search.focus:Hide()
    local GLASS = { 0.72, 0.62, 0.42 }
    local function Glass(c)
        if search.searchIcon then search.searchIcon:SetVertexColor(c[1], c[2], c[3]) end
    end
    Glass(GLASS)
    if search.Instructions then search.Instructions:SetTextColor(unpack(ns.colors.dim)) end
    if search.clearButton and search.clearButton.texture then
        search.clearButton.texture:SetVertexColor(GLASS[1], GLASS[2], GLASS[3])
    end
    search:HookScript("OnEditFocusGained", function()
        search.focus:Show()
        Glass(GOLD)
    end)
    search:HookScript("OnEditFocusLost", function()
        search.focus:Hide()
        Glass(GLASS)
    end)
    search:HookScript("OnTextChanged", function(self)
        if Container.SetItemSearch then Container.SetItemSearch(self:GetText()) end
    end)

    body = CreateFrame("Frame", nil, window)
    body:SetPoint("TOPLEFT", PAD, -HEAD)
    set = ns.Slots{ prefix = "MedalUIBags", body = body, Bags = Bags, Name = BagName, Size = Size, Icon = BagIcon,
        All = function() return Bags(true) end,
        Columns = function() return ns.db.bagsColumns end, View = function() return ns.db.bagsView end,
        Apart = function(bag)
            if bag == KeyRing() then return "keys" end
            return bag == ReagentBag()
        end }

    -- the foot plate (the Zone tab's): the coins, each in its recess; the
    -- free slots of each kind, a channel filled as far as they are used,
    -- notched every tenth
    local plate = I.Plate(window)
    plate:SetHeight(26)
    plate:SetPoint("BOTTOMLEFT", 9, 9)
    plate:SetPoint("BOTTOMRIGHT", -9, 9)
    money = { plate = plate }
    local COINS = { "Interface\\MoneyFrame\\UI-GoldIcon", "Interface\\MoneyFrame\\UI-SilverIcon",
        "Interface\\MoneyFrame\\UI-CopperIcon" }
    for i, file in ipairs(COINS) do
        local coin = CreateFrame("Frame", nil, plate)
        coin:SetHeight(16)
        coin.recess = I.Recess(coin, coin, 16)
        coin.icon = coin:CreateTexture(nil, "ARTWORK")
        coin.icon:SetSize(12, 12)
        coin.icon:SetPoint("LEFT", 4, 0)
        coin.icon:SetTexture(file)
        coin.text = ns.PlainText(coin, 11)
        coin.text:SetPoint("LEFT", coin.icon, "RIGHT", 4, 0)
        money[i] = coin
    end
    free = {}
    for i = 1, 2 do
        local f = CreateFrame("Frame", nil, plate)
        f:SetHeight(16)
        f.label = I.Engrave(ns.PlainText(f, 11))
        f.label:SetPoint("LEFT")
        f.label:SetTextColor(unpack(ns.colors.dim))
        f.glyph = f:CreateTexture(nil, "ARTWORK")
        f.glyph:SetSize(12, 12)
        f.glyph:SetPoint("LEFT")
        f.glyph:SetVertexColor(unpack(ns.colors.dim))
        f.glyph:Hide()
        f.bar = CreateFrame("StatusBar", nil, f)
        f.bar:SetSize(58, 8)
        f.bar:SetPoint("LEFT", f.label, "RIGHT", 6, 0)
        f.bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        f.bar:SetStatusBarColor(GOLD[1] * 0.95, GOLD[2] * 0.85, GOLD[3] * 0.7)
        f.recess = I.Recess(f.bar, f.bar, 12, "BACKGROUND", -1, 3.5, 3.5)
        f.ticks = {}
        for t = 1, 9 do
            local tick = f.bar:CreateTexture(nil, "OVERLAY")
            tick:SetSize(1, 8)
            tick:SetPoint("LEFT", f.bar, "LEFT", 58 * t / 10, 0)
            tick:SetColorTexture(0, 0, 0, 0.5)
            f.ticks[t] = tick
        end
        f.count = ns.PlainText(f, 11)
        f.count:SetPoint("LEFT", f.bar, "RIGHT", 6, 0)
        f:EnableMouse(true)
        f:SetScript("OnEnter", function(self)
            ns.Tip(self, ns.window.OutsideTop, { title = free.text })
        end)
        f:SetScript("OnLeave", function() GameTooltip:Hide() end)
        free[i] = f
    end
    window.money, window.free = money, free
    Grip()

    window:SetScript("OnShow", function()
        Anchor()
        Refresh()
    end)
    window:SetScript("OnHide", function()
        Seen()
        if drawer then drawer:Hide() end
        -- (2026-12-04, the user's) the search cleared as the bags close, so
        -- they open unfiltered: the box, and the client's search with it
        search:ClearFocus()
        if search:GetText() ~= "" then
            search:SetText("")
            if Container.SetItemSearch then Container.SetItemSearch("") end
        end
    end)
    -- (2026-12-04, the user's) faded to bagsFadedAlpha while the pointer is
    -- off it (or its drawer), whole while it is over it, an item is held or
    -- the search is typed in; it opens whole. The pointer has no event: it
    -- looks ten times a second while open.
    local fader = ns.Fader(window)
    local FADE_IN, FADE_OUT = 0.15, 0.5
    local function Wanted()
        return window:IsMouseOver() or (drawer and drawer:IsShown() and drawer:IsMouseOver())
            or search:HasFocus() or (CursorHasItem and CursorHasItem()) or (window.grip and window.grip.held)
            or false
    end
    local function Fade(now)
        local want = Wanted()
        local goal = want and 1 or math.max(0, math.min(1, tonumber(ns.db.bagsFadedAlpha) or 1))
        if not now and goal == fader.goal then return end
        fader:Go(goal, (not now) and (want and FADE_IN or FADE_OUT) or 0)
    end
    window.Fade, window.fader = Fade, fader
    window:HookScript("OnShow", function()
        fader:Go(1, 0)
        fader.goal = 1
    end)
    ns.OnSetting("bagsFadedAlpha", function() if window:IsShown() then Fade(true) end end)
    -- a change is drawn once, at the next frame, and only while the bags are open
    local since = 0
    window:SetScript("OnUpdate", function(self, dt)
        if dirty and self:IsShown() then Refresh() end
        since = since + (dt or 0)
        if since >= 0.1 then
            since = 0
            Fade()
        end
    end)
    Anchor()
end

-- ---------------------------------------------------- Blizzard's bag frames
local function Open()
    for _, f in ipairs(blizzard) do
        if f:IsShown() then return true end
    end
    return false
end

local function Sync()
    local open = Open()
    if open ~= window:IsShown() then window:SetShown(open) end
end

-- Under a hidden parent, put back if Blizzard moves it (it does, for full
-- screen panels); each opening and closing told to the window.
local function Keep(f)
    ns.Park(f)
    for _, method in ipairs({ "Show", "Hide", "SetShown" }) do
        if f[method] then hooksecurefunc(f, method, Sync) end
    end
    table.insert(blizzard, f)
end

local function Start()
    if not ns.db.bags or not Container or not Container.GetContainerItemInfo or not ContainerFrameCombinedBags then
        return
    end
    Build()
    Keep(ContainerFrameCombinedBags)
    for i = 1, NUM_CONTAINER_FRAMES or 13 do
        local f = _G["ContainerFrame" .. i]
        if f then Keep(f) end
    end
    ns.bags = { window = window, blizzard = blizzard }
    local function Dirty() dirty = true end
    -- the slots made before the bags first open, which may be in combat
    -- (ns.Slots); a slot left out in combat comes when it ends
    set.Make()
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "BAG_CONTAINER_UPDATE", "PLAYER_REGEN_ENABLED" }) do
        ns.On(e, function() set.Make() end)
    end
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "BAG_CONTAINER_UPDATE", "PLAYER_REGEN_ENABLED", "ITEM_LOCK_CHANGED",
        "BAG_UPDATE_COOLDOWN", "INVENTORY_SEARCH_UPDATE", "BAG_NEW_ITEMS_UPDATED", "QUEST_ACCEPTED",
        "UNIT_QUEST_LOG_CHANGED", "PLAYER_MONEY", "GET_ITEM_INFO_RECEIVED" }) do
        ns.On(e, Dirty)
    end
    for _, key in ipairs({ "bagsView", "bagsColumns", "bagsItemLevel" }) do ns.OnSetting(key, Refresh) end
    Sync()
end

ns.On("PLAYER_LOGIN", Start)
