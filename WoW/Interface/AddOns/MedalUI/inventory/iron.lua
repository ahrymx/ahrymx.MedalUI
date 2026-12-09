-- The bags' iron (2026-12-04, the user's pick "C2b" of
-- /workspace/bags-C2b-iron-plates.png: "C's idea, but a more iron style
-- akin to bar1 unbound profile and the zone tabs foot plate"): Unbound bar
-- 1's plate (media/bar, art/bars/gen_plate.py) as a window, its pieces cut
-- into it. The face is the bags' own (media/bags/face, art/bags/gen_bags.py),
-- one wide tile ("texture repeats too much" with bar 1's). (Round 4, their
-- pick "D2" of /workspace/bags-axis-sheet.png) all of it iron: the face
-- brushed, bar 1's pieces greyed (media/bags' copies), and the head the
-- house's floating head in iron (I.Head).
--
--   I.Box(frame)                 the window as a plate: bar 1's rim round its
--                                edge (its outer edge on the frame's), the
--                                face under it, tiled to the frame's size
--   I.Plate(parent)              a slim plate, as the Zone tab's foot plate:
--                                anchor it and give it its height
--   I.Recess(owner, region, h)   a recess cut round a region h high (22, 16
--                                or 12): its ends at the art's scale, its
--                                middle stretched; .Show / .Hide / .SetShown
--   I.Socket(owner, region)      a button's recess round a slot (bar 1's)
--   I.Sunk(owner, region)        ink sunk in the plate over region, as an iron
--                                window's page (window/shell.lua): the well
--                                round it, the ink's wash, its cut edges
--   I.Lane(owner, region)        a lane cut in the plate over region,
--                                shallower than I.Sunk (the /mui headings)
--   I.Well(owner, region)        the same recess round a box of any shape: its
--                                corners at the art's scale, its sides stretched
--   I.Key(owner, region, layer, sub)  a raised iron key over region (its art
--                                media/bags/key: ends a quarter of it, the
--                                middle stretched); .SetAlpha, .SetBlendMode
--   I.Seat(owner, region)        a head's key's recess, round it (SEAT out)
--   I.Keyed(b)                   a button as a seated key, lit under the pointer
--                                (the shell's cross, the settings window's keys)
--   I.Pits(grip)                 a resize grip as six pits cut in the plate,
--                                gold under the pointer
--   I.Medallion(parent, size, glyph)  an ink face, the glyph, the Glint bezel
--   I.Rule(owner)                bar 1's engraved rule, to place
--   I.Engrave(fs)                words cut into the iron: a dark line over them
--   I.Drop(parent, spec)         a dropdown: an iron key, its menu on a plate
--                                (below)
--   I.Confirm(spec)              a question on a small iron plate, Yes and No
--                                keys (below)
--   I.Head(frame, right)         the head: a band HEAD_H tall across the top,
--                                the step under it at the left (by the
--                                medallion), a gold line along the band's foot;
--                                right: a second step under it at the right,
--                                that wide (the step's art mirrored, its run
--                                stretched), the gold line between the two
local _, ns = ...

local I = {}
ns.iron = I

local BAGS = ns.media .. "bags\\"
local BAR = BAGS                -- bar 1's pieces, in iron (gen_bags.py's copies)
local UA = 224 / 80             -- bar 1's art rows a game unit (its grain)
local EDGE, JOIN, CUT = 16, 48, 24      -- the plate's outer edge, its end's width, its corners' cut (art columns)
local BODY = { 246 / 256, 250 / 256 }   -- the body column: the rim alone
local TOP, BOT = 64, 192                -- the end's rows: its top corner, the side stretched, its foot corner
local RIM = 13                          -- the rim's bar, in art columns: the face starts past it
local FACE_UNITS = 512 / 1.2            -- the face's tile, in game units (gen_bags.py's FACE_UA)
local PAD = 1.5                         -- a recess round its box (gen_plate.py's SEAT_PAD, SOCK_PAD)
local HEIGHTS = { 12, 16, 22 }          -- the recesses made (gen_bags.py)
local HEAD_H, HEAD_UNITS = 30, 120      -- the head's band: its height, its tile across (gen_bags.py)
local STEP_W, STEP_H, STEP_TOP = 72, 18, 16     -- the step's box; its foot under the band's
local STEP_X = 66               -- where the step's slant meets the band (gen_bags.py's STEP): the gold line's start
local END_W = 15                                -- the band's ends, their corners cut (head-end)
-- the band as it shows, the rim over its top: its middle, down from the top
I.UA, I.HEAD_H, I.STEP = UA, HEAD_H, STEP_TOP
I.STEP_X, I.RIM_IN = STEP_X, RIM / UA          -- (the shell: the gold line's start with the step, and without)
I.HEAD_MID = (RIM / UA + HEAD_H - 1) / 2

local function Tex(owner, layer, sub, file)
    local t = owner:CreateTexture(nil, layer, nil, sub)
    if file then t:SetTexture(file) end
    return t
end

-- the face, tiled from the region's top left at its size
function I.Tile(t, w, h)
    if not (w and h) or w <= 0 or h <= 0 then return end
    t:SetTexCoord(0, w / FACE_UNITS, 0, h / FACE_UNITS)
end

local function Face(owner, layer, sub)
    local t = Tex(owner, layer or "BACKGROUND", sub or -8)
    t:SetTexture(BAGS .. "face", "REPEAT", "REPEAT")
    if t.SetHorizTile then t:SetHorizTile(true) end
    if t.SetVertTile then t:SetVertTile(true) end
    return t
end

-- ------------------------------------------------------------ the window
function I.Box(frame)
    local box = {}
    local px = 1 / UA
    local out = EDGE * px                       -- the art's shadow, past the frame
    local ew = JOIN * px
    -- the face, inside the rim's bar (the cut corners' too)
    box.face = Face(frame)
    box.face:SetPoint("TOPLEFT", RIM * px, -RIM * px)
    box.face:SetPoint("BOTTOMRIGHT", -RIM * px, RIM * px)
    -- the rim: the end's columns down each side (the right mirrored), the
    -- body column along the top and the foot
    local function piece(u0, u1, v0, v1)
        local t = Tex(frame, "BACKGROUND", -6, BAR .. "plate")
        t:SetTexCoord(u0, u1, v0 / 256, v1 / 256)
        return t
    end
    for side = 1, 2 do
        local left = side == 1
        local u0, u1 = left and 0 or JOIN / 256, left and JOIN / 256 or 0
        local h = left and "LEFT" or "RIGHT"
        local x = left and -out or out
        local top = piece(u0, u1, 0, TOP)
        top:SetSize(ew, TOP * px)
        top:SetPoint("TOP" .. h, x, out)
        local foot = piece(u0, u1, BOT, 256)
        foot:SetSize(ew, (256 - BOT) * px)
        foot:SetPoint("BOTTOM" .. h, x, -out)
        local mid = piece(u0, u1, TOP, BOT)
        mid:SetPoint("TOP" .. h, top, "BOTTOM" .. h)
        mid:SetPoint("BOTTOM" .. h, foot, "TOP" .. h)
        mid:SetWidth(ew)
        box[left and "left" or "right"] = { top = top, mid = mid, foot = foot }
    end
    box.top = piece(BODY[1], BODY[2], 0, TOP)
    box.top:SetHeight(TOP * px)
    box.top:SetPoint("TOPLEFT", box.left.top, "TOPRIGHT")
    box.top:SetPoint("TOPRIGHT", box.right.top, "TOPLEFT")
    box.foot = piece(BODY[1], BODY[2], BOT, 256)
    box.foot:SetHeight((256 - BOT) * px)
    box.foot:SetPoint("BOTTOMLEFT", box.left.foot, "BOTTOMRIGHT")
    box.foot:SetPoint("BOTTOMRIGHT", box.right.foot, "BOTTOMLEFT")
    local function Fit()
        I.Tile(box.face, frame:GetWidth() - 2 * RIM * px, frame:GetHeight() - 2 * RIM * px)
    end
    frame:HookScript("OnSizeChanged", Fit)
    box.Fit = Fit
    Fit()
    return box
