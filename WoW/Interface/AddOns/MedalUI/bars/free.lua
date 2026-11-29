-- Unbound's action bars (2026-11-27): up to eight, each Blizzard's own row
-- of buttons on a holder of its own (console/unbound.lua), placed and scaled
-- in Edit Mode (movers.lua), and shaped by its options: how many slots, in
-- how many rows, the buttons' size and the gap between them. A slot past
-- the bar's count is parked (ns.Park), and comes back when the count grows.
--
--   bar 1   ActionButton1-12               paged as the console's bar 1
--   bar 2   MultiBarBottomLeftButton1-12   page 6, as the console's row 2
--   bar 3   MultiBarBottomRightButton1-12  page 5, as the console's row 3
--   bar 4   MultiBarRightButton1-12        page 3
--   bar 5   MultiBarLeftButton1-12         page 4
--   bar 6-8 MultiBar5-7Button1-12          pages 13-15, where the client has them
--
-- Bar 1 is always built, as the console's is; it wears the minimap buttons'
-- drawer on its left end and the page chevrons on its right. The others are
-- built when shown (a reload: a bar shown or hidden changes which of
-- Blizzard's bars are taken). A shape changed re-lays its bar at once, out of
-- combat: the buttons are secure.
local _, ns = ...
local Tr = ns.L

local BARS = {
    { "ActionButton", function() return MainActionBar or MainMenuBar end },
    { "MultiBarBottomLeftButton", function() return MultiBarBottomLeft end },
    { "MultiBarBottomRightButton", function() return MultiBarBottomRight end },
    { "MultiBarRightButton", function() return MultiBarRight end },
    { "MultiBarLeftButton", function() return MultiBarLeft end },
    { "MultiBar5Button", function() return MultiBar5 end },
    { "MultiBar6Button", function() return MultiBar6 end },
    { "MultiBar7Button", function() return MultiBar7 end },
}
ns.FREE_BARS = BARS

-- bar 1's ends: the drawer's box on the left, the pager's on the right
local DRAWER_W, PAGER_W, END_H = 28, 30, 32
-- (2026-11-29, the user's: bar 1 in Blizzard's style, gryphons at its ends,
-- MedalUI's pieces built onto it) over its buttons the lower row's strip
-- (the cast bar over the class resource), under them one experience bar
-- (the reputation at the top level); each band the same height, so the
-- buttons stay at the holder's middle, where its ends' boxes are measured
local STRIP_H, BEAM_H, BAND = 10, 8, 13
ns.FREE_BAND = BAND

-- the bars built: n -> their buttons' prefix (bars/paging.lua's headers)
ns.freeBars = {}

local function Whole(key, lo, hi, default)
    local v = tonumber(ns.db[key]) or default
    return math.max(lo, math.min(hi, math.floor(v + 0.5)))
end

-- Whether bar n can be had on this client, and is to be built.
function ns.FreeBarExists(n)
    local b = BARS[n]
    return b and _G[b[1] .. "1"] ~= nil or false
end
local function Wanted(n)
    return ns.FreeBarExists(n) and (n == 1 or ns.db["bar" .. n .. "On"] and true or false)
end

-- Bar n's shape: its slots, in rows (no row left empty: 12 slots in 5 rows
-- is 3 across, so 4 rows), each slot's window from the holder's bottom left,
-- and the holder's size.
function ns.FreeShape(n)
    local slots = Whole("bar" .. n .. "Slots", 1, 12, 12)
    local rows = math.min(slots, Whole("bar" .. n .. "Rows", 1, 12, 1))
    local cols = math.ceil(slots / rows)
    rows = math.ceil(slots / cols)
    local size = Whole("bar" .. n .. "Size", 16, 64, 36)
    local gap = Whole("bar" .. n .. "Gap", 0, 20, 2)
    local lead, tail = 0, 0
    if n == 1 then lead, tail = DRAWER_W, PAGER_W end
    local gw, gh = cols * size + (cols - 1) * gap, rows * size + (rows - 1) * gap
    local w, h = lead + gw + tail, math.max(gh, n == 1 and END_H or 0)
    local band = n == 1 and ns.unboundStrips and BAND or 0
    h = h + 2 * band
    local top = (h + gh) / 2
    local windows = {}
    for i = 1, slots do
        local r, c = math.floor((i - 1) / cols), (i - 1) % cols
        local x, y = lead + c * (size + gap), top - r * (size + gap)
        windows[i] = { x, x + size, y, y - size, piece = "bar" .. n }
    end
    -- the strips: the lower row's from the holder's top left, the beam's
    -- from its bottom left, each as wide as the buttons
    local low = band > 0 and { lead, lead + gw, 0, -STRIP_H } or nil
    local beam = band > 0 and { lead, lead + gw, BEAM_H, 0 } or nil
    return { slots = slots, rows = rows, cols = cols, w = w, h = h, windows = windows, low = low, beam = beam }
