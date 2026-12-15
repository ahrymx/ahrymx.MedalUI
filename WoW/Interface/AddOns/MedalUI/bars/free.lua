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

-- bar 1's ends (2026-11-29, the user's "engraved"): the drawer's socket on
-- the left, the page stepper's box on the right, each END_SEP of plate clear
-- of the buttons. (2026-11-29, the user's) both a quarter narrower than
-- they were (32 and 38), the stepper's keys with them (PAGER_KEY)
local DRAWER_W, PAGER_W, END_H, END_SEP = 24, 28.5, 32, 12
local PAGER_KEY, DRAWER_GLYPH = 11.25, 18
-- (2026-11-29, the user's: bar 1 in Blizzard's style, gryphons at its ends,
-- MedalUI's pieces built onto it) over its buttons the lower row's strip
-- (the cast bar over the class resource), under them one experience bar
-- (the reputation at the top level); each band the same height, so the
-- buttons stay at the holder's middle, where its ends' boxes are measured.
-- (2026-11-29, "cut into the plate") BAND leaves room between each strip's
-- channel and the buttons' recesses for an engraved rule.
local STRIP_H, BEAM_H, BAND = 10, 8, 16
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
    local gap = Whole("bar" .. n .. "Gap", 0, 20, n == 1 and 4 or 2)
    local lead, tail = 0, 0
    if n == 1 then lead, tail = DRAWER_W + END_SEP, END_SEP + PAGER_W end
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
    -- from its bottom left, each the holder's whole width (2026-11-29, the
    -- user's: they meet the gryphons, whose fronts lie over the ends)
    local low = band > 0 and { 0, w, 0, -STRIP_H } or nil
    local beam = band > 0 and { 0, w, BEAM_H, 0 } or nil
    return { slots = slots, rows = rows, cols = cols, w = w, h = h, gh = gh, windows = windows, low = low, beam = beam }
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
-- client has it, else the classic end cap (the right one mirrored), at the
-- bar's ends, outside them. (2026-11-29, the user's "no lips") their talons
-- on the plate's foot and their beaks level with the cast bar: BEAK is how
-- far up the art the beak is (measured off the game's own, in the user's
-- screenshot). On a frame of their own over the strips (whose ends run
-- under their fronts) and under the buttons. (the user's) the gryphons are
-- an option (bar1Gryphons): off, the plate is the same, bare. (2026-11-29,
-- the user's pick "B, the iron pier") GRYPHON_IN 8 closer than it was (6),
-- their chests against the plate; the pier behind each fills what is left.
local BEAK, GRYPHON_IN = 0.77, 14
local GRYPHON_ATLAS = { "UI-HUD-ActionBar-Gryphon-Left", "UI-HUD-ActionBar-Gryphon-Right" }
local GRYPHON_FILE = "Interface\\MainMenuBar\\UI-MainMenuBar-EndCap-Dwarf"
local gryphons, stand
-- the frame over the strips and under the buttons: the gryphons, and what
-- seats the strips in their grooves
local function Stand(holder)
    if not stand then
        stand = CreateFrame("Frame", nil, holder)
        stand:SetAllPoints()
        stand:SetFrameLevel(ns.levels.barPlate)
    end
    return stand
end
local function Gryphons(holder, gh, foot)
    if not gryphons then
        gryphons = {}
        local on = Stand(holder)
        for i, atlas in ipairs(GRYPHON_ATLAS) do
            local t = on:CreateTexture(nil, "ARTWORK")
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
    for i, t in ipairs(gryphons) do
        t:SetShown(ns.db.bar1Gryphons ~= false)
        t:SetSize(gh * t.aspect, gh)
        t:ClearAllPoints()
        if i == 1 then
            t:SetPoint("BOTTOMRIGHT", holder, "BOTTOMLEFT", GRYPHON_IN, foot)
        else
            t:SetPoint("BOTTOMLEFT", holder, "BOTTOMRIGHT", -GRYPHON_IN, foot)
        end
    end
    return gh * gryphons[1].aspect
end

-- (2026-11-29, the user's pick "blackened iron, no lips") the plate: a slab
-- of hammered dark bronze, its corners cut at 45 degrees, in a rim of
-- blackened iron with a warm glint, round the buttons and both strips; no
-- ledge, the gryphons stand on its foot. media/bar/plate.tga is its left end
-- in columns (art/bars/gen_plate.py): the end (PLATE_JOIN columns, laid
-- unstretched outside the holder), and a body column; the right end is the
-- same art mirrored. The plate's shape is PLATE_ROWS of its 256 rows; it
-- stands PLATE_PAD past the holder's top and foot, so it scales with the
-- bar's height. The body column is the rim alone: the face is plate-face,
-- tiled across from PLATE_FADE columns in from the end's join, where the
-- end's own face fades into it.
-- (2026-11-29, the user's "cut into the plate": one surface, the console
-- band of pick "B" gone) the drawer, each button and the stepper in a recess
-- cut into the plate, the strips in channels cut the same way (their walls'
-- shade and the fill-caps over the fills, on the gryphons' frame), and an
-- engraved rule between the buttons and each strip.
local BAR = ns.media .. "bar\\"
local PLATE = BAR .. "plate"
local PLATE_ROWS, PLATE_EDGE, PLATE_PAD = 224, 16, 6
-- art columns: the end's width, the face's start in from the join, its period
local PLATE_JOIN, PLATE_FADE, PLATE_TILE = 48, 8, 256
-- each piece's columns (of 256): the stretched body by its middle
local PIECES = { endp = { 0, PLATE_JOIN }, body = { 246, 250 } }
-- the pier behind each gryphon (with the gryphons on): media/bar/pier.tga,
-- the plate's slab at the plate's scale, PIER_W columns of it, its outer
-- edge PIER_X in; laid with its outer edge PIER_OUT columns out from the
-- holder's end, its inner side under the plate's end. Its top is under the
-- cast bar's channel, its foot PIER_FOOT above the plate's; its middle rows
-- (PIER_MID) stretch to that height, its caps (PIER_CAP rows each, shadow
-- included) at the art's own scale.
local PIER_X, PIER_W, PIER_OUT, PIER_FOOT = 16, 96, 84, 2
local PIER_CAP, PIER_MID = 56, { 126, 130 }
-- a button's recess SOCK round its square; a seat's SEAT round its box; a
-- channel's ends GROOVE_END of its height across, its floor GROOVE round
-- the strip (of the strip's height); the channels' body column. A rule is
-- RULE_H high: BAND leaves it 3 between the recesses and the cast bar's
-- channel at any shape (the band's 16, less the strip, the channel's floor
-- and the recess's pad), more over the XP bar's.
local SOCK, SEAT = 1.5, 1.5
local GROOVE, GROOVE_END, BODY = 0.15, 0.5, { 61 / 128, 63 / 128 }
local RULE_H = 2
-- (2026-11-29, the user's) the XP bar in segments, as Blizzard's.
-- (2026-12-05, the user's pick C of /workspace/unbound-vial-sheet.png: "a
-- vial look tinted yellow"; "the exp bar has bugged notches") each strip a
-- glass vial (art/bars/gen_vial.py): the liquid a cylinder's shading tinted
-- by the bar's colour, the cast amber, the experience pale gold, the rested
-- a cool blue; the empty glass the liquid near black; the glass's walls and
-- shine over it; an iron collar round each end (where the fill-caps were);
-- the segments graduations etched on the glass, a long mark every fifth.
-- A mark is a whole screen pixel wide, on the pixel grid: the hairlines,
-- 0.6 of a point, fell between pixels at some scales and were not drawn.
local SEGMENTS = 20
local MARK = { long = { 0.25, 2, 0.5 }, short = { 0.55, 1, 0.3 } }   -- from how far down, pixels wide, alpha
local MARK_RGB = { 1, 0.94, 0.78 }
local VIAL = { empty = { 0.085, 0.072, 0.062 }, cast = { 1, 0.66, 0.16 }, xp = { 0.94, 0.84, 0.36 },
    rested = { 0.42, 0.56, 0.80 }, collar = 0.9, meniscus = 0.5 }
ns.FREE_VIAL = VIAL
local plate
local function Plate(holder, shape)
    local over = Stand(holder)
    if not plate then
        plate = {}
        local function tex(layer, sub, file, on)
            local t = (on or holder):CreateTexture(nil, layer, nil, sub)
            if file then t:SetTexture(BAR .. file) end
            return t
        end
        plate.face = tex("BACKGROUND", -2)
        plate.face:SetTexture(PLATE .. "-face", "REPEAT", "CLAMP")
        local c = PIECES.endp
        plate.endL = tex("BACKGROUND", -1, "plate")
        plate.endL:SetTexCoord(c[1] / 256, c[2] / 256, 0, 1)
        plate.endR = tex("BACKGROUND", -1, "plate")
        plate.endR:SetTexCoord(c[2] / 256, c[1] / 256, 0, 1)
        plate.pier = {}
        for i, side in ipairs({ "L", "R" }) do
            for j, rows in ipairs({ { 0, PIER_CAP }, PIER_MID, { 256 - PIER_CAP, 256 } }) do
                local t = tex("BACKGROUND", -3, "pier")
                local l, r = 0, PIER_W / 256
                if side == "R" then l, r = r, l end
                t:SetTexCoord(l, r, rows[1] / 256, rows[2] / 256)
                plate.pier[(i - 1) * 3 + j] = t
            end
        end
        plate.body = tex("BACKGROUND", -1, "plate")
        plate.body:SetTexCoord(PIECES.body[1] / 256, PIECES.body[2] / 256, 0, 1)
        -- the channels, in three pieces; over each strip its walls' shade
        -- and its cut ends
        for _, k in ipairs({ "low", "beam" }) do
            local g = {}
            for i, file in ipairs({ "groove", "groove", "groove", "groove-sink", "groove-sink", "groove-sink" }) do
                g[i] = i <= 3 and tex("BACKGROUND", 1, file) or tex("BORDER", 0, file, over)
            end
            for i = 0, 3, 3 do
                g[1 + i]:SetTexCoord(0, 0.25, 0, 1)
                g[2 + i]:SetTexCoord(BODY[1], BODY[2], 0, 1)
                g[3 + i]:SetTexCoord(0.25, 0, 0, 1)
            end
            -- the vial: its empty glass on the channel's floor, the glass
            -- over the fill, an iron collar round each end
            g.empty = tex("BACKGROUND", 2, "vial-liquid")
            g.empty:SetVertexColor(VIAL.empty[1], VIAL.empty[2], VIAL.empty[3])
            g.glass = tex("BORDER", -1, "vial-glass", over)
            g.capL, g.capR = tex("BORDER", 1, "vial-collar", over), tex("BORDER", 1, "vial-collar", over)
            g.capR:SetTexCoord(1, 0, 0, 1)
            plate[k] = g
        end
        plate.ticks = {}
        for i = 1, SEGMENTS - 1 do
            local t = tex("BORDER", 2, nil, over)
            local m = i % 5 == 0 and MARK.long or MARK.short
            t:SetColorTexture(MARK_RGB[1], MARK_RGB[2], MARK_RGB[3], m[#m])
            if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
            if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
            t.mark = m
            plate.ticks[i] = t
        end
        -- the rules over the strip and under it
        plate.rules = { tex("BACKGROUND", 0, "rule"), tex("BACKGROUND", 0, "rule") }
        plate.sockets = {}
        for i = 1, 12 do plate.sockets[i] = tex("BACKGROUND", 1, "socket") end
        plate.drawer = tex("BACKGROUND", 1, "seat-drawer")
        plate.pager = tex("BACKGROUND", 1, "seat-pager")
        ns.freePlate = plate
    end
    local h, w = shape.h, shape.w
    local px = (h + 2 * PLATE_PAD) / PLATE_ROWS     -- one row of the art, in the game's units
    local tall = 256 * px
    local foot = -PLATE_PAD - PLATE_EDGE * px       -- the art's foot, from the holder's
    local function rect(t, x0, x1, y0, y1)
        t:ClearAllPoints()
        t:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", x0, y0)
        t:SetPoint("TOPRIGHT", holder, "BOTTOMLEFT", x1, y1)
    end
    local function lay(t, x0, x1) rect(t, x0, x1, foot, foot + tall) end
    -- the gryphons on the plate's foot, their beaks at the cast bar's middle
    local floor = -PLATE_PAD
    local beak = h + (shape.low[3] + shape.low[4]) / 2
    Gryphons(holder, (beak - floor + 1) / BEAK, floor - 1)
    -- the ends at the art's own scale, unstretched; the body across
    local reach = PLATE_JOIN * px
    lay(plate.endL, -reach, 0)
    lay(plate.body, 0, w)
    lay(plate.endR, w, w + reach)
    -- the piers, when the gryphons are on: from under the cast bar's channel
    -- (its floor's pad clear) to just above the plate's foot
    local on = ns.db.bar1Gryphons ~= false
    local ptop = h + shape.low[4] - GROOVE * (shape.low[3] - shape.low[4]) - 1
    local pfoot = -PLATE_PAD + PIER_FOOT
    local edge, cap = PLATE_EDGE * px, PIER_CAP * px
    local x0 = -(PIER_OUT + PIER_X) * px
    for i = 0, 1 do
        local a, b = x0, x0 + PIER_W * px
        if i == 1 then a, b = w - b, w - a end
        local t = plate.pier
        rect(t[i * 3 + 1], a, b, ptop + edge - cap, ptop + edge)
        rect(t[i * 3 + 2], a, b, pfoot - edge + cap, ptop + edge - cap)
        rect(t[i * 3 + 3], a, b, pfoot - edge, pfoot - edge + cap)
        for j = 1, 3 do t[i * 3 + j]:SetShown(on) end
    end
    -- the face, from where the ends' own fade (past their cut corners)
    local fade = PLATE_FADE * px
    rect(plate.face, -fade, w + fade, -PLATE_PAD, h + PLATE_PAD)
    plate.face:SetTexCoord(0, (w + 2 * fade) / (PLATE_TILE * px), 0, 1)
    -- each strip's groove and what lies over it
    local function groove(g, y0, y1, capped)
        local sh = y1 - y0
        local out, e = GROOVE * sh, GROOVE_END * (1 + 2 * GROOVE) * sh
        local gy0, gy1 = y0 - out, y1 + out
        for i = 0, 3, 3 do
            rect(g[1 + i], -out, -out + e, gy0, gy1)
            rect(g[2 + i], -out + e, w + out - e, gy0, gy1)
            rect(g[3 + i], w + out - e, w + out, gy0, gy1)
        end
        rect(g.empty, 0, w, y0, y1)
        rect(g.glass, 0, w, y0, y1)
        -- the collars: on the cast bar just inside the gryphons' fronts
        -- (with them on: their heads hide the glass past them); on the XP
        -- bar, under their heads where nothing hides it, capping the
        -- tube's ends (2026-12-05, the user's: "xp bar has bugged caps",
        -- its glass ran on past them); standing a little past the glass
        -- above and below
        local cw, ch = sh * VIAL.collar, out + 1
        local inset = ns.db.bar1Gryphons ~= false and not capped and GRYPHON_IN - cw / 2 or -out
        rect(g.capL, inset, inset + cw, y0 - ch, y1 + ch)
        rect(g.capR, w - inset - cw, w - inset, y0 - ch, y1 + ch)
    end
    groove(plate.low, h + shape.low[4], h + shape.low[3])
    groove(plate.beam, shape.beam[4], shape.beam[3], true)
    -- the graduations: each on a screen pixel's edge, whole pixels wide
    -- (the holder's scale read now: a reshape or a rescale lays them again)
    local pixel = 1
    -- (the screen's height is its second value: "and" would keep the first alone)
    local ph
    if GetPhysicalScreenSize then ph = select(2, GetPhysicalScreenSize()) end
    local scale = holder.GetEffectiveScale and holder:GetEffectiveScale() or 1
    if ph and ph > 0 and scale and scale > 0 then pixel = 768 / ph / scale end
    local b0, b1 = shape.beam[4], shape.beam[3]
    for i, t in ipairs(plate.ticks) do
        local m = t.mark
        local x = math.floor(w * i / SEGMENTS / pixel + 0.5) * pixel
        local top = b1 - (b1 - b0) * m[1]
        rect(t, x, x + m[2] * pixel, b0 + pixel, top)
    end
    -- a recess under each button shown
    local mid = h / 2
    local lo, hi = mid - END_H / 2 - SEAT, mid + END_H / 2 + SEAT
    for i, t in ipairs(plate.sockets) do
        local b = shape.windows[i]
        t:SetShown(b ~= nil)
        if b then
            rect(t, b[1] - SOCK, b[2] + SOCK, b[4] - SOCK, b[3] + SOCK)
            lo, hi = math.min(lo, b[4] - SOCK), math.max(hi, b[3] + SOCK)
        end
    end
    -- the drawer's and the stepper's, at the holder's ends
    rect(plate.drawer, -SEAT, DRAWER_W + SEAT, mid - END_H / 2 - SEAT, mid + END_H / 2 + SEAT)
    rect(plate.pager, w - PAGER_W - SEAT, w + SEAT, mid - END_H / 2 - SEAT, mid + END_H / 2 + SEAT)
    -- a rule halfway between the recesses and each strip's channel, across
    -- the bar
    local function rule(t, below, above)
        local y = (below + above) / 2
        rect(t, 0, w, y - RULE_H / 2, y + RULE_H / 2)
    end
    local lowSh, beamSh = shape.low[3] - shape.low[4], shape.beam[3] - shape.beam[4]
    rule(plate.rules[1], hi, h + shape.low[4] - GROOVE * lowSh)
    rule(plate.rules[2], shape.beam[3] + GROOVE * beamSh, lo)
end

-- Bar 1's strips to its shape: the lower row's window (its pieces anchored
-- from the holder's top left: bars/cast.lua, power.lua, lowrow.lua) and the
-- beam's (console/xp.lua, through ns.PlaceOn), the plate and the gryphons.
-- The windows are kept as one table each, changed in place: the pieces hold it.
-- The strips' fills as the vial's liquid (2026-12-05, pick C of
-- /workspace/unbound-vial-sheet.png): every bar in the lower row and the
-- beam on the liquid's texture, their inks the empty glass; the cast amber,
-- the experience pale gold, the rested blue; the cast's spark and the
-- experience's end the liquid's bright lip (the meniscus). Only on
-- Unbound's bar 1: the console's strips keep their own look. Each piece
-- once, as it comes to be: the strips are laid before the row's bars are
-- built, and again after (ns.BuildFreeBars).
local LIQUID = BAR .. "vial-liquid"
local function Lip(bar, spark)
    local t = spark or bar:CreateTexture(nil, "OVERLAY")
    t:SetTexture(BAR .. "vial-meniscus")
    t:SetVertexColor(1, 1, 1, 1)
    t:SetBlendMode("BLEND")
    t:ClearAllPoints()
    t:SetPoint("TOPRIGHT", bar:GetStatusBarTexture(), "TOPRIGHT", 1, 0)
    t:SetPoint("BOTTOMRIGHT", bar:GetStatusBarTexture(), "BOTTOMRIGHT", 1, 0)
    return t
end
local function Dress(shape)
    local function Once(piece)
        if not piece or piece.vialDressed then return false end
        piece.vialDressed = true
        return true
    end
    local function Liquid(bar)
        if not Once(bar) then return end
        ns.Unlacquer(bar)
        bar:SetStatusBarTexture(LIQUID)
        if bar.ink then
            bar.ink:SetTexture(LIQUID)
            bar.ink:SetVertexColor(VIAL.empty[1], VIAL.empty[2], VIAL.empty[3], 1)
        end
    end
    for _, key in ipairs({ "barCast", "barSwing", "barMana", "barSpare", "xpBar", "repBar", "xpRested" }) do
        Liquid(ns[key])
    end
    local power = ns.barPower
    if Once(power) then
        if power.ink then
            power.ink:SetTexture(LIQUID)
            power.ink:SetVertexColor(VIAL.empty[1], VIAL.empty[2], VIAL.empty[3], 1)
        end
        for _, seg in ipairs(power.segments or {}) do
            seg:SetStatusBarTexture(LIQUID)
            if seg.sheen then seg.sheen:Hide() end
        end
        for _, list in ipairs({ power.tinted or {}, power.swung or {} }) do
            for _, seg in ipairs(list) do
                seg:SetStatusBarTexture(LIQUID)
                if seg.sheen then seg.sheen:Hide() end
            end
        end
        -- (2026-12-07, the user's pick C of /workspace/resource-palette-sheet.png)
        -- while the row shows the class resource's points, the glass over
        -- it with a third of its shine: the full one greyed their colour
        local function Sheen()
            local g = ns.freePlate and ns.freePlate.low and ns.freePlate.low.glass
            if not g then return end
            local soft = power:IsShown() and power:GetAlpha() > 0
            if g.soft == soft then return end
            g.soft = soft
            g:SetTexture(BAR .. (soft and "vial-glass-soft" or "vial-glass"))
        end
        power:HookScript("OnShow", Sheen)
        power:HookScript("OnHide", Sheen)
        hooksecurefunc(power, "SetAlpha", Sheen)
        power.Sheen = Sheen
        Sheen()
    end
    local cast = ns.barCast
    if cast and not cast.vialFill then
        cast.vialFill = VIAL.cast
        if cast.spark then
            cast.spark:SetWidth((shape.low[3] - shape.low[4]) * VIAL.meniscus)
            Lip(cast, cast.spark)
        end
    end
    local xp = ns.xpBar
    if xp and not xp.lip then
        xp:SetStatusBarColor(VIAL.xp[1], VIAL.xp[2], VIAL.xp[3])
        xp.lip = Lip(xp)
        xp.lip:SetWidth((shape.beam[3] - shape.beam[4]) * VIAL.meniscus)
    end
    if ns.xpRested then ns.xpRested:SetStatusBarColor(VIAL.rested[1], VIAL.rested[2], VIAL.rested[3]) end
end
ns.FreeVialDress = Dress

function ns.RelayStrips(shape)
    local holder = holders[1]
    if not (holder and shape.low) then return end
    Plate(holder, shape)
    Dress(shape)
    for i = 1, 4 do ns.barLow[i] = shape.low[i] end
    ns.unboundBeam = ns.unboundBeam or {}
    for i = 1, 4 do ns.unboundBeam[i] = shape.beam[i] end
    local ref, point = ns.BarRef("cast")
    for _, key in ipairs({ "barCast", "barPower", "barSwing", "barMana", "barSpare" }) do
        local piece = ns[key]
        if piece then
            piece:ClearAllPoints()
            piece:SetPoint("TOPLEFT", ref, point, shape.low[1], shape.low[3])
            piece:SetPoint("BOTTOMRIGHT", ref, point, shape.low[2], shape.low[4])
        end
    end
    -- the cast's name and time clear of the gryphons' fronts
    local cast = ns.barCast
    if cast and cast.name then
        cast.name:ClearAllPoints()
        cast.name:SetPoint("LEFT", GRYPHON_IN + 8, 0)
        cast.clock:ClearAllPoints()
        cast.clock:SetPoint("RIGHT", -GRYPHON_IN - 8, 0)
    end
    -- the spare row's words too (bars/spare.lua)
    local spare = ns.barSpare
    if spare and spare.name then
        spare.name:SetPoint("LEFT", GRYPHON_IN + 8, 0)
        spare.clock:ClearAllPoints()
        spare.clock:SetPoint("RIGHT", -GRYPHON_IN - 8, 0)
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

ns.OnSetting("bar1Gryphons", function() Layout(1) end)
for n = 1, #BARS do
    for _, field in ipairs({ "Slots", "Rows", "Size", "Gap" }) do
        ns.OnSetting("bar" .. n .. field, function() Layout(n) end)
    end
end

-- At login (bars/buttons.lua), with the Action bar option on: each bar
-- wanted, on its holder; bar 1's ends; then what every bar has (bars/bar.lua).
function ns.BuildFreeBars()
    -- bar 1's ends, measured from its holder's left and right middles
    -- (2026-11-29, the user's) the stepper one box: its keys flush with its
    -- left side, meeting at one seam, the page cut into its floor beside
    local kw, half = PAGER_KEY, END_H / 2
    ns.barPager = { up = { -PAGER_W, -PAGER_W + kw, half, 0 }, down = { -PAGER_W, -PAGER_W + kw, 0, -half },
        number = { -PAGER_W + kw, -3, half, -half }, keys = true }
    ns.barDrawer = { 0, DRAWER_W, half, -half }
    ns.barDrawerToggle, ns.barDrawerGlyph = DRAWER_GLYPH, "toolkit-glyph"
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