end

-- ------------------------------------------------------- the slim plate
-- (the Zone tab's step row's, strips/zoneroute.lua: its ends plate-foot,
-- square at the top, the body column's rim between; the face under it)
function I.Plate(parent)
    local row = CreateFrame("Frame", nil, parent)
    row.face = Face(row, "BACKGROUND", -3)
    row.endL = Tex(row, "BACKGROUND", -2, BAR .. "plate-foot")
    row.endL:SetTexCoord(0, JOIN / 256, 0, 1)
    row.endR = Tex(row, "BACKGROUND", -2, BAR .. "plate-foot")
    row.endR:SetTexCoord(JOIN / 256, 0, 0, 1)
    row.body = Tex(row, "BACKGROUND", -2, BAR .. "plate")
    row.body:SetTexCoord(BODY[1], BODY[2], 0, 1)
    -- laid at its height: the art's 224 plate rows the row's height
    local function Lay()
        local h = row:GetHeight()
        if not h or h <= 0 then return end
        local px = h / 224
        local out = EDGE * px
        row.endL:ClearAllPoints()
        row.endL:SetSize(JOIN * px, 256 * px)
        row.endL:SetPoint("TOPLEFT", -out, out)
        row.endR:ClearAllPoints()
        row.endR:SetSize(JOIN * px, 256 * px)
        row.endR:SetPoint("TOPRIGHT", out, out)
        row.body:ClearAllPoints()
        row.body:SetPoint("TOPLEFT", row.endL, "TOPRIGHT")
        row.body:SetPoint("TOPRIGHT", row.endR, "TOPLEFT")
        row.body:SetHeight(256 * px)
        row.face:ClearAllPoints()
        row.face:SetPoint("TOPLEFT", RIM * px, -RIM * px)
        row.face:SetPoint("BOTTOMRIGHT", -RIM * px, RIM * px)
        I.Tile(row.face, row:GetWidth() - 2 * RIM * px, h - 2 * RIM * px)
    end
    row:SetScript("OnSizeChanged", Lay)
    row.Lay = Lay
    return row
end

-- --------------------------------------------------------- the recesses
-- The art's recess for a box h high: 128 x 64 for (2h + 3) x (h + 3) units,
-- so its ends, a quarter of its columns each, are (2h + 3) / 4 units wide
-- for h + 3 tall. (2026-12-04, polished) laid round region, dx out at its
-- sides (a pair: { left, right }) and dy above and below it (PAD when
-- left out); its ends as wide as
-- the art's for the height drawn, so their corners keep their cut (made
-- for a 22 and drawn 22 tall, they were stretched across).
function I.Recess(owner, region, h, layer, sub, dx, dy)
    local made = HEIGHTS[#HEIGHTS]
    for _, v in ipairs(HEIGHTS) do
        if v >= h then made = v break end
    end
    local file = BAGS .. "recess-" .. made
    local lx, rx = dx or PAD, dx or PAD
    if type(dx) == "table" then lx, rx = dx[1], dx[2] end
    local ry = dy or PAD
    local ratio = (2 * made + 3) / (4 * (made + 3))
    local r = {}
    for i, part in ipairs({ { 0, 0.25 }, { 0.495, 0.505 }, { 0.75, 1 } }) do
        local t = Tex(owner, layer or "BACKGROUND", sub or 1, file)
        t:SetTexCoord(part[1], part[2], 0, 1)
        r[i] = t
    end
    local left, mid, right = r[1], r[2], r[3]
    left:SetPoint("TOPLEFT", region, "TOPLEFT", -lx, ry)
    left:SetPoint("BOTTOMLEFT", region, "BOTTOMLEFT", -lx, -ry)
    right:SetPoint("TOPRIGHT", region, "TOPRIGHT", rx, ry)
    right:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", rx, -ry)
    mid:SetPoint("TOPLEFT", left, "TOPRIGHT")
    mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
    r.left, r.mid, r.right = left, mid, right
    -- the ends' width from the height drawn: the region's (h when unset)
    function r.Fit()
        local rh = region:GetHeight()
        local drawn = ((rh and rh > 0) and rh or h) + 2 * ry
        left:SetWidth(drawn * ratio)
        right:SetWidth(drawn * ratio)
    end
    r.Fit()
    function r.SetShown(on) for _, t in ipairs(r) do t:SetShown(on) end end
    function r.Show() r.SetShown(true) end
    function r.Hide() r.SetShown(false) end
    function r.SetAlpha(a) for _, t in ipairs(r) do t:SetAlpha(a) end end
    return r
end

-- (2026-12-04, the user's pick A of /workspace/title-keys-sheet.png:
-- "improve the way the buttons sit onto the title bars") a head's key
-- seated: a recess cut round it, SEAT out on each side
I.SEAT = 2
function I.Seat(owner, region, layer, sub)
    return I.Recess(owner, region, 22, layer or "BACKGROUND", sub or -6, I.SEAT, I.SEAT)
end

-- a button seated and keyed: the recess round it, the key, and a second
-- key added over it under the pointer (b.ironSeat, b.ironKey, b.ironLit)
function I.Keyed(b)
    b.ironSeat = I.Seat(b, b)
    b.ironKey = I.Key(b, b, "BACKGROUND")
    local hl = I.Key(b, b, "HIGHLIGHT")
    hl.SetBlendMode("ADD")
    hl.SetAlpha(0.22)
    b.ironLit = hl
    return b
end

-- (2026-12-06, the user's: "improved bottom-right corner handle style")
-- six pits cut in a triangle at grip's bottom right, each dark with a lit
-- lip under it; the lips gold under the pointer (grip.pits)
function I.Pits(grip)
    grip.pits = {}
    local STEP_ = 4
    for row = 0, 2 do
        for col = 0, row do
            local x, y = -(col * STEP_ + 1), (2 - row) * STEP_ + 2
            local lip = grip:CreateTexture(nil, "ARTWORK", nil, 0)
            lip:SetSize(2, 2)
            lip:SetPoint("BOTTOMRIGHT", x + 1, y - 1)
            lip:SetColorTexture(1, 0.94, 0.82, 0.16)
            local pit = grip:CreateTexture(nil, "ARTWORK", nil, 1)
            pit:SetSize(2, 2)
            pit:SetPoint("BOTTOMRIGHT", x, y)
            pit:SetColorTexture(0.02, 0.02, 0.02, 0.95)
            table.insert(grip.pits, { pit = pit, lip = lip })
        end
    end
    function grip.PitsLit(on)
        local g = ns.gold.light
        for _, p in ipairs(grip.pits) do
            if on then p.lip:SetColorTexture(g[1], g[2], g[3], 0.9)
            else p.lip:SetColorTexture(1, 0.94, 0.82, 0.16) end
        end
    end
    grip:HookScript("OnEnter", function() grip.PitsLit(true) end)
    grip:HookScript("OnLeave", function() grip.PitsLit(false) end)
    return grip
end

function I.Key(owner, region, layer, sub)
    local k = {}
    for i, part in ipairs({ { 0, 0.25 }, { 0.495, 0.505 }, { 0.75, 1 } }) do
        local t = Tex(owner, layer or "BORDER", sub or 0, BAGS .. "key")
        t:SetTexCoord(part[1], part[2], 0, 1)
        k[i] = t
    end
    local left, mid, right = k[1], k[2], k[3]
    -- the art's end: 32 of its 64 rows' width, so half the height drawn
    local cap = (region:GetHeight() or 22) / 2
    left:SetPoint("TOPLEFT", region)
    left:SetPoint("BOTTOMLEFT", region)
    left:SetWidth(cap)
    right:SetPoint("TOPRIGHT", region)
    right:SetPoint("BOTTOMRIGHT", region)
    right:SetWidth(cap)
    mid:SetPoint("TOPLEFT", left, "TOPRIGHT")
    mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
    function k.SetAlpha(a) for _, t in ipairs(k) do t:SetAlpha(a) end end
    function k.SetBlendMode(m) for _, t in ipairs(k) do t:SetBlendMode(m) end end
    return k
end

-- bar 1's socket in nine: 128 art pixels for 36 + 2 PAD units, its corners
-- WELL_CUT pixels square
local WELL_CUT, WELL_UNITS = 18, 36 + 2 * PAD
function I.Well(owner, region, layer, sub)
    local c, u = WELL_CUT / 128, WELL_CUT / 128 * WELL_UNITS
    local w = {}
    local cols = { { 0, c }, { c, 1 - c }, { 1 - c, 1 } }
    for row = 1, 3 do
        for col = 1, 3 do
            local t = Tex(owner, layer or "BACKGROUND", sub or -8, BAR .. "socket")
            t:SetTexCoord(cols[col][1], cols[col][2], cols[row][1], cols[row][2])
            w[(row - 1) * 3 + col] = t
        end
    end
    local tl, tr, bl, br = w[1], w[3], w[7], w[9]
    tl:SetPoint("TOPLEFT", region, "TOPLEFT", -PAD, PAD)
    tr:SetPoint("TOPRIGHT", region, "TOPRIGHT", PAD, PAD)
    bl:SetPoint("BOTTOMLEFT", region, "BOTTOMLEFT", -PAD, -PAD)
    br:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", PAD, -PAD)
    for _, t in ipairs({ tl, tr, bl, br }) do t:SetSize(u, u) end
    w[2]:SetPoint("TOPLEFT", tl, "TOPRIGHT")
    w[2]:SetPoint("BOTTOMRIGHT", tr, "BOTTOMLEFT")
    w[8]:SetPoint("TOPLEFT", bl, "TOPRIGHT")
    w[8]:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
    w[4]:SetPoint("TOPLEFT", tl, "BOTTOMLEFT")
    w[4]:SetPoint("BOTTOMRIGHT", bl, "TOPRIGHT")
    w[6]:SetPoint("TOPLEFT", tr, "BOTTOMLEFT")
    w[6]:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT")
    w[5]:SetPoint("TOPLEFT", tl, "BOTTOMRIGHT")
    w[5]:SetPoint("BOTTOMRIGHT", br, "TOPLEFT")
    return w
end

-- (2026-12-06, the meter's breakdown, the user's pick B of
-- /workspace/meterwin-iron-sheet.png) ink sunk in the plate over region:
-- the well round it (its floor the iron), the ink a wash over it (the
-- grain through), a dark line and a shade from its top and near side, a
-- faint lit lip along its foot and far side; the shell's page, made here
local SUNK_INK = 0.62
function I.Sunk(owner, region)
    local s = {}
    s.well = I.Well(owner, region, "BACKGROUND", -5)
    s.well[5]:Hide()
    local ink = ns.colors.ink
    s.ink = Tex(owner, "BACKGROUND", -4)
    s.ink:SetPoint("TOPLEFT", region, "TOPLEFT", 3, -3)
    s.ink:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", -3, 3)
    s.ink:SetColorTexture(ink[1], ink[2], ink[3], SUNK_INK)
    local function Line(sub, a, b, w, h, c)
        local t = Tex(owner, "BACKGROUND", sub)
        t:SetPoint(a, s.ink, a)
        t:SetPoint(b, s.ink, b)
        if w then t:SetWidth(w) else t:SetHeight(h) end
        t:SetColorTexture(c[1], c[2], c[3], c[4])
        return t
    end
    local function Shade(a, b, w, h, dir, back)
        local t = Line(-3, a, b, w, h, { 0, 0, 0, 0.3 })
        if t.SetGradient and CreateColor then
            t:SetColorTexture(1, 1, 1, 1)
            local dark, clear = CreateColor(0, 0, 0, 0.3), CreateColor(0, 0, 0, 0)
            if back then t:SetGradient(dir, dark, clear) else t:SetGradient(dir, clear, dark) end
        end
        return t
    end
    local DARK, LIT = { 0, 0, 0, 0.6 }, { 1, 0.95, 0.85, 0.08 }
    s.cut = {
        Line(-2, "TOPLEFT", "TOPRIGHT", nil, 1, DARK), Line(-2, "TOPLEFT", "BOTTOMLEFT", 1, nil, DARK),
        Line(-2, "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1, LIT), Line(-2, "TOPRIGHT", "BOTTOMRIGHT", 1, nil, LIT),
        Shade("TOPLEFT", "TOPRIGHT", nil, 6, "VERTICAL"), Shade("TOPLEFT", "BOTTOMLEFT", 4, nil, "HORIZONTAL", true),
    }
    return s
end

-- (2026-12-08, the user's pick B of /workspace/settings-heads-sheet.png: "a
-- engraved row, not as deep as the option wells") a lane cut in the plate,
-- shallower than I.Sunk: a faint dark floor, a short shade under its top
-- edge, its top and left cut dark, its foot and right lit. Returns its
-- textures (l.Show(on) for them all).
function I.Lane(owner, region, layer, sub)
    local l = {}
    layer, sub = layer or "BACKGROUND", sub or -4
    local function Add(t) l[#l + 1] = t; return t end
    local floor = Add(Tex(owner, layer, sub))
    floor:SetAllPoints(region)
    floor:SetColorTexture(0.04, 0.035, 0.035, 0.17)
    local function Edge(a, b, w, h, c, s)
        local t = Add(Tex(owner, layer, sub + (s or 2)))
        t:SetPoint(a, region, a)
        t:SetPoint(b, region, b)
        if w then t:SetWidth(w) else t:SetHeight(h) end
        t:SetColorTexture(c[1], c[2], c[3], c[4])
        return t
    end
    local function Shade(a, b, w, h, dir, alpha, back)
        local t = Edge(a, b, w, h, { 0, 0, 0, alpha }, 1)
        if t.SetGradient and CreateColor then
            t:SetColorTexture(1, 1, 1, 1)
            local dark, clear = CreateColor(0, 0, 0, alpha), CreateColor(0, 0, 0, 0)
            if back then t:SetGradient(dir, dark, clear) else t:SetGradient(dir, clear, dark) end
        end
        return t
    end
    Shade("TOPLEFT", "TOPRIGHT", nil, 3, "VERTICAL", 0.31)
    Shade("TOPLEFT", "BOTTOMLEFT", 2, nil, "HORIZONTAL", 0.17, true)
    Edge("TOPLEFT", "TOPRIGHT", nil, 1, { 0, 0, 0, 0.5 })
    Edge("TOPLEFT", "BOTTOMLEFT", 1, nil, { 0, 0, 0, 0.38 })
    Edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1, { 1, 0.93, 0.78, 0.11 })
    Edge("TOPRIGHT", "BOTTOMRIGHT", 1, nil, { 1, 0.93, 0.78, 0.07 })
    function l.Show(on) for _, t in ipairs(l) do t:SetShown(on) end end
    return l
end

-- (2026-12-09, the user's pick B of /workspace/wells-mockup.png: "Raised
-- cap") a plate standing off the iron over region: a faint lift, its top
-- and left lit, its foot and right dark. Its shadow falls into the well
-- under it (I.CapShadow, on the well's own frame). Returns its textures
-- (c.Show(on) for them all).
function I.Cap(owner, region, layer, sub)
    local c = {}
    layer, sub = layer or "BACKGROUND", sub or -4
    local function Add(t) c[#c + 1] = t; return t end
    local lift = Add(Tex(owner, layer, sub))
    lift:SetAllPoints(region)
    lift:SetColorTexture(1, 0.94, 0.82, 0.055)
    local function Edge(a, b, w, h, col)
        local t = Add(Tex(owner, layer, sub + 2))
        t:SetPoint(a, region, a)
        t:SetPoint(b, region, b)
        if w then t:SetWidth(w) else t:SetHeight(h) end
        t:SetColorTexture(col[1], col[2], col[3], col[4])
        return t
    end
    Edge("TOPLEFT", "TOPRIGHT", nil, 1, { 1, 0.93, 0.8, 0.24 })
    Edge("TOPLEFT", "BOTTOMLEFT", 1, nil, { 1, 0.93, 0.8, 0.12 })
    Edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1, { 0, 0, 0, 0.67 })
    Edge("TOPRIGHT", "BOTTOMRIGHT", 1, nil, { 0, 0, 0, 0.43 })
    function c.Show(on) for _, t in ipairs(c) do t:SetShown(on) end end
    return c
end
-- the cap's shadow: a dark fading down from the top of region (the well's)
function I.CapShadow(owner, region)
    local t = Tex(owner, "BACKGROUND", -1)
    t:SetPoint("TOPLEFT", region, "TOPLEFT")
    t:SetPoint("TOPRIGHT", region, "TOPRIGHT")
    t:SetHeight(7)
    t:SetColorTexture(0, 0, 0, 0.55)
    if t.SetGradient and CreateColor then
        t:SetColorTexture(1, 1, 1, 1)
        t:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0), CreateColor(0, 0, 0, 0.55))
    end
    return t
end

function I.Socket(owner, region, layer, sub)
    local t = Tex(owner, layer or "BACKGROUND", sub or -8, BAR .. "socket")
    t:SetPoint("TOPLEFT", region, "TOPLEFT", -PAD, PAD)
    t:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", PAD, -PAD)
    return t
end

function I.Rule(owner)
    local t = Tex(owner, "ARTWORK", 0, BAR .. "rule")
    t:SetHeight(2)
    return t
end

-- ---------------------------------------------------------- the medallion
-- (the windows' head medallion, window/shell.lua: an ink face lifted at
-- its top, the Glint bezel round it, the glyph bare on it)
function I.Medallion(parent, size, glyph)
    local m = {}
    local ink = ns.colors.ink
    m.face = Tex(parent, "BACKGROUND", 1, ns.media .. "strips\\round")
    m.face:SetSize(size - 4, size - 4)
    if m.face.SetGradient and CreateColor then
        m.face:SetVertexColor(1, 1, 1, 1)
        m.face:SetGradient("VERTICAL", CreateColor(ink[1], ink[2], ink[3], 1),
            CreateColor(ink[1] + 0.07, ink[2] + 0.07, ink[3] + 0.07, 1))
    else
        m.face:SetVertexColor(ink[1] + 0.03, ink[2] + 0.03, ink[3] + 0.03, 1)
    end
    m.rim = ns.Bezel(parent, size, "BORDER", 1)
    m.glyph = Tex(parent, "ARTWORK", 1, ns.media .. "strips\\" .. glyph)
    m.glyph:SetSize(size - 16, size - 16)      -- (the house medallion's icon, window/shell.lua)
    local g = ns.gold.light
    m.glyph:SetVertexColor(g[1], g[2], g[3], 1)
    function m.Place(...)
        m.face:ClearAllPoints()
        m.face:SetPoint(...)
        m.rim:ClearAllPoints()
        m.rim:SetPoint("CENTER", m.face)
        m.glyph:ClearAllPoints()
        m.glyph:SetPoint("CENTER", m.face, "CENTER", 0, 0)
    end
    return m
end

function I.Engrave(fs)
    fs:SetShadowColor(0, 0, 0, 0.9)
    fs:SetShadowOffset(0, 1)
    return fs
end
-- (2026-12-06, the user's pick 3 of /workspace/questfoot-type-sheet.png) a
-- firmer cut for a key's word: a full dark drop down and right
function I.Cut(fs)
    fs:SetShadowColor(0, 0, 0, 1)
    fs:SetShadowOffset(1, -1)
    return fs
end

-- ---------------------------------------------------------------- the head
-- the step's art: its run (stretched for a wider step) and its slant's end,
-- kept at its own width; the slant's top STEP_W - STEP_X from the box's end
local STEP_RUN = 40
function I.Head(frame, right)
    -- (2026-12-04, the user's: "polish up the visual misalignments") the band
    -- and the step under the rim, which runs round them as round the rest:
    -- the band's square ends were over the rim's corners
    local h = {}
    local rim = RIM / UA
    h.band = Tex(frame, "BACKGROUND", -7)
    h.band:SetTexture(BAGS .. "head", "REPEAT", "CLAMP")
    if h.band.SetHorizTile then h.band:SetHorizTile(true) end
    h.band:SetPoint("TOPLEFT", END_W, 0)
    h.band:SetPoint("TOPRIGHT", -END_W, 0)
    h.band:SetHeight(HEAD_H)
    -- its ends cut at the corner as the rim is (the rim's corner shows through)
    for side = 1, 2 do
        local t = Tex(frame, "BACKGROUND", -7, BAGS .. "head-end")
        t:SetSize(END_W, HEAD_H)
        if side == 1 then
            t:SetPoint("TOPLEFT")
        else
            t:SetPoint("TOPRIGHT")
            t:SetTexCoord(1, 0, 0, 1)
        end
        h[side == 1 and "endL" or "endR"] = t
    end
    h.step = Tex(frame, "BACKGROUND", -7, BAGS .. "step")
    h.step:SetSize(STEP_W, STEP_H)
    h.step:SetPoint("TOPLEFT", 0, -(HEAD_H - 1))
    -- the gold line along the band's foot, from the step's slant to the end
    h.hair = Tex(frame, "BORDER", 2)
    h.hair:SetColorTexture(ns.gold.dark[1], ns.gold.dark[2], ns.gold.dark[3], 0.65)
    h.hair:SetHeight(1)
    h.hair:SetPoint("TOPLEFT", STEP_X, -(HEAD_H - 1))
    h.hair:SetPoint("TOPRIGHT", -rim, -(HEAD_H - 1))       -- to the rim's inner edge
    -- (2026-12-04, the user's: "another step on the opposite side of the
    -- medallion, under the buttons") the step mirrored at the right, its
    -- run stretched to right's width, its slant's end as drawn; the gold
    -- line from the one slant to the other
    if right then
        local run, tail = STEP_RUN / STEP_W, (STEP_W - STEP_RUN)
        h.stepR = {
            run = Tex(frame, "BACKGROUND", -7, BAGS .. "step"),
            tail = Tex(frame, "BACKGROUND", -7, BAGS .. "step"),
        }
        h.stepR.run:SetTexCoord(run, 0, 0, 1)
        h.stepR.run:SetPoint("TOPRIGHT", 0, -(HEAD_H - 1))
        h.stepR.run:SetSize(right - tail, STEP_H)
        h.stepR.tail:SetTexCoord(1, run, 0, 1)
        h.stepR.tail:SetPoint("TOPRIGHT", h.stepR.run, "TOPLEFT", 0, 0)
        h.stepR.tail:SetSize(tail, STEP_H)
        h.hair:SetPoint("TOPRIGHT", -(right - (STEP_W - STEP_X)), -(HEAD_H - 1))
        h.right = right
    end
    local function Fit()
        local w = frame:GetWidth()
        -- going on from the left end's columns
        if w and w > 0 then h.band:SetTexCoord(END_W / HEAD_UNITS, (w - END_W) / HEAD_UNITS, 0, 1) end
    end
    frame:HookScript("OnSizeChanged", Fit)
    Fit()
    return h
end

-- ------------------------------------------------------------- a drop
-- (2026-12-04, the user's pick B of /workspace/recipe-drops-sheet.png) a
-- dropdown: an iron key with its words (a dim lead, then what it is set to)
-- and a chevron; a click opens its menu under it, on a small iron plate: a
-- heading over a rule, then a row a choice, its box ticked while it is on.
-- A choice with shut picks and shuts the menu (one of several); the rest
-- turn on and off with it open. A click elsewhere, the key again, Escape
-- (name, a global) or the key hiding shuts it.
--
--   local d = I.Drop(parent, { width, height (22), lead, Text() -> words,
--                  title, name, menuWidth (210), tip,
--                  Items() -> { { label, tip, on, shut, Click() } ... } })
--   d.Draw() (its words again), d.Open(), d.Close(), d.IsOpen(), d.menu
--   (its rows: d.menu.rows, each .item, .check, .word)
local DROP_DIM, DROP_CUT = { 0.67, 0.65, 0.59 }, { 0.8, 0.77, 0.67 }
local MENU_ROW, MENU_HEAD, MENU_FOOT, BOX = 22, 32, 12, 12
function I.Drop(parent, spec)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(spec.width, spec.height or 22)
    b.key = I.Key(b, b, "BACKGROUND")
    local hl = I.Key(b, b, "HIGHLIGHT")
    hl.SetBlendMode("ADD")
    hl.SetAlpha(0.22)
    if spec.lead then
        b.lead = I.Engrave(ns.Text(b, 11))
        b.lead:SetPoint("LEFT", 9, 0)
        b.lead:SetText(spec.lead)
        b.lead:SetTextColor(DROP_DIM[1], DROP_DIM[2], DROP_DIM[3])
    end
    b.word = I.Engrave(ns.Text(b, 12))
    if b.lead then b.word:SetPoint("LEFT", b.lead, "RIGHT", 5, 0) else b.word:SetPoint("LEFT", 9, 0) end
    b.word:SetTextColor(unpack(ns.colors.text))
    b.chevron = Tex(b, "ARTWORK", 1, ns.media .. "strips\\chevron-down")
    b.chevron:SetSize(11, 11)
    b.chevron:SetPoint("RIGHT", -7, 0)
    b.chevron:SetVertexColor(DROP_CUT[1], DROP_CUT[2], DROP_CUT[3])
    function b.Draw() b.word:SetText(spec.Text() or "") end

    local menu
    local function Build()
        if menu then return menu end
        local catcher = CreateFrame("Button", nil, UIParent)
        catcher:SetAllPoints(UIParent)
        catcher:SetFrameStrata("FULLSCREEN_DIALOG")
        catcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        catcher:SetScript("OnClick", function() b.Close() end)
        catcher:Hide()
        menu = CreateFrame("Frame", spec.name, catcher)
        menu:SetFrameLevel(catcher:GetFrameLevel() + 5)
        menu:SetWidth(spec.menuWidth or 210)
        menu:SetHeight(MENU_HEAD + MENU_FOOT)
        menu:EnableMouse(true)
        menu:SetClampedToScreen(true)
        menu.catcher = catcher
        menu.plate = I.Box(menu)
        menu.title = I.Engrave(ns.Text(menu, 10))
        menu.title:SetPoint("TOPLEFT", 14, -12)
        menu.title:SetTextColor(DROP_DIM[1], DROP_DIM[2], DROP_DIM[3])
        menu.rule = I.Rule(menu)
        menu.rule:SetPoint("TOPLEFT", 12, -(MENU_HEAD - 6))
        menu.rule:SetPoint("TOPRIGHT", -12, -(MENU_HEAD - 6))
        menu.rows = {}
        menu:SetScript("OnHide", function() b.Close() end)
        if spec.name and UISpecialFrames then table.insert(UISpecialFrames, spec.name) end
        b.menu = menu
        return menu
    end
    local function Row(i)
        local r = menu.rows[i]
        if r then return r end
        r = CreateFrame("Button", nil, menu)
        r:SetHeight(MENU_ROW)
        local y = -(MENU_HEAD + (i - 1) * MENU_ROW)
        r:SetPoint("TOPLEFT", 10, y)
        r:SetPoint("TOPRIGHT", -10, y)
        local glow = r:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 1, 1, 0.06)
        r.box = CreateFrame("Frame", nil, r)
        r.box:SetSize(BOX, BOX)
        r.box:SetPoint("LEFT", 5, 0)
        r.socket = I.Socket(r, r.box, "BORDER", 0)
        r.check = Tex(r, "ARTWORK", 1, ns.media .. "strips\\check")
        r.check:SetSize(BOX, BOX)
        r.check:SetPoint("CENTER", r.box)
        local g = ns.gold.light
        r.check:SetVertexColor(g[1], g[2], g[3], 1)
        r.word = I.Engrave(ns.Text(r, 12))
        r.word:SetPoint("LEFT", r.box, "RIGHT", 9, 0)
        r:SetScript("OnClick", function(self)
            local it = self.item
            if not it then return end
            it.Click()
            b.Draw()
            if it.shut then b.Close() else b.Fill() end
        end)
        r:SetScript("OnEnter", function(self)
            local it = self.item
            if it and it.tip then ns.Tip(self, ns.window.Outside, { title = it.label, { "hint", it.tip } }) end
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        menu.rows[i] = r
        return r
    end
    function b.Fill()
        if not menu then return end
        local items = spec.Items()
        for i, it in ipairs(items) do
            local r = Row(i)
            r.item = it
            r.word:SetText(it.label)
            r.check:SetShown(it.on and true or false)
            r.word:SetTextColor(unpack(it.on and ns.colors.text or DROP_DIM))
            r:Show()
        end
        for i = #items + 1, #menu.rows do menu.rows[i]:Hide() end
        menu:SetHeight(MENU_HEAD + #items * MENU_ROW + MENU_FOOT)
    end
    function b.IsOpen() return menu ~= nil and menu.catcher:IsShown() end
    function b.Open()
        Build()
        menu.title:SetText(ns.Upper(spec.title or ""))
        b.Fill()
        menu:ClearAllPoints()
        menu:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -4)
        menu.catcher:Show()
        menu:Show()
    end
    function b.Close()
        if b.IsOpen() then menu.catcher:Hide() end
    end
    b:SetScript("OnClick", function() if b.IsOpen() then b.Close() else b.Open() end end)
    b:SetScript("OnEnter", function(self)
        if spec.tip then ns.Tip(self, ns.window.OutsideTop, { title = spec.title, { "hint", spec.tip } }) end
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:HookScript("OnHide", function() b.Close() end)
    b.Draw()
    return b
end

-- ----------------------------------------------------------- a confirm
-- (2026-12-04, the user's: deleting a note's tab asks first; /workspace/notes-tabs-sheet.png)
-- a question on a small iron plate over what it is about: its words, a dim
-- line under them, and two keys, Yes (its word warm) and No. Yes does it and
-- shuts; No, a click elsewhere or Escape (name, a global) only shuts.
--
--   local c = I.Confirm{ name, yes, no, width (240) }
--   c.Open(anchor, title, text, Yes)     (its top left under anchor's)
--   c.Close(), c.IsOpen(); c.frame, c.title, c.text, c.yes, c.no
local CONFIRM_KEY, CONFIRM_WARM = { 80, 22 }, { 0.9, 0.55, 0.47 }
function I.Confirm(spec)
    local c = {}
    local catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    catcher:SetScript("OnClick", function() c.Close() end)
    catcher:Hide()
    local f = CreateFrame("Frame", spec.name, catcher)
    f:SetFrameLevel(catcher:GetFrameLevel() + 5)
    f:SetSize(spec.width or 240, 92)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f.plate = I.Box(f)
    c.title = I.Engrave(ns.Text(f, 13))
    c.title:SetPoint("TOPLEFT", 16, -15)
    c.title:SetPoint("RIGHT", -16, 0)
    c.title:SetJustifyH("LEFT")
    c.title:SetWordWrap(false)
    c.title:SetTextColor(unpack(ns.colors.text))
    c.text = I.Engrave(ns.Text(f, 11))
    c.text:SetPoint("TOPLEFT", c.title, "BOTTOMLEFT", 0, -6)
    c.text:SetTextColor(DROP_DIM[1], DROP_DIM[2], DROP_DIM[3])
    local function Key(word, warm)
        local k = CreateFrame("Button", nil, f)
        k:SetSize(CONFIRM_KEY[1], CONFIRM_KEY[2])
        k.key = I.Key(k, k, "BACKGROUND")
        local hl = I.Key(k, k, "HIGHLIGHT")
        hl.SetBlendMode("ADD")
        hl.SetAlpha(0.22)
        k.word = I.Engrave(ns.Text(k, 12))
        k.word:SetPoint("CENTER")
        k.word:SetText(word)
        local col = warm and CONFIRM_WARM or DROP_CUT
        k.word:SetTextColor(col[1], col[2], col[3])
        return k
    end
    c.no = Key(spec.no or CANCEL or "Cancel")
    c.no:SetPoint("BOTTOMRIGHT", -14, 12)
    c.yes = Key(spec.yes or OKAY or "Okay", true)
    c.yes:SetPoint("RIGHT", c.no, "LEFT", -6, 0)
    c.no:SetScript("OnClick", function() c.Close() end)
    c.yes:SetScript("OnClick", function()
        local yes = c.Yes
        c.Close()
        if yes then yes() end
    end)
    f:SetScript("OnHide", function() c.Close() end)
    if spec.name and UISpecialFrames then table.insert(UISpecialFrames, spec.name) end
    c.frame, c.catcher = f, catcher
    function c.IsOpen() return catcher:IsShown() end
    function c.Open(anchor, title, text, Yes)
        c.title:SetText(title or "")
        c.text:SetText(text or "")
        c.Yes = Yes
        f:ClearAllPoints()
        if anchor then f:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4) else f:SetPoint("CENTER") end
        catcher:Show()
        f:Show()
    end
    function c.Close()
        if not catcher:IsShown() then return end
        c.Yes = nil
        catcher:Hide()
    end
    return c
end

-- ----------------------------------------------------------- a menu
-- (2026-12-09, the /mui Dashboard, the user's pick A of
-- /workspace/dashboard-mockup-a.png) a right-click menu on a small iron
-- plate, I.Drop's without its key: a heading over a rule, then a row an
-- item (a tick where it is on; warm where it takes something away), a
-- thinner rule between groups. A click on a row does it and shuts the
-- menu; a click elsewhere or Escape (name, a global) only shuts it.
--
--   local m = I.Menu{ name, width (200) }
--   m.Open(title, items, anchor)   items: { { label, Click, on, warm, tip } | { rule = true } };
--                                  its top left at the pointer, or under anchor's
--   m.Close(), m.IsOpen(); m.frame, m.rows (each .item, .check, .word)
local MENU_RULE = 9
function I.Menu(spec)
    local m = { rows = {} }
    local catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    catcher:SetScript("OnClick", function() m.Close() end)
    catcher:Hide()
    local f = CreateFrame("Frame", spec.name, catcher)
    f:SetFrameLevel(catcher:GetFrameLevel() + 5)
    f:SetWidth(spec.width or 200)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f.plate = I.Box(f)
    f.title = I.Engrave(ns.Text(f, 10))
    f.title:SetPoint("TOPLEFT", 14, -12)
    f.title:SetPoint("RIGHT", -14, 0)
    f.title:SetJustifyH("LEFT")
    f.title:SetWordWrap(false)
    f.title:SetTextColor(DROP_DIM[1], DROP_DIM[2], DROP_DIM[3])
    f.rule = I.Rule(f)
    f.rule:SetPoint("TOPLEFT", 12, -(MENU_HEAD - 6))
    f.rule:SetPoint("TOPRIGHT", -12, -(MENU_HEAD - 6))
    f:SetScript("OnHide", function() m.Close() end)
    if spec.name and UISpecialFrames then table.insert(UISpecialFrames, spec.name) end
    local function Row(i)
        local r = m.rows[i]
        if r then return r end
        r = CreateFrame("Button", nil, f)
        r:SetHeight(MENU_ROW)
        local glow = r:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 1, 1, 0.06)
        r.glow = glow
        r.check = Tex(r, "ARTWORK", 1, ns.media .. "strips\\check")
        r.check:SetSize(BOX, BOX)
        r.check:SetPoint("LEFT", 5, 0)
        local g = ns.gold.light
        r.check:SetVertexColor(g[1], g[2], g[3], 1)
        r.word = I.Engrave(ns.Text(r, 12))
        r.word:SetPoint("LEFT", BOX + 14, 0)
        r.word:SetPoint("RIGHT", -6, 0)
        r.word:SetJustifyH("LEFT")
        r.word:SetWordWrap(false)
        r.line = I.Rule(r)
        r.line:SetPoint("LEFT", 2, 0)
        r.line:SetPoint("RIGHT", -2, 0)
        r:SetScript("OnClick", function(self)
            local it = self.item
            if not it or it.rule then return end
            m.Close()
            if it.Click then it.Click() end
        end)
        r:SetScript("OnEnter", function(self)
            local it = self.item
            if it and it.tip then ns.Tip(self, ns.window.Outside, { title = it.label, { "hint", it.tip } }) end
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        m.rows[i] = r
        return r
    end
    function m.IsOpen() return catcher:IsShown() end
    function m.Open(title, items, anchor)
        f.title:SetText(ns.Upper(title or ""))
        local y = -MENU_HEAD
        for i, it in ipairs(items) do
            local r = Row(i)
            r.item = it
            local rule = it.rule and true or false
            r:SetHeight(rule and MENU_RULE or MENU_ROW)
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 10, y)
            r:SetPoint("TOPRIGHT", -10, y)
            r.line:SetShown(rule)
            r.glow:SetShown(not rule)
            r.word:SetShown(not rule)
            r.check:SetShown(not rule and it.on and true or false)
            r:EnableMouse(not rule)
            if not rule then
                r.word:SetText(it.label)
                local c = it.warm and CONFIRM_WARM or it.on and ns.colors.text or DROP_CUT
                r.word:SetTextColor(c[1], c[2], c[3])
            end
            r:Show()
            y = y - (rule and MENU_RULE or MENU_ROW)
        end
        for i = #items + 1, #m.rows do m.rows[i]:Hide() end
        f:SetHeight(-y + MENU_FOOT)
        f:ClearAllPoints()
        if anchor then
            f:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
        else
            local x, cy = GetCursorPosition()
            local s = UIParent:GetEffectiveScale() or 1
            f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s + 2, cy / s - 2)
        end
        catcher:Show()
        f:Show()
    end
    function m.Close()
        if catcher:IsShown() then catcher:Hide() end
    end
    m.frame, m.catcher = f, catcher
    return m
end