end

-- A bar's shape as sliders: its page's (options/pages.lua) and its
-- mover's popup (movers.lua).
function ns.FreeBarSpecs(n)
    local k = "bar" .. n
    return {
        { kind = "slider", key = k .. "Slots", label = Tr["Slots"], min = 1, max = 12, step = 1,
            tip = Tr["How many of the bar's 12 buttons it shows. The rest are put away, and come back "
                .. "with their skills when the count grows."] },
        { kind = "slider", key = k .. "Rows", label = Tr["Rows"], min = 1, max = 12, step = 1,
            tip = Tr["The rows the slots are laid in, from the top; as many across as that takes. "
                .. "A row it would leave empty is dropped."] },
        { kind = "slider", key = k .. "Size", label = Tr["Button size"], min = 16, max = 64, step = 1,
            tip = Tr["Each button's width and height."] },
        { kind = "slider", key = k .. "Gap", label = Tr["Spacing"], min = 0, max = 20, step = 1,
            tip = Tr["The gap between buttons."] },
    }
end

local holders = {}
ns.freeBarHolders = holders

-- Blizzard's gryphons, the game's own art: the modern atlas where the
-- client has it, else the classic end cap (the right one mirrored); as
-- tall as GRYPHON times the bar, at its ends, outside them.
local GRYPHON, GRYPHON_IN = 1.5, 6
local GRYPHON_ATLAS = { "UI-HUD-ActionBar-Gryphon-Left", "UI-HUD-ActionBar-Gryphon-Right" }
local GRYPHON_FILE = "Interface\\MainMenuBar\\UI-MainMenuBar-EndCap-Dwarf"
local gryphons
local function Gryphons(holder, h)
    if not gryphons then
        gryphons = {}
        for i, atlas in ipairs(GRYPHON_ATLAS) do
            local t = holder:CreateTexture(nil, "OVERLAY")
            local info = t.SetAtlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
            if info then
                t:SetAtlas(atlas)
                t.aspect = (info.width or 1) / math.max(info.height or 1, 1)
            else
                t:SetTexture(GRYPHON_FILE)
                if i == 2 then t:SetTexCoord(1, 0, 0, 1) else t:SetTexCoord(0, 1, 0, 1) end
                t.aspect = 1
            end
            gryphons[i] = t
        end
        ns.barGryphons = gryphons
    end
    local gh = h * GRYPHON
    for i, t in ipairs(gryphons) do
        t:SetSize(gh * t.aspect, gh)
        t:ClearAllPoints()
        if i == 1 then
            t:SetPoint("BOTTOMRIGHT", holder, "BOTTOMLEFT", GRYPHON_IN, 0)
        else
            t:SetPoint("BOTTOMLEFT", holder, "BOTTOMRIGHT", -GRYPHON_IN, 0)
        end
    end
end

-- Bar 1's strips to its shape: the lower row's window (its pieces anchored
-- from the holder's top left: bars/cast.lua, power.lua, lowrow.lua) and the
-- beam's (console/xp.lua, through ns.PlaceOn), and the gryphons. The
-- windows are kept as one table each, changed in place: the pieces hold it.
function ns.RelayStrips(shape)
    local holder = holders[1]
    if not (holder and shape.low) then return end
    Gryphons(holder, shape.h)
    for i = 1, 4 do ns.barLow[i] = shape.low[i] end
    ns.unboundBeam = ns.unboundBeam or {}
    for i = 1, 4 do ns.unboundBeam[i] = shape.beam[i] end
    local ref, point = ns.BarRef("cast")
    for _, key in ipairs({ "barCast", "barPower", "barSwing", "barMana" }) do
        local piece = ns[key]
        if piece then
            piece:ClearAllPoints()
            piece:SetPoint("TOPLEFT", ref, point, shape.low[1], shape.low[3])
            piece:SetPoint("BOTTOMRIGHT", ref, point, shape.low[2], shape.low[4])
        end
    end
    if ns.barPower and ns.barPower.Relay then ns.barPower.Relay() end
    if ns.RelayoutXP then ns.RelayoutXP() end
end

-- Lay bar n out to its shape: the holder's size, each slot's button on its
-- window, the rest parked.
local function Layout(n)
    local holder = holders[n]
    if not holder then return end
    ns.OutOfCombat(function()
        local shape = ns.FreeShape(n)
        holder:SetSize(shape.w, shape.h)
        for i = 1, 12 do
            local btn = _G[BARS[n][1] .. i]
            if btn then
                local w = shape.windows[i]
                if w then
                    if btn:GetParent() ~= holder then
                        ns.Unpark(btn)
                        btn:SetParent(holder)
                    end
                    ns.PlaceOnBar(btn, w)
                else
                    ns.Park(btn)
                end
            end
        end
        -- the drawer opening up stands on the bar's top
        if n == 1 and ns.barDrawerCell then ns.barDrawerCell.up = shape.h / 2 + 4 end
        if n == 1 and ns.drawerLayout then ns.drawerLayout() end
        if n == 1 then ns.RelayStrips(shape) end
    end)
end
ns.LayoutFreeBar = Layout

for n = 1, #BARS do
    for _, field in ipairs({ "Slots", "Rows", "Size", "Gap" }) do
        ns.OnSetting("bar" .. n .. field, function() Layout(n) end)
    end
end

-- At login (bars/buttons.lua), with the Action bar option on: each bar
-- wanted, on its holder; bar 1's ends; then what every bar has (bars/bar.lua).
function ns.BuildFreeBars()
    -- bar 1's ends, measured from its holder's left and right middles
    ns.barPager = { up = { -27, -14, 15, 1 }, down = { -27, -14, -1, -15 }, number = { -12, -2, 8, -8 } }
    ns.barDrawer = { 3, 25, 11, -11 }
    local cell = {}
    for k, v in pairs(ns.barDrawerCell or {}) do cell[k] = v end
    cell.left = -4
    ns.barDrawerCell = cell

    local extra = CreateFrame("Frame", "MedalUIExtraBars", ns.console)
    extra:SetSize(1, 1)
    extra:SetPoint("CENTER", ns.console, "CENTER")
    extra:SetFrameLevel(ns.levels.actionBar)
    ns.extraBars = extra

    for n = 1, #BARS do
        if Wanted(n) then
            local shape = ns.FreeShape(n)
            local holder = ns.UnboundHolder("bar" .. n, shape.w, shape.h, n == 1 and ns.console or extra)
            holder:SetFrameLevel(ns.levels.actionBar)
            holders[n] = holder
            ns.barRefs["bar" .. n] = { holder, "BOTTOMLEFT" }
            ns.freeBars[n] = BARS[n][1]
        end
    end
    local tray = holders[1]
    ns.actionBar = tray
    ns.barRefs.drawer = { tray, "LEFT" }
    ns.barRefs.pager = { tray, "RIGHT" }
    -- the lower row and the beam on bar 1 (console/unbound.lua leaves them
    -- no holders of their own when the bars are built)
    local strips = ns.unboundStrips
    if strips then
        local shape = ns.FreeShape(1)
        ns.barRefs.cast = { tray, "TOPLEFT" }
        ns.barRefs.power = { tray, "TOPLEFT" }
        ns.barRefs.xp = { tray, "BOTTOMLEFT" }
        ns.barLow = { unpack(shape.low) }
        ns.unboundBeam = { unpack(shape.beam) }
    end

    ns.OutOfCombat(function()
        for n, holder in pairs(holders) do
            local shape = ns.FreeShape(n)
            local prefix = BARS[n][1]
            for i = 1, 12 do
                local btn = _G[prefix .. i]
                -- a slot past the count is adopted at the last one's window,
                -- then parked: it is the bar's when the count grows
                if btn then ns.AdoptButton(btn, shape.windows[i] or shape.windows[shape.slots], holder, n > 1) end
            end
            ns.Kill(BARS[n][2]())
        end
        for n in pairs(holders) do Layout(n) end
    end)

    local H = ns.unboundHolders
    ns.FinishBar(tray, extra, strips and tray or H.power, strips and tray or H.cast, function()
        for n, holder in pairs(holders) do
            if n > 1 and holder:IsVisible() and holder:IsMouseOver() then return true end
        end
        return false
    end)
    if strips then ns.RelayStrips(ns.FreeShape(1)) end
end
